> Для версии AI World Simulation приоритет имеют AI_RECONSTRUCTION.md, AI_ARCHITECTURE.md, MODEL_MANIFEST.json, BUILD_RU.md и TEST_REPORT.md. Сведения о старой модели, закрытой схеме и прошлой сборке ниже относятся к истории V3.

# Источники и атрибуция V3

См. ASSET_MANIFEST.csv для URL каждой модели, пути, автора, SHA-256 и измеренных треугольников. Импорт измерен по Mesh.get_faces() в Godot, до инстансирования повторяющихся объектов. Эти числа не равны числу видимых треугольников за кадр.

- Office Phone by dook, https://poly.pizza/m/YxfMuchpUF, [Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/). Масштаб, ориентация и цвет корпуса изменены. Включено в игровую сцену и изображения газеты. Автор не заявлен спонсором проекта.
- Отдельные модели CC0 с Poly Pizza, OpenGameArt и Poly Haven. Файлы Quaternius, CreativeTrio, Kenney, reyshapes, smallbigsquare и scaranto указаны в таблице. Для монитора использован FBX Furniture Kit от Kenney через OpenGameArt. Для поверхности стола применена Wood049 Color от ambientCG.
- В качестве альтернатив рассматривались другой стол CreativeTrio, металлический стол Poly Haven и папка binder_notebook. Выбраны пропорции стола Quaternius и лёгкая модель папки. Фото для газет сняты скриптом testing/plates.gd из собственной сцены. Альтернативные модели в APK не требуются.
- Кисть DigitalN8m4r3 / Miodrag Sejic из Godot XR Tools, CC0. Для захвата используется поза Grip 1, MIT. Движение руки задаёт игра. Источники и условия приведены в notices/hands.txt и notices/xr.txt.
- Шрифты Inter и Noto Serif под SIL OFL, Lucide под ISC и MIT, флаги lipis/flag-icons под MIT. Тексты лицензий в notices. Часть иконок перекрашена.
- Qwen3-0.6B Apache-2.0, упаковка Unsloth Q4_K_M без изменения весов. llama.cpp MIT, Godot MIT, gdUnit4 MIT только на хосте. См. notices и экран «Об игре → Лицензии».

Отдельного сравнительного исследования 2–3 вариантов для каждого из предметов, полной ревизии UV и мобильной стоимости каждого материала не было. Версия ресурса в реестре закреплена хешем, когда номер релиза в каталоге отсутствует.
