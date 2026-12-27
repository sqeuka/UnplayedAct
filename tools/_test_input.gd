extends SceneTree
## Регрессия ввода и интерфейса: VN (клавиши/клик/слои/панель), подсказка, журнал, пауза, настройки,
## выход в главное меню, главное меню пролога, VN пролога.
## Запуск: godot --path . -s res://tools/_test_input.gd --resolution 1280x720

const L: GDScript = preload("res://scripts/game/layout.gd")
const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")
var fails: int = 0
var oks: int = 0
var main: Node = null
const SAVE_ARTIFACTS: Array[String] = [
	"user://save.json",
	"user://save.json.tmp",
	"user://save.json.bak",
]
var _original_save_artifacts: Dictionary = {}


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

func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("WATCHDOG: тест ввода завис")
		paused = false
		_restore_save()
		quit(3))
	_run.call_deferred()


func _run() -> void:
	_protect_save()
	UASaveFile.clear()
	SettingsScript.load_settings()
	root.size = Vector2i(1280, 720)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	print("== VN: слои, панель, карточка цели ==")
	check(main._vn.is_open(), "VN открыта на старте")
	var vn: UAVN = main._vn
	check(vn._panel.z_index > vn._sprites["center"].z_index, "панель текста выше спрайта (%d > %d)" % [vn._panel.z_index, vn._sprites["center"].z_index])
	check(vn._name_panel.z_index > vn._sprites["center"].z_index, "табличка имени выше спрайта")
	check(vn._agenda_panel.z_index > vn._sprites["center"].z_index, "карточка цели выше спрайта (%d > %d)" % [vn._agenda_panel.z_index, vn._sprites["center"].z_index])
	check(vn._banner.z_index > vn._sprites["center"].z_index, "плашка-баннер выше спрайтов")
	check(vn._flash_rect.z_index > vn._sprites["center"].z_index, "вспышка выше спрайтов")
	check(vn._agenda_panel.visible, "карточка цели видна в открытии")
	check(vn._panel.position.y >= 0.0 and vn._panel.position.y + vn._panel.size.y <= 712.0, "панель текста в пределах экрана (y=%.0f..%.0f)" % [vn._panel.position.y, vn._panel.position.y + vn._panel.size.y])
	var need_h: float = vn._multiline_h(vn._text.text, 17) + 70.0
	check(vn._panel.size.y >= minf(need_h, 460.0), "высота панели под длину текста (%.0f >= %.0f)" % [vn._panel.size.y, need_h])
	print("== VN: клавиши E / цифры ==")
	var guard: int = 0
	while vn.is_open() and not vn._choices_active and guard < 200:
		guard += 1
		await _tap(KEY_E)
	check(vn._choices_active, "E довёл до встроенного выбора")
	check(vn._panel.z_index > vn._sprites["center"].z_index, "в выборе панель всё ещё выше спрайтов")
	check(vn._panel.position.y >= 0.0 and vn._panel.position.y + vn._panel.size.y <= 712.0, "панель выбора в пределах экрана (y=%.0f..%.0f)" % [vn._panel.position.y, vn._panel.position.y + vn._panel.size.y])
	await _tap(KEY_1)
	check(vn._result.has("sign"), "цифра 1 выбрала вариант (result=%s)" % str(vn._result))
	guard = 0
	while vn.is_open() and guard < 200:
		guard += 1
		await _tap(KEY_E)
	check(not vn.is_open(), "E закрывает VN-сцену")
	check(main._player.position == main.ARCHIVE_SPOT, "после катсцены Егор в архивной")
	check(main._player.controls_enabled(), "управление вернулось")
	print("== VN: клик мышью ==")
	main._on_item_activated(main._find_item("Tamara"))
	await _frames(4)
	check(main._vn.is_open(), "VN с Тамарой открыта")
	var g2: int = 0
	while main._vn.is_open() and g2 < 80:
		g2 += 1
		await _click(640.0, 370.0)
	check(not main._vn.is_open(), "клик закрывает VN")
	check(main._state.has_flag("lunch"), "реплика Тамары обработана (обед)")
	check(main._player.controls_enabled(), "управление вернулось после клика")
	print("== Движение WASD ==")
	main._player.position = Vector2(2050.0, 3000.0)
	main._player.velocity = Vector2.ZERO
	await create_timer(0.5).timeout
	var x0: float = main._player.position.x
	_send_key(KEY_D, true)
	await create_timer(0.5).timeout
	_send_key(KEY_D, false)
	await _frames(3)
	check(main._player.position.x > x0 + 20.0, "D двигает Егора (%.0f -> %.0f)" % [x0, main._player.position.x])
	print("== Подсказка без имён ==")
	main._player.position = Vector2(1150.0, 2625.0)
	main._player.velocity = Vector2.ZERO
	await create_timer(0.6).timeout
	await _frames(4)
	check(main._hud._prompt_row.visible, "подсказка действия видна у коробки")
	check(main._hud._prompt_text.text == "сверить бирку", "подсказка — только действие: «%s»" % main._hud._prompt_text.text)
	check(main._hud._prompt_key != null and main._hud._prompt_key.text == "E", "клавиша E на подсказке")
	print("== Журнал Tab / Esc ==")
	await _tap(KEY_TAB)
	await create_timer(0.38).timeout
	check(main._hud.is_journal_open(), "Tab открывает журнал")
	await _tap(KEY_TAB)
	await create_timer(0.38).timeout
	check(not main._hud.is_journal_open(), "Tab закрывает журнал")
	await _tap(KEY_TAB)
	await create_timer(0.38).timeout
	check(main._hud.is_journal_open(), "Tab снова открывает журнал")
	await _tap(KEY_ESCAPE)
	await create_timer(0.38).timeout
	check(not main._hud.is_journal_open(), "Esc закрывает журнал")
	check(main._player.controls_enabled(), "после журнала управление вернулось")
	print("== Пауза (Esc) ==")
	await _tap(KEY_ESCAPE)
	await create_timer(0.35).timeout
	check(main._menu != null and main._menu.is_open(), "Esc открывает меню паузы")
	check(main._menu.current_mode() == "pause", "режим паузы")
	check(paused, "дерево на паузе")
	check(not main._player.controls_enabled(), "игрок стоит на паузе")
	check(main._menu._pause_panel.visible and not main._menu._main_panel.visible, "видна панель паузы")
	await _tap(KEY_ESCAPE)
	await create_timer(0.35).timeout
	check(not main._menu.is_open() and not paused, "Esc снимает паузу")
	check(main._player.controls_enabled(), "управление вернулось после паузы")
	print("== Пауза → Журнал ==")
	await _tap(KEY_ESCAPE)
	await create_timer(0.35).timeout
	await _tap(KEY_DOWN)
	await _frames(3)
	await _tap(KEY_ENTER)
	await create_timer(0.45).timeout
	check(main._hud.is_journal_open(), "из паузы открылся журнал")
	check(not main._menu.is_open() and not paused, "пауза снята при переходе в журнал")
	await _tap(KEY_TAB)
	await create_timer(0.4).timeout
	check(not main._hud.is_journal_open(), "журнал закрыт")
	print("== Настройки: скорость текста и угол зрения ==")
	await _tap(KEY_ESCAPE)
	await create_timer(0.35).timeout
	main._menu._open_sub("settings")
	await create_timer(0.3).timeout
	check(main._menu.current_sub() == "settings" and main._menu._sub_panel.visible, "открылись настройки")
	main._menu._on_text_speed(2)
	main._menu._on_fov(false)
	await create_timer(0.35).timeout
	check(SettingsScript.text_speed == 2, "скорость текста: быстро")
	check(SettingsScript.fov_enabled == false, "угол зрения выключен")
	check(FileAccess.file_exists("user://settings.cfg"), "настройки сохранены в settings.cfg")
	check(SettingsScript.fov_enabled == false, "FOV выключен в настройках")
	await _tap(KEY_ESCAPE)
	await create_timer(0.3).timeout
	check(main._menu.current_sub() == "" and main._menu._pause_panel.visible, "Esc из настроек — назад в паузу")
	await _tap(KEY_ESCAPE)
	await create_timer(0.45).timeout
	check(not paused and not main._menu.is_open(), "пауза снята после настроек")
	await _frames(6)
	check(main._fov._rect.visible == false, "FOV скрыт после возврата в игру")
	main._menu._on_fov(true)
	await _frames(8)
	check(main._fov._rect.visible == true, "FOV включается обратно настройкой")
	check(main._fov._mat != null, "материал FOV жив")
	main._on_item_activated(main._find_item("Pavel"))
	await _frames(4)
	check(main._vn.is_open(), "VN с Павлом открыт для проверки скорости")
	check(main._vn._type_speed > 80.0, "быстрая печать применена (%.0f)" % main._vn._type_speed)
	var g3: int = 0
	while main._vn.is_open() and g3 < 80:
		g3 += 1
		await _click(640.0, 370.0)
	main._menu._open_sub("credits")
	await create_timer(0.2).timeout
	check(main._menu.current_sub() == "credits", "открылись титры")
	main._menu._back_from_sub()
	await _frames(4)
	check(main._menu.current_sub() == "", "возврат из титров")
	main._menu.close()
	await _frames(3)
	main._menu._on_text_speed(1)
	await _frames(3)
	check(SettingsScript.text_speed == 1 and SettingsScript.fov_enabled == true, "настройки возвращены")
	print("== Выход в главное меню ==")
	await _tap(KEY_ESCAPE)
	await create_timer(0.35).timeout
	main._menu._on_exit_to_menu()
	await create_timer(1.4).timeout
	var pro: Node = current_scene
	check(pro != null and str(pro.name).to_lower() == "prologue", "переход в пролог (current_scene=%s)" % (str(pro.name) if pro != null else "null"))
	check(pro != null and pro._menu != null and pro._menu.is_open(), "в прологе открылось главное меню")
	check(pro != null and pro._phase != "evening", "пролог ждёт выбора в меню")
	check(FileAccess.file_exists("user://save.json"), "перед выходом в меню смена сохранена")
	if main != null and is_instance_valid(main):
		main.queue_free()
	await _frames(6)
	print("== Главное меню пролога: продолжить / новая игра ==")
	if pro == null:
		check(false, "пролог не загрузился — дальше не проверить")
	else:
		await create_timer(0.5).timeout
		check(pro._menu.current_mode() == "main", "режим главного меню")
		check(pro._menu._btn_continue.visible, "кнопка «Продолжить» видна при сохранении")
		check("День 1" in pro._menu._save_info_label.text, "сводка сохранения: «%s»" % pro._menu._save_info_label.text)
		await _tap(KEY_DOWN)
		await _frames(3)
		await _tap(KEY_ENTER)
		await create_timer(0.7).timeout
		check(not pro._menu.is_open(), "«Новая игра» закрывает меню")
		check(pro._phase == "evening", "«Новая игра» запускает вечер в квартире")
		check(UASession.next_mode == "", "«Новая игра» сбрасывает режим перехода")
		print("== Пролог: VN ==")
		var pages: Array[String] = ["Алина: «Ну что, готов?»", "Егор: «Почти. Дай пять минут».", "Алина: «Тогда выходим»."]
		pro._start_dialogue("Алина", "portrait_alina", pages)
		await _frames(10)
		check(pro._vn.is_open(), "диалог пролога идёт как VN-сцена")
		check(pro._vn._bg_name == "home", "фон пролога: home")
		check(pro._vn._cast == ["alina"], "в кадре Алина")
		check(pro._vn._panel.z_index > pro._vn._sprites["center"].z_index, "в прологе панель выше спрайта")
		var g4: int = 0
		while pro._vn.is_open() and g4 < 60:
			g4 += 1
			await _click(640.0, 370.0)
		check(not pro._vn.is_open(), "клик закрывает диалог пролога")
		check(not pro._dialogue_open, "флаг диалога сброшен")
		pro.queue_free()
		await _frames(4)
	print("")
	print("ИТОГ: ok=%d fails=%d" % [oks, fails])
	SettingsScript.set_text_speed(1)
	SettingsScript.set_fov(true)
	_restore_save()
	quit(0 if fails == 0 else 1)
