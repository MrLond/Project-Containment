# Реестр графики 2.0

Новая геометрия, приборы, модели пяти предметов, изображения сотрудников и рабочие анимации созданы программно для проекта. Источники находятся в scripts/section_art.gd, section_fittings.gd, section_people.gd, section_path.gd и section_care.gd. Сторонние игровые модели, текстуры, музыка и звуки не добавлялись. Предметы и материалы сеттинга сохраняют приведённые ниже источники и условия. Внутренние обозначения должностей, расчёт известности и цены сделок являются игровой адаптацией.

---

# Project Containment

Игра основана на материалах SCP Foundation и распространяется на условиях Creative Commons Attribution-ShareAlike 3.0 Unported (CC BY-SA 3.0).
https://creativecommons.org/licenses/by-sa/3.0/

Мир, терминология и классификация — сообщество SCP Wiki.
https://scp-wiki.wikidot.com/
Руководство по лицензии — DrClef.
https://scp-wiki.wikidot.com/licensing-guide

Все перечисленные далее статьи использованы на условиях CC BY-SA 3.0. Для игры созданы собственные изображения и краткие описания, изменены масштаб, процедуры, вероятности, время и последствия инцидентов.

## Объекты

SCP-500 • Safe • snorlison
https://scp-wiki.wikidot.com/scp-500
Восстановление здоровья заменяет медицинские подробности. При нарушении учёта нужна инвентаризация.

SCP-914 • Safe • Dr Gears
https://scp-wiki.wikidot.com/scp-914
Две кабины механизма. В игре перегрузка повреждает модуль, а нехватка охраны повышает риск.

SCP-018 • Euclid • Epic Phail Spy
https://scp-wiki.wikidot.com/scp-018
Ускоряющиеся рикошеты вдоль доступных переходов. Перехват заменяет физическую модель.

SCP-012 • Euclid • ITIFAMCO
https://scp-wiki.wikidot.com/scp-012
Эффект рукописи представлен сменой цели и потерей здоровья. Нотная запись не используется.

SCP-871 • Keter • Seibai
https://scp-wiki.wikidot.com/scp-871
Вместо множества камер одна линия содержания. Копии занимают соседние модули, класс D помогает их убирать.

## Подразделения

Mobile Task Forces • Anonymous, various authors
https://scp-wiki.wikidot.com/task-forces
Эпсилон-11 представлена одним маркером отряда с особым доступом.

Chaos Insurgency Hub • TwistedGears, редакция Ethagon
https://scp-wiki.wikidot.com/chaos-insurgency-hub
Адаптация для игрового сценария кражи через вход комплекса.

## Архитектурные и визуальные ориентиры

Материалы SCP Wiki под CC BY-SA 3.0. Статьи, карты и фотографии изучались для понимания назначения помещений и изоляции объектов. Графические файлы и планировки не перенесены в игру. Год действия, окраска, размеры, компоновка и интерфейс придуманы для этой версии.

Secure Facilities Locations • Aelanna, редакция EstrellaYoshte, HarryBlank, Liryn, Jerden, L200, Ralliston и другие авторы
https://scp-wiki.wikidot.com/secure-facilities-locations

Site-81 • djkaktus
https://scp-wiki.wikidot.com/secure-facility-dossier-site-81

Site-43 • HarryBlank, Placeholder McD
https://scp-wiki.wikidot.com/secure-facility-dossier-site-43

Area-14 • Kothardarastrix
https://scp-wiki.wikidot.com/secure-facility-dossier-area-14

Site-57K • Pil01 и TimothyYoung, английский перевод fluxman
https://scp-wiki.wikidot.com/secure-facility-dossier-site-57k

SCP-1730 • djkaktus
https://scp-wiki.wikidot.com/scp-1730

SCP-002 • автор неизвестен
https://scp-wiki.wikidot.com/scp-002

SCP-106 • Dr Gears
https://scp-wiki.wikidot.com/scp-106

## Роли и принципы классификации

Концептуальные ориентиры • коллективные материалы SCP Wiki, CC BY-SA 3.0
https://scp-wiki.wikidot.com/security-clearance-levels
https://scp-wiki.wikidot.com/object-classes

Использованы общие понятия профессиональных ролей, класса D и сложности содержания. Система конвоев, правила эвакуации и лечения, оценка, параметры и результаты протоколов созданы для этой игры и не заявлены как обязательный канон.

## Core Rework 1.0

Дополнительные ориентиры из коллективных материалов SCP Wiki и SCP International, CC BY-SA 3.0. Система доверия, энергопитание и сроки распоряжений — авторские правила симуляции. Общий обзор мира и подразделений, принципы классификации, условия содержания и обращение с D изучались по следующим страницам.

https://scp-wiki.wikidot.com/universe-hub
https://scp-wiki.wikidot.com/departments
https://scp-wiki.wikidot.com/mackenzie-containment
https://scp-wiki.wikidot.com/anomaly-classification-system-guide
https://scp-wiki.wikidot.com/ethics-committee-class-d-housing-regulations
https://scp-int.wikidot.com/internal-departments-of-the-russian-branch

Для SCP-500 моделируются учёт и допуск исследователя. Для SCP-914 предусмотрены смена СБ и коллективный протокол. Для SCP-018 потеря барьера упрощена до отказа удержания, для SCP-012 проверяется питание защитного оборудования, для SCP-871 отслеживается обслуживание линии классом D. Допущения о питании, числе модулей, реакциях и сроках служат игровыми условностями.

## Оформление Visual Rework 1.0

Новые спрайты сотрудников и налётчиков созданы для проекта процедурно. Исходная отрисовка хранится в tests/paint/uniforms.py. Дополнительные приборы, мебель и индикация выполнены средствами Godot поверх имеющихся атласов комплекса. Новых сторонних материалов нет.

## Технологии

Графика, код игры и интерфейс созданы для проекта. Фотографии и иллюстрации с Wiki, сторонние игровые ресурсы, музыка, звуковые эффекты и изображение скульптуры Изуми Като не использованы.

Godot Engine • MIT
https://godotengine.org/license/
Сведения о компонентах движка доступны в меню лицензий Godot.
