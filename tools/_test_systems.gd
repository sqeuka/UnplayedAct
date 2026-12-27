extends SceneTree
## Системная регрессия: сохранения и продолжение смены, битые файлы, пауза/журнал поверх VN,
## списание времени, маска FOV с учётом зума и лимитов камеры, досрочное продолжение погони.
## Запуск: godot --path . -s res://tools/_test_systems.gd --resolution 1280x720

const L: GDScript = preload("res://scripts/game/layout.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")
const CastScript: GDScript = preload("res://scripts/game/cast.gd")
const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")
const WALK_STEP: float = 10.0
const PLAYER_HALF: float = 14.0
const WALK_REACH: float = 70.0

var fails: int = 0
var oks: int = 0
var main: Node = null
const SAVE_ARTIFACTS: Array[String] = [
	"user://save.json",
	"user://save.json.tmp",
	"user://save.json.bak",
]
var _original_save_artifacts: Dictionary = {}
var _walk_seen: PackedByteArray = PackedByteArray()
var _walk_w: int = 0
var _walk_h: int = 0


func _protect_save() -> void:
	_original_save_artifacts.clear()
	for path in SAVE_ARTIFACTS:
		if not FileAccess.file_exists(path):
			_original_save_artifacts[path] = null
			continue
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file != null:
			_original_save_artifacts[path] = file.get_as_text()
			file.close()
	UASaveFile.clear()


func _restore_save() -> void:
	for path in SAVE_ARTIFACTS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var original: Variant = _original_save_artifacts.get(path, null)
		if original is String:
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_string(original)
				file.flush()
				file.close()


func check(cond: bool, msg: String) -> void:
	if cond:
		oks += 1
	else:
		fails += 1
		print("  FAIL  " + msg)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _send_key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap(code: int) -> void:
	_send_key(code, true)
	await _frames(2)
	_send_key(code, false)
	await _frames(2)


func _click(x: float, y: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(x, y)
	Input.parse_input_event(motion)
	await _frames(1)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = Vector2(x, y)
	Input.parse_input_event(down)
	await _frames(2)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(x, y)
	Input.parse_input_event(up)
	await _frames(2)


func _write_save_raw(text: String) -> void:
	var file: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _drain(choice_id: String = "sign") -> void:
	if main == null or main._vn == null:
		return
	var guard: int = 0
	while main._vn.is_open() and guard < 600:
		guard += 1
		if main._vn._choices_active:
			main._vn._on_choice_pressed(choice_id)
		else:
			main._vn.advance()
	if guard >= 600:
		check(false, "VN-сцена не закрылась за 600 шагов")


func _act(item_name: String, choice_id: String = "sign") -> void:
	var target: UAInteractable = main._find_item(item_name)
	if target == null:
		check(false, "объект %s не найден" % item_name)
		return
	main._on_item_activated(target)
	_drain(choice_id)


func _choose(option_id: String) -> void:
	if main._choice != null and main._choice.is_open():
		main._choice.close()
	main._on_choice_chosen(option_id)
	_drain()


func _open_main(mode: String) -> void:
	UASession.next_mode = mode
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)


func _free_main() -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
	main = null
	await _frames(3)


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		print("WATCHDOG: тест систем завис")
		paused = false
		_restore_save()
		quit(3))
	_run.call_deferred()


func _run() -> void:
	_protect_save()
	UASaveFile.clear()
	SettingsScript.load_settings()
	root.size = Vector2i(1280, 720)
	_section_state_normalization()
	_section_save_validation()
	await _section_arrival_and_roundtrip()
	await _section_pause_journal_over_vn()
	await _section_clock_costs()
	await _section_fov()
	_section_walkability()
	await _section_chase_resume()
	await _section_corrupt_saves_and_menu()
	await _free_main()
	print("")
	print("ИТОГ: ok=%d fails=%d" % [oks, fails])
	_restore_save()
	quit(0 if fails == 0 else 1)


