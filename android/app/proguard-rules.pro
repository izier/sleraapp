# Keep Flutter wrapper & Firebase SDK classes intact under R8
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep RevenueCat billing models and callbacks
-keep class com.revenuecat.purchases.** { *; }

# Keep Google ML Kit text/barcode/translation native bindings
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn java.awt.**
-dontwarn javax.swing.**
