extends Node2D
## UNPLAYED ACT — ПРОЛОГ «Первый день» (code-first, AGENTS.md §4).
## 22 декабря, вечер: однокомнатная квартира, Егор ищет работу в телефоне,
## отправляет резюме, разговаривает с сестрой Алиной и ложится спать.
## 23 декабря, утро: пришёл ответ из театра — Егор едет в Норинск.
## Машина -> scenes/main.tscn (там Марина встречает его у входа).
##
## scenes/prologue.tscn — только Node2D + этот скрипт; вся иерархия ниже — кодом.

const PlayerScript: GDScript = preload("res://scripts/game/player.gd")
const InteractableScript: GDScript = preload("res://scripts/game/interactable.gd")
const NpcScript: GDScript = preload("res://scripts/game/npc.gd")
const HudScript: GDScript = preload("res://scripts/game/hud.gd")
const AtmosphereScript: GDScript = preload("res://scripts/game/atmosphere.gd")
const PhoneScript: GDScript = preload("res://scripts/game/phone.gd")

const ROOM_SIZE: Vector2 = Vector2(900.0, 620.0)
const WALL_THICKNESS: float = 24.0
const WALL_HEIGHT: float = 52.0
const VNScript: GDScript = preload("res://scripts/game/vn.gd")
const MenuScript: GDScript = preload("res://scripts/game/menu.gd")
const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")
const PLAYER_START: Vector2 = Vector2(450.0, 430.0)
const DOOR_POS: Vector2 = Vector2(650.0, 612.0)
const ALINA_ROUTE: Array[Dictionary] = [
	{"pos": Vector2(520.0, 470.0), "activity": "собирает коробки к переезду", "duration": 9.0, "sound": "paper",
		"lines": ["Алина складывает вещи: «Три полки и твои провода. Не преувеличивай».",
			"Алина: «Второго числа машина. Ты приедешь или как?»"]},
	{"pos": Vector2(690.0, 400.0), "activity": "ищет подработку в телефоне", "duration": 8.0, "sound": "blip",
		"lines": ["Алина листает вакансии: «Смотри, театру нужны руки. Семь дней, комната и питание».",
			"Алина: «Мне тоже нужна подработка, но сначала — переезд»."]},
]
const ALINA_LINES: Array[String] = [
	"Алина: «Я договорилась на второе число. Только мне нужно знать, приедешь ты или нет. Грузчики опять назвали цену, как будто мы переезжаем библиотеку целиком».",
	"Егор: «У нас как раз библиотека в коробках».",
	"Алина: «У нас три полки и твои провода. Не преувеличивай».",
]
const ALINA_BARKS: Array[String] = [
	"Алина складывает коробки: «Не разбирай пока, я подписала».",
	"Алина: «Грузчики опять назвали цену, как будто мы переезжаем библиотеку целиком».",
	"Алина: «Найди уже работу, а то переезд я одна не потяну».",
	"Алина листает телефон: «Смотри, театру нужны руки. Семь дней, комната и питание».",
	"Алина: «Второго числа машина. Ты приедешь или как?»",
]

var _world: Node2D = null
var _physics: Node2D = null
var _player: UAPlayer = null
var _camera: Camera2D = null
var _hud: UAHud = null
var _phone: UAPhone = null
var _atmosphere: UAAtmosphere = null
var _alina: UANPC = null
var _items: Array[UAInteractable] = []
var _ambience: AudioStreamPlayer = null
var _steps: AudioStreamPlayer = null
var _sfx: AudioStreamPlayer = null
var _step_streams: Array[AudioStream] = []
var _fade: ColorRect = null
var _car_layer: CanvasLayer = null
var _car_snow: Array[ColorRect] = []
var _car_snow_speed: Array[Vector2] = []
var _car_dashes: Array[ColorRect] = []
var _car_prompt: Control = null
var _car_time: float = 0.0
var _time: float = 0.0
var _look_ahead: Vector2 = Vector2.ZERO
var _vn: UAVN = null
var _menu: CanvasLayer = null
var _dialogue_after: Callable = Callable()

var _phase: String = "boot"
var _resume_sent: bool = false
var _reply_seen: bool = false
var _morning_talk_done: bool = false
var _menu_open: bool = false
var _dialogue_open: bool = false
var _dialogue_time: float = 0.0
var _dialogue_pages: Array[String] = []
var _dialogue_page: int = 0
var _dialogue_speaker: String = ""
var _dialogue_portrait: String = ""