## Нормализация состояния: числа из JSON, старые сохранения без новых ключей, строки в уликах.
func _section_state_normalization() -> void:
	var st: UAState = UAState.new()
	st.from_dict({"flags": {"trust_marina": 3.0, "sister_plan": "undecided", "extra": true}, "evidence": ["A", 5], "met": {}, "step_index": 0.0, "ending": "", "play_seconds": 1.5})
	check(st.trust_of("marina", 0) == 3, "доверие из сохранения читается (3)")
	check(typeof(st.flags["trust_marina"]) == TYPE_INT, "числовой флаг после загрузки снова int")
	check(st.trust_of("pavel", 0) == 1, "недостающее доверие добирается из умолчаний (Павел = 1)")
	check(str(st.flags.get("sister_plan", "")) == "undecided", "строковый флаг сохранён")
	check(st.evidence.size() == 2 and st.has_evidence("A") and st.has_evidence("5"), "улики приводятся к строкам")
	check(st.flags.get("extra", false) == true, "пользовательский флаг сохранён")


## Проверка структуры сохранения: битые и неполные файлы не должны считаться сохранением.
func _section_save_validation() -> void:
	print("== Сохранение: структура и битые файлы ==")
	UASaveFile.clear()
	check(not UASaveFile.exists() and UASaveFile.read().is_empty(), "нет файла — нет сохранения")
	_write_save_raw("not a json at all")
	check(UASaveFile.read().is_empty(), "не-JSON отклонён")
	check(UASaveFile.summary() == "", "сводка не-JSON пуста (без ошибок)")
	_write_save_raw("[]")
	check(UASaveFile.read().is_empty(), "JSON-массив вместо объекта отклонён")
	_write_save_raw("{\"version\":1,\"day\":[1],\"state\":{\"flags\":{},\"evidence\":[],\"met\":{}}}")
	check(UASaveFile.read().is_empty(), "день-массив отклонён")
	_write_save_raw("{\"version\":1,\"day\":2,\"state\":5}")
	check(UASaveFile.read().is_empty(), "state не объект — отклонён")
	_write_save_raw("{\"version\":1,\"day\":2,\"state\":{\"flags\":[],\"evidence\":[],\"met\":{}}}")
	check(UASaveFile.read().is_empty(), "flags-массив отклонён")
	_write_save_raw("{\"version\":1,\"day\":2,\"state\":{\"flags\":{},\"evidence\":5,\"met\":{}}}")
	check(UASaveFile.read().is_empty(), "evidence-число отклонено")
	_write_save_raw("{\"version\":9,\"day\":2,\"state\":{\"flags\":{},\"evidence\":[],\"met\":{}}}")
	check(UASaveFile.read().is_empty(), "версия из будущего отклонена")
	_write_save_raw("{\"version\":1,\"day\":1,\"arrival_step\":0,\"state\":{\"flags\":{},\"evidence\":[],\"met\":{}}}")
	check(UASaveFile.read().is_empty(), "день 1 до конца открывающей сцены не продолжается")
	_write_save_raw("{\"version\":1,\"day\":2,\"minutes\":540,\"state\":{\"flags\":{\"a\":true},\"evidence\":[],\"met\":{}}}")
	var good: Dictionary = UASaveFile.read()
	check(not good.is_empty(), "минимальное корректное сохранение принято")
	check(UASaveFile.summary() == "День 2 · 24 ДЕКАБРЯ · 09:00", "сводка сохранения: «%s»" % UASaveFile.summary())
	check(int(good.get("day", 0)) == 2 and int(good.get("minutes", 0)) == 540, "день и время прочитаны")
	check(int(good.get("arrival_step", -1)) == 3, "старое сохранение без arrival_step считается начатым")
	check((good.get("player", null) as Array).is_empty(), "без позиции игрока — пустой массив")
	_write_save_raw("{\"day\":99,\"minutes\":99999,\"player\":[999999,-5],\"state\":{\"flags\":{\"trust_marina\":4.0},\"evidence\":[\"A\",7],\"met\":{\"marina\":true}}}")
	var clamped: Dictionary = UASaveFile.read()
	check(not clamped.is_empty(), "старое сохранение без version принимается")
	check(int(clamped.get("day", 0)) == 7, "день ограничен семью")
	check(int(clamped.get("minutes", 0)) == 23 * 60 + 50, "время ограничено концом суток")
	var pos: Array = clamped.get("player", [])
	check(pos.size() == 2 and float(pos[0]) <= L.ROOM_SIZE.x and float(pos[1]) >= 0.0, "позиция игрока ограничена картой")
	check((clamped.get("notes", []) as Array).is_empty() and (clamped.get("used", []) as Array).is_empty(), "недостающие списки пусты")
	UASaveFile.clear()


