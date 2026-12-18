# Personal Finance Dashboard — Android R8 / ProGuard Rules
# Keep AndroidX Biometric & local_auth classes
-keep class androidx.biometric.** { *; }
-keep class io.flutter.plugins.localauth.** { *; }

# Keep flutter_secure_storage & Tink/Keystore crypto classes
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }

# Keep MainActivity MethodChannel
-keep class com.mywallet.my_wallet.MainActivity { *; }
