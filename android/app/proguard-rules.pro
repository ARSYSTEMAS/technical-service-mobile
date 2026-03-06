# Keep SLF4J classes and method names
-keep class org.slf4j.** { *; }
-dontwarn org.slf4j.**

# Keep OneSignal classes
-keep class com.onesignal.** { *; }
-dontwarn com.onesignal.**

# Keep Flutter classes
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Keep plugin classes
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.plugins.** 