func _ready() -> void:
	_build_world()
	_build_atmosphere()
	_build_room()
	_build_items()
	_build_player()
	_build_alina()
	_build_audio()
	_build_camera()
	_build_hud()
	_build_fade()
	_build_phone()
	_build_vn()
	SettingsScript.load_settings()
	SettingsScript.apply()
	_build_menu()
	_show_main_menu()
	print("UNPLAYED ACT — пролог: главное меню.")


func _process(delta: float) -> void:
	_time += delta
	_update_camera(delta)
	_update_dialogue(delta)
	if _phase == "car":
		_update_car(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null or _menu_open or not is_inside_tree():
		return
	if _vn != null and _vn.is_open():
		return
	if _phone != null and _phone.is_open():
		return
	# Вьюпорт захватываем заранее: _arrive() меняет сцену, и после этого get_viewport() уже null.
	var vp: Viewport = get_viewport()
	if _phase == "car":
		if event.is_action_pressed("ui_accept") or _is_interact_key(event) or (event is InputEventMouseButton and event.pressed):
			_arrive()
			_consume_input(vp)
		return
	if _dialogue_open and (event.is_action_pressed("ui_accept") or _is_interact_key(event)):
		_advance_dialogue()
		_consume_input(vp)


func _is_interact_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	return key.pressed and not key.echo and key.keycode == KEY_E

# ---------- мир квартиры ----------


func _build_world() -> void:
	_physics = Node2D.new()
	_physics.name = "PhysicsWorld"
	add_child(_physics)
	_world = Node2D.new()
	_world.name = "IsoWorld"
	_world.transform = UAIso.transform()
	_world.y_sort_enabled = true
	add_child(_world)


func _build_atmosphere() -> void:
	var atmosphere: UAAtmosphere = AtmosphereScript.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	_atmosphere = atmosphere
	atmosphere.set_ambient(UAPalette.AMBIENT, 0.95)
	atmosphere.add_lamp(Vector2(600.0, 300.0), 520.0, UAPalette.LAMP_WARM, 2.2, 0.03, _world)
	atmosphere.add_lamp(Vector2(200.0, 220.0), 420.0, UAPalette.LAMP_WARM, 1.7, 0.04, _world)
	atmosphere.add_window(Vector2(350.0, 26.0), Vector2(180.0, 38.0), _world)
	atmosphere.add_dust(Rect2(60.0, 60.0, 780.0, 480.0), 16, _world)
	atmosphere.attach_overlay(self)


func _build_room() -> void:
	var floor_holder := Node2D.new()
	floor_holder.name = "Floor"
	floor_holder.z_index = -30
	_world.add_child(floor_holder)

	var floor_rect: ColorRect = UAArt.placeholder(ROOM_SIZE, Color("303845"))
	floor_rect.name = "RoomFloor"
	# placeholder() центрирует пятно; ставим top-left в (0,0) — на весь пол комнаты.
	floor_rect.position = Vector2.ZERO
	floor_holder.add_child(floor_rect)
	var home_tile: Texture2D = UAArt.texture("tile_floor_home")
	if home_tile != null:
		var tiled := TextureRect.new()
		tiled.name = "RoomTile"
		tiled.texture = home_tile
		tiled.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tiled.stretch_mode = TextureRect.STRETCH_TILE
		tiled.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tiled.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tiled.position = Vector2.ZERO
		tiled.size = ROOM_SIZE
		floor_holder.add_child(tiled)

	var step: float = 150.0
	var x: float = step
	while x < ROOM_SIZE.x:
		var seam: ColorRect = UAArt.placeholder(Vector2(2.0, ROOM_SIZE.y), UAPalette.FLOOR_SEAM)
		seam.position = Vector2(x - 1.0, 0.0)
		floor_holder.add_child(seam)
		x += step
	var y: float = step
	while y < ROOM_SIZE.y:
		var seam_h: ColorRect = UAArt.placeholder(Vector2(ROOM_SIZE.x, 2.0), UAPalette.FLOOR_SEAM)
		seam_h.position = Vector2(0.0, y - 1.0)
		floor_holder.add_child(seam_h)
		y += step

	# Стены: проём под входную дверь в южной стене (x 600..700).
	_add_block("WallNorth", Vector2(ROOM_SIZE.x * 0.5, -WALL_THICKNESS * 0.5), Vector2(ROOM_SIZE.x + WALL_THICKNESS * 2.0, WALL_THICKNESS), WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true)
	_add_block("WallWest", Vector2(-WALL_THICKNESS * 0.5, ROOM_SIZE.y * 0.5), Vector2(WALL_THICKNESS, ROOM_SIZE.y + WALL_THICKNESS * 2.0), WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true)
	_add_block("WallEast", Vector2(ROOM_SIZE.x + WALL_THICKNESS * 0.5, ROOM_SIZE.y * 0.5), Vector2(WALL_THICKNESS, ROOM_SIZE.y + WALL_THICKNESS * 2.0), WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true)
	_add_block("WallSouthLeft", Vector2(300.0, ROOM_SIZE.y + WALL_THICKNESS * 0.5), Vector2(600.0, WALL_THICKNESS), WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true)
	_add_block("WallSouthRight", Vector2(800.0, ROOM_SIZE.y + WALL_THICKNESS * 0.5), Vector2(200.0, WALL_THICKNESS), WALL_HEIGHT, UAPalette.WALL_TOP, UAPalette.WALL_SIDE, true)
	_add_body_only("DoorBlocker", Vector2(650.0, 630.0), Vector2(120.0, 24.0))

	# Мебель: диван, стол, кухня, шкаф, коробки к переезду.
	_add_block("Sofa", Vector2(220.0, 180.0), Vector2(240.0, 110.0), 52.0, UAPalette.SHELF_TOP, UAPalette.SHELF_SIDE, false, "prop_bed")
	_add_block("Table", Vector2(600.0, 300.0), Vector2(220.0, 120.0), 60.0, UAPalette.DESK_TOP, UAPalette.DESK_SIDE, false, "prop_table")
	_add_block("Kitchen", Vector2(760.0, 110.0), Vector2(170.0, 90.0), 84.0, UAPalette.METAL_TOP, UAPalette.METAL_SIDE, false, "prop_fridge")
	_add_block("Wardrobe", Vector2(100.0, 480.0), Vector2(120.0, 80.0), 100.0, UAPalette.SHELF_TOP, UAPalette.SHELF_SIDE, false, "prop_cabinet")
	_add_block("MovingBoxes", Vector2(400.0, 520.0), Vector2(120.0, 90.0), 70.0, UAPalette.BOX_TOP, UAPalette.BOX_SIDE, false, "prop_box_stack")


func _add_block(node_name: String, center: Vector2, size: Vector2, height: float, top_color: Color, side_color: Color, casts_shadow: bool = false, art_slot: String = "", mat: String = "") -> Node2D:
	var holder := Node2D.new()
	holder.name = node_name
	holder.position = center
	# Стены — штукатурка; мебель — материал по art-слоту (диван/ткань, стол/дерево, кухня/металл, коробки/картон).
	var material: String = mat if mat != "" else ("plaster" if casts_shadow else UAArt.material_for_art(art_slot))
	holder.add_child(UAArt.make_block(size, height, top_color, side_color, material))
	if casts_shadow:
		holder.add_child(_make_occluder(size))
	_world.add_child(holder)
	var body := StaticBody2D.new()
	body.name = node_name + "_Body"
	body.position = center
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	_physics.add_child(body)
	return holder


func _add_body_only(node_name: String, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = center
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	_physics.add_child(body)


func _make_occluder(size: Vector2) -> LightOccluder2D:
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5), Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5), Vector2(-size.x * 0.5, size.y * 0.5),
	])
	var occluder := LightOccluder2D.new()
	occluder.name = "Occluder"
	occluder.occluder = polygon
	return occluder


