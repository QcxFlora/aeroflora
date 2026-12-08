plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

val baseVersion = rootProject.file("VERSION").readText().trim()
val buildNo = (System.getenv("GITHUB_RUN_NUMBER") ?: System.getenv("BUILD_NUMBER") ?: "1")
    .toIntOrNull() ?: throw GradleException("构建号必须是整数，当前值非法：${System.getenv("GITHUB_RUN_NUMBER")}")

// 只有真的要出签名包时才校验密钥库；本地 assembleDebug 不该被它拦住。
val wantsRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
val keystoreFile = file(System.getenv("AEROFLORA_KEYSTORE") ?: "keystore/aeroflora.jks")

android {
    namespace = "dev.aeroflora.shell"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "dev.aeroflora.shell"
        minSdk = 26
        targetSdk = 35
        versionCode = buildNo
        versionName = "$baseVersion.$buildNo"
        ndk { abiFilters += listOf("arm64-v8a") }
        externalNativeBuild {
            cmake {
                arguments += listOf("-DANDROID_STL=c++_shared")
                cppFlags += "-std=c++17"
            }
        }
    }

    signingConfigs {
        create("release") {
            if (wantsRelease) {
                if (!keystoreFile.isFile) {
                    throw GradleException(
                        "缺少签名密钥库：${keystoreFile.absolutePath}。" +
                            "请设置环境变量 AEROFLORA_KEYSTORE 指向 .jks，或放到 app/keystore/aeroflora.jks。" +
                            "签名一旦更换，用户必须卸载重装、数据全丢，绝不能临时生成新的。"
                    )
                }
                storeFile = keystoreFile
                storePassword = System.getenv("AEROFLORA_STORE_PASSWORD")
                    ?: throw GradleException("缺少环境变量 AEROFLORA_STORE_PASSWORD（密钥库口令）")
                keyAlias = System.getenv("AEROFLORA_KEY_ALIAS")
                    ?: throw GradleException("缺少环境变量 AEROFLORA_KEY_ALIAS（密钥别名）")
                keyPassword = System.getenv("AEROFLORA_KEY_PASSWORD")
                    ?: throw GradleException("缺少环境变量 AEROFLORA_KEY_PASSWORD（密钥口令）")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("release")
        }
    }

    buildFeatures { compose = true }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    packaging {
        jniLibs {
            // libnode.so 由运行时 dlopen 加载，必须保持未压缩并按原样解压到 nativeLibraryDir
            useLegacyPackaging = true
            keepDebugSymbols += "**/libnode.so"
        }
        resources { excludes += setOf("META-INF/*.kotlin_module") }
    }

    androidResources { noCompress += listOf("zip") }

    androidComponents {
        onVariants(selector().all()) { variant ->
            variant.outputs.forEach { output ->
                (output as? com.android.build.api.variant.impl.VariantOutputImpl)?.outputFileName?.set(
                    "Aeroflora-$baseVersion.$buildNo-arm64.apk"
                )
            }
        }
    }
}

dependencies {
    implementation(platform("androidx.compose:compose-bom:2025.06.01"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.activity:activity-compose:1.10.1")
    implementation("androidx.core:core-ktx:1.16.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.9.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
}
