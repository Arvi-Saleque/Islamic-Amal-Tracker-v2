# Flutter ProGuard / R8 Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Amal Tracker Native Alarm, Widget, and Service Components
-keep class com.amaltracker.app.** { *; }
-keepclassmembers class com.amaltracker.app.** { *; }

# adhan-java (prayer-time engine of the home-screen widget). Small library,
# kept intact so the widget's calculation matches the tested build exactly.
-keep class com.batoulapps.adhan.** { *; }

# Flutter Local Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# SQLite / Database
-keep class androidx.sqlite.db.** { *; }
-keep class net.sqlcipher.** { *; }

# Desugaring
-keep class j$.** { *; }

# General ProGuard Hygiene
-dontwarn io.flutter.embedding.**
-dontwarn com.google.android.gms.**
-dontwarn androidx.core.**
-dontwarn com.google.crypto.tink.**