func _add_item(entry: Dictionary) -> UAInteractable:
	var item: UAInteractable = InteractableScript.new()
	item.name = str(entry.get("name", "Item"))
	item.position = entry.get("pos", Vector2.ZERO)
	item.title = str(entry.get("title", "Объект"))
	item.hint = str(entry.get("hint", "осмотреть"))
	item.body_size = entry.get("size", Vector2(48.0, 40.0))
	item.body_color = entry.get("color", UAPalette.BOX_TOP)
	item.side_color = entry.get("side", UAPalette.BOX_SIDE)
	item.art_slot = str(entry.get("art", ""))
	item.visual_mode = str(entry.get("mode", "flat"))
	item.visual_height = float(entry.get("height", 30.0))
	item.lift = float(entry.get("lift", 0.0))
	item.lines = _to_string_array(entry.get("lines", []))
	item.speaker = str(entry.get("speaker", ""))
	item.portrait_slot = str(entry.get("portrait", ""))
	item.marker_offset = float(entry.get("marker", 34.0))
	item.sound = str(entry.get("sound", "paper"))
	item.repeatable = true
	item.activated.connect(_on_item_activated)
	_physics.add_child(item)
	item.build_visual(_world)
	_items.append(item)
	return item


func _build_items() -> void:
	_add_item({"name": "Phone", "title": "Телефон", "hint": "посмотреть вакансии",
		"pos": Vector2(600.0, 330.0), "size": Vector2(44.0, 30.0), "mode": "flat", "lift": 60.0,
		"color": Color("1d2530"), "art": "", "marker": 84.0, "sound": "blip",
		"lines": ["Телефон: 34% заряда, пара сообщений от Алины, сайт вакансий."]})
	_add_item({"name": "SleepSpot", "title": "Диван", "hint": "лечь спать",
		"pos": Vector2(220.0, 200.0), "size": Vector2(190.0, 80.0), "mode": "flat", "lift": 52.0,
		"color": Color(0.35, 0.4, 0.5, 0.35), "art": "", "marker": 78.0, "sound": "paper",
		"lines": ["Диван. Завтра всё равно вставать."]})
	_add_item({"name": "WindowView", "title": "Окно", "hint": "посмотреть на улицу",
		"pos": Vector2(350.0, 62.0), "size": Vector2(170.0, 32.0), "mode": "flat", "lift": 0.0,
		"color": Color(0.0, 0.0, 0.0, 0.01), "art": "", "marker": 40.0, "sound": "blip",
		"lines": ["За окном снег и фонарь. Норинск, декабрь, -40 °C.", "Стекло в инее, изнутри тепло."]})
	_add_item({"name": "ExitDoor", "title": "Выход", "hint": "выйти на улицу",
		"pos": DOOR_POS, "size": Vector2(96.0, 34.0), "mode": "billboard", "height": 92.0,
		"color": UAPalette.DOOR_TOP, "side": UAPalette.DOOR_SIDE, "art": "prop_door", "marker": 122.0, "sound": "door",
		"lines": ["На лестничной площадке темно. Утром здесь будет машина."]})


