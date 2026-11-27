# Proguard rules for Flutter and Masar App release builds

# Keep WebViewController JavascriptInterface methods and WebView Flutter classes
-keepattributes JavascriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keepattributes *Annotation*

# Keep OkHttp / Dio and network models
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
