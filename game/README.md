# Project Containment • УЗЕЛ 07

Локальная одиночная стратегия на Godot 4.8, GDScript и рендерере Compatibility. За минуту проходит игровой день. Партия продолжается до отстранения директора или уничтожения объекта. Звука и сетевых функций нет.

## Первый запуск

- Windows x64. Откройте `../build/ProjectContainment-Core-1.0.exe`. Ресурсы встроены.
- Разработка на Windows. Для инструментов F3 используйте `../build/ProjectContainment-Core-Dev.exe`. APK сборки 7 относится к предыдущей версии.
- Из исходников. Откройте `project.godot` в Godot 4.8 и нажмите F6 для открытой сцены или F5 для всего проекта. Переносной редактор находится в `../.tools/engine/`. Файлы SDK и билды не входят в Git.

Команды из корня репозитория в PowerShell

```powershell
$engine = ".\.tools\engine\Godot_v4.8-stable_win64_console.exe"
& $engine --path game --editor
& $engine --path game
& .\game\tests\run.ps1
```

## Первая партия

1. Выберите «Новая партия». Стартовый учёный автоматически начинает исследование SCP-500. Откройте R для проверки этапа. После отчёта появится 6 очков науки и станет доступна модернизация камеры.
2. Через B поставьте справа от крайнего шлюза Euclid. Инженер идёт к границе стройки. Через «Архив SCP» → «Распоряжения Фонда» примите обязательный SCP-018. Передача произойдёт при готовности камеры. Проверьте нагрузку в F.
3. Для продолжения исследований постройте испытательный зал. Для SCP-914 нужны средняя камера Safe, два сотрудника СБ и блок D с испытуемым. Кандидатов выбирайте через P. Перед размещением SCP-871 обеспечьте наблюдение на этаже.
4. C открывает управление тревогой, изоляцией и вызовом МОГ при ЧС. Щелчок по индикатору переводит камеру к событию.
5. WASD — движение, Home — вход, колесо — масштаб, пробел — пауза, 1–3 — скорость, Esc — закрыть панель, F5 — сохранить. В меню «УЗЕЛ 07» доступны загрузка и новая партия. Подробности и ограничения в [DEV_STATUS.md](DEV_STATUS.md).

Сдвиг карты одним пальцем или мышью. Масштаб двумя пальцами или колесом. Боковые панели прокручиваются вертикально. Время в них продолжает идти. Игра автоматически сохраняется при потере фокуса и каждые 30 секунд активной игры.

## Сборки

Преднастройки находятся в `export_presets.cfg`. Для новой машины нужны [Godot 4.8 и соответствующие шаблоны экспорта](https://godotengine.org/download/windows/). Создайте `build` в корне. Для Android установите JDK и SDK по [инструкции Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). В переносном редакторе настроены установленный JDK 21 и `../.tools/sdk` с platform-tools, платформой 36, Build Tools 36.1.0 и command-line tools. Используется стандартный APK без Gradle. Локальные настройки хранят абсолютные пути, после перемещения каталога их надо обновить.

```powershell
& $engine --headless --path game --editor --import --quit
& $engine --headless --path game --export-debug Android ../build/Containment.apk
& $engine --headless --path game --export-release Windows ../build/ProjectContainment-Core-1.0.exe
```

Для локального APK без режима разработчика используйте release-шаблон. Перед экспортом задайте переменные процесса `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Для теста использован стандартный отладочный ключ Android из переносного редактора. Команда экспорта — `& $engine --headless --path game --export-release Android ../build/ProjectContainment.apk`. Не используйте этот ключ для публикации.

Для iOS предусмотрена преднастройка с временным Bundle ID. Нужны macOS, Xcode, шаблоны 4.8, собственный Team ID и настройка подписи. Проверьте идентификатор и иконки, экспортируйте проект в пустой каталог, затем соберите его в Xcode по [инструкции Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Под Windows этот этап не проверялся.

## Карта проекта

- `data/config.gd` содержит цены, штат и каталоги. В `data/operations.gd` находятся параметры протоколов, медицины, ремонта и оценки. [Управление учреждением](docs/OPERATIONS.md).
- `scenes/game.tscn` запускает UI. В `scripts/` разделены модель, граф, происшествия, отрисовка и сохранения.
- `assets/` содержит готовые атласы, панораму, грунт и эмблемы. В `tests/paint/` находятся исходники рисунков. См. [художественное направление](ART_DIRECTION.md) и [пересборку графики](docs/CONTENT_GUIDE.md).
- `localization/` содержит русский каталог Godot. Перенос остальных строк в ключи ещё не закончен.
- `tests/` содержит автоматические проверки. Подробности и замеры в [TESTING](docs/TESTING.md).
- [Механики](docs/GAME_DESIGN.md), [архитектура](docs/ARCHITECTURE.md), [баланс](docs/BALANCE.md), [контент](docs/CONTENT_GUIDE.md), [план](docs/ROADMAP.md), [история](docs/CHANGELOG.md).

Игра основана на SCP Foundation, CC BY-SA 3.0. [Источники и условия](ATTRIBUTION.md).
