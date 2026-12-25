class_name UATheater
extends RefCounted
## Сборка здания Норинского театра по данным UALayout (AGENTS.md §4).
##
## Пол, стены с проёмами, мебель, кресла зала, лестница, интерактивные объекты,
## свет, окна и пыль создаются кодом из таблиц UALayout — .tscn остаётся пустым.

const L: GDScript = preload("res://scripts/game/layout.gd")
const InteractableScript: GDScript = preload("res://scripts/game/interactable.gd")
const NpcScript: GDScript = preload("res://scripts/game/npc.gd")

const WALL_THICKNESS: float = 28.0
const WALL_HEIGHT: float = 56.0
const WALL_SEGMENT: float = 150.0
const FLOOR_SEAM_STEP: float = 160.0

var interactables: Array[UAInteractable] = []
var npcs: Array[UANPC] = []
## Результат UALayout.world(): полы, стены, лампы, пыль и сегменты для угла зрения.
var _layout: Dictionary = {}
var fov_segments: Array[PackedVector2Array] = []
var transfer_zone: UAInteractable = null
var floor_zones: int = 0
var props_count: int = 0
var wall_segments: int = 0


## Собрать театр. root — корень сцены, world — изометрический контейнер,
## atmosphere — уже созданная атмосфера, on_item_activated — обработчик взаимодействий.
func build(root: Node2D, world: Node2D, physics: Node2D, atmosphere: UAAtmosphere, on_item_activated: Callable) -> void:
	_layout = L.world()
	fov_segments = _layout["fov"]
	_build_floor(world)
	_build_walls(world, physics)
	_build_props(world, physics)
	_build_seats(world, physics)
	_build_stairs(world, physics)
	_build_items(world, physics, on_item_activated)
	_build_light(atmosphere, world)
	_build_scraps(world)

# ---------- пол ----------


func _build_floor(world: Node2D) -> void:
	var holder := Node2D.new()
	holder.name = "Floor"
	holder.z_index = -30
	world.add_child(holder)
	for entry in _layout["rooms"]:
		var size: Vector2 = entry["size"]
		var zone: ColorRect = UAArt.placeholder(size, entry["color"])
		zone.name = str(entry["name"])
		# placeholder() центрирует пятно в (0,0); здесь задаём top-left = pos комнаты.
		zone.position = entry["pos"] as Vector2
		holder.add_child(zone)
		# Текстура пола (если для зоны есть тайл) — поверх цветовой подложки.
		var tile_slot: String = str(entry.get("tile", ""))
		if tile_slot != "":
			var tile_tex: Texture2D = UAArt.texture(tile_slot)
			if tile_tex != null:
				var tiled := TextureRect.new()
				tiled.name = str(entry["name"]) + "_Tile"
				tiled.texture = tile_tex
				tiled.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tiled.stretch_mode = TextureRect.STRETCH_TILE
				tiled.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tiled.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tiled.position = entry["pos"]
				tiled.size = size
				holder.add_child(tiled)
		floor_zones += 1


func _build_seams(holder: Node2D) -> void:
	var room: Vector2 = L.ROOM_SIZE
	var x: float = FLOOR_SEAM_STEP
	while x < room.x:
		var seam_v: ColorRect = UAArt.placeholder(Vector2(2.0, room.y), UAPalette.FLOOR_SEAM)
		seam_v.name = "SeamV%d" % int(x)
		seam_v.position = Vector2(x - 1.0, 0.0)
		holder.add_child(seam_v)
		x += FLOOR_SEAM_STEP
	var y: float = FLOOR_SEAM_STEP
	while y < room.y:
		var seam_h: ColorRect = UAArt.placeholder(Vector2(room.x, 2.0), UAPalette.FLOOR_SEAM)
		seam_h.name = "SeamH%d" % int(y)
		seam_h.position = Vector2(0.0, y - 1.0)
		holder.add_child(seam_h)
		y += FLOOR_SEAM_STEP

