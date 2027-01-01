plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.gamelan.app"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.gamelan.arcade"
        minSdk = 23
        targetSdk = 35
        versionCode = 1
        versionName = "0.1.0-native"
        ndk { abiFilters += "arm64-v8a" }
        externalNativeBuild { cmake { cppFlags += listOf("-std=c++20", "-Wall", "-Wextra") } }
    }
    externalNativeBuild {
        cmake { path = file("../../cpp/CMakeLists.txt"); version = "3.22.1" }
    }
    buildTypes { release { isMinifyEnabled = false } }
}
