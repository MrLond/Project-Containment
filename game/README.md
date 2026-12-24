# Project Containment • УЗЕЛ 07

Локальная одиночная стратегия на Godot 4.8, GDScript и рендерере Compatibility. За минуту проходит игровой день. Партия продолжается до банкротства или потери контроля. Звука и сетевых функций нет.

## Первый запуск

- Windows x64. Откройте `../build/ProjectContainment.exe`. Ресурсы встроены.
- Android. Перенесите `../build/ProjectContainment.apk` на устройство ARM64 или эмулятор x86-64. Это локальная сборка на release-шаблоне с тестовым ключом. Для отладки есть `../build/Containment.apk`. Обе используют один идентификатор приложения и одни данные.
- Из исходников. Откройте `project.godot` в Godot 4.8 и нажмите F6 для открытой сцены или F5 для всего проекта. Переносной редактор находится в `../.tools/engine/`. Файлы SDK и билды не входят в Git.

Команды из корня репозитория в PowerShell

```powershell
$engine = ".\.tools\engine\Godot_v4.8-stable_win64_console.exe"
& $engine --path game --editor
& $engine --path game
& .\game\tests\run.ps1
```

## Первая партия

1. На верхней панели включите паузу. Слева от входа есть охрана, справа шлюз.
2. Выберите «Стройка», прокрутите до нужной камеры, укажите клетку справа от шлюза. Бирюзовая рамка означает допустимую позицию. Подтвердите строительство.
3. Нажмите на камеру, выберите объект. Через «Архив SCP» можно изучить карточки и заказать объект в первую подходящую камеру.
4. Стройте служебные помещения слева. Для исследований нужна лаборатория и учёный. Для SCP-871 полезен блок D. Добавляйте сотрудников через «Персонал».
5. Запустите время. Нажатие на индикатор ЧС переводит камеру к угрозе. После строительства центра доступны блокировки, тревога и вызов МОГ.
6. Нажмите «УЗЕЛ 07», чтобы сохранить, загрузить, прочитать титры или начать заново. При следующем запуске доступно продолжение.

Сдвиг карты одним пальцем или мышью. Масштаб двумя пальцами или колесом. Боковые панели прокручиваются вертикально. Время в них продолжает идти. Игра автоматически сохраняется при потере фокуса и каждые 30 секунд активной игры.

## Сборки

Преднастройки находятся в `export_presets.cfg`. Для новой машины нужны [Godot 4.8 и соответствующие шаблоны экспорта](https://godotengine.org/download/windows/). Создайте `build` в корне. Для Android установите JDK и SDK по [инструкции Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). В переносном редакторе настроены установленный JDK 21 и `../.tools/sdk` с platform-tools, платформой 36, Build Tools 36.1.0 и command-line tools. Используется стандартный APK без Gradle. Локальные настройки хранят абсолютные пути, после перемещения каталога их надо обновить.

```powershell
& $engine --headless --path game --editor --import --quit
& $engine --headless --path game --export-debug Android ../build/Containment.apk
& $engine --headless --path game --export-release Windows ../build/ProjectContainment.exe
```

Для локального APK без режима разработчика используйте release-шаблон. Перед экспортом задайте переменные процесса `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Для теста использован стандартный отладочный ключ Android из переносного редактора. Команда экспорта — `& $engine --headless --path game --export-release Android ../build/ProjectContainment.apk`. Не используйте этот ключ для публикации.

Для iOS предусмотрена преднастройка с временным Bundle ID. Нужны macOS, Xcode, шаблоны 4.8, собственный Team ID и настройка подписи. Проверьте идентификатор и иконки, экспортируйте проект в пустой каталог, затем соберите его в Xcode по [инструкции Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Под Windows этот этап не проверялся.

## Карта проекта

- `data/config.gd` содержит баланс и каталоги.
- `scenes/game.tscn` запускает UI. В `scripts/` разделены модель, граф, происшествия, отрисовка и сохранения.
- `assets/` содержит значок. Пиксельные ресурсы создаются кодом в `scripts/art.gd`.
- `localization/` содержит русский каталог Godot. Перенос остальных строк в ключи ещё не закончен.
- `tests/` содержит автоматические проверки. Подробности и замеры в [TESTING](docs/TESTING.md).
- [Механики](docs/GAME_DESIGN.md), [архитектура](docs/ARCHITECTURE.md), [баланс](docs/BALANCE.md), [контент](docs/CONTENT_GUIDE.md), [план](docs/ROADMAP.md), [история](docs/CHANGELOG.md).

Игра основана на SCP Foundation, CC BY-SA 3.0. [Источники и условия](ATTRIBUTION.md).
