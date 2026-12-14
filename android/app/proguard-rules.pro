# Add project specific ProGuard rules here.
# You can control the set of applied configuration files using the
# proguardFiles setting in build.gradle.
#
# For more details, see
#   http://developer.android.com/guide/developing/tools/proguard.html

# If your project uses WebView with JS, uncomment the following
# and specify the fully qualified class name to the JavaScript interface
# class:
#-keepclassmembers class fqcn.of.javascript.interface.for.webview {
#   public *;
#}

# Uncomment this to preserve the line number information for
# debugging stack traces.
#-keepattributes SourceFile,LineNumberTable

# If you keep the line number information, uncomment this to
# hide the original source file name.
#-renamesourcefileattribute SourceFile

# Keep webview_flutter_android classes
-keep class io.flutter.plugins.webviewflutter.** { *; }

# Keep AppsFlyer classes
-keep class com.appsflyer.** { *; }
-dontwarn com.appsflyer.**

# Keep Firebase classes
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Keep Google Play Services
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Keep AndroidX classes
-keep class androidx.** { *; }
-dontwarn androidx.**

# Keep Flutter classes
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Keep your app's main classes
-keep class app.duality.** { *; }

# ========================================
# LibXray JNI Callback Interfaces
# CRITICAL: These interfaces are called from native Go code via JNI
# ========================================

# Keep all libXray generated classes (flat package structure)
-keep class libXray.** { *; }

# Keep tun2socks classes
-keep class tun2socks.** { *; }

# Keep Go mobile runtime classes
-keep class go.** { *; }

# Keep callback interface implementations
-keep interface libXray.DialerController { *; }
-keep interface libXray.Logger { *; }
-keep class libXray.Tun2SocksConfig { *; }

# Keep anonymous classes implementing these interfaces
-keep class * implements libXray.DialerController { *; }
-keep class * implements libXray.Logger { *; }

# Keep native method declarations
-keepclasseswithmembernames class * {
    native <methods>;
}
