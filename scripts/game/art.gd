class_name UAArt
extends RefCounted
## Реестр ассетов (AGENTS.md §2): заглушка-основание + текстура поверх.
##
## 1) SLOTS     — «чистовой» путь художника: res://assets/art/...  (приоритет)
## 2) GENERATED — уже сгенерированный пиксель-арт проекта: res://assets/gen/...
## 3) картинки нет — остаётся только однотонная заглушка (ColorRect/фигура/блок).
##
## Материалы поверхностей: art-слот мебели -> вид материала (top/side текстуры).
const MATERIAL_BY_ART: Dictionary = {
	"prop_shelf": "shelf", "prop_table": "wood", "prop_desk": "desk", "prop_guard_desk": "desk", "prop_guard_post": "desk",
	"prop_office_desk": "desk", "prop_box": "card", "prop_box_stack": "card", "prop_cart": "metal",
	"prop_radiator": "metal", "prop_stove": "metal", "prop_fridge": "metal", "prop_cabinet": "metal",
	"prop_stand": "wood", "prop_bed": "fabric", "prop_curtain": "fabric", "prop_poster": "wood",
	"item_folder": "paper", "item_journal": "paper",
}

## Режим TEXTURE_ON_TOP = true: основание ВСЕГДА строится заглушкой (по ней же
## проверяется инвариант «основание == хитбокс»), а если для слота есть картинка —
## она кладётся СВЕРХУ (спрайт поверх фигуры/блока, иконка поверх плашки).
## PLACEHOLDER_ONLY = true полностью отключает картинки (чистый greybox).
## Код никогда не ссылается на отсутствующий файл: сначала ResourceLoader.exists().
## Полная таблица путей и размеров — assets/art/README.md.

