extends Node2D
## UNPLAYED ACT — главная сцена прототипа (code-first, AGENTS.md §4).
##
## scenes/main.tscn содержит только Node2D с этим скриптом. Вся иерархия —
## изометрический мир, пол и стены, мебель, коллизии, свет, игрок, камера и HUD —
## создаётся программно в _ready(). Внешний арт подключается только через слоты
## UAArt (assets/art/), пока файлов нет — рисуются greybox-заглушки (AGENTS.md §2).
##
## Сцена: Норинский муниципальный театр, 23 декабря 2026, первая смена.
## Хронология и реплики — по UNPLAYED_ACT_FULL_BIBLE_v3.6 (§ «День 1»).

const PlayerScript: GDScript = preload("res://scripts/game/player.gd")
const InteractableScript: GDScript = preload("res://scripts/game/interactable.gd")
const HudScript: GDScript = preload("res://scripts/game/hud.gd")
const AtmosphereScript: GDScript = preload("res://scripts/game/atmosphere.gd")
const AmbienceScript: GDScript = preload("res://scripts/game/ambience.gd")
const TheaterScript: GDScript = preload("res://scripts/game/theater.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")
const ChoiceScript: GDScript = preload("res://scripts/game/choice.gd")
const VNScript: GDScript = preload("res://scripts/game/vn.gd")
const FOVScript: GDScript = preload("res://scripts/game/fov.gd")
const MenuScript: GDScript = preload("res://scripts/game/menu.gd")
const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")
const CastScript: GDScript = preload("res://scripts/game/cast.gd")
const CinematicsScript: GDScript = preload("res://scripts/game/cinematics.gd")
const DialoguesScript: GDScript = preload("res://scripts/game/dialogues.gd")
## Планировка здания: зоны пола, стены с проёмами, мебель, объекты, свет.
const L: GDScript = preload("res://scripts/game/layout.gd")

const OBJECTIVE_TOTAL: int = 3
const CLOCK_START_MINUTES: int = 16 * 60 + 20
const CLOCK_STEP_MINUTES: int = 2
const AUTOSAVE_INTERVAL_SECONDS: float = 5.0
## Автосохранение смены: продолжение доступно из стартового меню.
const SAVE_PATH: String = "user://save.json"


