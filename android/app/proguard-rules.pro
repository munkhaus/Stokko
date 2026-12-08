# MediaPipe Tasks GenAI (LlmInference) compile-only & optional vision/protobuf rules
-dontwarn com.google.auto.value.**
-dontwarn com.google.protobuf.**
-dontwarn com.google.mediapipe.framework.image.**

-keep class com.google.mediapipe.tasks.genai.** { *; }
-keep class com.munkhaus.stokko.StokkoWidgetProvider { *; }
-keep class com.munkhaus.stokko.MediaPipeNewsLlmManager { *; }