func _build_player() -> void:
	var player: UAPlayer = PlayerScript.new()
	player.name = "Player"
	player.position = PLAYER_START
	player.art_slot = "char_egor"
	player.fallback_color = UAPalette.PLAYER
	player.target_changed.connect(_on_target_changed)
	player.interact_requested.connect(_on_interact_requested)
	player.footstep.connect(_on_footstep)
	_physics.add_child(player)
	_player = player
	player.attach_visual(_world)


func _build_alina() -> void:
	var alina: UANPC = NpcScript.new()
	alina.name = "Alina"
	alina.title = "Алина, сестра"
	alina.hint = "поговорить"
	alina.body_size = Vector2(34.0, 44.0)
	alina.body_color = UAPalette.NPC
	alina.art_slot = "char_alina"
	alina.visual_mode = "billboard"
	alina.visual_height = 74.0
	alina.marker_offset = 104.0
	alina.speaker = "Алина"
	alina.portrait_slot = "portrait_alina"
	alina.repeatable = true
	alina.sound = "confirm"
	alina.lines = _to_string_array(ALINA_LINES)
	alina.route = _copy_route(ALINA_ROUTE)
	alina.barks = _to_string_array(ALINA_BARKS)
	alina.move_speed = 46.0
	alina.activated.connect(_on_item_activated)
	alina.position = ALINA_ROUTE[0]["pos"]
	_physics.add_child(alina)
	alina.build_visual(_world)
	alina.set_player(_player)
	_alina = alina