## Ярус 1: пути для финального арта (что ждём от художника).
const SLOTS: Dictionary = {
	# персонажи (лист 64x96, кадр 16x24)
	"char_egor": "res://assets/art/characters/egor.png",
	"char_marina": "res://assets/art/characters/marina.png",
	"char_pavel": "res://assets/art/characters/pavel.png",
	"char_gushchin": "res://assets/art/characters/gushchin.png",
	"char_tamara": "res://assets/art/characters/tamara.png",
	"char_denis": "res://assets/art/characters/denis.png",
	"char_chistov": "res://assets/art/characters/chistov.png",
	"char_vorontsov": "res://assets/art/characters/vorontsov.png",
	"char_alina": "res://assets/art/characters/alina.png",
	"char_nadezhda": "res://assets/art/characters/nadezhda.png",
	"char_viktor": "res://assets/art/characters/viktor.png",
	"char_elena": "res://assets/art/characters/elena.png",
	"char_lvov": "res://assets/art/characters/lvov.png",
	"char_nikita": "res://assets/art/characters/nikita.png",
	"char_vetrov": "res://assets/art/characters/vetrov.png",
	# портреты для диалогового окна
	"portrait_egor": "res://assets/art/portraits/egor.png",
	"portrait_marina": "res://assets/art/portraits/marina.png",
	"portrait_pavel": "res://assets/art/portraits/pavel.png",
	"portrait_gushchin": "res://assets/art/portraits/gushchin.png",
	"portrait_tamara": "res://assets/art/portraits/tamara.png",
	"portrait_denis": "res://assets/art/portraits/denis.png",
	"portrait_chistov": "res://assets/art/portraits/chistov.png",
	"portrait_vorontsov": "res://assets/art/portraits/vorontsov.png",
	"portrait_alina": "res://assets/art/portraits/alina.png",
	"portrait_nadezhda": "res://assets/art/portraits/nadezhda.png",
	"portrait_viktor": "res://assets/art/portraits/viktor.png",
	"portrait_elena": "res://assets/art/portraits/elena.png",
	"portrait_lvov": "res://assets/art/portraits/lvov.png",
	"portrait_nikita": "res://assets/art/portraits/nikita.png",
	"portrait_vetrov": "res://assets/art/portraits/vetrov.png",
	# мебель и реквизит
	"prop_shelf": "res://assets/art/props/shelf.png",
	"prop_table": "res://assets/art/props/table.png",
	"prop_desk": "res://assets/art/props/desk.png",
	"prop_guard_post": "res://assets/art/props/guard_post.png",
	"prop_box": "res://assets/art/props/box.png",
	"prop_cart": "res://assets/art/props/cart.png",
	"prop_radiator": "res://assets/art/props/radiator.png",
	"prop_window": "res://assets/art/props/window.png",
	"prop_door": "res://assets/art/props/door.png",
	"prop_stove": "res://assets/art/props/stove.png",
	"prop_fridge": "res://assets/art/props/fridge.png",
	"prop_bed": "res://assets/art/props/bed.png",
	"prop_cabinet": "res://assets/art/props/cabinet.png",
	"prop_stand": "res://assets/art/props/stand.png",
	"prop_poster": "res://assets/art/props/poster.png",
	"prop_box_stack": "res://assets/art/props/box_stack.png",
	"prop_curtain": "res://assets/art/props/curtain.png",
	"prop_office_desk": "res://assets/art/props/office_desk.png",
	"item_folder": "res://assets/art/props/folder.png",
	"item_journal": "res://assets/art/props/journal.png",
	"item_receipt": "res://assets/art/props/receipt.png",
	"item_mug": "res://assets/art/props/mug.png",
	# покрытия полов (archive/corridor уже есть в assets/art, остальные — в gen)
	"tile_floor_archive": "res://assets/art/tiles/floor_archive.png",
	"tile_floor_corridor": "res://assets/art/tiles/floor_corridor.png",
	"tile_floor_kitchen": "res://assets/art/tiles/floor_kitchen.png",
	"tile_floor_studio": "res://assets/art/tiles/floor_studio.png",
	"tile_floor_props": "res://assets/art/tiles/floor_props.png",
	"tile_floor_tech": "res://assets/art/tiles/floor_tech.png",
	"tile_floor_vestibule": "res://assets/art/tiles/floor_vestibule.png",
	"tile_floor_worker": "res://assets/art/tiles/floor_worker.png",
	"tile_floor_foyer": "res://assets/art/tiles/floor_foyer.png",
	"tile_floor_hall": "res://assets/art/tiles/floor_hall.png",
	"tile_floor_stage": "res://assets/art/tiles/floor_stage.png",
	"tile_floor_home": "res://assets/art/tiles/floor_home.png",
	"tile_wall": "res://assets/art/tiles/wall.png",
	# материалы поверхностей: 64x64, тайлятся (top — верхняя грань, side — передняя)
	"mat_plaster_top": "res://assets/art/props/mat_plaster_top.png",
	"mat_plaster_side": "res://assets/art/props/mat_plaster_side.png",
	"mat_wood_top": "res://assets/art/props/mat_wood_top.png",
	"mat_wood_side": "res://assets/art/props/mat_wood_side.png",
	"mat_desk_side": "res://assets/art/props/mat_desk_side.png",
	"mat_shelf_top": "res://assets/art/props/mat_shelf_top.png",
	"mat_shelf_side": "res://assets/art/props/mat_shelf_side.png",
	"mat_metal_top": "res://assets/art/props/mat_metal_top.png",
	"mat_metal_side": "res://assets/art/props/mat_metal_side.png",
	"mat_card_top": "res://assets/art/props/mat_card_top.png",
	"mat_card_side": "res://assets/art/props/mat_card_side.png",
	"mat_fabric_top": "res://assets/art/props/mat_fabric_top.png",
	"mat_fabric_side": "res://assets/art/props/mat_fabric_side.png",
	"mat_paper_top": "res://assets/art/props/mat_paper_top.png",
	"mat_paper_side": "res://assets/art/props/mat_paper_side.png",
	# фоны для меню/титров
	"bg_title": "res://assets/art/backgrounds/title.png",
	"bg_home": "res://assets/art/backgrounds/home.png",
	"bg_office": "res://assets/art/backgrounds/office.png",
	"bg_storage": "res://assets/art/backgrounds/storage.png",
	# эффекты
	"fx_light_radial": "res://assets/art/fx/light_radial.png",
	"fx_dust": "res://assets/art/fx/fx_dust.png",
	"fx_vignette": "res://assets/art/fx/vignette.png",
	"fx_frost": "res://assets/art/fx/frost.png",
	# интерфейс
	"ui_frame": "res://assets/art/ui/frame.png",
	"ui_key": "res://assets/art/ui/key.png",
	"ui_paper": "res://assets/art/ui/paper.png",
	"ui_panel": "res://assets/art/ui/panel.png",
	"ui_font": "res://assets/art/ui/font_ui.ttf",
}

