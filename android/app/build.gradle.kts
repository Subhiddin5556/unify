import java.util.Properties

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

// Release signing, read from android/key.properties — which is gitignored, and
// never in the repository. android/key.properties.example says what goes in it.
//
// When the file is absent the release build falls back to the debug key, so
// `./build.sh` still works on a machine that has no keystore. That build is
// perfectly installable and completely unpublishable: Play rejects a debug
// signature. The warning below is the only notice you get, so read it.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
} else {
    logger.lifecycle(
        "Unify: android/key.properties not found — a release build will be " +
            "signed with the debug key and Google Play will refuse it. " +
            "See android/key.properties.example.",
    )
}

android {
    namespace = "com.unify.app"
    // Pinned, not inherited. These used to read flutter.compileSdkVersion and
    // friends, which move when Flutter is upgraded — a target level is a
    // release decision and a Play requirement, not something to find out about
    // from a changelog.
    compileSdk = 36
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
        // Android 7.0. Below this there is no java.time to desugar back to and
        // Flutter itself does not support the device.
        minSdk = 24
        // Android 16. Google Play requires API 36 for new apps and updates from
        // 31 August 2026.
        targetSdk = 36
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

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // Absolute, or relative to the android/ folder.
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseKey) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
            // R8 and resource shrinking are not set here: Flutter's Gradle
            // plugin switches both on for release and adds proguard-rules.pro
            // next to this file. Setting them again would only make it look
            // like they are this file's decision.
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
