# assets/art — куда класть изображения (арт-слоты)

> **Новый ярус v2 («чистый арт»).** В `assets/gen/v2/` лежит перерисованный арт: 13 VN-фонов 1280×720,
> 39 спрайтов 440×640 (13 персонажей × `neutral`/`serious`/`soft`), 15 world-спрайтов 40×88, 13 портретов 96×96,
> 19 тайлов полов и 19 материалов 128×128 (бесшовные), UI `panel`/`paper`/`key`, `manifest.json`.
> Приоритет в `UAArt`: `assets/art/` → **v2** → `assets/gen/` (v1) → заглушка. v2 закрывает персонажей, портреты,
> полы, материалы, фоны и UI; старые `assets/gen/` остаются для `item_*`, `prop_*`, `fx_*`.
> Пересобрать: `python tools/gen_art_all.py`; контакт-лист: `_review/art_v2_contact.png`.
> Использование v2 в коде: `UAArt.v2_path(slot)` и `source(slot) == "v2"`.

Сейчас включён режим **«заглушка-основание + текстура поверх»**: основание каждого
объекта всегда рисуется заглушкой (однотонная фигура / изо-блок; у персонажей —
корпус и голова) и совпадает с хитбоксом, а картинка (если она есть) кладётся
**сверху**. Флаги в `scripts/game/art.gd`: `PLACEHOLDER_ONLY = false`,
`TEXTURE_ON_TOP = true`; `PLACEHOLDER_ONLY = true` полностью выключает картинки.

Правило простое: **положите PNG по пути из таблицы и перезапустите проект (F5)** —
файл подхватится сам (приоритет у `assets/art/`, иначе берётся `assets/gen/`).
Коллизии и хитбоксы не меняются. В таблицах ниже колонка «Сейчас» показывает,
что уже подхватывается (art — из `assets/art/`, gen — из `assets/gen/`, заглушка — файла нет).

Кроме картинок-объектов есть **материалы поверхностей** (`mat_*.png`, 64×64, тайлятся):
ими обтянуты грани блоков мебели и стен; **полы всех 11 помещений** (тайлы 128×128);
**UI-текстуры** (`ui_panel`, `ui_paper`, `ui_key`) и **фоны** (`bg_title`, `bg_home`,
`bg_office`, `bg_storage`). Всё это генерируется скриптом `tools/gen_textures.py`.
Сейчас: 5 файлов в `assets/art/`, 82 в `assets/gen/`, без картинок — 5 неиспользуемых
слотов (`portrait_nikita`, `tile_wall`, `fx_vignette`, `fx_frost`, `ui_frame`).

## Как это устроено

Реестр слотов — `scripts/game/art.gd` (`UAArt.SLOTS`). Для каждого ключа проверяются три яруса:
1. `res://assets/art/<папка>/<файл>.png` — **ваш файл** (приоритет);
2. `res://assets/gen/...` — уже сгенерированный пиксель-арт проекта;
3. кодовая заглушка (greybox).

Требования к файлам:
- формат **PNG**, фон прозрачный (RGBA);
- фильтр текстур в проекте пиксельный (`nearest`), поэтому рисуйте pixel-art без сглаживания;
- размер: любой, картинка вписывается в отведённую рамку **без искажения пропорций**;
  в таблице — рекомендуемый размер/ориентация;
- персонажи и мебель рисуются «стоя» (билборд): **низ картинки = точка на полу**;
- на экране персонажи занимают ~52×78 px, портреты в диалоге — 96×96 px.

Запуск по F5 сам импортирует новые файлы. Если запускаете без редактора — один раз
`godot --path . --import`. При старте игра печатает строку вида
`Ассеты: финальный арт N, сгенерированный M, заглушек K`.

---

## Персонажи — `assets/art/characters/`

Лист персонажа: **64×96** = 4×4 кадра по 16×24 (используется первый кадр) **или**
одиночный спрайт любого размера (например 48×72). Низ спрайта — на полу.

| Ключ | Файл | Сейчас | Кто это |
|---|---|---|---|
| `char_egor` | `characters/egor.png` | gen | Егор Лавров, 19 лет, студент IT; синяя куртка |
| `char_marina` | `characters/marina.png` | gen | Марина Лебедева, архив; тёплый свитер, аккуратная |
| `char_pavel` | `characters/pavel.png` | gen | Павел Круглов, специалист; папка/инструмент |
| `char_gushchin` | `characters/gushchin.png` | gen | Гущин, охрана; у стойки |
| `char_tamara` | `characters/tamara.png` | gen | Тамара Петровна, кухня; посуда |
| `char_denis` | `characters/denis.png` | gen | Денис Фомин, бывший актёр; забирает вещь |
| `char_chistov` | `characters/chistov.png` | gen | Чистов, поставщик; упаковка |
| `char_vorontsov` | `characters/vorontsov.png` | gen | Андрей Воронцов, замдиректора; титул DA-07 |
| `char_alina` | `characters/alina.png` | gen | Алина, сестра Егора (пролог; в театре — 25 декабря) |
| `char_nadezhda` | `characters/nadezhda.png` | gen | Надежда Григорьевна, уборщица |
| `char_viktor` | `characters/viktor.png` | gen | Виктор Соколов, директор (27 декабря) |
| `char_elena` | `characters/elena.png` | gen | Елена Белова (27 декабря) |
| `char_lvov` | `characters/lvov.png` | gen | Лев Миронов (27 декабря) |
| `char_nikita` | `characters/nikita.png` | gen | Никита Орлов (в документах) |
| `char_vetrov` | `characters/vetrov.png` | gen | Илья Ветров (заметка, 28 декабря) |