## Открывающая катсцена не сохраняется; после неё сохранение/продолжение восстанавливает всё.
func _section_arrival_and_roundtrip() -> void:
	print("== Прибытие, сохранение и продолжение (день 1) ==")
	UASaveFile.clear()
	await _open_main("")
	check(main._vn.is_open() and main._arrival_step == 0, "на старте идёт открывающая VN")
	main._save_game()
	check(not UASaveFile.exists() and not FileAccess.file_exists("user://save.json"), "во время открывающей катсцены сохранение не создаётся")
	_drain("sign")
	await _frames(4)
	check(main._arrival_step == 3, "катсцена прибытия пройдена")
	check(UASaveFile.exists(), "после катсцены сохранение появилось")
	check(main._player.controls_enabled(), "управление после катсцены вернулось")
	_act("Pavel")
	_act("Box12B")
	_act("Box12B")
	_act("TransferZone")
	main._minutes = 16 * 60 + 47
	main._save_game()
	var snap: Dictionary = {
		"stage": main._stage, "checked": main._checked_boxes, "delivered": main._delivered_boxes,
		"carrying": main._carrying, "minutes": main._minutes, "taken": main._taken.duplicate(),
		"used": main._used_names(), "pos": main._player.position,
		"evidence": main._state.evidence.duplicate(), "flags": main._state.flags.duplicate(true),
		"notes": main._notes.duplicate(), "met": main._state.met.duplicate(true),
	}
	await _free_main()
	await _open_main("resume")
	check(not main._vn.is_open(), "после «Продолжить» нет лишней VN")
	check(main._player.controls_enabled(), "после «Продолжить» управление включено")
	check(main._day == 1 and main._arrival_step == 3, "день 1 и катсцена отмечены пройденными")
	check(main._stage == snap["stage"] and main._checked_boxes == snap["checked"] and main._delivered_boxes == snap["delivered"], "стадии и счётчики коробок совпали")
	check(main._carrying == snap["carrying"] and main._taken == snap["taken"], "перенос коробки и список взятых совпали")
	check(main._minutes == snap["minutes"], "время смены совпало (%d)" % main._minutes)
	check(main._player.position.is_equal_approx(snap["pos"]), "позиция Егора совпала")
	check(main._state.evidence == snap["evidence"], "улики совпали")
	check(main._state.flags == snap["flags"], "флаги совпали (типы после JSON не поехали)")
	check(main._notes == snap["notes"] and main._state.met == snap["met"], "заметки и знакомые совпали")
	var used_missing: Array = []
	for used_name in (snap["used"] as Array):
		if not main._used_names().has(used_name):
			used_missing.append(used_name)
	check(used_missing.is_empty(), "отметки использованных объектов восстановлены: %s" % str(used_missing))
	check(main._delivered_visuals.size() == 1, "визуал сданной коробки восстановлен")
	check(main._find_item("Box12B").is_hidden() and not main._find_item("Box14A").is_hidden(), "взятая коробка скрыта, остальные на месте")
	_act("Box14A")
	check(main._checked_boxes == 2 and main._find_item("Box14A").used, "после продолжения коробки обрабатываются дальше")


