# R8 rules for Unify's release build.
#
# Flutter's Gradle plugin turns R8 and resource shrinking on for release by
# itself — there is no `isMinifyEnabled` in build.gradle.kts because there does
# not need to be — and it adds this file to the release ProGuard files if it
# exists. It also contributes `flutter_proguard_rules.pro`, which covers the
# engine and the plugin registrant, so nothing here repeats that.
#
# Only one dependency actually needs help: see below. Everything else in the
# app is either pure Dart, named from the manifest, or already carries its own
# consumer rules inside its AAR.
#
# Resources are a separate problem with a separate answer: anything Dart names
# only as a string is invisible to the *resource* shrinker, and lives in
# res/raw/keep.xml. `./build.sh` checks the shrinker's own report afterwards.

# --- flutter_local_notifications ---------------------------------------------
#
# It serialises the details of a scheduled notification to JSON with Gson, and
# reads them back when the alarm fires — in another process, after a reboot, or
# after an app update. Gson uses the field names as the JSON keys and the
# package ships no consumer rules of its own, so R8 renaming those fields turns
# a reminder that was already on the clock into an empty notification. It
# round-trips inside a single build, which is exactly why this never shows up
# in testing: it breaks across the update that renamed the fields.
-keep class com.dexterous.flutterlocalnotifications.models.** { <fields>; }
-keep class com.dexterous.flutterlocalnotifications.models.styles.** { <fields>; }

# RuntimeTypeAdapterFactory picks a subtype from a label in the JSON, which
# needs the generic signatures and the enum constant names to survive.
-keepattributes Signature
-keepattributes InnerClasses
-keepclassmembers enum com.dexterous.flutterlocalnotifications.** { *; }

# Gson's own requirement: TypeToken subclasses carry their type argument in the
# class signature, and R8 strips it unless the class is kept whole.
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