func _build_audio() -> void:
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Ambience"
	_ambience.volume_db = -18.0
	add_child(_ambience)
	var yard: AudioStream = UAArt.audio("amb_yard")
	if yard != null:
		if yard is AudioStreamWAV:
			(yard as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_ambience.stream = yard
		_ambience.play()
	for key in ["step_1", "step_2"]:
		var stream: AudioStream = UAArt.audio(key)
		if stream != null:
			_step_streams.append(stream)
	_steps = AudioStreamPlayer.new()
	_steps.name = "Steps"
	_steps.volume_db = -13.0
	add_child(_steps)
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "Sfx"
	_sfx.volume_db = -9.0
	add_child(_sfx)


func _build_camera() -> void:
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.zoom = Vector2(1.32, 1.32)
	var bounds: Rect2 = UAIso.screen_bounds(Rect2(Vector2.ZERO, ROOM_SIZE)).grow(120.0)
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	camera.limit_smoothed = true
	add_child(camera)
	camera.global_position = UAIso.to_screen(PLAYER_START)
	camera.make_current()
	_camera = camera


func _build_hud() -> void:
	var hud: UAHud = HudScript.new()
	hud.name = "Hud"
	add_child(hud)
	_hud = hud
	_hud.set_footer("WASD / стрелки — идти · E — осмотреть · Enter или клик — выбор в телефоне")
	_hud.set_clock("22 ДЕКАБРЯ · 23:41")
	_hud.set_evidence([])
	_hud.set_evidence_visible(false)


func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FadeLayer"
	layer.layer = 30
	add_child(layer)
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = UAPalette.VOID
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_phone() -> void:
	var phone: UAPhone = PhoneScript.new()
	phone.name = "Phone"
	add_child(phone)
	_phone = phone
	_phone.resume_sent.connect(_on_resume_sent)
	_phone.reply_read.connect(_on_reply_read)
	_phone.closed.connect(_on_phone_closed)

# ---------- фазы пролога ----------


func _start_evening() -> void:
	if _menu != null and _menu.is_open():
		_menu.close()
	_menu_open = false
	_phase = "evening"
	_resume_sent = false
	_reply_seen = false
	if _alina != null:
		_alina.reset_state()
	if _player != null:
		_player.position = PLAYER_START
		_player.velocity = Vector2.ZERO
		_player.set_controls_enabled(true)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(PLAYER_START)
		_camera.reset_smoothing()
	_hud.set_objective("22 ДЕКАБРЯ · ВЕЧЕР", "Найдите работу: вакансии в телефоне на столе.")
	_hud.set_clock("22 ДЕКАБРЯ · 23:41")
	_hud.show_toast("Вечер. Алина собирает коробки, телефон — на столе.")


## Главное меню: «Продолжить», «Новая игра», «Настройки», «Титры», «Выход».
func _build_menu() -> void:
	var menu: CanvasLayer = MenuScript.new()
	menu.name = "MainMenu"
	add_child(menu)
	_menu = menu
	_menu.new_game.connect(_on_menu_new_game)
	_menu.continue_game.connect(_on_menu_continue)
	_menu.quit_game.connect(_on_menu_quit)


func _show_main_menu() -> void:
	_menu_open = true
	if _player != null:
		_player.set_controls_enabled(false)
	if _phone != null and _phone.is_open():
		_phone.close()
	var has_save: bool = UASaveFile.exists()
	var info: String = _save_summary() if has_save else ""
	_menu.show_main(has_save, info)


## Короткая сводка сохранения для главного меню: «День 2 · 24 ДЕКАБРЯ · 10:42».
## Битое сохранение даёт пустую строку, а не ошибку (проверка — в UASaveFile).
func _save_summary() -> String:
	return UASaveFile.summary()


func _on_menu_new_game() -> void:
	_menu_open = false
	UASession.next_mode = ""
	UASaveFile.clear()
	_start_evening()


func _on_menu_continue() -> void:
	_menu_open = false
	UASession.next_mode = "resume"
	_change_scene("res://scenes/main.tscn")


func _on_menu_quit() -> void:
	if is_inside_tree():
		get_tree().quit()

func _on_menu_choice(choice: String) -> void:
	if not _menu_open:
		return
	_menu_open = false
	_hud.hide_start_menu()
	if choice == "continue":
		UASession.next_mode = "resume"
		_change_scene("res://scenes/main.tscn")
		return
	UASaveFile.clear()
	_start_evening()


func _on_target_changed(target: UAInteractable) -> void:
	if _hud == null:
		return
	if target == null:
		_hud.set_prompt("")
		return
	_hud.set_prompt(target.hint, "E")


func _on_interact_requested(target: UAInteractable) -> void:
	if _dialogue_open:
		_advance_dialogue()
		return
	if target == null:
		return
	_play_sound(target.sound)
	target.activate()


func _on_item_activated(target: UAInteractable) -> void:
	if target == null:
		return
	match target.name:
		"Alina":
			_talk_alina()
		"Phone":
			_use_phone()
		"SleepSpot":
			_use_bed()
		"ExitDoor":
			_use_door()
		_:
			_start_dialogue("", "", [target.pick_line(true)])


func _talk_alina() -> void:
	if _alina == null:
		return
	if _phase == "morning":
		if not _reply_seen:
			_start_dialogue("Алина", "portrait_alina", ["Алина: «Сначала прочитай сообщение. Потом решишь, во сколько выходить»."])
		elif not _morning_talk_done:
			_morning_talk_done = true
			_start_dialogue("Алина", "portrait_alina", [
				"Алина: «Встреча в восемь пятьдесят? До театра сорок минут, не опоздай».",
				"Егор: «Успеваю. Напишу, когда доберусь».",
				"Алина: «Шапку надень. И термос возьми, там чай».",
				"Егор: «Взял. Напишу, как доеду».",
			])
		else:
			_start_dialogue("Алина", "portrait_alina", ["Алина: «Термос не забудь. И напиши, как доедешь»."])
		return
	var pages: Array[String] = []
	for context in _alina.context_lines():
		if context != "":
			pages.append(context)
	pages.append(_alina.pick_line(false))
	_start_dialogue("Алина", "portrait_alina", pages)


func _use_phone() -> void:
	if _phone == null:
		return
	if _player != null:
		_player.set_controls_enabled(false)
	if _phase == "evening":
		if _resume_sent:
			_phone.open_sent()
		else:
			_phone.open_vacancy()
	elif _phase == "morning":
		_phone.open_reply()


func _on_resume_sent() -> void:
	if _resume_sent:
		return
	_resume_sent = true
	_hud.set_objective("22 ДЕКАБРЯ · ВЕЧЕР", "Резюме отправлено. Ответят утром — можно спать.")
	_hud.show_toast("Резюме отправлено. Ответят утром.")


func _on_reply_read() -> void:
	if _reply_seen:
		return
	_reply_seen = true
	_hud.set_objective("23 ДЕКАБРЯ · УТРО", "Ответ пришёл. Выезжайте: выход из квартиры.")


func _on_phone_closed() -> void:
	if _phase != "car" and _player != null:
		_player.set_controls_enabled(true)


func _use_bed() -> void:
	if _phase != "evening":
		return
	if not _resume_sent:
		_start_dialogue("", "", ["Сначала работа. Телефон на столе, у Алины."])
		return
	_start_sleep()


func _use_door() -> void:
	if _phase == "evening":
		_start_dialogue("", "", ["На улице ночь и мороз. Сначала — работа. Телефон на столе."])
		return
	if _phase != "morning":
		return
	if not _resume_sent:
		return
	if not _reply_seen:
		_start_dialogue("", "", ["Сначала сообщение в телефоне."])
		return
	_start_car_ride()


func _start_sleep() -> void:
	_phase = "sleeping"
	if _player != null:
		_player.set_controls_enabled(false)
	_fade_to_black(_start_morning)


func _start_morning() -> void:
	_phase = "morning"
	_morning_talk_done = false
	_hud.set_objective("23 ДЕКАБРЯ · УТРО", "На телефон пришло сообщение. Посмотрите.")
	_hud.set_clock("23 ДЕКАБРЯ · 07:38")
	_hud.show_toast("Утро. На телефоне — новое сообщение.")
	if _player != null:
		_player.position = PLAYER_START
		_player.velocity = Vector2.ZERO
		_player.set_controls_enabled(true)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(PLAYER_START)
		_camera.reset_smoothing()
	_fade_from_black()


func _start_car_ride() -> void:
	_phase = "driving"
	if _player != null:
		_player.set_controls_enabled(false)
	_fade_to_black(_enter_car)


func _enter_car() -> void:
	_phase = "car"
	if _hud != null:
		_hud.visible = false
	if _alina != null:
		_alina.set_physics_process(false)
	_build_car_layer()
	_fade_from_black()


func _build_car_layer() -> void:
	_car_layer = CanvasLayer.new()
	_car_layer.name = "CarLayer"
	_car_layer.layer = 15
	add_child(_car_layer)

	var bg := ColorRect.new()
	bg.name = "Night"
	bg.color = Color("070c14")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car_layer.add_child(bg)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280.0, 720.0)

	# Дальняя полоса города — тёмные силуэты.
	var skyline := ColorRect.new()
	skyline.name = "Skyline"
	skyline.color = Color("0c1420")
	skyline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car_layer.add_child(skyline)
	skyline.position = Vector2(0.0, 430.0)
	skyline.size = Vector2(1280.0, 130.0)

	# Дорога и разметка.
	var road := ColorRect.new()
	road.name = "Road"
	road.color = Color("1b222c")
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car_layer.add_child(road)
	road.position = Vector2(0.0, 560.0)
	road.size = Vector2(1280.0, 160.0)
	for i in 8:
		var dash := ColorRect.new()
		dash.color = Color("6b7280")
		dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_car_layer.add_child(dash)
		dash.size = Vector2(84.0, 8.0)
		dash.position = Vector2(float(i) * 180.0, 646.0)
		_car_dashes.append(dash)

	# Машина (вид сбоку) с тёплыми фарами.
	var car := Node2D.new()
	car.name = "Car"
	car.position = Vector2(640.0, 520.0)
	_car_layer.add_child(car)
	_add_rect(car, Vector2(-88.0, -8.0), Vector2(66.0, 34.0), Color(1.0, 0.82, 0.5, 0.10))
	_add_rect(car, Vector2(-75.0, -30.0), Vector2(150.0, 58.0), Color("3a4a60"))
	_add_rect(car, Vector2(-44.0, -62.0), Vector2(92.0, 38.0), Color("33425a"))
	_add_rect(car, Vector2(-34.0, -56.0), Vector2(72.0, 24.0), Color("16202c"))
	_add_rect(car, Vector2(62.0, -14.0), Vector2(14.0, 14.0), Color("ffe2a8"))
	_add_rect(car, Vector2(66.0, -12.0), Vector2(46.0, 10.0), Color(1.0, 0.85, 0.55, 0.35))
	_add_rect(car, Vector2(-58.0, 22.0), Vector2(28.0, 28.0), Color("0c1016"))
	_add_rect(car, Vector2(26.0, 22.0), Vector2(28.0, 28.0), Color("0c1016"))

	# Снег.
	var rng := RandomNumberGenerator.new()
	rng.seed = 231223
	for i in 44:
		var flake := ColorRect.new()
		flake.color = Color(0.9, 0.95, 1.0, rng.randf_range(0.35, 0.85))
		flake.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_car_layer.add_child(flake)
		var side: float = rng.randf_range(2.0, 4.0)
		flake.size = Vector2(side, side)
		flake.position = Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 700.0))
		_car_snow.append(flake)
		_car_snow_speed.append(Vector2(rng.randf_range(-180.0, -80.0), rng.randf_range(20.0, 70.0)))

	# Затемнение краёв и полоса «снега» на переднем плане — текст читается поверх дороги.
	_add_rect(_car_layer, Vector2(0.0, 0.0), Vector2(1280.0, 170.0), Color(0.02, 0.03, 0.05, 0.5))
	_add_rect(_car_layer, Vector2(0.0, 620.0), Vector2(1280.0, 100.0), Color(0.02, 0.03, 0.05, 0.42))
	_add_rect(_car_layer, Vector2(0.0, 700.0), Vector2(1280.0, 20.0), Color("0d141d"))

	# Текст: надзаголовок, дата, город и погода, строка о дороге.
	var eyebrow: Label = _make_label("ПРОЛОГ · ДОРОГА", 11, UAPalette.GOLD_DIM)
	eyebrow.position = Vector2(64.0, 40.0)
	_car_layer.add_child(eyebrow)
	var title: Label = _make_label("23 ДЕКАБРЯ 2026 · 08:10", 26, UAPalette.GOLD)
	title.position = Vector2(64.0, 60.0)
	_car_layer.add_child(title)
	var line1: Label = _make_label("Норинск. Мороз -47 °C.", 17, UAPalette.CREAM)
	line1.position = Vector2(64.0, 106.0)
	_car_layer.add_child(line1)
	var line2: Label = _make_label("До театра — сорок минут. Впереди первая смена.", 13, UAPalette.UI_DIM)
	line2.position = Vector2(64.0, 134.0)
	_car_layer.add_child(line2)

	# Подсказка «E — приехать» в такой же пилюле, как в HUD.
	var pill := PanelContainer.new()
	pill.name = "CarPrompt"
	pill.position = Vector2(548.0, 664.0)
	pill.size = Vector2(184.0, 42.0)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UAArt.style_flat(UAPalette.UI_PANEL_SOFT, UAPalette.GOLD_DIM, 13, 8, 1))
	_car_layer.add_child(pill)
	var row := HBoxContainer.new()
	row.name = "CarPromptRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var key_cap := Control.new()
	key_cap.name = "KeyCap"
	key_cap.custom_minimum_size = Vector2(28.0, 28.0)
	key_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(key_cap)
	var icon: Control = UAArt.make_ui_icon("ui_key", Vector2(24.0, 24.0), UAPalette.UI_BORDER)
	icon.position = Vector2(2.0, 2.0)
	icon.size = Vector2(24.0, 24.0)
	key_cap.add_child(icon)
	var key_label: Label = _make_label("E", 13, UAPalette.GOLD)
	key_label.position = Vector2.ZERO
	key_label.size = Vector2(28.0, 28.0)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_cap.add_child(key_label)
	row.add_child(_make_label("приехать", 15, UAPalette.CREAM))
	_car_prompt = pill


