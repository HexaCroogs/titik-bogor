# Rules for the release build (R8 shrinking and obfuscation). Flutter and the Firebase
# plugins ship their own rules, so this file only holds what is still missing.

# Flutter's optional "deferred components" support refers to Google Play classes we do not use.
-dontwarn com.google.android.play.core.**
