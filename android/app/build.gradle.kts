plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    // Matches your original Firebase configuration
    namespace = "com.example.flutter_projects"
    compileSdk = flutter.compileSdkVersion

    // Pointing to your working, installed NDK version
    ndkVersion = "26.3.11579264"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // Reverted to match your existing google-services.json
        applicationId = "com.example.flutter_projects"

        // Required for Firebase and modern plugins
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Using debug keys so it builds without needing a Keystore file
            signingConfig = signingConfigs.getByName("debug")

            // CORRECTED KOTLIN DSL SYNTAX
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}