# ---------- стены с проёмами ----------


func _build_walls(world: Node2D, physics: Node2D) -> void:
	for entry in _layout["walls"]:
		var from_pos: Vector2 = entry["from"]
		var to_pos: Vector2 = entry["to"]
		var horizontal: bool = absf(to_pos.y - from_pos.y) < 0.01
		var start: float = from_pos.x if horizontal else from_pos.y
		var finish: float = to_pos.x if horizontal else to_pos.y
		var low: float = minf(start, finish)
		var high: float = maxf(start, finish)
		var fixed: float = from_pos.y if horizontal else from_pos.x
		for segment in _wall_segments(low, high, entry.get("gaps", [])):
			var chunk: float = segment.x
			while chunk < segment.y - 1.0:
				var piece: float = minf(WALL_SEGMENT, segment.y - chunk)
				var center: Vector2 = Vector2(chunk + piece * 0.5, fixed) if horizontal else Vector2(fixed, chunk + piece * 0.5)
				var size: Vector2 = Vector2(piece + 1.0, WALL_THICKNESS) if horizontal else Vector2(WALL_THICKNESS, piece + 1.0)
				_add_block(world, physics, "%s_%d" % [str(entry["name"]), wall_segments], center, size, WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true, "", "plaster")
				wall_segments += 1
				chunk += piece