## Ярус 2: уже существующий сгенерированный арт (tools/gen_assets.py).
const GENERATED: Dictionary = {
	"char_egor": "res://assets/gen/char_egor.png",
	"char_marina": "res://assets/gen/char_marina.png",
	"char_pavel": "res://assets/gen/char_pavel.png",
	"char_gushchin": "res://assets/gen/char_gushchin.png",
	"char_tamara": "res://assets/gen/char_tamara.png",
	"char_denis": "res://assets/gen/char_denis.png",
	"char_chistov": "res://assets/gen/char_chistov.png",
	"char_vorontsov": "res://assets/gen/char_vorontsov.png",
	"char_alina": "res://assets/gen/char_alina.png",
	"char_nadezhda": "res://assets/gen/char_nadezhda.png",
	"char_viktor": "res://assets/gen/char_viktor.png",
	"char_elena": "res://assets/gen/char_elena.png",
	"char_lvov": "res://assets/gen/char_lvov.png",
	"char_nikita": "res://assets/gen/char_nikita.png",
	"char_vetrov": "res://assets/gen/char_vetrov.png",
	"portrait_egor": "res://assets/gen/portrait_egor.png",
	"portrait_marina": "res://assets/gen/portrait_marina.png",
	"portrait_pavel": "res://assets/gen/portrait_pavel.png",
	"portrait_gushchin": "res://assets/gen/portrait_gushchin.png",
	"portrait_tamara": "res://assets/gen/portrait_tamara.png",
	"portrait_denis": "res://assets/gen/portrait_denis.png",
	"portrait_chistov": "res://assets/gen/portrait_chistov.png",
	"portrait_vorontsov": "res://assets/gen/portrait_vorontsov.png",
	"portrait_alina": "res://assets/gen/portrait_alina.png",
	"portrait_nadezhda": "res://assets/gen/portrait_nadezhda.png",
	"portrait_viktor": "res://assets/gen/portrait_viktor.png",
	"portrait_elena": "res://assets/gen/portrait_elena.png",
	"portrait_lvov": "res://assets/gen/portrait_lvov.png",
	"portrait_nikita": "res://assets/gen/portrait_nikita.png",
	"portrait_vetrov": "res://assets/gen/portrait_vetrov.png",
	"prop_shelf": "res://assets/gen/prop_shelf.png",
	"prop_table": "res://assets/gen/prop_kitchen_table.png",
	"prop_desk": "res://assets/gen/prop_office_desk.png",
	"prop_guard_post": "res://assets/gen/prop_guard_desk.png",
	"prop_box": "res://assets/gen/prop_box.png",
	"prop_cart": "res://assets/gen/prop_stand.png",
	"prop_radiator": "res://assets/gen/prop_radiator.png",
	"prop_window": "res://assets/gen/prop_curtain.png",
	"prop_door": "res://assets/gen/prop_door_exit.png",
	"prop_stove": "res://assets/gen/prop_stove.png",
	"prop_fridge": "res://assets/gen/prop_fridge.png",
	"prop_bed": "res://assets/gen/prop_bed.png",
	"prop_cabinet": "res://assets/gen/prop_cabinet.png",
	"prop_stand": "res://assets/gen/prop_stand.png",
	"prop_poster": "res://assets/gen/prop_poster.png",
	"prop_box_stack": "res://assets/gen/prop_box_stack.png",
	"prop_curtain": "res://assets/gen/prop_curtain.png",
	"prop_office_desk": "res://assets/gen/prop_office_desk.png",
	"item_folder": "res://assets/gen/prop_files.png",
	"item_journal": "res://assets/gen/prop_files.png",
	"fx_light_radial": "res://assets/gen/light_radial.png",
	# полы, материалы, фоны и UI-текстуры из tools/gen_textures.py
	"tile_floor_kitchen": "res://assets/gen/tile_floor_kitchen.png",
	"tile_floor_studio": "res://assets/gen/tile_floor_studio.png",
	"tile_floor_props": "res://assets/gen/tile_floor_props.png",
	"tile_floor_tech": "res://assets/gen/tile_floor_tech.png",
	"tile_floor_vestibule": "res://assets/gen/tile_floor_vestibule.png",
	"tile_floor_worker": "res://assets/gen/tile_floor_worker.png",
	"tile_floor_foyer": "res://assets/gen/tile_floor_foyer.png",
	"tile_floor_hall": "res://assets/gen/tile_floor_hall.png",
	"tile_floor_stage": "res://assets/gen/tile_floor_stage.png",
	"tile_floor_home": "res://assets/gen/tile_floor_home.png",
	"mat_plaster_top": "res://assets/gen/mat_plaster_top.png",
	"mat_plaster_side": "res://assets/gen/mat_plaster_side.png",
	"mat_wood_top": "res://assets/gen/mat_wood_top.png",
	"mat_wood_side": "res://assets/gen/mat_wood_side.png",
	"mat_desk_side": "res://assets/gen/mat_desk_side.png",
	"mat_shelf_top": "res://assets/gen/mat_shelf_top.png",
	"mat_shelf_side": "res://assets/gen/mat_shelf_side.png",
	"mat_metal_top": "res://assets/gen/mat_metal_top.png",
	"mat_metal_side": "res://assets/gen/mat_metal_side.png",
	"mat_card_top": "res://assets/gen/mat_card_top.png",
	"mat_card_side": "res://assets/gen/mat_card_side.png",
	"mat_fabric_top": "res://assets/gen/mat_fabric_top.png",
	"mat_fabric_side": "res://assets/gen/mat_fabric_side.png",
	"mat_paper_top": "res://assets/gen/mat_paper_top.png",
	"mat_paper_side": "res://assets/gen/mat_paper_side.png",
	"bg_title": "res://assets/gen/bg_title.png",
	"bg_home": "res://assets/gen/bg_home.png",
	"bg_office": "res://assets/gen/bg_office.png",
	"bg_storage": "res://assets/gen/bg_storage.png",
	"ui_key": "res://assets/gen/ui_key.png",
	"ui_paper": "res://assets/gen/ui_paper.png",
	"ui_panel": "res://assets/gen/ui_panel.png",
}