## Пауза → журнал поверх VN: сцена не должна рисоваться поверх журнала и не должна листаться.
func _section_pause_journal_over_vn() -> void:
	print("== Пауза → журнал поверх VN ==")
	# Простой не должен «докапывать» минуту после журнала/диалога.
	main._clock_real = 0.0
	main._idle_time = 44.9
	var minutes_journal: int = main._minutes
	main._open_journal()
	await create_timer(0.35).timeout
	check(main._minutes == minutes_journal and main._idle_time == 0.0, "в журнале часы и простой не тикают")
	main._close_journal()
	await create_timer(0.25).timeout
	check(not main._hud.is_journal_open(), "журнал закрыт перед проверкой VN")
	check(main._hud.layer < main._vn.layer, "журнал (слой %d) лежит под VN (слой %d) — нужна заморозка" % [main._hud.layer, main._vn.layer])
	main._on_item_activated(main._find_item("Tamara"))
	await _frames(3)
	check(main._vn.is_open() and main._vn._typing, "VN с Тамарой открыта и печатает")
	main._open_pause()
	await _frames(3)
	check(paused and main._menu.is_open(), "пауза поверх VN открыта")
	# Как в игре: кнопка «Журнал» в меню паузы сама скрывает меню и шлёт сигнал open_journal.
	main._menu._on_journal()
	await _frames(4)
	check(main._hud.is_journal_open(), "журнал открыт из паузы поверх VN")
	check(not paused and not main._menu.is_open(), "пауза снята при переходе в журнал")
	check(main._vn.is_suspended(), "VN заморожена под журналом")
	check(not main._vn._root.visible, "VN скрыта, пока открыт журнал")
	var idx0: int = main._vn._index
	var chars0: float = main._vn._type_chars
	await _tap(KEY_E)
	check(main._vn._index == idx0, "E не листает скрытую VN")
	await _click(640.0, 680.0)
	check(main._vn._index == idx0 and main._vn._type_chars == chars0, "клик не двигает скрытую VN")
	await create_timer(0.3).timeout
	check(main._vn._type_chars == chars0 and main._vn._typing, "печать текста стоит, пока открыт журнал")
	check(main._hud.is_journal_open(), "журнал всё ещё открыт")
	await _tap(KEY_TAB)
	await create_timer(0.35).timeout
	check(not main._hud.is_journal_open(), "Tab закрывает журнал поверх VN")
	check(main._vn.is_open() and not main._vn.is_suspended() and main._vn._root.visible, "VN вернулась после закрытия журнала")
	check(not main._player.controls_enabled(), "управление игроком всё ещё у VN")
	await _tap(KEY_E)
	await _tap(KEY_E)
	check(main._vn._index > idx0 or not main._vn.is_open(), "после журнала VN снова листается")
	_drain()
	await _frames(3)
	check(main._state.has_flag("lunch"), "VN с Тамарой доиграна")
	check(main._player.controls_enabled(), "после VN управление вернулось")