## Куски стены между проёмами: возвращает пары (начало, конец) вдоль оси.
func _wall_segments(low: float, high: float, gaps: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var sorted_gaps: Array = gaps.duplicate()
	sorted_gaps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor: float = low
	for gap in sorted_gaps:
		var gap_begin: float = maxf(gap.x, low)
		var gap_end: float = minf(gap.y, high)
		if gap_begin > cursor:
			out.append(Vector2(cursor, gap_begin))
		cursor = maxf(cursor, gap_end)
	if cursor < high:
		out.append(Vector2(cursor, high))
	return out

# ---------- мебель ----------


func _build_props(world: Node2D, physics: Node2D) -> void:
	for entry in L.PROPS:
		_add_block(world, physics, str(entry["name"]), entry["pos"], entry["size"], float(entry.get("height", 60.0)), entry.get("top", UAPalette.SHELF_TOP), entry.get("side", UAPalette.SHELF_SIDE), false, str(entry.get("art", "")), str(entry.get("mat", "")))


func _build_seats(world: Node2D, physics: Node2D) -> void:
	var seat: Dictionary = _layout["seats"]
	var origin: Vector2 = seat["origin"]
	var step: Vector2 = seat["step"]
	var size: Vector2 = seat["size"]
	var aisle_after: int = int(seat.get("aisle_after", 0))
	var aisle: float = float(seat.get("aisle", 0.0))
	for row in int(seat["rows"]):
		for col in int(seat["cols"]):
			var offset_x: float = float(col) * step.x + (aisle if col >= aisle_after else 0.0)
			var center: Vector2 = origin + Vector2(offset_x, float(row) * step.y)
			_add_block(world, physics, "Seat%d_%d" % [row, col], center, size, 26.0, UAPalette.SHELF_TOP, UAPalette.SHELF_SIDE, false, "", "fabric")


func _build_stairs(world: Node2D, physics: Node2D) -> void:
	var stairs: Dictionary = _layout["stairs"]
	var origin: Vector2 = stairs["origin"]
	var size: Vector2 = stairs["size"]
	for index in int(stairs["steps"]):
		var center: Vector2 = origin + Vector2(0.0, float(index) * float(stairs["step_depth"]))
		var height: float = float(stairs["step_height"]) * float(index + 1)
		_add_block(world, physics, "Stair%d" % index, center, size, height, UAPalette.METAL_TOP, UAPalette.METAL_SIDE, false, "", "wood")


## Разбросанные листы и бирки: бытовые детали вместо декораций.
func _build_scraps(world: Node2D) -> void:
	var spots: Array[Vector2] = [
		Vector2(1230.0, 2610.0), Vector2(1330.0, 2680.0), Vector2(1500.0, 2280.0),
		Vector2(2050.0, 2250.0), Vector2(2900.0, 2450.0), Vector2(3350.0, 2900.0),
		Vector2(1250.0, 1060.0), Vector2(3420.0, 1960.0), Vector2(2650.0, 4520.0),
		Vector2(5600.0, 4420.0), Vector2(4950.0, 3700.0), Vector2(3500.0, 900.0),
	]
	var index: int = 0
	for spot in spots:
		var holder := Node2D.new()
		holder.name = "Scrap%d" % index
		holder.position = spot
		holder.z_index = -25
		var scrap: ColorRect = UAArt.placeholder(Vector2(18.0, 24.0), Color(UAPalette.PAPER.r, UAPalette.PAPER.g, UAPalette.PAPER.b, 0.32))
		scrap.rotation = deg_to_rad(float(index) * 17.0)
		holder.add_child(scrap)
		world.add_child(holder)
		index += 1

# ---------- интерактивные объекты ----------


func _build_items(world: Node2D, physics: Node2D, on_item_activated: Callable) -> void:
	var all_entries: Array = []
	for entry in L.ITEMS:
		all_entries.append(entry)
	for entry in L.NPCS:
		all_entries.append(entry)
	for entry in all_entries:
		var is_npc: bool = bool(entry.get("npc", false))
		var item: UAInteractable = NpcScript.new() if is_npc else InteractableScript.new()
		item.name = str(entry.get("name", "Item"))
		item.position = entry.get("pos", Vector2.ZERO)
		item.title = str(entry.get("title", "Объект"))
		item.hint = str(entry.get("hint", "осмотреть"))
		item.body_size = entry.get("size", Vector2(56.0, 56.0))
		item.body_color = entry.get("color", UAPalette.BOX_TOP)
		item.side_color = entry.get("side", UAPalette.BOX_SIDE)
		item.art_slot = str(entry.get("art", ""))
		item.visual_mode = str(entry.get("mode", "block"))
		item.visual_height = float(entry.get("height", 30.0))
		item.lift = float(entry.get("lift", 0.0))
		item.evidence_id = str(entry.get("evidence", ""))
		item.effects = _to_string_array(entry.get("effects", []))
		item.lines = _to_string_array(entry.get("lines", []))
		item.counts_for_objective = bool(entry.get("objective", false))
		item.repeatable = bool(entry.get("repeatable", false))
		item.speaker = str(entry.get("speaker", ""))
		item.portrait_slot = str(entry.get("portrait", ""))
		item.marker_offset = float(entry.get("marker", _default_marker(item.visual_mode, item.visual_height, item.lift)))
		item.sound = str(entry.get("sound", "paper"))
		item.activated.connect(on_item_activated)
		if is_npc:
			var npc: UANPC = item as UANPC
			npc.route = _to_route(entry.get("route", []))
			npc.barks = _to_string_array(entry.get("barks", []))
			npc.move_speed = float(entry.get("speed", 62.0))
			if not npc.route.is_empty():
				item.position = npc.route[0].get("pos", item.position)
		physics.add_child(item)
		item.build_visual(world)
		interactables.append(item)
		if is_npc:
			npcs.append(item as UANPC)
		if item.name == "TransferZone":
			transfer_zone = item

# ---------- свет, окна, пыль ----------


func _build_light(atmosphere: UAAtmosphere, world: Node2D) -> void:
	var index: int = 0
	for entry in _layout["lamps"]:
		var lamp: PointLight2D = atmosphere.add_lamp(entry["pos"], float(entry["radius"]), UAPalette.LAMP_WARM, float(entry["energy"]), float(entry.get("flicker", 0.04)), world)
		lamp.shadow_enabled = true
		lamp.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
		lamp.shadow_filter = Light2D.SHADOW_FILTER_PCF13
		_add_light_pool(world, entry["pos"], index)
		index += 1
	for entry in _layout["windows"]:
		atmosphere.add_window(entry["pos"], entry["size"], world)
	for entry in _layout["dust"]:
		atmosphere.add_dust(entry["rect"], int(entry["amount"]), world)


## Тёплое пятно на полу под лампой.
func _add_light_pool(world: Node2D, world_position: Vector2, index: int) -> void:
	var holder := Node2D.new()
	holder.name = "LightPool%d" % index
	holder.position = world_position
	holder.z_index = -22
	var pool: ColorRect = UAArt.placeholder(Vector2(360.0, 360.0), Color(UAPalette.LAMP_WARM.r, UAPalette.LAMP_WARM.g, UAPalette.LAMP_WARM.b, 0.06))
	pool.name = "Glow"
	holder.add_child(pool)
	var core: ColorRect = UAArt.placeholder(Vector2(170.0, 170.0), Color(UAPalette.LAMP_WARM.r, UAPalette.LAMP_WARM.g, UAPalette.LAMP_WARM.b, 0.07))
	core.name = "Core"
	holder.add_child(core)
	world.add_child(holder)

# ---------- вспомогательное ----------


## Блок = визуал в изометрическом мире + тело коллизии в физическом.
## Коллизия живёт в прямых координатах: изометрия — только рендер, поэтому
## Godot-физика не ломается на скошенной матрице.
## Хитбокс (RectangleShape2D size) совпадает с основанием изо-блока.
## art_slot — какой текстурой накрыть блок сверху (если картинка есть).
func _add_block(world: Node2D, physics: Node2D, node_name: String, center: Vector2, size: Vector2, height: float, top_color: Color, side_color: Color, casts_shadow: bool = false, art_slot: String = "", mat: String = "") -> Node2D:
	var holder := Node2D.new()
	holder.name = node_name
	holder.position = center
	# Материал: явный mat -> по art-слоту (wood/shelf/desk/metal/card/fabric/paper/plaster).
	var material: String = mat if mat != "" else UAArt.material_for_art(art_slot)
	holder.add_child(UAArt.make_block(size, height, top_color, side_color, material))
	if casts_shadow:
		holder.add_child(_make_occluder(size))
	# Если для слота нет материала, но есть картинка — кладём её билбордом поверх.
	if material == "" and art_slot != "":
		var overlay: Node2D = UAArt.texture_billboard(art_slot, Vector2(size.x * 1.3, height + 40.0), true)
		if overlay != null:
			holder.add_child(overlay)
	world.add_child(holder)

	var body := StaticBody2D.new()
	body.name = node_name + "_Body"
	body.position = center
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	physics.add_child(body)
	props_count += 1
	return holder


func _make_occluder(size: Vector2) -> LightOccluder2D:
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5),
	])
	var occluder := LightOccluder2D.new()
	occluder.name = "Occluder"
	occluder.occluder = polygon
	occluder.sdf_collision = false
	return occluder


func _default_marker(mode: String, height: float, lift: float) -> float:
	match mode:
		"billboard":
			return height + 30.0
		"flat":
			return lift + 24.0
		_:
			return maxf(height + 34.0, 46.0)


## Маршрут NPC из данных планировки: станции с занятиями и репликами.
func _to_route(value: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (value is Array):
		return out
	for raw in (value as Array):
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		out.append({
			"pos": entry.get("pos", Vector2.ZERO),
			"activity": str(entry.get("activity", "")),
			"duration": float(entry.get("duration", 8.0)),
			"sound": str(entry.get("sound", "")),
			"lines": _to_string_array(entry.get("lines", [])),
		})
	return out


func _to_string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for entry in (value as Array):
			out.append(str(entry))
	return out