## Звуковые слоты: файлы уже есть, атмосфера звучит сразу.
const AUDIO: Dictionary = {
	"amb_theater": "res://assets/audio/amb_theater.wav",
	"amb_yard": "res://assets/audio/amb_yard.wav",
	"step_1": "res://assets/audio/sfx_step1.wav",
	"step_2": "res://assets/audio/sfx_step2.wav",
	"paper": "res://assets/audio/sfx_paper.wav",
	"pickup": "res://assets/audio/sfx_pickup.wav",
	"door": "res://assets/audio/sfx_door.wav",
	"confirm": "res://assets/audio/sfx_confirm.wav",
	"cancel": "res://assets/audio/sfx_cancel.wav",
	"move": "res://assets/audio/sfx_move.wav",
	"blip": "res://assets/audio/sfx_blip_520.wav",
	"blip_440": "res://assets/audio/sfx_blip_440.wav",
	"blip_520": "res://assets/audio/sfx_blip_520.wav",
	"blip_600": "res://assets/audio/sfx_blip_600.wav",
	"blip_660": "res://assets/audio/sfx_blip_660.wav",
	"blip_720": "res://assets/audio/sfx_blip_720.wav",
	"blip_780": "res://assets/audio/sfx_blip_780.wav",
	"blip_860": "res://assets/audio/sfx_blip_860.wav",
	"sting": "res://assets/audio/sfx_sting.wav",
	"heartbeat": "res://assets/audio/sfx_heartbeat.wav",
	"ending": "res://assets/audio/sfx_ending.wav",
}