## Взаимодействие стоит 2 минуты: особые объекты не должны списывать время второй раз.
func _section_clock_costs() -> void:
	print("== Время: дверь административной и старый стенд ==")
	main._start_day(2)
	await _frames(2)
	_drain()
	check(main._day == 2, "день 2 начат")
	main._minutes = 9 * 60
	main._state.set_flag("admin_key", true)
	var door: UAInteractable = main._find_item("AdminDoor")
	check(door != null, "дверь административной существует")
	main._on_interact_requested(door)
	await _frames(2)
	_drain("alina")
	check(main._choice != null and main._choice.is_open(), "после записи открыт выбор, что с ней делать")
	_choose("alina")
	await _frames(2)
	check(main._minutes == 9 * 60 + 2, "дверь административной стоит 2 минуты (сейчас +%d)" % (main._minutes - 9 * 60))
	check(main._state.has_flag("recording_made") and str(main._state.get_flag("rec_action", "")) == "alina", "запись и решение сохранены")
	# Дедлайн: дело, закрытое до срока, не считается опозданием; просроченное — считается.
	main._start_day(3)
	await _frames(2)
	_drain()
	var day3: Dictionary = StoryScript.day(3)
	for id in (day3.get("required", []) as Array):
		main._state.add_evidence(str(id))
	for flag_name in (day3.get("required_flags", []) as Array):
		main._state.set_flag(str(flag_name), true)
	main._minutes = int(day3.get("deadline", 0)) - 1
	main._advance_clock(1)
	check(main._day_is_complete() and not main._state.has_flag("late_d3"), "закрытое до срока дело не помечается опозданием (день 3)")
	main._start_day(4)
	await _frames(2)
	_drain()
	var day4: Dictionary = StoryScript.day(4)
	main._minutes = int(day4.get("deadline", 0)) - 1
	main._advance_clock(1)
	check(main._state.has_flag("late_d4") and main._late, "просроченное дело помечается (день 4)")
	check("срок вышел" in main._deadline_hud_text(), "HUD показывает «срок вышел»")
	for id in (day4.get("required", []) as Array):
		main._state.add_evidence(str(id))
	for flag_name in (day4.get("required_flags", []) as Array):
		main._state.set_flag(str(flag_name), true)
	main._end_day()
	await _frames(2)
	check(main._hud.is_report_open() and "Срок вышел" in main._hud._report_body.text, "итог дня сообщает о просрочке")
	# Отчёт закрываем как игрок (кнопкой/Esc): _process сам вызовет _on_report_closed().
	main._hud.hide_shift_report()
	await create_timer(1.6).timeout
	_drain()
	check(main._day == 5, "день 5 начат")
	main._state.add_evidence("OLD-PLAN")
	main._state.add_evidence("CASH-KEY")
	main._minutes = 10 * 60
	var stand: UAInteractable = main._find_item("HiddenStand")
	check(stand != null and not stand.is_hidden(), "старый стенд есть в день 5")
	main._on_interact_requested(stand)
	await _frames(2)
	_drain()
	check(main._minutes == 10 * 60 + 2, "старый стенд стоит 2 минуты (сейчас +%d)" % (main._minutes - 10 * 60))
	check(main._state.has_flag("hidden_room_found"), "скрытая касса найдена")


