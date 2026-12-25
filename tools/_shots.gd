extends SceneTree
## Скриншоты ключевых экранов (запускать в оконном режиме, не headless):
## главное меню, настройки, титры, VN с карточкой цели и панелью, выбор, пауза, FOV, журнал, день 2, запись.
var main: Node = null
var _had_user_save: bool = false
var _backup_text: String = ""

func _protect_save() -> void:
	_had_user_save = FileAccess.file_exists("user://save.json")
	if not _had_user_save:
		return
	var file: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	if file != null:
		_backup_text = file.get_as_text()
		file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))

func _restore_save() -> void:
	if _had_user_save:
		var file: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
		if file != null:
			file.store_string(_backup_text)
			file.close()
	elif FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))

func _initialize() -> void:
	_run.call_deferred()

func _save(shot_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://_review/shot_%s.png" % shot_name)
	print("shot: ", shot_name, " ", img.get_size())

func _drain(choice_id: String = "sign") -> void:
	var guard: int = 0
	while main._vn.is_open() and guard < 500:
		guard += 1
		if main._vn._choices_active:
			main._vn._on_choice_pressed(choice_id)
		else:
			main._vn.advance()

func _advance_to_choice() -> void:
	var guard: int = 0
	while main._vn.is_open() and not main._vn._choices_active and guard < 200:
		guard += 1
		main._vn.advance()

func _run() -> void:
	_protect_save()
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	root.size = Vector2i(1280, 720)
	# --- главное меню (пролог) ---
	var pro: Node = load("res://scenes/prologue.tscn").instantiate()
	root.add_child(pro)
	await create_timer(1.1).timeout
	await _save("12_main_menu")
	pro._menu._open_sub("settings")
	await create_timer(0.4).timeout
	await _save("13_settings")
	pro._menu._back_from_sub()
	await create_timer(0.3).timeout
	pro._menu._open_sub("credits")
	await create_timer(0.4).timeout
	await _save("14_credits")
	pro._menu._back_from_sub()
	await create_timer(0.3).timeout
	pro._on_menu_new_game()
	await create_timer(0.8).timeout
	var pages: Array[String] = ["Алина: «Ну что, готов?»", "Егор: «Почти. Дай пять минут».", "Алина: «Тогда выходим»."]
	pro._start_dialogue("Алина", "portrait_alina", pages)
	await create_timer(0.9).timeout
	await _save("15_prologue_vn")
	var g0: int = 0
	while pro._vn.is_open() and g0 < 40:
		g0 += 1
		pro._vn.advance()
	pro.queue_free()
	await create_timer(0.5).timeout
	# --- театр: открытие ---
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	await _save("01_arrival_vn")
	# крупный план Марины (строка 8)
	var g1: int = 0
	while main._vn.is_open() and g1 < 7:
		g1 += 1
		main._vn.advance()
	await create_timer(0.45).timeout
	await _save("03_vn_closeup")
	_advance_to_choice()
	await create_timer(0.35).timeout
	await _save("02_vn_choice")
	main._vn._on_choice_pressed("sign")
	await create_timer(0.25).timeout
	_drain()
	await create_timer(0.6).timeout
	# --- пауза и настройки из игры ---
	main._open_pause()
	await create_timer(0.5).timeout
	await _save("16_pause")
	main._menu._open_sub("settings")
	await create_timer(0.4).timeout
	await _save("17_pause_settings")
	main._menu._back_from_sub()
	await create_timer(0.25).timeout
	main._menu._on_resume()
	await create_timer(0.5).timeout
	# --- архивная, FOV, подсказка ---
	main._player.position = Vector2(1180.0, 2620.0)
	main._player.velocity = Vector2.ZERO
	await create_timer(0.9).timeout
	await _save("04_archive_fov")
	main._player.position = Vector2(1120.0, 2640.0)
	await create_timer(0.6).timeout
	await _save("05_archive_prompt")
	# --- журнал ---
	main._hud.set_journal_open(true)
	main._refresh_hud()
	await create_timer(0.55).timeout
	await _save("08_journal")
	main._hud.set_journal_open(false)
	await create_timer(0.4).timeout
	# --- мастерская и VN с Павлом ---
	main._player.position = Vector2(2080.0, 1130.0)
	await create_timer(0.9).timeout
	await _save("06_workshop_fov")
	main._on_item_activated(main._find_item("Pavel"))
	await create_timer(0.9).timeout
	await _save("07_vn_pavel")
	_drain()
	await create_timer(0.4).timeout
	# --- день 2: вступление с баннером и выбором тональности ---
	main._day = 2
	main._day_data = load("res://scripts/game/story.gd").day(2)
	main._start_day(2)
	await create_timer(0.95).timeout
	await _save("18_day2_banner")
	_advance_to_choice()
	await create_timer(0.4).timeout
	await _save("19_day2_choice")
	main._vn._on_choice_pressed("empathy")
	await create_timer(0.3).timeout
	_drain()
	await create_timer(0.6).timeout
	# --- запись за дверью административной ---
	main._state.set_flag("admin_key", true)
	main._player.position = Vector2(1900.0, 1830.0)
	await create_timer(0.9).timeout
	await _save("09_admin_corridor")
	main._on_item_activated(main._find_item("AdminDoor"))
	await create_timer(1.0).timeout
	await _save("10_vn_recording")
	_drain()
	await create_timer(0.6).timeout
	await _save("11_rec_choice")
	_restore_save()
	quit(0)
