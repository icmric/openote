plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.openote"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // A TEST build (the Android workflow sets ONOTE_TEST_BUILD) has its own id
        // and name, so it installs NEXT TO the real app and never touches its notes.
        val testBuild = System.getenv("ONOTE_TEST_BUILD") == "1"
        applicationId = if (testBuild) "com.example.openote.test" else "com.example.openote"
        manifestPlaceholders["appLabel"] = if (testBuild) "Openote Test" else "Openote"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // A fixed key, from the environment (the Android workflow sets it), so each
    // build installs over the last. With none set, the debug key is used, as before.
    val keystorePath = System.getenv("ONOTE_KEYSTORE")
    if (keystorePath != null) {
        signingConfigs {
            create("shared") {
                storeFile = file(keystorePath)
                storePassword = System.getenv("ONOTE_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ONOTE_KEY_ALIAS")
                keyPassword = System.getenv("ONOTE_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePath != null) {
                signingConfigs.getByName("shared")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
