import java.util.Properties

plugins {
    id("com.android.application")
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
// Without that file there is no release signing config, and the release build
// stops rather than producing something. It used to fall back to the debug key
// so a machine with no keystore could still build a release, which was a
// mistake: a debug-signed bundle looks exactly like a real one right up until
// Play rejects the upload, and that is far too late to find out.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
} else {
    logger.lifecycle(
        "Unify: android/key.properties not found — debug builds are fine, " +
            "but a release has nothing to sign with and will stop. " +
            "See android/key.properties.example.",
    )
}

android {
    namespace = "com.application.unify"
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
        // Permanent once the first bundle is uploaded: Play keys the listing to
        // this string and will not take a replacement. Changed from com.unify.app
        // before any upload, which is the only moment it can be changed at all.
        applicationId = "com.application.unify"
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

    testOptions {
        // The widgets' clock — `UnifyWidgetData.nowStateAt`, `todayStateAt`
        // and the two `next*Redraw` — is plain Kotlin and java.time, so it runs
        // on the JVM without an emulator. This keeps an accidental call into an
        // android.jar stub answering a default instead of throwing "Stub!" from
        // the middle of a test that is really about minutes.
        unitTests.isReturnDefaultValues = true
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
            // The upload key, or nothing — findByName, because the config above
            // only exists when the keystore does. The guard below handles the
            // nothing.
            signingConfig = signingConfigs.findByName("release")
            // R8 and resource shrinking are not set here: Flutter's Gradle
            // plugin switches both on for release and adds proguard-rules.pro
            // next to this file. Setting them again would only make it look
            // like they are this file's decision.
        }
    }
}

// An unsigned release does not announce itself: it builds, it is named like any
// other, and Play turns it away. So stop when a release is actually asked for.
//
// Once the task graph is known, rather than inside the release task: both work,
// but a task would fail at the end of a two-minute build having already
// compiled everything, and this fails in seconds. Debug builds, `flutter test`
// and the tooling's own Gradle passes never put a release task in the graph, so
// none of them are affected.
if (!hasReleaseKey) {
    gradle.taskGraph.whenReady {
        val wantsRelease =
            allTasks.any { it.name == "bundleRelease" || it.name == "assembleRelease" }
        if (wantsRelease) {
            throw GradleException(
                "Unify: android/key.properties is missing, so there is no upload " +
                    "key to sign this release with. See " +
                    "android/key.properties.example. `./build.sh debug` needs none.",
            )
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

    // The home screen widgets need no dependency at all.
    //
    // They were Jetpack Glance, which is Compose, which is a compiler plugin
    // and two AndroidX artifacts. They are now plain `RemoteViews`, which is
    // in the platform — because of `Chronometer`: `setChronometerCountDown`
    // leaves a countdown ticking inside the launcher's own process with this
    // app not running, and Glance has no composable that can do that. See
    // `UnifyWidgetReceiver`.

    // For the widgets' clock, which is the one piece of app logic that is not
    // in Dart and so cannot be covered by `flutter test`:
    // `./gradlew -p android :app:testDebugUnitTest`, and `./build.sh test`
    // runs it when a JDK and the Android SDK are both present.
    testImplementation("junit:junit:4.13.2")
}

flutter {
    source = "../.."
}
