# License inventory
No external assets installed by this package. For each acquired item record source URL, exact version, author, license text path, attribution, modification and distribution obligations. Exclude unknown or noncommercial licenses. Preserve upstream notices in distribution.

## Сборка
- Godot 4.7.2 MIT. Текст из Engine.get_license_text() доступен в меню «Об игре». Дистрибутив и Android templates от godotengine/godot-builds.
- ggml-org/llama.cpp v1.1.1, MIT, notices/llama.txt. Статически скомпонован с JNI. Образец m4gr3d MIT использован как справочник, notices/template.txt.
- Qwen3-0.6B GGUF Q4_K_M от Unsloth без изменений, Apache 2.0, notices/qwen.txt и notices/credits.txt. Встроена только в APK. Контрольные суммы в dependencies.lock.json.
- DejaVu Serif Bold 2.37, исходный TTF без изменений, Bitstream Vera и условия DejaVu в notices/font.txt. Модели и SVG из пакета автора. Звуки созданы scripts/audio.py.
- GdUnit4 v6.2.3 MIT, notices/gdunit.txt, только для разработки. Android SDK/NDK распространяются Google по android-sdk-license и не включены в исходники. JDK Temurin 17 используется только при сборке.
