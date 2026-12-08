// Aeroflora：dlopen(libnode.so) 后在线程里调用 node::Start。
// 任何一步失败都返回明确错误码并写 logcat，不静默降级。
#include <jni.h>
#include <android/log.h>
#include <pthread.h>
#include <unistd.h>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#define LOG_TAG "AerofloraNode"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

namespace node {
int Start(int argc, char** argv);
}

static void* nodeThread(void* raw) {
    auto* args = static_cast<std::vector<std::string>*>(raw);
    std::vector<char*> argv;
    argv.reserve(args->size() + 1);
    for (auto& s : *args) argv.push_back(const_cast<char*>(s.c_str()));
    argv.push_back(nullptr);

    LOGI("node::Start 进入，参数 %zu 个", args->size());
    int rc = node::Start(static_cast<int>(args->size()), argv.data());
    LOGE("node::Start 已退出，返回码 %d（V8 一次进程只能启动一次）", rc);
    delete args;
    return nullptr;
}

extern "C" JNIEXPORT jint JNICALL
Java_dev_aeroflora_shell_NodeBridge_nativeStart(JNIEnv* env, jobject /*thiz*/,
                                                jobjectArray jargv, jstring jcwd, jobjectArray jenv) {
    if (jargv == nullptr || jcwd == nullptr || jenv == nullptr) {
        LOGE("参数为空：argv/cwd/env 都必须传");
        return -1;
    }

    jsize envCount = env->GetArrayLength(jenv);
    for (jsize i = 0; i < envCount; ++i) {
        auto item = static_cast<jstring>(env->GetObjectArrayElement(jenv, i));
        const char* kv = env->GetStringUTFChars(item, nullptr);
        const char* eq = std::strchr(kv, '=');
        if (eq == nullptr) {
            LOGE("环境变量格式错误（缺少 =）：%s", kv);
        } else {
            std::string key(kv, eq - kv);
            std::string value(eq + 1);
            setenv(key.c_str(), value.c_str(), 1);
        }
        env->ReleaseStringUTFChars(item, kv);
        env->DeleteLocalRef(item);
    }

    const char* cwd = env->GetStringUTFChars(jcwd, nullptr);
    if (chdir(cwd) != 0) {
        LOGE("chdir 失败：%s（%s）", cwd, std::strerror(errno));
        env->ReleaseStringUTFChars(jcwd, cwd);
        return -2;
    }
    LOGI("工作目录已切换到 %s", cwd);
    env->ReleaseStringUTFChars(jcwd, cwd);

    const char* logPath = getenv("AEROFLORA_LOG");
    if (logPath != nullptr) {
        if (freopen(logPath, "a", stdout) == nullptr) LOGE("重定向 stdout 失败：%s", logPath);
        if (freopen(logPath, "a", stderr) == nullptr) LOGE("重定向 stderr 失败：%s", logPath);
        setvbuf(stdout, nullptr, _IONBF, 0);
        setvbuf(stderr, nullptr, _IONBF, 0);
    }

    auto* args = new std::vector<std::string>();
    jsize argc = env->GetArrayLength(jargv);
    for (jsize i = 0; i < argc; ++i) {
        auto item = static_cast<jstring>(env->GetObjectArrayElement(jargv, i));
        const char* c = env->GetStringUTFChars(item, nullptr);
        args->emplace_back(c);
        env->ReleaseStringUTFChars(item, c);
        env->DeleteLocalRef(item);
    }

    pthread_t thread;
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    int rc = pthread_create(&thread, &attr, nodeThread, args);
    pthread_attr_destroy(&attr);
    if (rc != 0) {
        LOGE("pthread_create 失败：%d", rc);
        delete args;
        return -3;
    }
    return 0;
}
