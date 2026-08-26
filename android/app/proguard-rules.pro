# NAZAH release build rules.
#
# Firebase (Auth/Firestore), mobile_scanner (ML Kit), pdf/printing, and the
# other plugins in this app all bundle their own consumer ProGuard rules
# inside their AARs, which R8 picks up automatically - so this file only
# needs a few generic, low-risk keeps rather than a long manual list.

# Keep Firestore's model classes reachable via reflection-free field access
# (defensive - the official plugin already ships consumer rules for this).
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Google Generative AI (Gemini) client - keeps its request/response models
# so JSON (de)serialization still works after obfuscation.
-keep class com.google.ai.** { *; }
-dontwarn com.google.ai.**

# ML Kit barcode scanning (used by mobile_scanner).
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Keep enum values() / valueOf() - obfuscating these commonly breaks
# reflection-based (de)serialization used by several plugins above.
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