func _add_rect(parent: Node, at: Vector2, rect_size: Vector2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = at
	rect.size = rect_size
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _update_car(delta: float) -> void:
	_car_time += delta
	for dash in _car_dashes:
		dash.position.x -= 520.0 * delta
		if dash.position.x < -90.0:
			dash.position.x += 1440.0
	for i in _car_snow.size():
		var flake: ColorRect = _car_snow[i]
		var speed: Vector2 = _car_snow_speed[i]
		flake.position += speed * delta
		if flake.position.x < -6.0:
			flake.position.x += 1290.0
		if flake.position.y > 724.0:
			flake.position.y -= 730.0
	if _car_prompt != null:
		_car_prompt.modulate.a = 0.55 + 0.45 * sin(_car_time * 3.0)


func _arrive() -> void:
	if _phase == "done":
		return
	_phase = "done"
	UASession.next_mode = "arrival"
	_change_scene("res://scenes/main.tscn")


## Безопасно пометить событие обработанным (сцена могла уже смениться).
func _consume_input(vp: Viewport) -> void:
	if vp != null and is_inside_tree():
		vp.set_input_as_handled()


## Безопасная смена сцены: get_tree() может быть null, если узел уже вне дерева.
func _change_scene(path: String) -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(path)


func _fade_to_black(next: Callable) -> void:
	if _fade == null:
		next.call()
		return
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.7)
	tween.tween_callback(next)


