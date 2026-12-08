plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// 版本基线：环境变量优先（CI 直接注入），其次按候选路径找；都没有就报错。
// 不允许静默退回 0.0.0 —— 那会让所有版本号变成同一个，升级链直接断掉。
val baseVersion: String = run {
    val fromEnv = System.getenv("AEROFLORA_BASE_VERSION")?.trim()
    if (!fromEnv.isNullOrEmpty()) return@run fromEnv
    val candidates = listOf(
        rootProject.file("VERSION"),
        rootProject.file("../../VERSION"),
        rootProject.file("../../../VERSION"),
        file("../../../VERSION"),
    )
    candidates.firstOrNull { it.isFile }?.readText()?.trim()?.takeIf { it.isNotEmpty() }
        ?: throw GradleException(
            "找不到版本基线 VERSION。已尝试：${candidates.joinToString { it.absolutePath }}。" +
                "请设置 AEROFLORA_BASE_VERSION，或把 VERSION 放到上述任一位置。"
        )
}
val buildNo = (System.getenv("GITHUB_RUN_NUMBER") ?: "1").toIntOrNull()
    ?: throw GradleException("构建号必须是整数")

val wantsRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
val keystoreFile = file(System.getenv("AEROFLORA_KEYSTORE") ?: "../../keystore/aeroflora.jks")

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
                        "缺少签名密钥库：${keystoreFile.absolutePath}。签名一旦更换，用户必须卸载重装、数据全丢。"
                    )
                }
                storeFile = keystoreFile
                storePassword = System.getenv("AEROFLORA_STORE_PASSWORD")
                    ?: throw GradleException("缺少 AEROFLORA_STORE_PASSWORD")
                keyAlias = System.getenv("AEROFLORA_KEY_ALIAS")
                    ?: throw GradleException("缺少 AEROFLORA_KEY_ALIAS")
                keyPassword = System.getenv("AEROFLORA_KEY_PASSWORD")
                    ?: throw GradleException("缺少 AEROFLORA_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            // 显式关闭资源裁剪：否则 AGP 会报 "Removing unused resources requires
            // unused code shrinking to be turned on"，构建直接失败。
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("release")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
// Gradle 8.14 + Kotlin 2.2 起 kotlinOptions 已废弃并被当作错误，改用 compilerOptions DSL
kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
            // AGP 9 下 defaultConfig.ndk.abiFilters 不再约束 external native 构建，
            // 必须在这里再声明一次，否则会去编 armeabi-v7a 并因为缺 libnode.so 失败
            abiFilters += listOf("arm64-v8a")
        }
    }

    packaging {
        jniLibs { useLegacyPackaging = true }
        resources { excludes += setOf("META-INF/*.kotlin_module") }
    }

    androidResources { noCompress += listOf("zip") }
}

flutter { source = "../.." }

dependencies {}