## Маска FOV: пиксели игрока и стен с учётом зума и фактического центра камеры.
func _section_fov() -> void:
	print("== FOV: совпадение маски с экраном ==")
	if main._vn.is_open():
		_drain()
	main._player.set_controls_enabled(false)
	main._player.position = Vector2(120.0, 90.0)
	main._player.velocity = Vector2.ZERO
	await create_timer(1.2).timeout
	await _frames(3)
	var cam: Camera2D = main._camera
	var center: Vector2 = cam.get_screen_center_position()
	check((center - cam.global_position).length() > 20.0, "камера упёрлась в лимит: центр экрана не равен позиции камеры")
	var vp: Vector2 = root.get_visible_rect().size
	var expected: Vector2 = (UAIso.to_screen(main._player.position) - center) * cam.zoom + vp * 0.5
	var fed: Vector2 = main._fov._mat.get_shader_parameter("u_player")
	check((fed - expected).length() < 3.0, "маска FOV совпадает с игроком на экране (ошибка %.1f px)" % (fed - expected).length())
	check((main._fov._mat.get_shader_parameter("u_view") as Vector2).is_equal_approx(vp), "FOV знает логический размер вьюпорта")
	check((main._fov._mat.get_shader_parameter("u_radius") as float) <= 640.01, "радиус FOV — 640 px")
	var synthetic: Array = [PackedVector2Array([Vector2(0.0, 0.0), Vector2(2000.0, 0.0)])]
	main._fov.update_view(Vector2.ZERO, Vector2(0.0, -1.0), Vector2.ZERO, Vector2(1280.0, 720.0), Vector2.ONE, synthetic)
	check(int(main._fov._mat.get_shader_parameter("u_count")) == 1, "длинная стена у игрока попадает в маску, хотя её середина далеко")
	var arr_a: PackedVector2Array = main._fov._mat.get_shader_parameter("u_a")
	var arr_b: PackedVector2Array = main._fov._mat.get_shader_parameter("u_b")
	check(arr_a[0].is_equal_approx(Vector2(640.0, 360.0)) and arr_b[0].is_equal_approx(Vector2(2280.0, 1180.0)), "концы стены спроецированы в пиксели вьюпорта")
	var far_only: Array = [PackedVector2Array([Vector2(0.0, 5000.0), Vector2(5000.0, 5000.0)])]
	main._fov.update_view(Vector2.ZERO, Vector2(0.0, -1.0), Vector2.ZERO, Vector2(1280.0, 720.0), Vector2.ONE, far_only)
	check(int(main._fov._mat.get_shader_parameter("u_count")) == 0, "далёкая стена в маску не попадает")
	# Отрисовка: маска реально темнит вне конуса и не трогает видимую зону (только оконный прогон).
	if DisplayServer.get_name() == "headless":
		print("  (headless: проверка отрисовки маски FOV пропущена)")
		main._player.set_controls_enabled(true)
		return
	main._update_fov()
	main.set_process(false)
	main._player.set_controls_enabled(false)
	var best: Vector2 = main._player.position
	var best_clear: float = -1.0
	for room in (L.world()["rooms"] as Array):
		var rc: Vector2 = (room["pos"] as Vector2) + (room["size"] as Vector2) * 0.5
		var rcs: Vector2 = UAIso.to_screen(rc)
		var clearance: float = 9999.0
		for seg in main._fov_segments:
			var sa: Vector2 = UAIso.to_screen(seg[0])
			var sb: Vector2 = UAIso.to_screen(seg[1])
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(rcs, sa, sb)
			clearance = minf(clearance, closest.distance_to(rcs))
		if clearance > best_clear:
			best_clear = clearance
			best = rc
	check(best_clear > 300.0, "найдена комната со свободным обзором (%.0f px)" % best_clear)
	main._player.position = best
	main._player.velocity = Vector2.ZERO
	main._camera.global_position = UAIso.to_screen(best)
	main._camera.reset_smoothing()
	await _frames(5)
	var view_size: Vector2 = root.get_visible_rect().size
	var cam_center: Vector2 = main._camera.get_screen_center_position()
	var zoom: Vector2 = main._camera.zoom
	var player_px: Vector2 = (UAIso.to_screen(best) - cam_center) * zoom + view_size * 0.5
	main._fov.set_active(false)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var base_img: Image = root.get_texture().get_image()
	main._fov.update_view(best, Vector2(0.0, -1.0), cam_center, view_size, zoom, main._fov_segments)
	main._fov.set_active(true)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var mask_img: Image = root.get_texture().get_image()
	check(base_img != null and mask_img != null and base_img.get_size() == mask_img.get_size() and base_img.get_width() > 0, "кадр экрана снят для проверки FOV")
	if base_img != null and mask_img != null and base_img.get_size() == mask_img.get_size() and base_img.get_width() > 0:
		var px_scale: Vector2 = Vector2(base_img.get_size()) / view_size
		var up_delta: float = _pixel_lum(mask_img, player_px + Vector2(0.0, -200.0), px_scale) - _pixel_lum(base_img, player_px + Vector2(0.0, -200.0), px_scale)
		var right_delta: float = _pixel_lum(mask_img, player_px + Vector2(200.0, 0.0), px_scale) - _pixel_lum(base_img, player_px + Vector2(200.0, 0.0), px_scale)
		var down_delta: float = _pixel_lum(mask_img, player_px + Vector2(0.0, 200.0), px_scale) - _pixel_lum(base_img, player_px + Vector2(0.0, 200.0), px_scale)
		check(absf(up_delta) < 0.08, "видимая зона конуса не затемняется (Δ=%.3f)" % up_delta)
		check(right_delta < -0.04 and down_delta < -0.04, "вне конуса маска реально темнит (Δ вправо=%.3f, вниз=%.3f)" % [right_delta, down_delta])
	main.set_process(true)
	main._player.set_controls_enabled(true)


