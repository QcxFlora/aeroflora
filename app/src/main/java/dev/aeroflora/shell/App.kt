package dev.aeroflora.shell

import android.app.Application

class App : Application() {

    lateinit var server: ServerController
        private set

    override fun onCreate() {
        super.onCreate()
        // 启动期依赖缺失立刻崩，并且把"缺什么、怎么修"写进异常信息（不静默降级）
        NodeBridge.ensureLoaded().getOrElse { t ->
            throw IllegalStateException(
                "libnode.so 加载失败，Aeroflora 无法运行。请确认 APK 内含 arm64-v8a/libnode.so 与 arm64-v8a/libc++_shared.so：" + t.message,
                t
            )
        }
        server = ServerController(this)
    }
}
