# Flutter embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Keep MainActivity entry point
-keep class com.technosolz.dailybachat.MainActivity { *; }

# Keep stack trace line numbers & source files for Firebase Crashlytics
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Keep annotations and generic signatures (required for Gson / reflection)
-keepattributes *Annotation*
-keepattributes Signature

# Gson rules (used by flutter_local_notifications & Google Play services)
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# Razorpay Checkout (WebView JS bridge & reflection callbacks)
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-dontwarn com.razorpay.**
-keep class com.razorpay.** { *; }
-keepclasseswithmembers class * {
    public void onPayment*(...);
}

# ML Kit / Mobile Scanner
-keep class com.google.mlkit.* { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.photos.* { *; }

# uCrop (image_cropper)
-dontwarn com.yalantis.ucrop**
-keep class com.yalantis.ucrop** { *; }

# Enum values/valueOf required by plugins & serializers
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Google Play Core / In-App Update / Review
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