func _fade_from_black() -> void:
	if _fade == null:
		return
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void: _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE)

func _start_dialogue(speaker: String, portrait: String, pages: Array[String]) -> void:
	if pages.is_empty():
		return
	_dialogue_after = Callable()
	_dialogue_pages = pages
	_dialogue_page = 0
	_dialogue_speaker = speaker
	_dialogue_portrait = portrait
	_dialogue_open = true
	_dialogue_time = 0.0
	if _player != null:
		_player.set_controls_enabled(false)
	if _vn == null:
		return
	var scene: Dictionary = VNScript.scene_from_pages(pages, "home", "Квартира", "22 декабря · 23:41")
	if speaker != "" and (scene.get("cast", []) as Array).is_empty():
		var sid: String = str(VNScript.NAME_TO_ID.get(speaker, ""))
		if sid != "":
			scene["cast"] = [sid]
	_vn.play(scene, _on_vn_finished)


func _on_vn_finished(_result: Dictionary) -> void:
	if not _dialogue_open:
		return
	_dialogue_open = false
	_dialogue_pages.clear()
	_dialogue_page = 0
	var after: Callable = _dialogue_after
	_dialogue_after = Callable()
	_restore_prologue_controls()
	if after.is_valid():
		after.call()


func _restore_prologue_controls() -> void:
	if _player == null:
		return
	if _menu_open or _dialogue_open or _phase != "evening":
		return
	if _vn != null and _vn.is_open():
		return
	if _phone != null and _phone.is_open():
		return
	_player.set_controls_enabled(true)