## Кадр листа персонажа: 64x96 = 4x4 кадра по 16x24.
const CHAR_FRAME: Vector2 = Vector2(16.0, 24.0)

## true — полный greybox: картинки не читаются вообще, только однотонные заглушки.
## false — картинки подключаются (финальный арт -> сгенерированный -> заглушка).
const PLACEHOLDER_ONLY: bool = false
## Рисовать картинку ПОВЕРХ заглушки-основания (основание и хитбокс не меняются).
const TEXTURE_ON_TOP: bool = true

## Цвет однотонной фигуры персонажа (char_*) и его портрета (portrait_*).
const FIGURE_COLORS: Dictionary = {
	"char_egor": UAPalette.PLAYER,
	"char_marina": UAPalette.NPC,
	"char_pavel": UAPalette.NPC,
	"char_tamara": UAPalette.NPC,
	"char_denis": UAPalette.NPC,
	"char_vorontsov": UAPalette.NPC_COLD,
	"char_chistov": UAPalette.NPC_COLD,
	"char_gushchin": UAPalette.NPC_GUARD,
	"char_alina": UAPalette.NPC,
	"char_nadezhda": UAPalette.NPC_COLD,
	"char_viktor": UAPalette.NPC,
	"char_elena": UAPalette.NPC,
	"char_lvov": UAPalette.NPC_COLD,
	"char_nikita": UAPalette.NPC_COLD,
	"char_vetrov": UAPalette.NPC_COLD,
}


## Путь «чистового» слота (может не существовать).
static func slot_path(slot: String) -> String:
	return str(SLOTS.get(slot, ""))


static func audio_path(slot: String) -> String:
	return str(AUDIO.get(slot, ""))


## Путь сгенерированного арта (может не существовать).
static func generated_path(slot: String) -> String:
	return str(GENERATED.get(slot, ""))


## Цвет заглушки для слота: у персонажей/портретов — свой оттенок палитры,
## у остальных — цвет, переданный вызывающим кодом.
static func figure_color(slot: String, fallback: Color) -> Color:
	var key: String = slot
	if key.begins_with("portrait_"):
		key = "char_" + key.substr(9)
	return FIGURE_COLORS.get(key, fallback)


## Путь нового чистого арта v2 (если файл существует): фоны, спрайты, портреты, тайлы, UI.
static func v2_path(slot: String) -> String:
	if slot.begins_with("char_"):
		return "res://assets/gen/v2/chars/%s.png" % slot.substr(5)
	if slot.begins_with("portrait_"):
		return "res://assets/gen/v2/portraits/%s.png" % slot.substr(9)
	if slot == "ui_panel":
		return "res://assets/gen/v2/ui/panel.png"
	if slot == "ui_paper":
		return "res://assets/gen/v2/ui/paper.png"
	if slot == "ui_key":
		return "res://assets/gen/v2/ui/key.png"
	if slot.begins_with("tile_floor_"):
		return "res://assets/gen/v2/tiles/floor_%s.png" % slot.substr(11)
	if slot.begins_with("mat_"):
		return "res://assets/gen/v2/tiles/%s.png" % slot
	if slot.begins_with("bg_"):
		return "res://assets/gen/v2/vn/bg_%s.png" % slot.substr(3)
	return ""