func _pixel_lum(img: Image, logical: Vector2, px_scale: Vector2) -> float:
	var px: int = clampi(int(logical.x * px_scale.x), 0, img.get_width() - 1)
	var py: int = clampi(int(logical.y * px_scale.y), 0, img.get_height() - 1)
	var c: Color = img.get_pixel(px, py)
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722


## Физическая проходимость: стены, мебель, кресла и лестницы против роста игрока (28x28).
## Грубая сетка 10 px: клетка занята, если её центр внутри препятствия, раздутого на половину игрока.
func _section_walkability() -> void:
	print("== Проходимость: игрок физически дотягивается до целей ==")
	var blockers: Array[Rect2] = []
	_collect_blockers(main._physics, blockers)
	check(blockers.size() > 500, "собраны коллайдеры стен и мебели (%d)" % blockers.size())
	var w: int = int(ceil(L.ROOM_SIZE.x / WALK_STEP))
	var h: int = int(ceil(L.ROOM_SIZE.y / WALK_STEP))
	var free: PackedByteArray = PackedByteArray()
	free.resize(w * h)
	free.fill(1)
	for rect in blockers:
		var grown: Rect2 = rect.grow(PLAYER_HALF)
		var x0: int = clampi(int(floor(grown.position.x / WALK_STEP)), 0, w)
		var x1: int = clampi(int(ceil(grown.end.x / WALK_STEP)), 0, w)
		var y0: int = clampi(int(floor(grown.position.y / WALK_STEP)), 0, h)
		var y1: int = clampi(int(ceil(grown.end.y / WALK_STEP)), 0, h)
		for y in range(y0, y1):
			for x in range(x0, x1):
				if grown.has_point(Vector2((float(x) + 0.5) * WALK_STEP, (float(y) + 0.5) * WALK_STEP)):
					free[y * w + x] = 0
	_walk_seen = PackedByteArray()
	_walk_seen.resize(w * h)
	_walk_seen.fill(0)
	_walk_w = w
	_walk_h = h
	var start: Vector2i = Vector2i(int(L.PLAYER_START.x / WALK_STEP), int(L.PLAYER_START.y / WALK_STEP))
	check(free[start.y * w + start.x] == 1, "клетка старта свободна")
	var queue: PackedInt32Array = PackedInt32Array()
	queue.append(start.y * w + start.x)
	_walk_seen[start.y * w + start.x] = 1
	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cx: int = cur % w
		var cy: int = cur / w
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni: int = ny * w + nx
			if _walk_seen[ni] == 1 or free[ni] == 0:
				continue
			_walk_seen[ni] = 1
			queue.append(ni)
	var dead_rooms: Array = []
	for room in (L.world()["rooms"] as Array):
		var room_rect: Rect2 = Rect2(room["pos"], room["size"])
		var any: bool = false
		for y in range(int(room_rect.position.y / WALK_STEP), int(room_rect.end.y / WALK_STEP) + 1):
			for x in range(int(room_rect.position.x / WALK_STEP), int(room_rect.end.x / WALK_STEP) + 1):
				if x >= 0 and y >= 0 and x < w and y < h and _walk_seen[y * w + x] == 1:
					any = true
					break
			if any:
				break
		if not any:
			dead_rooms.append(str(room.get("title", "?")))
	check(dead_rooms.is_empty(), "в каждое помещение есть физический проход: недоступны %s" % str(dead_rooms))
	var targets: Array = []
	for entry in L.ITEMS:
		targets.append(["объект " + str(entry["name"]), entry["pos"]])
	for entry in L.NPCS:
		targets.append(["NPC " + str(entry["name"]), entry["pos"]])
	for day_number in range(2, 8):
		for item in (StoryScript.day(day_number).get("items", []) as Array):
			targets.append(["день %d: %s" % [day_number, str(item.get("name", ""))], item["pos"]])
	for npc_name in CastScript.ROUTES.keys():
		for station in CastScript.route_for(str(npc_name)):
			targets.append(["станция " + str(npc_name), station["pos"]])
	var dead_targets: Array = []
	for target in targets:
		if not _walk_reachable_within(target[1] as Vector2, WALK_REACH):
			dead_targets.append(str(target[0]))
	check(dead_targets.is_empty(), "игрок дотягивается до всех целей (%d): недоступны %s" % [targets.size(), str(dead_targets)])


