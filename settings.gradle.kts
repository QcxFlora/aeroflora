// 依赖源：官方在前，镜像在后兜底。
// GitHub 托管 runner 的出口 IP 会被 Maven Central 限流（429），只挂官方源会随机失败，
// 那不是代码问题，但会冒充成代码问题，所以必须给镜像路径。
pluginManagement {
    repositories {
        google()
        mavenCentral()
        maven("https://maven.aliyun.com/repository/google")
        maven("https://maven.aliyun.com/repository/public")
        maven("https://maven.aliyun.com/repository/gradle-plugin")
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven("https://maven.aliyun.com/repository/google")
        maven("https://maven.aliyun.com/repository/public")
    }
}

rootProject.name = "Aeroflora"
include(":app")
