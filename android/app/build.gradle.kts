plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// No Firebase, and nothing to configure.
//
// Push used to arrive through Firebase Cloud Messaging, from a server that no
// longer exists: the portal cannot send anything, so the app works out what
// changed by comparing one sync against the last and raises the notification
// itself. Nothing on this side is needed for that.

android {
    namespace = "com.unify.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        // flutter_local_notifications uses java.time, which does not exist
        // below API 26. Desugaring back-ports it, so reminders work on the
        // Android 7 and 8 phones minSdk 24 lets in. Without this the build
        // fails outright with "requires core library desugaring".
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Placeholder: the owner may change this before publishing to Google Play.
        applicationId = "com.unify.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildFeatures {
        // For the home screen widget only. The app itself is Flutter; Compose
        // never renders a single screen of it.
        compose = true
    }

    buildTypes {
        release {
                signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Back-ports java.time and friends for the desugaring switched on above.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")

    // The home screen widget. Readme §6.4 asks for Jetpack Glance.
    implementation("androidx.glance:glance-appwidget:1.1.1")
    implementation("androidx.glance:glance-material3:1.1.1")
}

flutter {
    source = "../.."
}