func _collect_blockers(node: Node, out: Array[Rect2]) -> void:
	if node is CollisionShape2D and node.get_parent() is StaticBody2D and (node as CollisionShape2D).shape is RectangleShape2D:
		var cs: CollisionShape2D = node as CollisionShape2D
		var body: Node2D = node.get_parent() as Node2D
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		var center: Vector2 = body.position + cs.position
		out.append(Rect2(center - size * 0.5, size))
	for child in node.get_children():
		_collect_blockers(child, out)


func _walk_reachable_within(point: Vector2, radius: float) -> bool:
	var radius_cells: int = int(ceil(radius / WALK_STEP))
	var tx: int = int(point.x / WALK_STEP)
	var ty: int = int(point.y / WALK_STEP)
	for dy in range(-radius_cells, radius_cells + 1):
		for dx in range(-radius_cells, radius_cells + 1):
			if float(dx * dx + dy * dy) * WALK_STEP * WALK_STEP > radius * radius:
				continue
			var x: int = tx + dx
			var y: int = ty + dy
			if x >= 0 and y >= 0 and x < _walk_w and y < _walk_h and _walk_seen[y * _walk_w + x] == 1:
				return true
	return false


## Продолжение после выхода в меню посреди финальной сцены погони: не выбирать направление заново.
func _section_chase_resume() -> void:
	print("== Погоня: продолжение после выхода в меню ==")
	await _free_main()
	UASaveFile.clear()
	await _open_main("")
	_drain("sign")
	await _frames(3)
	main._start_day(2)
	await _frames(2)
	_drain()
	var data: Dictionary = StoryScript.day(2)
	for id in (data.get("required", []) as Array):
		main._state.add_evidence(str(id))
	for flag_name in (data.get("required_flags", []) as Array):
		main._state.set_flag(str(flag_name), true)
	check(main._day_is_complete(), "день 2 подготовлен")
	main._state.set_flag("chase_done", true)
	main._state.set_flag("chase_choice", "guard")
	main._state.add_evidence("INCIDENT-24")
	main._save_game()
	await _free_main()
	await _open_main("resume")
	check(main._day == 2 and main._state.has_flag("chase_done"), "продолжение на дне 2 с пройденной погоней")
	main._on_exit_door()
	await _frames(3)
	check(main._vn.is_open(), "выход доигрывает сцену пробуждения, а не начинает выбор заново")
	_drain()
	await _frames(3)
	check(main._finished and main._hud.is_report_open(), "после пробуждения открыт отчёт дня 2")


## Битое сохранение: меню и «Продолжить» не падают, «Продолжить» не предлагается.
func _section_corrupt_saves_and_menu() -> void:
	print("== Битое сохранение: меню и продолжение ==")
	await _free_main()
	_write_save_raw("{\"day\": [1], \"minutes\": \"abc\", \"state\": 5, \"used\": 7}")
	check(not UASaveFile.exists(), "битое сохранение не считается сохранением")
	var pro: Node = load("res://scenes/prologue.tscn").instantiate()
	root.add_child(pro)
	await _frames(6)
	await create_timer(0.3).timeout
	check(pro._menu != null and pro._menu.is_open(), "меню пролога открылось с битым сохранением")
	check(not pro._menu._btn_continue.visible, "«Продолжить» скрыта при битом сохранении")
	check(pro._save_summary() == "", "сводка битого сохранения пуста")
	pro.queue_free()
	await _frames(3)
	await _open_main("resume")
	check(main._vn.is_open() and main._arrival_step == 0, "с битым сохранением «Продолжить» запускает новую смену")
	await _free_main()
	UASaveFile.clear()
	print("Проверок: ok=%d fails=%d" % [oks, fails])
