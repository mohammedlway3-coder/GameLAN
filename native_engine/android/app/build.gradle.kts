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
        versionCode = (System.getenv("GAMELAN_VERSION_CODE") ?: "1").toInt()
        versionName = System.getenv("GAMELAN_VERSION_NAME") ?: "0.1.0-native"
        ndk { abiFilters += "arm64-v8a" }
        externalNativeBuild { cmake { cppFlags += listOf("-std=c++20", "-Wall", "-Wextra") } }
    }
    signingConfigs {
        create("release") {
            val path = System.getenv("GAMELAN_KEYSTORE_PATH")
            if (!path.isNullOrBlank()) storeFile = file(path)
            storePassword = System.getenv("GAMELAN_KEYSTORE_PASSWORD")
            keyAlias = System.getenv("GAMELAN_KEY_ALIAS")
            keyPassword = System.getenv("GAMELAN_KEY_PASSWORD")
        }
    }
    buildTypes {
        debug { }
        release { isMinifyEnabled = false; signingConfig = signingConfigs.getByName("release") }
    }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
    externalNativeBuild { cmake { path = file("../../cpp/CMakeLists.txt"); version = "3.22.1" } }
}