func _build_vn() -> void:
	var vn: UAVN = VNScript.new()
	vn.name = "VN"
	add_child(vn)
	_vn = vn


func _show_dialogue_page() -> void:
	pass


func _advance_dialogue() -> void:
	if _vn != null and _vn.is_open():
		_vn.advance()
		return
	_close_dialogue()


func _close_dialogue() -> void:
	_dialogue_open = false
	_dialogue_pages.clear()
	_dialogue_page = 0
	_dialogue_after = Callable()
	if _vn != null and _vn.is_open():
		_vn.force_close()
	if _hud != null:
		_hud.hide_dialogue()
	_restore_prologue_controls()


func _update_dialogue(_delta: float) -> void:
	pass


func _update_camera(delta: float) -> void:
	if _camera == null or _player == null:
		return
	var screen_velocity: Vector2 = UAIso.to_screen(_player.velocity)
	var desired: Vector2 = screen_velocity.normalized() * 18.0 if screen_velocity.length() > 10.0 else Vector2.ZERO
	_look_ahead = _look_ahead.lerp(desired, 1.0 - exp(-3.2 * delta))
	var sway: Vector2 = Vector2(sin(_time * 0.5) * 1.2, cos(_time * 0.37) * 0.9)
	var target: Vector2 = UAIso.to_screen(_player.position) + _look_ahead + sway
	_camera.global_position = _camera.global_position.lerp(target, 1.0 - exp(-7.0 * delta))

# ---------- звук и мелочи ----------


func _on_footstep(step_index: int) -> void:
	if _steps == null or _step_streams.is_empty():
		return
	_steps.stream = _step_streams[step_index % _step_streams.size()]
	_steps.pitch_scale = 0.96 + float(step_index % 2) * 0.07
	_steps.play()


func _play_sound(key: String) -> void:
	if _sfx == null or key == "":
		return
	var stream: AudioStream = UAArt.audio(key)
	if stream == null:
		return
	_sfx.stream = stream
	_sfx.play()


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(label, font_size, color)
	label.add_theme_color_override("font_outline_color", UAPalette.VOID)
	label.add_theme_constant_override("outline_size", 5)
	return label


func _copy_route(source: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in source:
		out.append({"pos": entry["pos"], "activity": str(entry.get("activity", "")), "duration": float(entry.get("duration", 8.0)), "sound": str(entry.get("sound", "")), "lines": _to_string_array(entry.get("lines", []))})
	return out


func _to_string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for entry in (value as Array):
			out.append(str(entry))
	return out