var _state: UAState = UAState.new()
var _world: Node2D = null
var _physics: Node2D = null
var _player: UAPlayer = null
var _camera: Camera2D = null
var _hud: UAHud = null
var _atmosphere: UAAtmosphere = null
var _interactables: Array[UAInteractable] = []
var _ambience: AudioStreamPlayer = null
var _steps: AudioStreamPlayer = null
var _sfx: AudioStreamPlayer = null
var _step_streams: Array[AudioStream] = []
var _look_ahead: Vector2 = Vector2.ZERO
var _stage: int = 0
var _checked_boxes: int = 0
var _delivered_boxes: int = 0
var _carrying: int = 0
var _taken: Array[String] = []
var _transfer_zone: UAInteractable = null
var _delivered_visuals: Array[Node2D] = []
var _minutes: int = CLOCK_START_MINUTES
var _idle_time: float = 0.0
var _autosave_time: float = 0.0
var _time: float = 0.0
var _finished: bool = false
var _dialogue_open: bool = false
var _dialogue_time: float = 0.0
var _dialogue_pages: Array[String] = []
var _dialogue_page: int = 0
var _dialogue_speaker: String = ""
var _dialogue_portrait: String = ""
var _notes: Array[String] = []
var _ambience_events: UAAmbience = null
var _theater_stats: Dictionary = {}
var _npcs: Array[UANPC] = []
var _npc_sfx: AudioStreamPlayer = null
var _report_was_open: bool = false
var _last_bark_time: float = -100.0
var _arrival_step: int = 0
var _arrival_marina: UANPC = null
var _day: int = 1
var _day_data: Dictionary = {}
var _day_items: Array[UAInteractable] = []
var _report_mode: String = ""
var _choice: UAChoice = null
var _choice_mode: String = ""
var _dialogue_after: Callable = Callable()
var _vn_after_scene: Callable = Callable()
var _fade_rect: ColorRect = null
var _fading: bool = false
var _ending_id: String = ""
var _vn: UAVN = null
var _menu: CanvasLayer = null
var _pause_open: bool = false
var _fov: UAFOV = null
var _fov_segments: Array = []
var _fov_facing: Vector2 = Vector2(0.22, -1.0).normalized()
var _vn_bg_override: String = ""
var _vn_place_override: String = ""
var _clock_real: float = 0.0
var _deadline: int = 0
var _deadline_text: String = ""
var _late: bool = false
const ARCHIVE_SPOT: Vector2 = Vector2(1180.0, 2550.0)
const MARINA_MEET_SPOT: Vector2 = Vector2(3150.0, 4700.0)
const WAKE_SPOT: Vector2 = Vector2(1950.0, 4980.0)
const NADEZHDA_WAKE: Vector2 = Vector2(1900.0, 5020.0)
const GUSHCHIN_WAKE: Vector2 = Vector2(2030.0, 5000.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _finished and _hud != null and not _hud.is_report_open():
		_save_game()


func _ready() -> void:
	SettingsScript.load_settings()
	SettingsScript.apply()
	_state.new_game()
	_build_world()
	_build_atmosphere()
	_build_theater()
	_build_player()
	_build_audio()
	_build_camera()
	_build_fov()
	_build_hud()
	_build_ambience()
	_hud.menu_choice.connect(_on_menu_choice)
	_build_fade()
	_build_choice()
	_build_vn()
	_build_menu()
	_day = 1
	_day_data = StoryScript.day(1)
	# Откуда пришли: из пролога (новая смена / продолжить) или main.tscn запущен напрямую.
	var mode: String = UASession.take_mode()
	if mode == "resume" and _has_save() and _load_game():
		_hud.show_toast("Смена продолжена: %s" % _clock_text())
	elif mode == "arrival" or not _has_save():
		_reset_shift()
		_begin_arrival()
	else:
		_show_start_screen()
	_refresh_hud()
	print("UNPLAYED ACT — смена 1, 23 декабря. Театр %dx%d, зон пола %d, стен %d, объектов %d, персонажей %d" % [int(L.ROOM_SIZE.x), int(L.ROOM_SIZE.y), int(_theater_stats.get("zones", 0)), int(_theater_stats.get("walls", 0)), _interactables.size(), _npcs.size()])
	print(UAArt.report_line())


## Стартовый экран: показывается всегда; «Продолжить» — только если есть сохранение.
func _show_start_screen() -> void:
	var has_save: bool = _has_save()
	var subtitle: String = "Первая смена. 23 декабря 2026.\nWASD / стрелки — идти, E — осмотреть, Tab — журнал."
	if has_save:
		subtitle += "\nЕсть сохранение — можно продолжить."
	_hud.show_start_menu(has_save, "UNPLAYED ACT", subtitle)
	if _player != null:
		_player.set_controls_enabled(false)


func _process(delta: float) -> void:
	_time += delta
	_update_camera(delta)
	_update_fov()
	_update_dialogue(delta)
	if _finished and _player != null and not _dialogue_open and not _hud.is_report_open() and not _hud.is_menu_open() and not (_choice != null and _choice.is_open()):
		_player.set_controls_enabled(true)
	# Время идёт, пока игрок свободно ходит: 1 минута за 8 секунд (в разговорах, журнале и отчётах — стоит).
	# Простой сверх того (45 секунд без дела) добавляет ещё минуту, но тоже только в свободной игре.
	if _clock_runs():
		_idle_time += delta
		if _idle_time >= 45.0:
			_idle_time = 0.0
			_advance_clock(1)
		_clock_real += delta
		while _clock_real >= 8.0:
			_clock_real -= 8.0
			_advance_clock(1)
		_autosave_time += delta
		if _autosave_time >= AUTOSAVE_INTERVAL_SECONDS:
			_autosave_time = 0.0
			_save_game()
	else:
		_idle_time = 0.0
	# Закрыли итоги смены — предлагаем начать новую.
	var report_open: bool = _hud.is_report_open()
	if _report_was_open and not report_open:
		_on_report_closed()
	_report_was_open = report_open


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null or not is_inside_tree():
		return
	# Меню, выбор и итоги смены перехватывают ввод (кнопки работают сами).
	if _menu != null and _menu.is_open():
		return
	if _hud.is_menu_open():
		return
	if _choice != null and _choice.is_open():
		return
	if _hud.is_report_open():
		if event.is_action_pressed("ui_cancel"):
			_hud.hide_shift_report()
			_consume_input()
		return
	# Во время затемнения игровой ввод не принимаем (переход дня / погоня постановочные).
	if _fading:
		return
	# Esc: закрыть журнал, если открыт; иначе — пауза (в том числе поверх VN-сцены).
	if event.is_action_pressed("ui_cancel"):
		if _hud.is_journal_open():
			_close_journal()
		else:
			_open_pause()
		_consume_input()
		return
	# Журнал открыт (в том числе поверх VN-сцены, замороженной на это время):
	# Tab закрывает, стрелки/колесо листает сам HUD; Егор стоит.
	if _hud.is_journal_open():
		if _is_journal_key(event):
			_close_journal()
			_consume_input()
		return
	# Пока открыта VN-сцена, ввод у неё (E/клик/цифры); сюда не вмешиваемся.
	if _vn != null and _vn.is_open():
		return
	if _is_journal_key(event):
		_open_journal()
		_consume_input()
		return
	# Пока открыта реплика (фасад), E листает страницы.
	if _dialogue_open and (event.is_action_pressed("ui_accept") or _is_interact_key(event)):
		_advance_dialogue()
		_consume_input()


## Помечает событие обработанным; безопасно, если сцена уже сменилась (get_viewport() == null).
func _consume_input() -> void:
	if not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


## Открыть журнал: Егор останавливается, ввод уходит журналу и его прокрутке.
func _open_journal() -> void:
	if _player != null:
		_player.set_controls_enabled(false)
	# HUD-журнал лежит под VN-слоем: сцену на время прячем и замораживаем,
	# иначе она рисовалась бы поверх журнала и продолжала печать/таймер выбора.
	if _vn != null and _vn.is_open():
		_vn.set_suspended(true)
	_hud.set_journal_open(true)


## Закрыть журнал и вернуть управление, если его не забрал другой экран.
func _close_journal() -> void:
	_hud.set_journal_open(false)
	if _vn != null and _vn.is_open():
		_vn.set_suspended(false)
	if _player == null:
		return
	if _finished or _dialogue_open or _hud.is_report_open() or _hud.is_menu_open():
		return
	if _choice != null and _choice.is_open():
		return
	_player.set_controls_enabled(true)


func _is_interact_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	return key.pressed and not key.echo and key.keycode == KEY_E


func _is_journal_key(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	return key.pressed and not key.echo and key.keycode == KEY_TAB

# ---------- мир ----------


## Изометрический контейнер: обычные top-down координаты превращаются в 2:1.
## y_sort_enabled выстраивает глубину по спроецированной оси Y автоматически.
## Мир разделён на два контейнера:
##  - IsoWorld: рендер в изометрии 2:1 (только визуал, y-sort по глубине);
##  - PhysicsWorld: коллизии в прямых top-down координатах (без скошенной
##    матрицы — иначе Godot-физика ложно перекрывает тела и «застревает»).
func _build_world() -> void:
	_physics = Node2D.new()
	_physics.name = "PhysicsWorld"
	add_child(_physics)

	_world = Node2D.new()
	_world.name = "IsoWorld"
	_world.transform = UAIso.transform()
	_world.y_sort_enabled = true
	add_child(_world)


## Собрать всё здание театра: пол, стены с проёмами, мебель, кресла, лестницу,
## интерактивные объекты, свет, окна и пыль — по таблицам UALayout.
func _build_theater() -> void:
	var theater: UATheater = TheaterScript.new()
	theater.build(self, _world, _physics, _atmosphere, _on_item_activated)
	_interactables = theater.interactables
	_npcs = theater.npcs
	_transfer_zone = theater.transfer_zone
	_fov_segments = theater.fov_segments
	_theater_stats = {
		"zones": theater.floor_zones,
		"props": theater.props_count,
		"walls": theater.wall_segments,
	}




## Слой конуса зрения: тёмная пелена вне сектора, стены перекрывают луч.
func _build_fov() -> void:
	var fov: UAFOV = FOVScript.new()
	fov.name = "FOV"
	add_child(fov)
	_fov = fov
	_fov.set_active(true)


func _update_fov() -> void:
	if _fov == null or _player == null or _camera == null:
		return
	if not SettingsScript.fov_enabled:
		_fov.set_active(false)
		return
	_fov.set_active(true)
	var vp: Vector2 = Vector2(1280.0, 720.0)
	if is_inside_tree() and get_viewport() != null:
		vp = get_viewport().get_visible_rect().size
	var vel_s: Vector2 = UAIso.to_screen(_player.velocity)
	if vel_s.length() > 16.0:
		_fov_facing = vel_s.normalized()
	# Центр экрана и зум берём у камеры: лимиты и сглаживание сдвигают картинку
	# относительно camera.global_position, поэтому маска должна считать по факту.
	_fov.update_view(_player.position, _fov_facing, _camera.get_screen_center_position(), vp, _camera.zoom, _fov_segments)

## Атмосфера: холодный ambient, свет и окна добавляет UATheater, поверх — виньетка.
func _build_atmosphere() -> void:
	var atmosphere: UAAtmosphere = AtmosphereScript.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	_atmosphere = atmosphere
	atmosphere.set_ambient(UAPalette.AMBIENT, 1.05)
	atmosphere.attach_overlay(self)



func _build_player() -> void:
	var player: UAPlayer = PlayerScript.new()
	player.name = "Player"
	player.position = L.PLAYER_START
	player.art_slot = "char_egor"
	player.fallback_color = UAPalette.PLAYER
	player.target_changed.connect(_on_player_target_changed)
	player.interact_requested.connect(_on_interact_requested)
	player.footstep.connect(_on_footstep)
	_physics.add_child(player)
	_player = player
	player.attach_visual(_world)
	for npc in _npcs:
		npc.set_player(player)
		npc.bark.connect(_on_npc_bark)
		npc.work_sound.connect(_on_npc_work_sound)
	_arrival_marina = _find_item("Marina") as UANPC



func _build_audio() -> void:
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Ambience"
	_ambience.volume_db = -16.0
	add_child(_ambience)
	var ambience: AudioStream = UAArt.audio("amb_theater")
	if ambience != null:
		if ambience is AudioStreamWAV:
			(ambience as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_ambience.stream = ambience
		_ambience.play()

	for key in ["step_1", "step_2"]:
		var step_stream: AudioStream = UAArt.audio(key)
		if step_stream != null:
			_step_streams.append(step_stream)
	_steps = AudioStreamPlayer.new()
	_steps.name = "Steps"
	_steps.volume_db = -12.0
	add_child(_steps)

	_sfx = AudioStreamPlayer.new()
	_sfx.name = "Sfx"
	_sfx.volume_db = -9.0
	add_child(_sfx)

	_npc_sfx = AudioStreamPlayer.new()
	_npc_sfx.name = "NpcSfx"
	_npc_sfx.volume_db = -17.0
	add_child(_npc_sfx)


func _build_camera() -> void:
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.zoom = Vector2(1.18, 1.18)
	var bounds: Rect2 = UAIso.screen_bounds(Rect2(Vector2.ZERO, L.ROOM_SIZE)).grow(160.0)
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
	camera.limit_smoothed = true
	add_child(camera)
	camera.global_position = UAIso.to_screen(_player.position)
	camera.make_current()
	_camera = camera


# ---------- кинематографический VN: сцены, выборы, доверие ----------


## Проиграть готовую VN-сцену. callbacks: on_done(result) после закрытия.
func _play_vn_scene(scene: Dictionary, on_done: Callable = Callable()) -> void:
	if scene.is_empty() or _vn == null:
		if on_done.is_valid():
			on_done.call({})
		return
	if not scene.has("time"):
		scene["time"] = _time_short()
	# Люди, появившиеся в кадре, становятся знакомыми (для журнала «Люди»).
	for cid in _to_string_array(scene.get("cast", [])):
		if cid != "egor" and cid != "":
			_state.apply_effects(["person:" + cid])
	_dialogue_open = true
	_dialogue_pages = ["—"]
	_dialogue_page = 0
	_dialogue_after = Callable()
	_vn_after_scene = on_done
	if _player != null:
		_player.set_controls_enabled(false)
	_vn.play(scene, _on_scene_vn_finished, _on_vn_action, _vn_profile)


## VN-сцена завершилась: закрыть фасад диалога и вызвать продолжение.
func _on_scene_vn_finished(result: Dictionary) -> void:
	_dialogue_open = false
	_dialogue_pages.clear()
	_dialogue_page = 0
	_restore_player_controls()
	var cb: Callable = _vn_after_scene
	_vn_after_scene = Callable()
	if cb.is_valid():
		cb.call(result)


## Действия выборов: доверие, флаги, улики. Вызывается из VN сразу при выборе.
func _on_vn_action(action: Dictionary) -> void:
	match str(action.get("type", "")):
		"trust":
			var who: String = str(action.get("who", "")).to_lower()
			if who != "":
				var current: int = _state.trust_of(who, int(CastScript.base_trust(who)))
				var value: int = clampi(current + int(action.get("delta", 0)), 0, 5)
				_state.set_flag("trust_" + who, value)
		"set_flag":
			var key: String = str(action.get("key", ""))
			if key != "":
				_state.set_flag(key, action.get("value", true))
		"evidence":
			var ev: String = str(action.get("id", ""))
			if ev != "":
				_state.add_evidence(ev)
		"note":
			var text: String = str(action.get("text", ""))
			if text != "":
				_add_note(text)


## Карточка персонажа для VN: имя, роль, сегодняшняя цель, доверие.
func _vn_profile(who: String) -> Dictionary:
	var id: String = who.to_lower()
	if id == "" or id == "egor":
		return {}
	if CastScript.profile(id).is_empty():
		return {}
	var trust: int = _state.trust_of(id, int(CastScript.base_trust(id)))
	return CastScript.vn_profile(_day, id, trust)


## В старых сохранениях может не быть ключей доверия — добираем базовые значения.
func _ensure_trust_defaults() -> void:
	for id in CastScript.BASE_TRUST.keys():
		var key: String = "trust_" + str(id)
		if not _state.flags.has(key):
			_state.set_flag(key, int(CastScript.BASE_TRUST[id]))


## Реплика открывается как VN-сцена: фон, спрайты, эмоции, выборы. Поля _dialogue_* — фасад для сценария и тестов.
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
	var bg: String = _vn_bg_override if _vn_bg_override != "" else (str(L.room_at(_player.position).get("bg", "corridor")) if _player != null else "corridor")
	var place: String = _vn_place_override if _vn_place_override != "" else (L.room_title(_player.position) if _player != null else "Театр")
	_vn_bg_override = ""
	_vn_place_override = ""
	var scene: Dictionary = VNScript.scene_from_pages(pages, bg, place, _time_short())
	if speaker != "" and (scene.get("cast", []) as Array).is_empty():
		var sid: String = str(VNScript.NAME_TO_ID.get(speaker, ""))
		if sid != "":
			scene["cast"] = [sid]
	_vn.play(scene, _on_vn_finished, _on_vn_action, _vn_profile)


## VN-сцена доиграна: вернуть управление и выполнить отложенное действие.
func _on_vn_finished(_result: Dictionary) -> void:
	if not _dialogue_open:
		return
	_dialogue_open = false
	_dialogue_pages.clear()
	_dialogue_page = 0
	var after: Callable = _dialogue_after
	_dialogue_after = Callable()
	_restore_player_controls()
	if after.is_valid():
		after.call()


func _restore_player_controls() -> void:
	if _player == null:
		return
	if _pause_open or (_menu != null and _menu.is_open()):
		return
	if _finished or _dialogue_open or _hud.is_report_open() or _hud.is_menu_open() or _hud.is_journal_open():
		return
	if _choice != null and _choice.is_open():
		return
	if _vn != null and _vn.is_open():
		return
	_player.set_controls_enabled(true)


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
	_vn_after_scene = Callable()
	if _vn != null and _vn.is_open():
		_vn.force_close()
	if _hud != null:
		_hud.hide_dialogue()
	_restore_player_controls()


func _update_dialogue(_delta: float) -> void:
	pass


func _build_vn() -> void:
	var vn: UAVN = VNScript.new()
	vn.name = "VN"
	add_child(vn)
	_vn = vn


func _time_short() -> String:
	return "%02d:%02d" % [int(_minutes / 60), _minutes % 60]

## Меню паузы (Esc): продолжить, журнал, настройки, выход в главное меню, выход.
func _build_menu() -> void:
	var menu: CanvasLayer = MenuScript.new()
	menu.name = "PauseMenu"
	add_child(menu)
	_menu = menu
	_menu.resume.connect(_on_pause_resume)
	_menu.open_journal.connect(_on_pause_journal)
	_menu.exit_to_menu.connect(_on_pause_exit_to_menu)
	_menu.quit_game.connect(_on_pause_quit)


func _open_pause() -> void:
	if _menu == null or _menu.is_open():
		return
	if _hud == null or _hud.is_report_open():
		return
	if _choice != null and _choice.is_open():
		return
	if _fading:
		return
	_pause_open = true
	if _player != null:
		_player.set_controls_enabled(false)
	_hud.set_prompt("")
	get_tree().paused = true
	var day_text: String = ("День %d · %s · «%s»" % [_day, StoryScript.date_label(_day), StoryScript.title(_day)]) if _day >= 2 else "День 1 · 23 декабря · «Первая смена»"
	var t: String = _time_short()
	var dl: String = _deadline_hud_text()
	if dl != "":
		t += "  ·  " + dl
	_menu.show_pause(day_text, t)


func _on_pause_resume() -> void:
	if is_inside_tree():
		get_tree().paused = false
	_pause_open = false
	_restore_player_controls()
	_refresh_hud()


func _on_pause_journal() -> void:
	if is_inside_tree():
		get_tree().paused = false
	_pause_open = false
	_open_journal()


func _on_pause_exit_to_menu() -> void:
	if is_inside_tree():
		get_tree().paused = false
	_pause_open = false
	if not _finished and not _hud.is_report_open():
		_save_game()
	UASession.next_mode = "menu"
	_change_scene("res://scenes/prologue.tscn")


func _on_pause_quit() -> void:
	if not _finished and _hud != null and not _hud.is_report_open():
		_save_game()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().quit()


func _change_scene(path: String) -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file(path)

func _update_camera(delta: float) -> void:
	if _camera == null or _player == null:
		return
	var screen_velocity: Vector2 = UAIso.to_screen(_player.velocity)
	var desired: Vector2 = screen_velocity.normalized() * 26.0 if screen_velocity.length() > 10.0 else Vector2.ZERO
	_look_ahead = _look_ahead.lerp(desired, 1.0 - exp(-3.2 * delta))
	var sway: Vector2 = Vector2(sin(_time * 0.5) * 1.6, cos(_time * 0.37) * 1.2)
	var player_screen: Vector2 = UAIso.to_screen(_player.position)
	var target: Vector2 = player_screen + _look_ahead + sway
	_camera.global_position = _camera.global_position.lerp(target, 1.0 - exp(-7.0 * delta))


func _build_hud() -> void:
	var hud: UAHud = HudScript.new()
	hud.name = "Hud"
	add_child(hud)
	_hud = hud
	_hud.set_clock(_clock_text())
	_hud.set_footer("WASD — идти · E — осмотреть · Tab — журнал")

# ---------- взаимодействие ----------


func _on_player_target_changed(target: UAInteractable) -> void:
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
	_advance_clock(CLOCK_STEP_MINUTES)
	_play_sound(target.sound)
	target.activate()


func _on_item_activated(target: UAInteractable) -> void:
	if target == null:
		return
	if _day == 1:
		if _day1_item(target):
			return
	else:
		if _day_item(target):
			return
	_handle_generic_item(target)


## День 1: свои ветки (выход, коробки, зона, действия NPC), остальное — общий обработчик.
func _day1_item(target: UAInteractable) -> bool:
	if target.name == "WorkerPhone":
		_day1_phone()
		return true
	if target.name == "ExitDoor":
		_day1_exit()
		return true
	if target.counts_for_objective:
		_handle_box(target)
		return true
	if target.name == "TransferZone":
		_handle_delivery()
		return true
	if _day1_special_talk(target):
		return true
	return false


## Дни 2–7: сценарные ветки дня; остальное — общий обработчик (документы, предметы, NPC).
func _day_item(target: UAInteractable) -> bool:
	if target.name == "ExitDoor":
		_on_exit_door()
		return true
	if target.name == "AdminDoor":
		_on_admin_door(target)
		return true
	if target.name == "HiddenStand":
		_on_hidden_stand(target)
		return true
	if _day == 5 and target.name == "VetrovRequest":
		_on_vetrov_request()
		return true
	if _day == 6 and target.name == "NikitaContact":
		_on_nikita_contact()
		return true
	if target.name == "FinalFolder":
		_on_final_folder()
		return true
	if target.name == "PlayManuscript" and _day in [5, 6]:
		_on_play_manuscript(target)
		return true
	if _day == 3 and target.name == "FalseLedger" and not _state.has_flag("statement_filed"):
		_start_dialogue("", "", ["Копию ведомости выдают по заявлению. Заявление — на столе Марины, рядом."])
		return true
	if _day == 6 and target.name == "VersionLog" and not _state.has_flag("statement_filed"):
		_start_dialogue("", "", ["Выписку из журнала версий дают по зарегистрированному оспариванию. В деле его нет."])
		return true
	if _day == 6 and target.name == "Dispute":
		_on_dispute_request()
		return true
	if _day_talk(target):
		return true
	return false


## Общий обработчик предмета/документа: улика, эффекты, VN-сцена с текстом, заметка, сохранение.
func _handle_generic_item(target: UAInteractable) -> void:
	var first_use: bool = not target.used
	var gained_evidence: bool = false
	if target.evidence_id != "":
		gained_evidence = _state.add_evidence(target.evidence_id)
	_state.apply_effects(target.effects)
	var pages: Array[String] = []
	for context in target.context_lines():
		if context != "":
			pages.append(context)
	pages.append(target.pick_line(not first_use))
	if gained_evidence:
		pages.append("В журнал улик добавлено: %s" % target.evidence_id)
	var note_text: String = _collect_notes(target, first_use)
	if note_text != "":
		pages.append(note_text)
	target.mark_used()
	if not _hud.is_report_open():
		_start_dialogue(target.speaker, target.portrait_slot, pages)
	_check_day_complete()
	if _day >= 2 and not _finished:
		_save_game()
	_refresh_hud()


## Выход из театра в день 1: смена должна быть закрыта (коробки → Гущин → Марина).
func _day1_exit() -> void:
	if _finished:
		return
	if _stage < 3:
		_start_dialogue("", "", ["Смена ещё не закрыта. Сначала коробки — в зону передачи в коридоре."])
		return
	if not _state.has_flag("gushchin_transfer_log"):
		_start_dialogue("", "", ["Сдачу коробок отмечает Гущин на посту охраны. Без отметки в журнале смену не закрыть."])
		return
	if not _state.has_flag("marina_ledger"):
		_start_dialogue("", "", ["Марина ещё не закрыла ведомость. Она в архивной."])
		return
	_finished = true
	_end_day()


## Коробка: сначала пломбы Павла, потом сверка бирки, потом перенос в зону передачи.
func _handle_box(target: UAInteractable) -> void:
	if not target.used:
		if not _state.has_flag("pavel_tape"):
			_start_dialogue("", "", ["Коробка не опломбирована. Пломбы и лента — у Павла в мастерской."])
			return
		target.mark_used()
		target.hint = "взять коробку"
		if target.evidence_id != "":
			_state.add_evidence(target.evidence_id)
		_state.apply_effects(target.effects)
		_checked_boxes += 1
		_play_sound("paper")
		_start_dialogue("", "", [
			"Бирка %s. Номер сходится с описью, пломба целая." % target.title,
			"Отмечено коробок: %d / %d." % [_checked_boxes, OBJECTIVE_TOTAL],
		])
		_after_progress()
		return
	if _taken.has(target.name):
		_start_dialogue("", "", ["Эта уже в зоне передачи."])
		return
	if _carrying > 0:
		_start_dialogue("", "", ["Сначала поставьте коробку в зоне передачи."])
		return
	_taken.append(target.name)
	_carrying += 1
	target.set_hidden(true)
	if _player != null:
		_player.show_carried_box(true)
		_player.set_speed_scale(0.78)
	_play_sound("pickup")
	_start_dialogue("", "", ["Беру коробку. Тяжёлая. Зона передачи — в коридоре, у двери архивной."])
	_after_progress()


## Поставить коробку в размеченную зону передачи.
func _handle_delivery() -> void:
	if _carrying <= 0:
		_start_dialogue("", "", ["В зоне пусто. Сначала возьмите отмеченную коробку."])
		return
	_carrying -= 1
	_delivered_boxes += 1
	_play_sound("pickup")
	if _player != null:
		_player.show_carried_box(_carrying > 0)
		if _carrying <= 0:
			_player.set_speed_scale(1.0)
	_spawn_delivered_box()
	_start_dialogue("", "", ["Коробка в зоне передачи.", "Отнесено: %d / %d" % [_delivered_boxes, OBJECTIVE_TOTAL]])
	_after_progress()


## Визуальный след: коробки в зоне складываются штабелем.
func _spawn_delivered_box() -> void:
	if _transfer_zone == null:
		return
	var slots: Array[Vector2] = [Vector2(-62.0, -24.0), Vector2(62.0, -18.0), Vector2(0.0, 48.0)]
	var holder := Node2D.new()
	holder.name = "Delivered%d" % _delivered_visuals.size()
	holder.position = _transfer_zone.position + slots[(_delivered_visuals.size()) % slots.size()]
	holder.z_index = 1
	holder.add_child(UAArt.make_billboard("prop_box", Vector2(54.0, 54.0), UAPalette.BOX_TOP, true))
	_world.add_child(holder)
	_delivered_visuals.append(holder)


## После любого шага смены: стадии, автосохранение, HUD.
func _after_progress() -> void:
	# Порядок действий свободный: стадия подтягивается к тому, что игрок реально сделал (день 1).
	if _day == 1:
		if _checked_boxes >= OBJECTIVE_TOTAL and _stage < 2:
			_stage = 2
		if _delivered_boxes >= OBJECTIVE_TOTAL and _stage < 3:
			_stage = 3
		_apply_stage_activities()
	# Состояние смены сохраняется и на последнем действии; checkpoint нужен,
	# пока отчёт не закрыт и следующий день фактически не начат.
	if not _finished:
		_save_game()
	_refresh_hud()


## Итоги дня: что случилось, что выяснилось и что дальше.
func _end_day() -> void:
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	_finished = true
	_report_mode = "day"
	# Отчёт — безопасная точка выхода: фиксируем завершённый день,
	# включая последствия финальной сцены/погони, до показа UI.
	_save_game()
	var lines: Array[String] = []
	lines.append("Норинский муниципальный театр · %s" % StoryScript.date_label(_day))
	lines.append("День %d · %s" % [_day, StoryScript.title(_day)])
	lines.append("")
	for line in _to_string_array(_day_data.get("outro", [])):
		lines.append(line)
	if _deadline > 0 and _state.has_flag("late_d%d" % _day):
		lines.append("Срок вышел: %02d:%02d, «%s» — на тот момент дело не было сделано." % [int(_deadline / 60), _deadline % 60, _deadline_text])
	if _day == 1:
		lines.append("Коробок сверено: %d из %d · передано в зону: %d из %d" % [_checked_boxes, OBJECTIVE_TOTAL, _delivered_boxes, OBJECTIVE_TOTAL])
	lines.append("")
	lines.append("Улики в журнале (%d):" % _state.evidence.size())
	var ev: Array = _state.evidence
	if ev.is_empty():
		lines.append("  — пока пусто")
	else:
		var start: int = maxi(0, ev.size() - 4)
		for index in range(start, ev.size()):
			lines.append("  — %s" % str(ev[index]))
		if start > 0:
			lines.append("  …и ещё %d — в журнале (Tab)" % start)
	lines.append("")
	lines.append("Заметки (%d):" % _notes.size())
	if _notes.is_empty():
		lines.append("  — пока пусто")
	else:
		var note_start: int = maxi(0, _notes.size() - 1)
		for index in range(note_start, _notes.size()):
			lines.append("  — %s" % str(_notes[index]))
	lines.append("Люди: %d знакомых · журнал улик — Tab" % _state.met.size())
	if _day < StoryScript.last_day():
		lines.append("Дальше — %s: «%s»." % [StoryScript.date_label(_day + 1), StoryScript.title(_day + 1)])
	for tail in _to_string_array(_day_data.get("report_tail", [])):
		lines.append(tail)
	# Сохраняем checkpoint до фактического старта следующего дня.
	# Если игра закроется на экране итогов, предыдущий день можно продолжить.
	_hud.show_shift_report(str(_day_data.get("report_title", "ИТОГ ДНЯ · %s" % StoryScript.date_label(_day))), lines)
	if _player != null:
		_player.set_controls_enabled(false)


## Сохранение смены: состояние, счётчики, отметки, заметки.
func _has_save() -> bool:
	return UASaveFile.exists()


func _clear_save() -> void:
	UASaveFile.clear()


func _save_game() -> void:
	# Пока идёт открывающая катсцена, продолжать нечего: пустое сохранение не пишем.
	if _day == 1 and _arrival_step < 3:
		return
	var data: Dictionary = {
		"version": 1,
		"state": _state.to_dict(),
		"notes": _notes,
		"stage": _stage,
		"checked": _checked_boxes,
		"delivered": _delivered_boxes,
		"carrying": _carrying,
		"minutes": _minutes,
		"clock_real": _clock_real,
		"idle_time": _idle_time,
		"used": _used_names(),
		"taken": _taken,
		"arrival_step": _arrival_step,
		"day": _day,
		"player": [_player.position.x, _player.position.y] if _player != null else [],
		"npc_state": _npc_runtime_states(),
	}
	UASaveFile.write(data)


## Снимки NPC по стабильному имени персонажа.
func _npc_runtime_states() -> Dictionary:
	var snapshots: Dictionary = {}
	for npc in _npcs:
		if npc == null or not npc.is_day_active():
			continue
		snapshots[str(npc.name)] = npc.snapshot_runtime_state()
	return snapshots


func _restore_npc_runtime_states(raw: Variant) -> void:
	if not (raw is Dictionary):
		return
	var snapshots: Dictionary = raw
	for npc in _npcs:
		if npc == null or not npc.is_day_active():
			continue
		var snapshot: Variant = snapshots.get(str(npc.name), null)
		if snapshot is Dictionary:
			npc.restore_runtime_state(snapshot)


func _used_names() -> Array[String]:
	var names: Array[String] = []
	for item in _interactables:
		if item != null and item.used and not names.has(str(item.name)):
			names.append(str(item.name))
	for item in _day_items:
		if item != null and item.used and not names.has(str(item.name)):
			names.append(str(item.name))
	return names


func _find_item(item_name: String) -> UAInteractable:
	for item in _interactables:
		if item != null and item.name == item_name:
			return item
	for item in _day_items:
		if item != null and item.name == item_name:
			return item
	return null


func _load_game() -> bool:
	# UASaveFile.read() уже проверил структуру и нормализовал поля (день, счётчики, позицию).
	var data: Dictionary = UASaveFile.read()
	if data.is_empty():
		return false
	var state_data: Dictionary = data.get("state", {})
	_state.from_dict(state_data)
	_finished = false
	_choice_mode = ""
	_report_mode = ""
	_notes = _to_string_array(data.get("notes", []))
	_stage = int(data.get("stage", 0))
	_day = int(data.get("day", 1))
	_arrival_step = int(data.get("arrival_step", 3))
	_checked_boxes = int(data.get("checked", 0))
	_delivered_boxes = int(data.get("delivered", 0))
	_carrying = int(data.get("carrying", 0))
	_minutes = int(data.get("minutes", CLOCK_START_MINUTES))
	_clock_real = clampf(float(data.get("clock_real", 0.0)), 0.0, 7.999999)
	_idle_time = clampf(float(data.get("idle_time", 0.0)), 0.0, 44.999999)
	_autosave_time = 0.0
	# Сначала пересобираем объекты текущего дня, затем восстанавливаем их used/taken.
	# Иначе динамические предметы ещё не существуют и их состояние теряется.
	_restore_day_state()
	_restore_npc_runtime_states(data.get("npc_state", {}))
	for used_name in _to_string_array(data.get("used", [])):
		var used_item: UAInteractable = _find_item(used_name)
		if used_item != null:
			used_item.restore_used()
	for taken_name in _to_string_array(data.get("taken", [])):
		if _taken.has(taken_name):
			continue
		_taken.append(taken_name)
		var taken_item: UAInteractable = _find_item(taken_name)
		if taken_item != null:
			taken_item.set_hidden(true)
	for index in _delivered_boxes:
		_spawn_delivered_box()
	if _carrying > 0 and _player != null:
		_player.show_carried_box(true)
		_player.set_speed_scale(0.78)
	var pos_data: Variant = data.get("player", null)
	if pos_data is Array and (pos_data as Array).size() >= 2 and _player != null:
		var saved_pos: Vector2 = Vector2(float(pos_data[0]), float(pos_data[1]))
		_player.position = saved_pos
		_player.velocity = Vector2.ZERO
		if _camera != null:
			_camera.global_position = UAIso.to_screen(saved_pos)
			_camera.reset_smoothing()
	return true


## Выбор в стартовом меню: продолжить сохранённую смену или начать заново.
func _on_menu_choice(choice: String) -> void:
	_hud.hide_start_menu()
	var continued: bool = choice == "continue" and _load_game()
	if continued:
		_hud.show_toast("Смена продолжена: %s" % _clock_text())
	else:
		_reset_shift()
		_begin_arrival()
	if _player != null:
		_player.set_controls_enabled(true)
	_refresh_hud()


## Новая смена: сбросить прогресс, коробки, NPC, камеру и часы к началу дня.
func _reset_shift() -> void:
	_clear_save()
	_state.new_game()
	_notes.clear()
	_day = 1
	_day_data = StoryScript.day(1)
	_stage = 0
	_arrival_step = 0
	_checked_boxes = 0
	_delivered_boxes = 0
	_carrying = 0
	_taken.clear()
	_minutes = StoryScript.start_minutes(1)
	_deadline = int(_day_data.get("deadline", 19 * 60))
	_deadline_text = str(_day_data.get("deadline_text", "закрыть смену"))
	_late = false
	_clock_real = 0.0
	_idle_time = 0.0
	_autosave_time = 0.0
	_finished = false
	_report_mode = ""
	_last_bark_time = -100.0
	_cleanup_day_items()
	for box_visual in _delivered_visuals:
		if is_instance_valid(box_visual):
			box_visual.queue_free()
	_delivered_visuals.clear()
	for item in _interactables:
		if item != null and not (item is UANPC):
			item.reset_state()
	_apply_day_npcs()
	if _hud.is_report_open():
		_hud.hide_shift_report()
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	if _choice != null and _choice.is_open():
		_choice.close()
	if _dialogue_open:
		_close_dialogue()
	if _player != null:
		_player.position = L.PLAYER_START
		_player.velocity = Vector2.ZERO
		_player.show_carried_box(false)
		_player.set_speed_scale(1.0)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(L.PLAYER_START)
		_camera.reset_smoothing()
	_refresh_hud()


## Прибытие: Егор появляется у главного входа, сразу — VN-сцена с Мариной:
## собеседование, квитанция у стойки, проводы в архивную (катсцена), задача на смену.
func _begin_arrival() -> void:
	_arrival_step = 0
	_stage = 0
	_deadline = int(_day_data.get("deadline", 19 * 60))
	_deadline_text = str(_day_data.get("deadline_text", "закрыть смену"))
	_late = false
	_clock_real = 0.0
	if _arrival_marina == null:
		_arrival_marina = _find_item("Marina") as UANPC
	if _arrival_marina != null:
		_arrival_marina.hold_at(ARCHIVE_SPOT + Vector2(110.0, -40.0), "сверяет описи")
	if _player != null:
		_player.position = L.PLAYER_START
		_player.velocity = Vector2.ZERO
		_player.set_controls_enabled(false)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(L.PLAYER_START)
		_camera.reset_smoothing()
	_refresh_hud()
	_arrival_vn()


## Открывающая VN-сцена: вход → вестибюль (квитанция) → коридор → архивная.
func _arrival_vn() -> void:
	if _vn == null:
		_on_arrival_vn_done({})
		return
	_dialogue_open = true
	_dialogue_pages = ["Прибытие"]
	_dialogue_page = 0
	_dialogue_speaker = "Марина"
	_dialogue_portrait = "portrait_marina"
	_dialogue_after = Callable()
	var t: String = _time_short()
	var scene: Dictionary = {
		"bg": "entrance", "place": "Норинский муниципальный театр · главный вход", "time": t,
		"cast": ["marina"],
		"lines": [
			{"who": "marina", "emotion": "neutral", "text": "Егор Лавров? Я Марина Лебедева, архив. Садитесь. Дорогу нашли нормально?"},
			{"who": "egor", "emotion": "neutral", "text": "С третьего раза. Навигатор решил, что театр — это метафора."},
			{"who": "marina", "emotion": "soft", "text": "Тут многие так говорят."},
			{"who": "marina", "emotion": "neutral", "text": "Работа несложная, но внимательность нужна. Семь дней: сортировка и сверка коробок. Мы готовим архив к перемещению."},
			{"who": "egor", "emotion": "neutral", "text": "А почему так срочно?"},
			{"who": "marina", "emotion": "neutral", "text": "Срок перемещения уже назначен, а людей не хватает."},
			{"who": "egor", "emotion": "neutral", "text": "Я раньше с архивами не работал."},
			{"who": "marina", "emotion": "serious", "text": "Это не архивная должность. Есть список, есть коробка, есть маркировка. Не знаете, что за вещь — не угадываете, отмечаете как неустановленное.", "closeup": true},
			{"who": "egor", "emotion": "neutral", "text": "То есть за честное «не знаю» не выгонят?"},
			{"who": "marina", "emotion": "soft", "text": "За выдуманное «знаю» — могут."},
			{"who": "marina", "emotion": "neutral", "text": "Комната в служебной части: кровать, отопление, санузел на этаже. Еда по графику."},
			{"who": "egor", "emotion": "soft", "text": "Звучит лучше, чем моя нынешняя кухня."},
			{"who": "marina", "emotion": "neutral", "text": "Пойдёмте. Покажу, где вы будете работать."},
			{"bg": "lobby", "place": "Вестибюль · гардероб", "time": t},
			{"who": "egor", "emotion": "neutral", "text": "Я иду за ней. Пальто на вешалках, под лампой — стойка, на стойке бумага."},
			{"who": "marina", "emotion": "neutral", "text": "Вот. Это подтверждение ключа и комнаты, а не архива. Прочитайте и подпишите."},
			{"choice": [{"id": "sign", "text": "Прочитать и подписать"}, {"id": "ask", "text": "«А что именно я подписываю?»"}], "prompt": "Квитанция ROOM-KEY-23"},
			{"who": "marina", "emotion": "serious", "text": "Ключ от комнаты и место на семь дней. Про архив здесь ни слова. Всё, что вы примете по архиву, — отдельно."},
			{"who": "egor", "emotion": "neutral", "text": "Подписываю. ROOM-KEY-23: комната и ключ."},
			{"who": "marina", "emotion": "soft", "text": "Спасибо. Пойдёмте, провожу вас в архивную."},
			{"bg": "corridor", "place": "Служебный коридор", "time": t},
			{"who": "egor", "emotion": "neutral", "text": "Мы идём мимо закрытых дверей. Где-то капает вода, где-то гудит лампа. В конце коридора Марина открывает дверь."},
			{"bg": "archive", "place": "Архивная", "time": t},
			{"who": "egor", "emotion": "neutral", "text": "Комната маленькая. Стеллажи в три стены, стопки бумаг почти до потолка. Между ними — узкий проход и два стола."},
			{"who": "marina", "emotion": "neutral", "text": "Вот архивная. Тут описи, ведомости, коробки — всё, что уходит в муниципальное хранилище."},
			{"who": "marina", "emotion": "serious", "text": "Сверьте бирки трёх коробок — 12-B, 14-A и 16-C. Пломбы и лента у Павла в мастерской. Потом отнесите коробки в зону передачи в коридоре: оттуда их заберут первыми.", "closeup": true},
			{"who": "marina", "emotion": "soft", "text": "И сначала подпиши то, что точно видишь. Не расширяй фразу за автора."},
			{"who": "egor", "emotion": "neutral", "text": "Я остаюсь один среди коробок. Где-то в глубине театра звякает инструмент."},
		],
	}
	_vn.play(scene, _on_arrival_vn_done, _on_vn_action, _vn_profile)


func _on_arrival_vn_done(_result: Dictionary) -> void:
	_dialogue_open = false
	_dialogue_pages.clear()
	_dialogue_page = 0
	_finish_arrival_vn()


## Конец катсцены: Егор уже в архивной, Марина у стола, смена началась.
func _finish_arrival_vn() -> void:
	_arrival_step = 3
	_stage = 1
	_state.apply_effects(["person:marina"])
	_state.add_evidence("ROOM-KEY-23")
	_state.set_flag("room_key_signed", true)
	if _player != null:
		_player.position = ARCHIVE_SPOT
		_player.velocity = Vector2.ZERO
		_player.set_controls_enabled(true)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(ARCHIVE_SPOT)
		_camera.reset_smoothing()
	if _arrival_marina != null:
		_arrival_marina.resume_route()
	_apply_stage_activities()
	_refresh_hud()
	_save_game()


## Подпись занятия Марины по стадии смены (в мир не выводится — только для сценария/тестов).
func _apply_stage_activities() -> void:
	if _day != 1 or _arrival_marina == null:
		return
	if _stage >= 3:
		_arrival_marina.set_activity_override("закрывает смену")
	elif _stage >= 2:
		_arrival_marina.set_activity_override("готовит ведомость к передаче")
	else:
		_arrival_marina.set_activity_override("сверяет описи")


## После загрузки сохранения: Марина снова в архивной, стадия сохраняется.
func _restore_arrival_state() -> void:
	_arrival_marina = _find_item("Marina") as UANPC
	_arrival_step = 3
	if _arrival_marina != null:
		_arrival_marina.resume_route()
	_apply_stage_activities()



## Итоги закрыты: следующий день (или конец игры после финала).
func _on_report_closed() -> void:
	if _player != null:
		_player.set_controls_enabled(false)
	if _report_mode == "ending":
		_finish_game()
		return
	if _report_mode == "day" and _day < StoryScript.last_day():
		_advance_day_smooth()
		return
	_show_start_screen()


## Персонаж рядом что-то сказал — показываем реплику-тост, если не мешает диалогу.
func _on_npc_bark(text: String) -> void:
	if _hud == null or text == "":
		return
	if _dialogue_open or _hud.is_menu_open() or _hud.is_report_open():
		return
	if _time - _last_bark_time < 9.0:
		return
	_last_bark_time = _time
	_hud.show_toast(text)


## Тихий рабочий звук персонажа (стук, бумага, посуда) — слышно только рядом.
func _on_npc_work_sound(key: String) -> void:
	if _npc_sfx == null or key == "":
		return
	var stream: AudioStream = UAArt.audio(key)
	if stream == null:
		return
	_npc_sfx.stream = stream
	_npc_sfx.pitch_scale = 0.88 + fmod(_time * 0.37, 0.22)
	_npc_sfx.play()

## Заметки смены: то, что Егор понял сам, а не просто положил в папку улик.
func _collect_notes(target: UAInteractable, first_use: bool) -> String:
	if not first_use or _day != 1:
		return ""
	if target.name == "FolderDa07":
		return _add_note("Титул INV-CLOSE-28-A: в графе «планируемый последний хранитель» — моя фамилия.")
	if _state.has_evidence("ST-04-CARD") and _state.has_evidence("NOTICE-CANCEL-16") and not _state.has_flag("st04_notice_compared"):
		_state.set_flag("st04_notice_compared")
		_hud.show_toast("Заметка: карточка ST-04 сформулирована шире, чем заголовок уведомления.")
		return _add_note("Карточка ST-04: «спектакль не состоялся». Уведомление от 16 октября — только про публичную премьеру 24 октября.")
	return ""


func _add_note(text: String) -> String:
	if text == "" or _notes.has(text):
		return ""
	_notes.append(text)
	return text


## Бытовые события театра: живут отдельным модулем, говорят тостом и звуком.
func _build_ambience() -> void:
	var ambience: UAAmbience = AmbienceScript.new()
	ambience.name = "Ambience"
	ambience.rng_seed = 231223
	add_child(ambience)
	ambience.setup([
		Vector2(900.0, 1450.0),
		Vector2(1900.0, 330.0),
		Vector2(400.0, 2400.0),
		Vector2(900.0, 700.0),
	])
	ambience.announce.connect(_on_ambient_announce)
	ambience.sound_requested.connect(_play_sound)
	_ambience_events = ambience


func _on_ambient_announce(text: String) -> void:
	if _hud != null:
		_hud.show_toast(text)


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


func _advance_clock(minutes: int) -> void:
	_minutes = mini(_minutes + minutes, 23 * 60 + 50)
	if _hud != null:
		_hud.set_clock(_clock_text())
	_check_deadline()


## Идёт ли время в реальном времени (только пока игрок свободно ходит по театру).
func _clock_runs() -> bool:
	if _pause_open or (_menu != null and _menu.is_open()):
		return false
	if _player == null or not _player.controls_enabled():
		return false
	if _finished or _dialogue_open or _fading:
		return false
	if _vn != null and _vn.is_open():
		return false
	if _hud == null or _hud.is_report_open() or _hud.is_menu_open() or _hud.is_journal_open():
		return false
	if _choice != null and _choice.is_open():
		return false
	return true


## Срок дня: если время вышло, а дело не сделано — фиксируем опоздание.
func _check_deadline() -> void:
	if _deadline <= 0 or _late:
		return
	if _minutes < _deadline:
		return
	if _day_is_complete():
		return
	_late = true
	_state.set_flag("late_d%d" % _day, true)
	if _day == 2:
		_state.set_flag("late_da07", true)
	_hud.show_toast("Срок вышел: %s." % _deadline_text)
	_save_game()


func _deadline_hud_text() -> String:
	if _deadline <= 0 or _deadline_text == "":
		return ""
	if _late:
		return "срок вышел · %s" % _deadline_text
	return "до %02d:%02d · %s" % [int(_deadline / 60), _deadline % 60, _deadline_text]


func _clock_text() -> String:
	return "%s · %02d:%02d" % [StoryScript.date_label(_day), int(_minutes / 60), _minutes % 60]


func _refresh_hud() -> void:
	if _hud == null:
		return
	_hud.set_clock(_clock_text())
	if _hud.has_method("set_deadline"):
		_hud.set_deadline(_deadline_hud_text(), _late)
	_hud.set_journal(_journal_lines())


func _objective_text() -> String:
	if _day >= 2:
		if _finished:
			return "День завершён. Журнал — Tab."
		if _day_is_complete():
			return str(_day_data.get("finish_hint", "День можно завершить."))
		var base: String = str(_day_data.get("objective", ""))
		var total: int = _day_required_total()
		if total > 0:
			return "%s (%d/%d)" % [base, _day_required_done(), total]
		return base
	if _finished:
		return "Смена закрыта."
	if _stage == 0:
		return "Марина ждёт у входа."
	if _stage == 1:
		return "Сверьте бирки коробок 12-B, 14-A и 16-C (отмечено %d / %d). Пломбы и лента — у Павла в мастерской." % [_checked_boxes, OBJECTIVE_TOTAL]
	if _stage == 2:
		return "Перенесите отмеченные коробки в зону передачи в коридоре (отнесено %d / %d)." % [_delivered_boxes, OBJECTIVE_TOTAL]
	if not _state.has_flag("gushchin_transfer_log"):
		return "Отметьте сдачу коробок у Гущина на посту охраны."
	if not _state.has_flag("marina_ledger"):
		return "Марина закроет ведомость в архивной."
	return "Смена закрыта. Выход — через служебный тамбур."


func _journal_lines() -> Array[String]:
	var lines: Array[String] = []
	if _day == 1:
		lines.append("НОРИНСКИЙ МУНИЦИПАЛЬНЫЙ ТЕАТР · 23 ДЕКАБРЯ")
	else:
		lines.append("ДЕНЬ %d · %s · «%s»" % [_day, StoryScript.date_label(_day), StoryScript.title(_day)])
	lines.append("")
	lines.append("ЗАДАЧА: %s" % _objective_text())
	lines.append("ВРЕМЯ: %s" % _clock_text())
	if _deadline_hud_text() != "":
		lines.append("СРОК: %s" % _deadline_hud_text())
	var plan: Array[String] = _journal_plan_lines()
	if not plan.is_empty():
		lines.append("")
		lines.append("ПЛАН ДНЯ:")
		for plan_line in plan:
			lines.append(plan_line)
	lines.append("")
	lines.append("УЛИКИ (%d):" % _state.evidence.size())
	if _state.evidence.is_empty():
		lines.append("  — пока пусто")
	else:
		for id in _state.evidence:
			lines.append("  — %s" % id)
	lines.append("")
	lines.append("ЗАМЕТКИ (%d):" % _notes.size())
	if _notes.is_empty():
		lines.append("  — пока пусто: читайте папки и документы")
	else:
		for note in _notes:
			lines.append("  — %s" % note)
	lines.append("")
	lines.append("ЛЮДИ:")
	for person_line in _people_lines():
		lines.append(person_line)
	if _day >= 5:
		lines.append("")
		if _state.has_flag("hidden_room_found"):
			lines.append("СКРЫТАЯ КАССА: осмотрена — дубликаты регистра, копии актов, письмо Корнеева.")
		else:
			lines.append("СКРЫТАЯ КАССА: не осмотрена. В коридоре у стены архивной — старый стенд; нужны старый план (Елена) и ключ «касса» (Гущин).")
	lines.append("")
	lines.append("УПРАВЛЕНИЕ: WASD — идти · E — осмотреть · Tab — журнал · Esc — закрыть")
	lines.append(UAArt.report_line())
	return lines


## Чек-лист дня для журнала: что уже сделано, а что ещё нет (по данным UAStory).
func _journal_plan_lines() -> Array[String]:
	var out: Array[String] = []
	if _day < 2:
		return out
	var labels: Dictionary = _day_data.get("labels", {})
	for id in _to_string_array(_day_data.get("required", [])):
		var ev_done: bool = _state.has_evidence(id)
		out.append("  [%s] %s" % ["x" if ev_done else " ", str(labels.get(id, id))])
	for flag_name in _to_string_array(_day_data.get("required_flags", [])):
		var flag_done: bool = _state.has_flag(flag_name)
		out.append("  [%s] %s" % ["x" if flag_done else " ", str(labels.get(flag_name, flag_name))])
	return out

## Кто из театра уже знаком Егору, чем занят и чего добивается сегодня.
func _people_lines() -> Array[String]:
	var out: Array[String] = []
	for npc in _npcs:
		if npc == null or not npc.is_day_active():
			continue
		var id: String = npc.name.to_lower()
		if not _state.met_person(id):
			continue
		var activity: String = npc.current_activity()
		if activity == "":
			activity = "переходит"
		var goal_text: String = CastScript.goal(_day, id)
		var line: String = "  — %s: %s. Хочет: %s." % [npc.title, activity, goal_text]
		if CastScript.trustable(id):
			var tr: int = _state.trust_of(id, int(CastScript.base_trust(id)))
			line += " Доверие: %d/5." % tr
		out.append(line)
	if out.is_empty():
		out.append("  — сегодня в театре ещё никого из знакомых: поговорите с людьми")
	return out


# ---------- вспомогательное ----------



func _to_string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for entry in (value as Array):
			out.append(str(entry))
	return out

# ---------- дни 2–7: смена дня, NPC, документы, сцены ----------


## Начать день N (2–7): своя обстановка, NPC, документы, вступление и задача.
func _start_day(day_number: int) -> void:
	if _dialogue_open:
		_close_dialogue()
	if _hud.is_report_open():
		_hud.hide_shift_report()
	if _choice != null and _choice.is_open():
		_choice.close()
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	_cleanup_day_items()
	_day = clampi(day_number, 1, StoryScript.last_day())
	_day_data = StoryScript.day(_day)
	_stage = 0
	_arrival_step = 0
	_checked_boxes = 0
	_delivered_boxes = 0
	_carrying = 0
	_taken.clear()
	_minutes = StoryScript.start_minutes(_day)
	_deadline = int(_day_data.get("deadline", 0))
	_deadline_text = str(_day_data.get("deadline_text", ""))
	_late = false
	_clock_real = 0.0
	_idle_time = 0.0
	_autosave_time = 0.0
	_finished = false
	_report_mode = ""
	_last_bark_time = -100.0
	for box_visual in _delivered_visuals:
		if is_instance_valid(box_visual):
			box_visual.queue_free()
	_delivered_visuals.clear()
	for item in _interactables:
		if item != null:
			if item is UANPC:
				continue
			if _day > 1 and UAStory.DAY1_ITEMS.has(item.name):
				item.set_hidden(true)
			else:
				item.reset_state()
	_apply_day_npcs()
	_spawn_day_items()
	var spawn_pos: Vector2 = _day_data.get("spawn", L.PLAYER_START)
	if _player != null:
		_player.position = spawn_pos
		_player.velocity = Vector2.ZERO
		_player.show_carried_box(false)
		_player.set_speed_scale(1.0)
		_player.set_controls_enabled(true)
	if _camera != null:
		_camera.global_position = UAIso.to_screen(spawn_pos)
		_camera.reset_smoothing()
	_refresh_hud()
	var intro_scene: Dictionary = CinematicsScript.day_intro(_day, _state)
	if not intro_scene.is_empty():
		_play_vn_scene(intro_scene, _on_day_intro_finished)
	else:
		var intro: Array[String] = _to_string_array(_day_data.get("intro", []))
		if not intro.is_empty():
			_start_dialogue("", "", intro)
			_dialogue_after = _on_day_intro_finished
		else:
			_save_game()


## Новый день фиксируется после вступления. Если приложение закроется
## во время VN, сохранится предыдущий checkpoint и вступление не потеряется.
func _on_day_intro_finished(_result: Dictionary = {}) -> void:
	_save_game()


## Плавный переход к следующему дню (через затемнение).
func _advance_day_smooth() -> void:
	if _player != null:
		_player.set_controls_enabled(false)
	_fade_to_black(_do_advance_day)


func _do_advance_day() -> void:
	_start_day(mini(_day + 1, StoryScript.last_day()))
	_fade_from_black()


## Кто из персонажей работает в этот день; остальные скрываются целиком.
func _apply_day_npcs() -> void:
	var active: Array[String] = _to_string_array(_day_data.get("npcs", []))
	for npc in _npcs:
		if npc == null:
			continue
		var should_be_active: bool = active.has(npc.name)
		if npc.is_day_active() != should_be_active:
			npc.set_day_active(should_be_active)
		elif should_be_active:
			npc.reset_state()
	_apply_day_life()
	if _arrival_marina == null:
		_arrival_marina = _find_item("Marina") as UANPC
	if _day == 1 and _arrival_marina != null and _stage == 0:
		_arrival_marina.hold_at(MARINA_MEET_SPOT, "встречает Егора")
	_apply_day_placements()


## Живая жизнь персонажей: маршруты по комнате и короткие реплики на текущий день.
func _apply_day_life() -> void:
	for npc in _npcs:
		if npc == null:
			continue
		npc.route = CastScript.route_for(npc.name)
		npc.barks = CastScript.barks_for(_day, npc.name)
		if npc.is_day_active():
			npc.reset_state()


## Точечные «стойки» персонажей на день (Воронцов на площадке, Марина и Воронцов в фойе и т. п.).
func _apply_day_placements() -> void:
	var placements: Dictionary = _day_data.get("placements", {})
	for npc_name in placements.keys():
		var placed: UANPC = _find_item(str(npc_name)) as UANPC
		if placed == null or not placed.is_day_active():
			continue
		var spot: Dictionary = placements[npc_name]
		placed.hold_at(spot.get("pos", placed.position), str(spot.get("activity", "")))


## Создать объекты текущего дня (документы, сцены) поверх постоянных объектов театра.
func _spawn_day_items() -> void:
	_cleanup_day_items()
	for entry in _day_data.get("items", []):
		if not (entry is Dictionary):
			continue
		var required_evidence: String = str(entry.get("requires_evidence", ""))
		if required_evidence != "" and not _state.has_evidence(required_evidence):
			continue
		var requirements_met: bool = true
		for required_flag in _to_string_array(entry.get("requires_flags", [])):
			if not _state.has_flag(required_flag):
				requirements_met = false
				break
		if requirements_met:
			_spawn_day_item(entry)


func _spawn_day_item(entry: Dictionary) -> UAInteractable:
	var item: UAInteractable = InteractableScript.new()
	item.name = str(entry.get("name", "DayItem"))
	item.position = entry.get("pos", Vector2.ZERO)
	item.title = str(entry.get("title", "Документ"))
	item.hint = str(entry.get("hint", "осмотреть"))
	item.body_size = entry.get("size", Vector2(48.0, 40.0))
	item.body_color = entry.get("color", UAPalette.PAPER)
	item.side_color = entry.get("side", UAPalette.PAPER_DARK)
	item.art_slot = str(entry.get("art", "item_folder"))
	item.visual_mode = str(entry.get("mode", "flat"))
	item.visual_height = float(entry.get("height", 30.0))
	item.lift = float(entry.get("lift", 0.0))
	item.evidence_id = str(entry.get("evidence", ""))
	item.effects = _to_string_array(entry.get("effects", []))
	item.lines = _to_string_array(entry.get("lines", []))
	item.speaker = str(entry.get("speaker", ""))
	item.portrait_slot = str(entry.get("portrait", ""))
	item.marker_offset = float(entry.get("marker", 34.0))
	item.sound = str(entry.get("sound", "paper"))
	item.repeatable = bool(entry.get("repeatable", false))
	if item.evidence_id != "" and _state.has_evidence(item.evidence_id):
		item.used = true
	item.activated.connect(_on_item_activated)
	_physics.add_child(item)
	item.build_visual(_world)
	_day_items.append(item)
	return item


func _cleanup_day_items() -> void:
	for item in _day_items:
		if item != null and is_instance_valid(item):
			item.dispose()
	_day_items.clear()


## После загрузки сохранения: восстановить день (NPC, документы, точки сценария).
func _restore_day_state() -> void:
	_ensure_trust_defaults()
	_day_data = StoryScript.day(_day)
	_deadline = int(_day_data.get("deadline", 0))
	_deadline_text = str(_day_data.get("deadline_text", ""))
	_late = _state.has_flag("late_d%d" % _day)
	_cleanup_day_items()
	if _day > 1:
		for item in _interactables:
			if item != null and not (item is UANPC) and UAStory.DAY1_ITEMS.has(item.name):
				item.set_hidden(true)
	# Совместимость со старыми сохранениями: заявление об оспаривании считается поданным с 25-го,
	# иначе на дне 6 выписка из журнала версий была бы недоступна.
	if _day >= 6 and not _state.has_flag("statement_filed"):
		_state.set_flag("statement_filed", true)
	_apply_day_npcs()
	_spawn_day_items()
	if _day == 1:
		_restore_arrival_state()
	else:
		_apply_day_placements()


## Сколько условий дня выполнено (улики + флаги).
func _day_required_total() -> int:
	return _to_string_array(_day_data.get("required", [])).size() + _to_string_array(_day_data.get("required_flags", [])).size()


func _day_required_done() -> int:
	var done: int = 0
	for id in _to_string_array(_day_data.get("required", [])):
		if _state.has_evidence(id):
			done += 1
	for flag_name in _to_string_array(_day_data.get("required_flags", [])):
		if _state.has_flag(flag_name):
			done += 1
	return done


func _day_is_complete() -> bool:
	if _day < 2:
		# Смена закрыта: коробки отнесены, Гущин отметил сдачу, Марина закрыла ведомость.
		return _stage >= 3 and _state.has_flag("gushchin_transfer_log") and _state.has_flag("marina_ledger")
	return _day_required_done() >= _day_required_total()


## Сообщить один раз, что дело дня сделано (и обновить задачу).
func _check_day_complete() -> void:
	if _day < 2 or _finished:
		return
	if _day_is_complete() and not _state.has_flag("day_done_%d" % _day):
		_state.set_flag("day_done_%d" % _day, true)
		_hud.show_toast("Дело дня сделано. %s" % str(_day_data.get("finish_hint", "")))


## Реплика персонажа в конкретный день (по данным UAStory). true — обработано.
func _day_talk(target: UAInteractable) -> bool:
	if not (target is UANPC):
		return false
	if _day == 2 and _day2_action(target):
		return true
	var talks: Dictionary = _day_data.get("talks", {})
	if not talks.has(target.name):
		return false
	var talk: Dictionary = talks[target.name]
	var pages: Array[String] = _to_string_array(talk.get("pages", []))
	# Реплика может требовать улику (например, ключ «касса» — только после старого плана).
	var need: String = str(talk.get("requires_evidence", ""))
	var requirement_met: bool = need == "" or _state.has_evidence(need)
	for required_id in _to_string_array(talk.get("requires_all_evidence", [])):
		if not _state.has_evidence(required_id):
			requirement_met = false
	if not requirement_met:
		var hint_pages: Array[String] = _to_string_array(talk.get("requires_pages", []))
		if not hint_pages.is_empty():
			pages = hint_pages
	# Канонические дополнения по состоянию прохождения.
	if _day == 3 and target.name == "Alina" and str(_state.get_flag("rec_action", "")) == "alina":
		pages.append("Алина: «Копия у меня. Никуда не денется. Разбираться с ней я не буду — понадобится, отдашь».")
	if _day == 5 and target.name == "Marina" and requirement_met:
		pages.append("Марина: «Журнал сканирования, копия и запись выдачи — три взаимосвязанных элемента, а не три независимых источника. Вынут один лист — остальные это покажут».")
	if _day == 6 and target.name == "Vorontsov" and _recording_can_be_cited():
		pages.append("Воронцов: «Разговор — не документ. Там про пакеты и про плановую строку. Кто снимал — я не знаю».")
	if _day == 6 and target.name == "Vorontsov" and _state.has_flag("marina_saw_recording") and not _recording_can_be_cited():
		pages.append("Воронцов: «Марина говорила, вы что-то записывали. Не советую ссылаться на запись, которой у вас нет».")
	if _day == 4 and target.name == "Pavel" and _state.has_flag("pavel_saw_recording"):
		pages.insert(0, "Павел: «Ты в тот вечер что-то показывал. Я не разобрал, а переспрашивать не стал».")
	var talk_key: String = "talked_%d_%s" % [_day, target.name]
	_state.set_flag(talk_key, true)
	_state.apply_effects(["person:" + target.name.to_lower()])
	_state.apply_effects(_to_string_array(talk.get("effects", [])))
	if requirement_met:
		var ev: String = str(talk.get("evidence", ""))
		if ev != "" and _state.add_evidence(ev):
			pages.append("В журнал улик добавлено: %s" % ev)
		for extra_ev in _to_string_array(talk.get("also_evidence", [])):
			if _state.add_evidence(extra_ev):
				pages.append("В журнал улик добавлено: %s" % extra_ev)
		var note: String = str(talk.get("note", ""))
		if note != "":
			var added: String = _add_note(note)
			if added != "":
				pages.append(added)
	var special_key: String = "talk_scene_%d_%s" % [_day, target.name]
	var special_scene: Dictionary = {}
	if requirement_met and not _state.has_flag(special_key) and not _finished:
		special_scene = DialoguesScript.talk_scene(_day, target.name, _state)
	_play_sound(target.sound)
	if not special_scene.is_empty():
		_state.set_flag(special_key, true)
		_play_vn_scene(special_scene, _after_special_talk)
		return true
	_start_dialogue(target.speaker, target.portrait_slot, pages)
	if _day == 5 and target.name == "Elena" and not _state.has_flag("elena_postcard_asked") and not _state.has_flag("elena_trust") and not _state.has_flag("elena_offended"):
		_dialogue_after = _start_elena_postcard_choice
	_check_day_complete()
	_refresh_hud()
	_save_game()
	return true


## После ветвящегося разговора: проверить полноту дня, обновить HUD и сохраниться.
func _after_special_talk(_result: Dictionary) -> void:
	_check_day_complete()
	_refresh_hud()
	_save_game()


## Выход из театра в дни 2–6: день 2 — погоня, остальные — конец дня.
func _on_exit_door() -> void:
	if _day == 2:
		if not _day_is_complete():
			_start_dialogue("", "", [str(_day_data.get("exit_hint", "Сначала закончите дела дня."))])
			return
		# Игрок уже прошёл погоню и вышел в меню посреди финальной сцены:
		# не заставляем выбирать направление заново — доигрываем пробуждение.
		if _state.has_flag("chase_done"):
			_play_vn_scene(CinematicsScript.chase_scene(str(_state.get_flag("chase_choice", "guard"))), _after_chase_vn)
			return
		_start_chase()
		return
	if _day == 7:
		_start_dialogue("", "", [str(_day_data.get("exit_hint", "Пока не решите, что с папкой, уходить рано."))])
		return
	if not _day_is_complete():
		_start_dialogue("", "", [str(_day_data.get("exit_hint", "День ещё не закончен."))])
		return
	_play_sound("door")
	_finish_day_with_outro()


## Уход из театра в дни 3–6: сначала вечерний крючок (VN), потом итоги дня.
func _finish_day_with_outro() -> void:
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	if _player != null:
		_player.set_controls_enabled(false)
	var scene: Dictionary = CinematicsScript.day_outro(_day, _state)
	if scene.is_empty():
		_end_day()
	else:
		_play_vn_scene(scene, _after_day_outro)


func _after_day_outro(_result: Dictionary) -> void:
	_end_day()


## День 2: дверь административной комнаты — запись разговора Воронцова и Чистова.
func _on_admin_door(target: UAInteractable) -> void:
	if not _state.has_flag("admin_key"):
		_start_dialogue("", "", ["Дверь административной заперта. Ключ — у Гущина на посту охраны."])
		return
	_vn_bg_override = "office"
	_vn_place_override = "Административная"
	if _state.has_flag("recording_made"):
		if not _state.has_flag("rec_action"):
			_start_dialogue("", "", ["Запись всё ещё у меня. Пора решить, что с ней делать."])
			_dialogue_after = _start_rec_action_choice
		else:
			_start_dialogue("", "", ["За дверью тихо. Разговор уже записан."])
		return
	_state.set_flag("recording_made", true)
	_state.add_evidence("REC-24")
	_save_game()
	_play_sound("door")
	_play_vn_scene(CinematicsScript.recording_scene(), _after_recording_vn)


## После записи: решение, что делать с файлом.
func _after_recording_vn(_result: Dictionary) -> void:
	_check_day_complete()
	_refresh_hud()
	_start_rec_action_choice()


## Дни 5–6: старый стенд в коридоре — бывшая кассовая комната (нужны план и ключ).
func _on_hidden_stand(target: UAInteractable) -> void:
	if _state.has_flag("hidden_room_found"):
		_start_dialogue("", "", ["Касса уже осмотрена. Всё — в журнале."])
		return
	if _state.has_evidence("OLD-PLAN") and _state.has_evidence("CASH-KEY"):
		_state.set_flag("hidden_room_found", true)
		_state.add_evidence("HIDDEN-ROOM")
		_state.add_evidence("FIN-COPIES")
		_add_note("За стендом объявлений — бывшая кассовая комната: дубликаты финансового регистра, копии ремонтных актов, ранняя версия ведомости и письмо Корнеева.")
		_play_sound("door")
		_play_vn_scene(CinematicsScript.hidden_room_scene(), _after_hidden_room)
		return
	_play_sound("paper")
	_start_dialogue("", "", [
		"Старый стенд. Крепёж не сходится с ремонтными отметками — за ним стена другой глубины.",
		"Нужен старый план и ключ «касса».",
	])
	_refresh_hud()


func _after_hidden_room(_result: Dictionary) -> void:
	_check_day_complete()
	_refresh_hud()
	_save_game()


## День 7: итоговая папка — последняя подпись (v3.7), состав папки и выбор финала.
func _on_final_folder() -> void:
	if not (_state.has_evidence("MARINA-LAST") and _state.has_evidence("VORONTSOV-LAST")):
		_start_dialogue("", "", ["Сначала Марина и Воронцов. Их последние слова — тоже часть сводки."])
		return
	if not _state.has_flag("last_signature_seen"):
		_play_last_signature_scene()
		return
	if _player != null:
		_player.set_controls_enabled(false)
	_start_folder_privacy_choice()


## 7.3 «Последняя подпись» (v3.7): Воронцов приносит письмо сотрудников и оставляет ручку.
func _play_last_signature_scene() -> void:
	if _player != null:
		_player.set_controls_enabled(false)
	_state.apply_effects(["person:vorontsov"])
	_dialogue_open = true
	_dialogue_pages = ["Последняя подпись"]
	_dialogue_page = 0
	_dialogue_speaker = "Воронцов"
	_dialogue_portrait = "portrait_vorontsov"
	_dialogue_after = Callable()
	var scene: Dictionary = {
		"bg": "storage", "place": "Приёмная временного хранения", "time": _time_short(),
		"cast": ["vorontsov"],
		"lines": [
			{"who": "vorontsov", "emotion": "neutral", "text": "Вы уже получили расчёт?"},
			{"who": "egor", "emotion": "neutral", "text": "Ещё нет."},
			{"who": "vorontsov", "emotion": "neutral", "text": "Получите. Работа сделана. Осталась одна строка."},
			{"who": "egor", "emotion": "neutral", "text": "В которой меня нет."},
			{"who": "vorontsov", "emotion": "neutral", "text": "В которой вы есть. Это не одно и то же."},
			{"who": "egor", "emotion": "neutral", "text": "Я не подписывал полный комплект."},
			{"who": "vorontsov", "emotion": "soft", "text": "Я знаю. Это указано в вашем заявлении. Я его читал."},
			{"who": "egor", "emotion": "neutral", "text": "И всё равно пришли с ведомостью."},
			{"who": "vorontsov", "emotion": "neutral", "text": "Я пришёл закрыть смену. Как вы пришли закрыть свою."},
			{"who": "vorontsov", "emotion": "neutral", "text": "Вот. Не моё. Ваши.", "closeup": true},
			{"who": "egor", "emotion": "neutral", "text": "Что это?"},
			{"who": "vorontsov", "emotion": "neutral", "text": "Марина, Тамара, Павел, Гущин. Просят закончить передачу в срок. Они не пишут, что вы виноваты. Они пишут, что устали и ждут расчёт."},
			{"who": "egor", "emotion": "neutral", "text": "Они знают, что в архиве нет двух приложений?"},
			{"who": "vorontsov", "emotion": "serious", "text": "Они знают, что без подписи не получат денег. Это единственное, что они знают."},
			{"who": "egor", "emotion": "serious", "text": "Вы им так и сказали?"},
			{"who": "vorontsov", "emotion": "neutral", "text": "Я сказал, что будет проверка. Вы будете проверять. Они будут ждать."},
			{"who": "vorontsov", "emotion": "soft", "text": "Вы хотите быть правым. Я понимаю. Но правым быть неудобно.", "closeup": true},
			{"who": "egor", "emotion": "neutral", "text": "А вам?"},
			{"who": "vorontsov", "emotion": "neutral", "text": "А я не хочу быть правым. Я хочу, чтобы эта неделя закончилась."},
			{"who": "egor", "emotion": "neutral", "text": "И чтобы моя подпись была на бумаге."},
			{"who": "vorontsov", "emotion": "neutral", "text": "Чтобы ваша подпись была на бумаге. Я не буду вас уговаривать. Я просто оставлю вам ручку."},
			{"who": "vorontsov", "emotion": "soft", "text": "Вам девятнадцать лет. Вы не обязаны быть один за всех.", "closeup": true},
			{"who": "egor", "emotion": "neutral", "text": "Дверь закрывается. На столе — два листа и ручка. За окном — морозный туман. Где-то далеко, в пустом зале, горит рабочая лампа."},
		],
	}
	_vn.play(scene, _on_last_signature_done, _on_vn_action, _vn_profile)


func _on_last_signature_done(_result: Dictionary) -> void:
	_dialogue_open = false
	_dialogue_pages.clear()
	_state.set_flag("last_signature_seen", true)
	_state.add_evidence("LETTER-STAFF")
	_add_note("Письмо сотрудников: Марина, Тамара, Павел, Гущин просят закончить передачу в срок и выплатить расчёт.")
	_restore_player_controls()
	_check_day_complete()
	_save_game()
	_refresh_hud()


## ST04-07 «Дом на краю. Второй акт» — режиссёрский экземпляр в реквизитной (дни 5–6).
func _on_play_manuscript(target: UAInteractable) -> void:
	target.mark_used()
	_play_sound("paper")
	_state.add_evidence("ST04-07")
	_add_note("ST04-07: «Дом на краю. Второй акт. Режиссёрский экземпляр». Второй акт так и не сыграли.")
	_vn_bg_override = "stage"
	_vn_place_override = "Реквизитная"
	_start_dialogue("", "", [
		"Папка с надписью от руки: «Дом на краю. Второй акт. Режиссёрский экземпляр, 19 октября 2026».",
		"Дом. Утро. На столе — бумага, ключ, остывшая чашка.",
		"Мать. Ты подписал?",
		"Сын. Я не знал, что там.",
		"Мать. Ты не читал.",
		"Сын. Ты не дала.",
		"Мать. Я дала.",
		"Сын. Ты дала. А я не читал.",
		"Мать. Теперь?",
		"Сын. Теперь прочитал.",
		"Мать. И что там?",
		"Сын. Что мы уже ушли.",
		"Мать. А дом?",
		"Сын. А дом остался.",
		"Мать. А мы?",
		"Сын. А мы будем жить.",
		"Свет. Занавес.",
		"Второй акт так и не сыграли. Экземпляр пролежал в реквизитной всю неделю.",
		"В журнал улик добавлено: ST04-07.",
	])
	_check_day_complete()
	_save_game()
	_refresh_hud()

# ---------- выборы, погоня, Елена, финалы, затемнение ----------


func _build_choice() -> void:
	var choice: UAChoice = ChoiceScript.new()
	choice.name = "Choice"
	add_child(choice)
	_choice = choice
	_choice.chosen.connect(_on_choice_chosen)


func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FadeLayer"
	layer.layer = 25
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = UAPalette.VOID
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fade_to_black(next: Callable) -> void:
	if _fade_rect == null:
		next.call()
		return
	_fading = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", 1.0, 0.7)
	tween.tween_callback(next)


func _fade_from_black() -> void:
	if _fade_rect == null:
		_fading = false
		return
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func() -> void:
		_fading = false
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


## Единый обработчик выбора из панели UAChoice.
func _on_choice_chosen(option_id: String) -> void:
	var mode: String = _choice_mode
	_choice_mode = ""
	match mode:
		"rec_action":
			_apply_rec_action(option_id)
		"chase":
			_start_chase_cutscene(option_id)
		"elena":
			if option_id == "gentle":
				_elena_postcard_gentle()
			else:
				_elena_postcard_harsh()
		"da07r":
			_apply_da07r_choice(option_id)
		"vetrov_request":
			_apply_vetrov_request(option_id)
		"nikita_contact":
			_apply_nikita_contact(option_id)
		"folder_privacy":
			_apply_folder_privacy(option_id)
		"folder_recording":
			_apply_folder_recording(option_id)
		"ending":
			if option_id == "SECRET":
				_start_secret_coda()
			else:
				_show_ending(option_id)


## Что Егор сделал с записью (день 2, сцена 2.3).
func _start_rec_action_choice() -> void:
	_choice_mode = "rec_action"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("ЧТО ДЕЛАТЬ С ЗАПИСЬЮ?", "За дверью говорили Воронцов и Чистов. В записи есть моё имя. Телефон может исчезнуть — как и всё остальное.", [
		{"id": "keep", "text": "Оставить у себя"},
		{"id": "alina", "text": "Отправить Алине"},
		{"id": "marina", "text": "Показать Марине"},
		{"id": "pavel", "text": "Показать Павлу"},
		{"id": "notes", "text": "Записать на бумаге"},
	])


func _apply_rec_action(option_id: String) -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("rec_action", option_id)
	var text: String = ""
	match option_id:
		"keep":
			text = "Запись остаётся в телефоне. Пока — единственная копия."
		"alina":
			text = "Отправил Алине. Она ответила: «Получила. Разбираться не буду, но сохраню»."
			_state.set_flag("alina_copy", true)
		"marina":
			text = "Показал Марине. Она посмотрела молча и попросила дальше не пересылать."
			_state.set_flag("marina_saw_recording", true)
		"pavel":
			text = "Показал Павлу. Он свернул разговор, как только услышал про ремонтные акты."
			_state.set_flag("pavel_saw_recording", true)
		"notes":
			text = "Переписал на бумагу: Воронцов, Чистов, 2,46 млн внутри 3,6 млн, новая редакция — 02, 03, 04, 07."
			_add_note("Бумажные заметки после записи: Воронцов, Чистов; 2,46 млн внутри 3,6 млн; в новой редакции — приложения 02, 03, 04, 07.")
	_start_dialogue("", "", [text])
	_check_day_complete()
	_save_game()
	_refresh_hud()


## Можно ли ссылаться на запись/заметки при разговоре с Воронцовым (день 6).
func _recording_can_be_cited() -> bool:
	var action: String = str(_state.get_flag("rec_action", ""))
	return action == "alina" or action == "notes"


## День 2: единственная большая погоня — выбор направления и укрытия.
func _start_chase() -> void:
	_choice_mode = "chase"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("СЛУЖЕБНЫЙ ДВОР", "Туман. Я вышел через служебный двор. Сзади идут двое, лица не разглядеть.", [
		{"id": "guard", "text": "К посту охраны"},
		{"id": "lamp", "text": "В освещённый тамбур"},
		{"id": "yard", "text": "Через двор к воротам"},
	])


func _start_chase_cutscene(option_id: String) -> void:
	_state.set_flag("chase_choice", option_id)
	if _player != null:
		_player.set_controls_enabled(false)
	_fade_to_black(_chase_blackout)


## Экран обрывается до контакта; затем — погоня в тумане и пробуждение у тамбура.
func _chase_blackout() -> void:
	_state.add_evidence("INCIDENT-24")
	_state.set_flag("chase_done", true)
	_state.set_flag("phone_lost", true)
	var nadya: UANPC = _find_item("Nadezhda") as UANPC
	var gushchin: UANPC = _find_item("Gushchin") as UANPC
	if nadya != null and nadya.is_day_active():
		nadya.hold_at(NADEZHDA_WAKE, "нашла Егора у тамбура")
	if gushchin != null and gushchin.is_day_active():
		gushchin.hold_at(GUSHCHIN_WAKE, "вызывает помощь")
	if _player != null:
		_player.position = WAKE_SPOT
		_player.velocity = Vector2.ZERO
		_player.show_carried_box(false)
		_player.set_speed_scale(1.0)
		if _camera != null:
			_camera.global_position = UAIso.to_screen(_player.position)
			_camera.reset_smoothing()
	_fade_from_black()
	_play_vn_scene(CinematicsScript.chase_scene(str(_state.get_flag("chase_choice", "guard"))), _after_chase_vn)


func _after_chase_vn(_result: Dictionary) -> void:
	_end_day()


## День 5: после разговора с Еленой — мягкий вопрос об открытке или требование адреса.
func _start_elena_postcard_choice() -> void:
	if _state.has_flag("elena_postcard_asked") or _state.has_flag("elena_trust") or _state.has_flag("elena_offended"):
		return
	_state.set_flag("elena_postcard_asked", true)
	_choice_mode = "elena"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("ЕЛЕНА И КОРНЕЕВ", "Елена убирает папку: «Он просил не передавать контакты. Я не собираюсь это нарушать».", [
		{"id": "gentle", "text": "«Я не прошу адрес. Скажите только: он тогда был жив?»"},
		{"id": "harsh", "text": "«Мне нужен его адрес. Это для проверки»."},
	])


func _elena_postcard_gentle() -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("elena_trust", true)
	_state.add_evidence("KORNEEV-POST-0211")
	_play_sound("paper")
	_start_dialogue("Елена", "portrait_elena", [
		"Егор: «Вы после его ухода хоть что-нибудь о нём слышали?» — Елена: «Почему спрашиваешь?» — Егор: «Не адрес. Я не собираюсь его искать. Просто хочу понять: он тогда был жив?»",
		"Елена: «Он просил не передавать его контакты. И я не собираюсь это нарушать». — Егор: «Я не прошу контакты».",
		"Елена молчит. Достаёт из личной папки открытку и конверт. На конверте — штемпель 02.11.2026, обратного адреса нет. Остальные отметки она закрывает пальцами.",
		"Елена: «Это пришло после того, как он ушёл. Почерк его. И он упомянул вещь, о которой знали только мы двое. Я не могу доказать тебе, где он теперь. Но тогда он был жив».",
		"Егор: «Почему вы никому не сказали?» — Елена: «Потому что он попросил не говорить. И потому что впервые за долгое время кто-то попросил меня не решать за него, что ему нужно».",
		"Егор: «Можно я запишу дату и то, что вы подтвердили? Без адреса». — Елена: «Дату — да. Саму открытку не фотографируй».",
		"В журнал: KORNEEV-POST-0211.",
	])
	_refresh_hud()
	_save_game()


func _elena_postcard_harsh() -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("elena_offended", true)
	_start_dialogue("Елена", "portrait_elena", [
		"Елена: «Я не собираюсь это нарушать». Она убирает папку.",
		"Больше она о Корнееве не говорит. Адреса у меня нет.",
	])
	_refresh_hud()
	_save_game()


## Секретный финал «Второй акт» (v3.7): старый секрет + найденная пьеса ST04-07 + свидетели не раскрыты.
func _secret_available() -> bool:
	if not (_state.has_flag("hidden_room_found") and _state.has_evidence("FIN-COPIES") and _state.has_evidence("KORNEEV-POST-0211") and _state.has_evidence("NIKITA-ALIVE") and _state.has_flag("elena_trust")):
		return false
	if not _state.has_evidence("ST04-07"):
		return false
	if str(_state.get_flag("folder_privacy", "open")) == "open":
		return false
	return true


## Финальный выбор (v3.7): не «какой отчёт», а «что подписать».
func _ending_options() -> Array:
	var options: Array = [
		{"id": "A", "text": "A · Заявить о преследовании, оспорить подпись и указать расхождения"},
	]
	# Вариант B обещает отдельные свидетельства с сокращёнными именами.
	# Он доступен только если игрок уже выбрал обезличенную папку с показаниями.
	if str(_state.get_flag("folder_privacy", "open")) == "redacted":
		options.append({"id": "B", "text": "B · Подписать с сокращёнными именами — свидетели говорят отдельно"})
	options.append({"id": "C", "text": "C · Подписать лист несогласия и потребовать снять своё имя"})
	options.append({"id": "D", "text": "D · Не подписывать ничего. Уйти"})
	options.append({"id": "E", "text": "E · Подписать DA-07-R (5 страниц; без приложений 05 и 06)"})
	if _secret_available():
		options.append({"id": "SECRET", "text": "Второй акт — прочитать пьесу «Дом на краю»"})
	return options


func _ending_choice_prompt() -> String:
	var prompt := "На столе — два листа и ручка. Папка собрана. Осталось решить, что подписать или от какой подписи отказаться."
	prompt += "\n\nDA-07-R — сокращённая редакция из пяти страниц. В ней отсутствуют приложения 05 (журнал доступа) и 06 (письмо Корнеева). Подпись подтвердит именно эту редакцию и не вернёт исключённые материалы."
	var dispute := str(_state.get_flag("da07r_dispute", ""))
	if dispute == "dispute":
		prompt += " Ранее поданное возражение останется в деле рядом с подписью; подпись сама по себе его не отменяет."
	elif dispute == "accept":
		prompt += " Ранее ты решил не оспаривать редакцию; отдельного возражения в деле нет."
	else:
		prompt += " Отдельное возражение на эту редакцию в деле пока не зарегистрировано."
	return prompt


## День 1: сообщение Алине (сцена 1.5 — «стеллаж, который переживёт нас обоих»).
func _day1_phone() -> void:
	_state.apply_effects(["person:alina"])
	_play_sound("blip")
	_state.set_flag("alina_wrote", true)
	_start_dialogue("", "", [
		"Алина: «Ну что, добрался?»",
		"Егор: «Добрался. Тут тепло, коробки пахнут пылью»",
		"Алина: «Помнишь, какой стеллаж оставляем?»",
		"Егор: «Тот, который переживёт нас обоих»",
		"Алина: «Смешно. Второго числа машина, не забудь»",
	])
	_save_game()
	_refresh_hud()


## День 1: осмысленные действия NPC — Павел (пломбы), Гущин (журнал), Марина (ведомость),
## Тамара (обед), Воронцов (4.4). true — реплика обработана.
func _day1_special_talk(target: UAInteractable) -> bool:
	if not (target is UANPC):
		return false
	var npc: UANPC = target as UANPC
	var flag_name: String = ""
	var pages: Array[String] = []
	match npc.name:
		"Pavel":
			if not _state.has_flag("pavel_tape"):
				flag_name = "pavel_tape"
				pages = [
					"Павел: «Коробки в архивной? Пломбы и лента у меня. Держи».",
					"Егор: «Спасибо. А куда их потом?» — Павел: «В зону передачи в коридоре. И к Гущину: он отметит сдачу в журнале».",
				]
			else:
				pages = ["Павел: «Лента у тебя. Коробки — в зону, потом к Гущину»."]
		"Marina":
			if _state.has_flag("marina_ledger"):
				pages = ["Марина: «Ведомость закрыта. Идите, вас ждут дома»."]
			elif _stage >= 3 and _state.has_flag("gushchin_transfer_log"):
				flag_name = "marina_ledger"
				_add_note("Ведомость смены закрыта Мариной: три коробки приняты.")
				pages = [
					"Егор: «Коробки в зоне. Гущин отметил сдачу в журнале».",
					"Марина: «Вижу. Тогда закрываю ведомость: принято, три коробки, претензий нет».",
					"Марина: «Смена закрыта. Завтра приходите к девяти — проверите DA-07».",
				]
			elif _stage >= 3:
				pages = ["Марина: «Сначала Гущин отметит сдачу в журнале. Без его отметки я ведомость не закрою»."]
			elif _state.has_evidence("INV-CLOSE-28-A") and not _state.has_flag("d1_marina_forma"):
				flag_name = "d1_marina_forma"
				pages = [
					"Егор: «Марина, в титуле DA-07 уже стоит моя фамилия. Это нормально?»",
					"Марина: «Формы иногда готовят заранее. Я думала, ты это видел». — Егор: «А поле оставить пустым до проверки?» — Марина: «Лучше пустым. Подписывай только то, что проверил».",
				]
			else:
				return false
		"Gushchin":
			if _stage >= 3 and not _state.has_flag("gushchin_transfer_log"):
				flag_name = "gushchin_transfer_log"
				_add_note("Гущин отметил сдачу трёх коробок в журнале поста.")
				pages = [
					"Егор: «Коробки в зоне передачи. Три штуки».",
					"Гущин: «Тогда я в журнал: принято. Три коробки, время — сейчас».",
					"Гущин: «Всё, отметил. Теперь Марина закроет ведомость. И расписание автобуса возьми — в мороз рейсы отменяют».",
				]
			elif _stage >= 3 and _state.has_flag("gushchin_transfer_log"):
				pages = ["Гущин: «Отметил уже. Иди к Марине, она ведомость закроет»."]
			else:
				pages = ["Гущин: «Сдашь коробки — заходи, отмечу в журнале. А пока нечего»."]
		"Tamara":
			if not _state.has_flag("lunch"):
				flag_name = "lunch"
				pages = [
					"Тамара Петровна: «Садись, поешь. С утра не евши».",
					"Тамара Петровна: «Чай где подешевле — в сельпо на углу, а не в ларьке у остановки. И еду в холодильнике оставлять можно, только подпиши».",
					"Тамара Петровна: «На автобусе далеко не уедешь. Гущин тебе расписание покажет».",
				]
			else:
				pages = ["Тамара Петровна: «Поел — и хорошо. Работай, я тебя не держу»."]
		"Vorontsov":
			if not _state.has_evidence("INV-CLOSE-28-A") or _state.has_flag("d1_vorontsov_da07"):
				return false
			flag_name = "d1_vorontsov_da07"
			pages = [
				"Егор: «Я ещё не принимал коробку. Почему моя фамилия уже здесь?» — Воронцов: «Это плановая строка. Пока без подтверждения».",
				"Егор: «Тогда почему „последний ответственный“, а не просто исполнитель?» — Воронцов: «Потому что к моменту передачи кто-то должен подтвердить комплектность. Вы будете сверять, а не принимать чужую работу на веру».",
				"Егор: «Звучит как повышение без повышения зарплаты». — Воронцов: «Пока это просто строка. Подписывать будете только то, что действительно проверили».",
			]
		_:
			return false
	if flag_name != "":
		_state.set_flag(flag_name, true)
	_state.apply_effects(["person:" + npc.name.to_lower()])
	_play_sound(npc.sound)
	_start_dialogue(npc.speaker, npc.portrait_slot, pages)
	_check_deadline()
	_save_game()
	_refresh_hud()
	return true


## День 2: действия NPC — ключ от административной (Гущин), свидетельство Надежды, свет (Павел), обед (Тамара).
func _day2_action(target: UAInteractable) -> bool:
	if not (target is UANPC):
		return false
	var npc: UANPC = target as UANPC
	var pages: Array[String] = []
	var flag_name: String = ""
	var evidence_id: String = ""
	match npc.name:
		"Gushchin":
			if not _state.has_flag("admin_key"):
				flag_name = "admin_key"
				pages = [
					"Егор: «В административной никого нет, а дверь заперта. Ключ у вас?»",
					"Гущин: «У меня. Держи, только верни, когда закончишь: я за него отвечаю». — Егор: «Верну». — Гущин: «И не шуми там. У них разговор».",
				]
			else:
				pages = ["Гущин: «Ключ у тебя. Верни, как закончишь. И не шуми: у них разговор»."]
		"Nadezhda":
			if not _state.has_evidence("NADEZHDA-WITNESS"):
				evidence_id = "NADEZHDA-WITNESS"
				pages = [
					"Егор: «Вы тут мыли, когда из административной выходили?»",
					"Надежда Григорьевна: «Да я прибиралась. Около половины второго Чистов выходил, торопился. А что?»",
					"Егор: «Просто спросил. Спасибо». — Надежда Григорьевна: «Ты это, не лезь, куда не надо. Я тебе ничего не говорила».",
				]
			else:
				pages = ["Надежда Григорьевна: «Я тебе ничего не говорила. И не спрашивай больше»."]
		"Pavel":
			if not _state.has_flag("pavel_light"):
				flag_name = "pavel_light"
				pages = [
					"Егор: «Павел, в коридоре у административной темно. Лампы не горят».",
					"Павел: «Лампу я менял. Сейчас посмотрю, в чём дело».",
					"Павел: «Готово. Проводка старая, а свет нужен. У Воронцова в кабинете тоже бы проверить, да некогда».",
				]
			else:
				pages = ["Павел: «Свет в коридоре горит. Всё, что мог, я сделал»."]
		"Tamara":
			if not _state.has_flag("d2_lunch"):
				flag_name = "d2_lunch"
				pages = [
					"Тамара Петровна: «Опять не евши? Садись. Борщ ещё тёплый».",
					"Тамара Петровна: «И не вздумай до обеда больше ничего не есть. В мороз на одном чае далеко не уедешь».",
				]
			else:
				pages = ["Тамара Петровна: «Поел — и хорошо. Иди работай»."]
		_:
			return false
	if flag_name != "":
		_state.set_flag(flag_name, true)
	if evidence_id != "":
		_state.add_evidence(evidence_id)
		pages.append("В журнал улик добавлено: %s" % evidence_id)
	_state.apply_effects(["person:" + npc.name.to_lower()])
	_play_sound(npc.sound)
	_start_dialogue(npc.speaker, npc.portrait_slot, pages)
	_check_day_complete()
	_check_deadline()
	_save_game()
	_refresh_hud()
	return true

## День 5: необязательный запрос независимому специалисту Илье Ветрову.
func _on_vetrov_request() -> void:
	if _state.has_flag("vetrov_request_decided"):
		if _state.has_flag("vetrov_request_sent"):
			_start_dialogue("", "", ["Запрос Ветрову уже отправлен. Ответ может прийти завтра."])
		else:
			_start_dialogue("", "", ["Я решил не обращаться к Ветрову. Одного имени в журнале доступа недостаточно, чтобы втягивать его в эту историю."])
		return
	_choice_mode = "vetrov_request"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("ОБРАЩАТЬСЯ К ВЕТРОВУ?", "В журнале доступа есть официальный адрес внешнего специалиста. Можно попросить его подтвердить только собственный осмотр 19 октября. Ответ не обязателен для завершения смены.", [
		{"id": "send", "text": "Отправить короткий запрос"},
		{"id": "skip", "text": "Не обращаться"},
	])


func _apply_vetrov_request(option_id: String) -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("vetrov_request_decided", true)
	if option_id == "send":
		_state.set_flag("vetrov_request_sent", true)
		_start_dialogue("", "", ["Отправляю короткий запрос по официальному адресу. Спрашиваю только о том, что Ветров лично видел 19 октября."])
	else:
		_start_dialogue("", "", ["Не отправляю запрос. Имени в журнале доступа недостаточно, чтобы втягивать Ветрова в эту историю."])
	_save_game()
	_refresh_hud()


## День 6: необязательный запрос через кадрового посредника TEMP-11 о статусе Никиты.
func _on_nikita_contact() -> void:
	if _state.has_flag("nikita_contact_decided"):
		if _state.has_flag("nikita_contact_requested"):
			_start_dialogue("", "", ["Запрос посреднику TEMP-11 уже отправлен. Если ответ придёт, он будет в итоговой приёмной."])
		else:
			_start_dialogue("", "", ["Я решил не запрашивать сведения о Никите. Его адрес мне не нужен."])
		return
	_choice_mode = "nikita_contact"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("ЗАПРОСИТЬ ПОДТВЕРЖДЕНИЕ О НИКИТЕ?", "Код TEMP-11 позволяет обратиться к кадровому посреднику. Можно запросить только подтверждение, что Никита после 19 ноября устроился на сезонную работу за пределами Норинска, без адреса, контактов или точного места.", [
		{"id": "send", "text": "Отправить запрос через посредника"},
		{"id": "skip", "text": "Не обращаться"},
	])


func _apply_nikita_contact(option_id: String) -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("nikita_contact_decided", true)
	if option_id == "send":
		_state.set_flag("nikita_contact_requested", true)
		_start_dialogue("", "", ["Отправляю запрос TEMP-11. Прошу подтвердить только факт устройства на сезонную работу после 19 ноября, без личных данных."])
	else:
		_start_dialogue("", "", ["Не отправляю запрос. График подтверждает неявку, но я не буду искать его адрес."])
	_save_game()
	_refresh_hud()


## День 6: оспорить новую редакцию DA-07-R или принять её (сцена 6.1).
func _on_dispute_request() -> void:
	if _state.has_flag("da07r_dispute"):
		_start_dialogue("", "", ["Заявление уже подано. Решение — в деле."])
		return
	if not _state.has_flag("statement_filed"):
		_start_dialogue("", "", ["Без зарегистрированного заявления возражение не примут. Заявление — в деле с 25-го."])
		return
	_choice_mode = "da07r"
	if _player != null:
		_player.set_controls_enabled(false)
	_choice.present("ОСПОРИТЬ НОВУЮ РЕДАКЦИЮ?", "DA-07-R оставляет четыре приложения из шести: нет журнала доступа и письма Корнеева. Если не возразить, она станет единственной действующей редакцией.", [
		{"id": "dispute", "text": "Оспорить: перечислить отсутствующие приложения 05 и 06"},
		{"id": "accept", "text": "Не оспаривать — принять редакцию"},
	])


func _apply_da07r_choice(option_id: String) -> void:
	if _player != null:
		_player.set_controls_enabled(true)
	_state.set_flag("da07r_dispute", option_id)
	if option_id == "dispute":
		_state.add_evidence("DA07R-DISPUTE")
		_add_note("Заявление о расхождениях: DA-07-R исключает приложения 05 (журнал доступа) и 06 (письмо Корнеева).")
		_play_sound("paper")
		_start_dialogue("", "", ["Заявление принято. В деле: DA-07-R неполная — отсутствуют приложения 05 и 06."])
	else:
		_start_dialogue("", "", ["Возражений нет. DA-07-R остаётся действующей редакцией."])
	_check_day_complete()
	_save_game()
	_refresh_hud()


## День 7 (7.1): какие личные данные свидетелей попадут в итоговую папку.
func _folder_privacy_prompt() -> String:
	return "В папку можно включить только те показания, которые ты действительно собрал: обязательные свидетельства Дениса, Павла и Гущина, а также дополнительные материалы Елены, Ветрова и других людей, если ты их получил. Если оставить имена, им придётся отвечать за свои слова публично — кто-то может отказаться помогать дальше. Эта настройка влияет на передачу по вариантам A и B. В C, D, E и секретном финале итоговая папка не передаётся."


func _start_folder_privacy_choice() -> void:
	_choice_mode = "folder_privacy"
	_choice.present("ЛИЧНЫЕ ДАННЫЕ СВИДЕТЕЛЕЙ", _folder_privacy_prompt(), [
		{"id": "open", "text": "Оставить имена и должности как есть"},
		{"id": "redacted", "text": "Вымарать имена и должности свидетелей"},
		{"id": "minimal", "text": "Без чужих показаний — только документы и мои слова"},
	])


func _apply_folder_privacy(option_id: String) -> void:
	_state.set_flag("folder_privacy", option_id)
	if _recording_can_be_cited():
		_start_folder_recording_choice()
	else:
		_state.set_flag("folder_recording", "none")
		_start_ending_choice()


func _start_folder_recording_choice() -> void:
	_choice_mode = "folder_recording"
	_choice.present("ЧТО ПРИЛОЖИТЬ К ПАПКЕ?", "Запись разговора сохранилась. Можно приложить расшифровку — или обойтись документами и своими показаниями.", [
		{"id": "attached", "text": "Приложить расшифровку записи"},
		{"id": "not_attached", "text": "Только документы и мои показания"},
	])


func _apply_folder_recording(option_id: String) -> void:
	_state.set_flag("folder_recording", option_id)
	_start_ending_choice()


func _start_ending_choice() -> void:
	_choice_mode = "ending"
	_choice.present("ЧТО ПОДПИСАТЬ?", _ending_choice_prompt(), _ending_options())


## Тайный финал: сначала читка «Второго акта» (VN), потом финальный отчёт.
func _start_secret_coda() -> void:
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	if _player != null:
		_player.set_controls_enabled(false)
	_play_vn_scene(CinematicsScript.secret_coda_scene(_state), _after_secret_coda)


func _after_secret_coda(_result: Dictionary) -> void:
	_show_ending("SECRET")


## Что вошло в папку и чем это обернулось для свидетелей — строки перед эпилогом.
func _ending_notes(ending_id: String) -> Array[String]:
	var out: Array[String] = []
	var privacy: String = str(_state.get_flag("folder_privacy", "open"))
	var dispute: String = str(_state.get_flag("da07r_dispute", ""))
	if ending_id in ["A", "B"]:
		if dispute == "dispute":
			out.append("DA-07-R оспорена: приложения 05 и 06 внесены в расхождения.")
		elif dispute == "accept":
			out.append("DA-07-R осталась единственной действующей редакцией — возражений в деле нет.")
		if privacy == "open":
			out.append("Имена свидетелей остались в папке полностью.")
		elif privacy == "redacted":
			out.append("Имена и должности свидетелей вымараны — в папке только их показания.")
		else:
			out.append("Показания свидетелей в папку не вошли — только документы и мои слова.")
		var recording: String = str(_state.get_flag("folder_recording", "none"))
		if recording == "attached":
			out.append("К папке приложена расшифровка записи разговора.")
		elif recording == "not_attached":
			out.append("Запись в папку не приложена — только документы и мои показания.")
		else:
			out.append("Записи в папке нет: она осталась в телефоне.")
	if ending_id == "B" and privacy == "redacted":
		out.append("Показания остались в папке без имён и должностей; свидетели не оказались в публичном поле.")
	if ending_id == "C":
		out.append("Итоговая папка не передана: подписан только лист несогласия.")
		if dispute == "dispute":
			out.append("Возражение против DA-07-R остаётся в деле.")
		elif dispute == "accept":
			out.append("Ранее Егор решил не оспаривать DA-07-R; отдельного возражения в деле нет.")
	if ending_id == "D":
		out.append("Итоговая папка не подписана и не передана.")
		if dispute == "dispute":
			out.append("Ранее поданное возражение против DA-07-R остаётся в деле.")
		elif dispute == "accept":
			out.append("DA-07-R ранее не была оспорена; возражения в деле нет.")
	if ending_id == "SECRET":
		out.append("Итоговая папка не подписана и не передана. Свидетельские материалы остались вне публичного обращения.")
		if dispute == "dispute":
			out.append("Ранее поданное возражение против DA-07-R остаётся в деле.")
		elif dispute == "accept":
			out.append("DA-07-R ранее не была оспорена; возражения в деле нет.")
	if ending_id == "E":
		if dispute == "dispute":
			out.append("Оспоренная DA-07-R осталась в деле рядом с подписанной ведомостью.")
		elif dispute == "accept":
			out.append("DA-07-R осталась единственной действующей редакцией.")
	return out


## Эпилог: что осталось у Алины и как обошлось со свидетелями.
func _ending_epilogue_extra(ending_id: String) -> Array[String]:
	var out: Array[String] = []
	if str(_state.get_flag("rec_action", "")) == "alina":
		if ending_id == "D":
			out.append("Копия записи осталась у Алины. Она спрашивает, что с ней делать. Ты пожимаешь плечами.")
		else:
			out.append("Копия записи осталась у Алины. Она спрашивает: оставить её у себя или передать официально?")
	if ending_id == "A" and str(_state.get_flag("folder_privacy", "open")) == "open":
		out.append("Денис и Павел потом созванивались. Разговор вышел короткий.")
	if ending_id == "SECRET":
		out.append("Открытка Корнеева осталась у Елены. Адреса ты так и не узнал.")
	# Выбор сестры на шестом дне меняет то, как выглядит переезд.
	var plan: String = str(_state.get_flag("sister_plan", "undecided"))
	if plan == "yes_confirmed":
		out.append("Второго января я приехал, как обещал. Алина уже ждала с утра.")
	elif plan == "no_declined":
		out.append("Алина договорилась с грузчиками сама. Я приехал утром — без предупреждения.")
	elif plan == "late_unconfirmed":
		out.append("Я приехал второго января. Алина не ждала меня так рано.")
	else:
		out.append("Я приехал второго января. Мы не обсуждали, во сколько.")
	# Доверие людей: видимый след разговоров, а не скрытая цифра.
	if _state.trust_of("marina", 2) >= 3:
		out.append("Марина так и не сказала, где титульный лист 01. Но на прощание впервые посмотрела мне в глаза.")
	else:
		out.append("Марина не обернулась.")
	if _state.trust_of("pavel", 1) >= 3:
		out.append("Павел позвонил через неделю. Сказал, что готов повторить свои слова, если спросят.")
	else:
		out.append("Павел больше не выходил на связь.")
	if _state.trust_of("gushchin", 1) >= 3:
		out.append("Гущин на прощание подмигнул: «Ты не видел, я не открывал».")
	if _state.trust_of("tamara", 2) >= 3:
		out.append("Тамара прислала банку супа. Без записки.")
	if _state.trust_of("nadezhda", 1) >= 3:
		out.append("Надежда Григорьевна на улице сделала вид, что не знает меня. Но кивнула.")
	if _state.trust_of("lvov", 1) >= 3:
		out.append("Лев прислал вторую копию квитанции. На всякий случай.")
	if ending_id == "SECRET":
		if _state.trust_of("denis", 1) >= 3:
			out.append("Денис после читки долго не уходил со сцены.")
		if _state.trust_of("viktor", 1) >= 3:
			out.append("Виктор сказал: «Второй акт не играли. Теперь — играли».")
		if _state.trust_of("elena", 1) >= 3:
			out.append("Елена после читки впервые улыбнулась.")
	return out

## Показать финал + эпилог 2 января в отчёте.
func _show_ending(ending_id: String) -> void:
	if _hud.is_journal_open():
		_hud.set_journal_open(false)
	_ending_id = ending_id
	_report_mode = "ending"
	_finished = true
	var ending: Dictionary = StoryScript.ending(ending_id)
	var lines: Array[String] = []
	for line in _to_string_array(ending.get("lines", [])):
		lines.append(line)
	for note_line in _ending_notes(ending_id):
		lines.append(note_line)
	lines.append("")
	lines.append("ЭПИЛОГ · 2 ЯНВАРЯ 2027")
	for line in _to_string_array(ending.get("epilogue", [])):
		lines.append(line)
	for extra_line in _ending_epilogue_extra(ending_id):
		lines.append(extra_line)
	var last_phrase: String = str(ending.get("last_phrase", ""))
	if last_phrase != "":
		lines.append("")
		lines.append("— %s" % last_phrase)
	var late_days: Array[String] = []
	for day_index in range(1, StoryScript.last_day() + 1):
		if _state.has_flag("late_d%d" % day_index):
			late_days.append(str(day_index))
	if late_days.is_empty():
		lines.append("Сроки: все дедлайны выдержаны.")
	else:
		lines.append("Сроки: просрочены дни %s." % ", ".join(late_days))
	lines.append("")
	lines.append("Дней пройдено: %d · улик: %d · заметок: %d" % [StoryScript.last_day(), _state.evidence.size(), _notes.size()])
	lines.append("Нажмите «Закрыть», чтобы вернуться к началу игры.")
	_state.ending = ending_id
	_clear_save()
	_hud.show_shift_report(str(ending.get("title", "ФИНАЛ")), lines)
	if _player != null:
		_player.set_controls_enabled(false)


## Конец игры: чистое сохранение и возврат к прологу (новая игра).
func _finish_game() -> void:
	_clear_save()
	UASession.next_mode = ""
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.change_scene_to_file("res://scenes/prologue.tscn")