## Откуда взят визуал: "art" | "v2" | "gen" | "none".
static func source(slot: String) -> String:
	if PLACEHOLDER_ONLY:
		return "none"
	var clean: String = slot_path(slot)
	if clean != "" and ResourceLoader.exists(clean):
		return "art"
	var fresh: String = v2_path(slot)
	if fresh != "" and ResourceLoader.exists(fresh):
		return "v2"
	var generated: String = generated_path(slot)
	if generated != "" and ResourceLoader.exists(generated):
		return "gen"
	return "none"


## Есть ли хоть какой-то файл для слота.
static func has(slot: String) -> bool:
	return source(slot) != "none"


static func texture(slot: String) -> Texture2D:
	match source(slot):
		"art":
			return load(slot_path(slot)) as Texture2D
		"v2":
			return load(v2_path(slot)) as Texture2D
		"gen":
			return load(generated_path(slot)) as Texture2D
		_:
			return null


static func audio(slot: String) -> AudioStream:
	var file_path: String = audio_path(slot)
	if file_path == "" or not ResourceLoader.exists(file_path):
		return null
	return load(file_path) as AudioStream


static func font(slot: String = "ui_font") -> Font:
	var file_path: String = slot_path(slot)
	if file_path == "" or not ResourceLoader.exists(file_path):
		return null
	return load(file_path) as Font


## Размер кадра в листе для слота (0 — текстура используется целиком).
## Персонажи: лист ровно 64x96 (4x4 кадра 16x24) режется на кадры; любая
## другая картинка (например, одиночный спрайт 48x72) берётся целиком.
static func frame_cell(slot: String) -> Vector2:
	if not slot.begins_with("char_"):
		return Vector2.ZERO
	var tex: Texture2D = texture(slot)
	if tex == null:
		return Vector2.ZERO
	if tex.get_size() == Vector2(64.0, 96.0):
		return CHAR_FRAME
	return Vector2.ZERO


## Число кадров в листе (по горизонтали и вертикали).
static func frame_count(slot: String) -> int:
	var cell: Vector2 = frame_cell(slot)
	var tex: Texture2D = texture(slot)
	if cell == Vector2.ZERO or tex == null:
		return 1
	var size: Vector2 = tex.get_size()
	return maxi(1, int(size.x / cell.x)) * maxi(1, int(size.y / cell.y))