## Портреты для диалогов — `assets/art/portraits/`

Показываются в диалоговой панели 96×96 px. Рекомендуемый размер 96×96 (сейчас gen — 48×48).

| Ключ | Файл | Сейчас | Кто это |
|---|---|---|---|
| `portrait_egor` | `portraits/egor.png` | gen | Егор |
| `portrait_marina` | `portraits/marina.png` | gen | Марина |
| `portrait_pavel` | `portraits/pavel.png` | gen | Павел |
| `portrait_gushchin` | `portraits/gushchin.png` | gen | Гущин |
| `portrait_tamara` | `portraits/tamara.png` | gen | Тамара Петровна |
| `portrait_denis` | `portraits/denis.png` | gen | Денис |
| `portrait_chistov` | `portraits/chistov.png` | gen | Чистов |
| `portrait_vorontsov` | `portraits/vorontsov.png` | gen | Воронцов |
| `portrait_alina` | `portraits/alina.png` | gen | Алина |
| `portrait_nadezhda` | `portraits/nadezhda.png` | gen | Надежда Григорьевна |
| `portrait_viktor` | `portraits/viktor.png` | gen | Виктор |
| `portrait_elena` | `portraits/elena.png` | gen | Елена |
| `portrait_lvov` | `portraits/lvov.png` | gen | Лев |
| `portrait_nikita` | `portraits/nikita.png` | gen | Никита |
| `portrait_vetrov` | `portraits/vetrov.png` | gen | Ветров |

## Мебель и предметы — `assets/art/props/`

**Мебель (блоки) теперь обтянута материалами** (`mat_*` в `assets/gen/`): верхняя и
передняя грани блока тайлятся текстурой дерева / металла / картона / ткани / бумаги /
штукатурки по art-слоту (`UAArt.MATERIAL_BY_ART`: `prop_shelf` → `shelf`, `prop_table` →
`wood`, `prop_desk`/`prop_guard_post` → `desk`, `prop_box*` → `card`, `prop_cabinet`/`prop_cart`/
`prop_stove`/`prop_fridge`/`prop_radiator` → `metal`, `prop_bed`/`prop_curtain` → `fabric`).
Слоты `prop_*` из таблицы ниже остаются для billboard-объектов и как справочник
(двери, окна, афиша, занавес, радиатор рисуются «стоя»). Папки/квитанции/журнал —
лежат на столе или на полу в изо-плоскости. Размер — рекомендуемый.

| Ключ | Файл | Рекомендуемый размер | Сейчас | Где используется |
|---|---|---|---|---|
| `prop_shelf` | `props/shelf.png` | 512×128 | gen | стеллажи архива, реквизитной |
| `prop_table` | `props/table.png` | 256×128 | gen | стол сверки, стол Марины, кухонный |
| `prop_desk` | `props/desk.png` | 256×128 | gen | гардероб, стол в комнате работника |
| `prop_guard_post` | `props/guard_post.png` | 320×128 | gen | стойка охраны (журнал поста) |
| `prop_box` | `props/box.png` | 96×96 | gen | 3 архивные коробки, переносимая коробка |
| `prop_cart` | `props/cart.png` | 160×128 | gen | рабочая тележка (коридор, реквизитная) |
| `prop_radiator` | `props/radiator.png` | 160×64 | gen | радиаторы у стен |
| `prop_window` | `props/window.png` | 128×96 | gen | окна с инеем (`WindowArchive` + окна движка) |
| `prop_door` | `props/door.png` | 96×128 | gen | входная дверь, комната работника, служебный выход |
| `prop_stove` | `props/stove.png` | 128×128 | gen | плита на кухне |
| `prop_fridge` | `props/fridge.png` | 128×160 | gen | холодильник на кухне |
| `prop_bed` | `props/bed.png` | 192×112 | gen | кровать в комнате временного работника |
| `prop_cabinet` | `props/cabinet.png` | 128×160 | gen | шкафы (архив, техзона, комната) |
| `prop_stand` | `props/stand.png` | 192×128 | gen | подиум в студии, лавки, стенд техзоны |
| `prop_poster` | `props/poster.png` | 128×160 | gen | афиша «Дом на краю» (`AntiPoster`) |
| `prop_box_stack` | `props/box_stack.png` | 160×128 | gen | штабель «реквизит после отмены», коробки в студии |
| `prop_curtain` | `props/curtain.png` | 160×224 | gen | занавес сцены (левый, правый, задний) |
| `prop_office_desk` | `props/office_desk.png` | 256×128 | gen | пульт в зале (`ControlBooth`) |
| `item_folder` | `props/folder.png` | 56×40 | gen | папки ST-04, DA-07, уведомление |
| `item_journal` | `props/journal.png` | 56×40 | gen | журнал поста охраны |
| `item_receipt` | `props/receipt.png` | 48×32 | art | квитанция ROOM-KEY-23 |
| `item_mug` | `props/mug.png` | 32×32 | art | кружка (слот свободен) |