static func placeholder(size: Vector2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = "Placeholder"
	rect.size = size
	rect.position = -size * 0.5
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Спрайт из текстуры: при листовом слоте берётся один кадр (region).
static func _make_sprite(tex: Texture2D, slot: String, size: Vector2, frame: int = 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "Texture"
	sprite.texture = tex
	sprite.centered = true
	var source_size: Vector2 = tex.get_size()
	var cell: Vector2 = frame_cell(slot)
	if cell.x > 0.0 and cell.y > 0.0:
		var columns: int = maxi(1, int(source_size.x / cell.x))
		var rows: int = maxi(1, int(source_size.y / cell.y))
		var total: int = columns * rows
		var index: int = clampi(frame, 0, total - 1)
		sprite.region_enabled = true
		sprite.region_rect = Rect2(float(index % columns) * cell.x, float(index / columns) * cell.y, cell.x, cell.y)
		source_size = cell
	if source_size.x > 0.0 and source_size.y > 0.0:
		# Фигуры персонажей (16x24) вписываем по «cover»: спрайт закрывает
		# заглушку-основание целиком, а не висит мелким прямоугольником в центре.
		var fit: float = min(size.x / source_size.x, size.y / source_size.y)
		if slot.begins_with("char_"):
			fit = max(size.x / source_size.x, size.y / source_size.y)
		sprite.scale = Vector2(fit, fit)
	return sprite


## Плоский объект (папка, лист): заглушка-основание в изо-плоскости,
## а картинка (если есть) — поверх неё.
## Материал для art-слота (пусто — блок остаётся заглушкой без текстуры).
static func material_for_art(slot: String) -> String:
	return str(MATERIAL_BY_ART.get(slot, ""))


## Текстура грани материала: face = "top" | "side".
static func material_texture(mat: String, face: String) -> Texture2D:
	if mat == "":
		return null
	var tex: Texture2D = texture("mat_%s_%s" % [mat, face])
	# У столешниц-панелей верх — та же доска, что у дерева.
	if tex == null and mat == "desk":
		tex = texture("mat_wood_%s" % face)
	return tex


## Тайлящаяся текстура-грань поверх блока (не меняет заглушку-основание).
static func _add_face_texture(parent: Node2D, node_name: String, tex: Texture2D, at: Vector2, size: Vector2) -> void:
	if tex == null:
		return
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_TILE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = at
	rect.size = size
	parent.add_child(rect)


static func make_flat(slot: String, size: Vector2, fallback: Color) -> Node2D:
	var holder := Node2D.new()
	holder.name = "Flat"
	holder.add_child(placeholder(size, fallback))
	var tex: Texture2D = texture(slot)
	if tex != null:
		holder.add_child(_make_sprite(tex, slot, size))
	return holder


## Только картинка (без заглушки) в билборд-плоскости — наложение поверх блоков
## мебели. Возвращает null, если для слота нет текстуры.
static func texture_billboard(slot: String, size: Vector2, feet: bool = true, frame: int = 0) -> Node2D:
	var tex: Texture2D = texture(slot)
	if tex == null:
		return null
	var holder := Node2D.new()
	holder.name = "TextureOverlay"
	holder.add_child(_make_sprite(tex, slot, size, frame))
	holder.transform = UAIso.billboard()
	if feet:
		for child in holder.get_children():
			if child is Node2D:
				(child as Node2D).position += Vector2(0.0, -size.y * 0.5)
	return holder


## Однотонная фигура-заглушка в экранной плоскости: корпус-прямоугольник,
## а у персонажей (char_*) — ещё голова, чтобы силуэт читался человеком.
## Центр обёртки — середина корпуса: разворот и подъём двигают фигуру целиком.
static func _placeholder_figure(slot: String, size: Vector2, fallback: Color) -> Node2D:
	var figure := Node2D.new()
	figure.name = "Figure"
	var body_color: Color = figure_color(slot, fallback)
	figure.add_child(placeholder(size, body_color))
	var head_side: float = clampf(size.x * 0.42, 8.0, 24.0)
	if slot.begins_with("char_") and size.y >= head_side + 8.0:
		var head: ColorRect = placeholder(Vector2(head_side, head_side), body_color.lightened(0.45))
		head.name = "Head"
		head.position = Vector2(-head_side * 0.5, -size.y * 0.5 + 3.0)
		figure.add_child(head)
	return figure


## «Стоящий» объект: основание — заглушка-фигура (она же задаёт хитбокс),
## картинка (если есть) кладётся поверх. Билборд разворачивается лицом к экрану.
## feet = true — нижняя грань визуала стоит в точке origin.
static func make_billboard(slot: String, size: Vector2, fallback: Color, feet: bool = true, frame: int = 0) -> Node2D:
	var holder := Node2D.new()
	holder.name = "Billboard"
	holder.add_child(_placeholder_figure(slot, size, fallback))
	var tex: Texture2D = texture(slot)
	if tex != null:
		var layer: Sprite2D = _make_sprite(tex, slot, size, frame)
		layer.name = "Texture"
		holder.add_child(layer)
	holder.transform = UAIso.billboard()
	if feet:
		# Фигура (Node2D) и спрайт (Node2D): центр переносится на -size.y / 2,
		# нижняя грань визуала оказывается ровно в точке origin.
		for child in holder.get_children():
			if child is Node2D:
				(child as Node2D).position += Vector2(0.0, -size.y * 0.5)
			elif child is Control:
				(child as Control).position += Vector2(0.0, -size.y * 0.5)
	return holder


## Изо-блок с высотой: тёмное основание + светлая верхняя грань (заглушка мебели).
## mat (wood/shelf/desk/metal/card/fabric/paper/plaster) кладёт поверх граней
## тайлящиеся текстуры материала; заглушки-основания и хитбокс не меняются.
static func make_block(size: Vector2, height: float, top_color: Color, side_color: Color, mat: String = "") -> Node2D:
	var holder := Node2D.new()
	holder.name = "Block"
	var side: ColorRect = placeholder(size, side_color)
	side.name = "Side"
	holder.add_child(side)
	_add_face_texture(holder, "SideMat", material_texture(mat, "side"), -size * 0.5, size)
	if height > 0.0:
		var top: ColorRect = placeholder(size, top_color)
		top.name = "Top"
		top.position += UAIso.height_offset(height)
		holder.add_child(top)
		_add_face_texture(holder, "TopMat", material_texture(mat, "top"), -size * 0.5 + UAIso.height_offset(height), size)
	return holder


## Иконка для UI: плашка-заглушка, а картинка (если есть) — поверх неё.
static func make_ui_icon(slot: String, size: Vector2, fallback: Color) -> Control:
	var tex: Texture2D = texture(slot)
	if tex != null:
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = size
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return icon
	var block := ColorRect.new()
	block.name = "IconPlaceholder"
	block.color = figure_color(slot, fallback)
	block.custom_minimum_size = size
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return block


## ---- стили UI (общие для HUD, выбора и телефона) ----


## Плоский стиль: фон, рамка, скругление, внутренние отступы.
static func style_flat(bg: Color, border: Color, radius: int, margin: int, border_width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(float(margin))
	return style


## Тёмная панель: 9-slice текстура ui_panel (если есть) или плоский fallback.
static func style_panel(margin: int = 14) -> StyleBox:
	var tex: Texture2D = texture("ui_panel")
	if tex != null:
		var tex_style := StyleBoxTexture.new()
		tex_style.texture = tex
		tex_style.texture_margin_left = 12.0
		tex_style.texture_margin_right = 12.0
		tex_style.texture_margin_top = 12.0
		tex_style.texture_margin_bottom = 12.0
		tex_style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tex_style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tex_style.set_content_margin_all(float(margin))
		return tex_style
	return style_flat(UAPalette.UI_PANEL, UAPalette.UI_BORDER_WARM, 6, margin)


## Бумажная панель (журнал, отчёт): 9-slice текстура ui_paper или плоский fallback.
static func style_paper(margin: int = 18) -> StyleBox:
	var tex: Texture2D = texture("ui_paper")
	if tex != null:
		var tex_style := StyleBoxTexture.new()
		tex_style.texture = tex
		tex_style.texture_margin_left = 16.0
		tex_style.texture_margin_right = 16.0
		tex_style.texture_margin_top = 16.0
		tex_style.texture_margin_bottom = 16.0
		tex_style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tex_style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tex_style.set_content_margin_all(float(margin))
		return tex_style
	return style_flat(UAPalette.PAPER, UAPalette.UI_BORDER_WARM, 4, margin)


static func apply_font(control: Control, size: int, color: Color, slot: String = "ui_font") -> void:
	var slot_font: Font = font(slot)
	if slot_font != null:
		control.add_theme_font_override("font", slot_font)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)


static func report() -> Dictionary:
	var art: Array[String] = []
	var generated: Array[String] = []
	var pending: Array[String] = []
	for key in SLOTS.keys():
		var slot: String = str(key)
		match source(slot):
			"art":
				art.append(slot)
			"gen":
				generated.append(slot)
			_:
				pending.append(slot)
	return {"art": art, "generated": generated, "pending": pending}


static func report_line() -> String:
	var data: Dictionary = report()
	var art: Array = data["art"]
	var generated: Array = data["generated"]
	var pending: Array = data["pending"]
	return "Ассеты: текстур %d (финальные %d, сгенерированные %d), только заглушек %d (пути: assets/art/README.md)" % [art.size() + generated.size(), art.size(), generated.size(), pending.size()]