### Материалы поверхностей — `assets/gen/mat_*.png` (64×64, тайл)

| Ключ | Где | Что это |
|---|---|---|
| `mat_plaster_top/side` | стены | штукатурка: светлый торец + стена с панелью-«подоконником» |
| `mat_wood_top/side`, `mat_desk_side` | столы, лавки, подиумы, гардероб | доска; у столов/стоек — филёнки с ручкой |
| `mat_shelf_top/side` | стеллажи | полки с корешками папок |
| `mat_metal_top/side` | шкафы, техника, тележки, радиаторы | металл с заклёпками и швами |
| `mat_card_top/side` | коробки, штабеля | картон с скотчем и наклейкой |
| `mat_fabric_top/side` | кресла зала, диван, занавес | бархат с простёжкой |
| `mat_paper_top/side` | «гора документов» | стопки листов |

## Покрытия полов — `assets/gen/tile_floor_*.png` и `assets/art/tiles/` (128×128, тайл)

| Ключ | Файл | Сейчас | Что это |
|---|---|---|---|
| `tile_floor_archive` | `tiles/floor_archive.png` | art | архивная — тёмные доски |
| `tile_floor_corridor` | `tiles/floor_corridor.png` | art | коридор — тёмный пол |
| `tile_floor_kitchen` | `gen/tile_floor_kitchen.png` | gen | кухня — плитка «в шашечку» |
| `tile_floor_studio` | `gen/tile_floor_studio.png` | gen | студия — широкие доски |
| `tile_floor_props` | `gen/tile_floor_props.png` | gen | реквизитная — доски, мел |
| `tile_floor_tech` | `gen/tile_floor_tech.png` | gen | техзона — металлические плиты |
| `tile_floor_vestibule` | `gen/tile_floor_vestibule.png` | gen | тамбур — шахматная плитка |
| `tile_floor_worker` | `gen/tile_floor_worker.png` | gen | комната работника — линолеум |
| `tile_floor_foyer` | `gen/tile_floor_foyer.png` | gen | фойе — бордовый ковёр |
| `tile_floor_hall` | `gen/tile_floor_hall.png` | gen | зал — тёмный паркет |
| `tile_floor_stage` | `gen/tile_floor_stage.png` | gen | сцена — сценические доски |
| `tile_floor_home` | `gen/tile_floor_home.png` | gen | квартира в прологе — паркет |
| `tile_wall` | `tiles/wall.png` | заглушка | слот свободен (стены — через `mat_plaster_*`) |

## Эффекты — `assets/art/fx/`

| Ключ | Файл | Рекомендуемый размер | Сейчас | Что это |
|---|---|---|---|---|
| `fx_light_radial` | `fx/light_radial.png` | 256×256 | gen | пятно света ламп (белое на прозрачном, мягкий край) |
| `fx_dust` | `fx/fx_dust.png` | 8×8 | art | пылинка в воздухе |
| `fx_vignette` | `fx/vignette.png` | 1280×720 | заглушка | виньетка вместо шейдера |
| `fx_frost` | `fx/frost.png` | 256×256 | заглушка | иней на стёклах |

## Интерфейс — `assets/art/ui/`

| Ключ | Файл | Рекомендуемый размер | Сейчас | Что это |
|---|---|---|---|---|
| `ui_panel` | `ui/panel.png` | 64×64 (9-slice, поля 12) | gen | тёмная панель: карточка, диалог, меню, выбор, телефон, тост |
| `ui_paper` | `ui/paper.png` | 96×96 (9-slice, поля 16) | gen | бумага: журнал и отчёт |
| `ui_key` | `ui/key.png` | 24×24 | gen | клавиша-подсказка (E; буква рисуется поверх) |
| `ui_frame` | `ui/frame.png` | 512×256 | заглушка | слот свободен |
| `ui_font` | `ui/font_ui.ttf` | — | art | шрифт UI (Determination Mono, кириллица) |

## Фоны — `assets/gen/bg_*.png` (320×180)

| Ключ | Файл | Где |
|---|---|---|
| `bg_title` | `gen/bg_title.png` | фон титульного меню (затемняется скримом) |
| `bg_home` | `gen/bg_home.png` | зарезервирован (квартира) |
| `bg_office` | `gen/bg_office.png` | зарезервирован (кабинет) |
| `bg_storage` | `gen/bg_storage.png` | зарезервирован (хранилище) |

## Звук

Звуковые слоты (`UAArt.AUDIO`) уже заполнены готовыми файлами в `assets/audio/`:
`amb_theater`, `amb_yard`, `step_1`, `step_2`, `paper`, `pickup`, `door`, `confirm`,
`cancel`, `move`, `blip`. Звук работает из коробки.
