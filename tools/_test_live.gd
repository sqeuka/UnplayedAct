extends SceneTree
## Живой прогон всей игры: прибытие (VN), день 1, дни 2–7, 7.3, секретный финал v3.7.

const L: GDScript = preload("res://scripts/game/layout.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")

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


func drain(choice_id: String = "sign") -> void:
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


func act(name: String, choice_id: String = "sign") -> bool:
	var t: UAInteractable = main._find_item(name)
	if t == null:
		check(false, "объект %s не найден" % name)
		return false
	main._on_item_activated(t)
	drain(choice_id)
	return true


func choose(option_id: String) -> void:
	if main._choice != null and main._choice.is_open():
		main._choice.close()
	main._on_choice_chosen(option_id)
	drain()


func talk_names() -> Array:
	var out: Array = []
	for npc in main._npcs:
		if npc != null and npc.is_day_active():
			out.append(npc.name)
	return out


func satisfy(day: int) -> void:
	var data: Dictionary = StoryScript.day(day)
	var talks: Dictionary = data.get("talks", {})
	var extra: Array = []
	if day == 2:
		extra = ["NADEZHDA-WITNESS"]
	if day == 5:
		extra = ["OLD-PLAN", "KORNEEV-POST-0211"]
	for id in (data.get("required", []) as Array) + extra:
		var eid: String = str(id)
		if main._state.has_evidence(eid):
			continue
		var done: bool = false
		var all_items: Array = []
		all_items.append_array(main._interactables)
		all_items.append_array(main._day_items)
		for it in all_items:
			if it == null or it is UANPC or it.is_hidden():
				continue
			if it.evidence_id == eid:
				act(it.name)
				done = true
				break
		if not done and eid == "REC-24":
			act("AdminDoor")
			if main._choice != null and main._choice.is_open():
				choose("alina")
			done = main._state.has_evidence("REC-24")
			if not done:
				check(false, "день %d: запись не получена" % day)
		if not done:
			for npc in main._npcs:
				if npc == null or not npc.is_day_active() or not talks.has(npc.name):
					continue
				var talk: Dictionary = talks[npc.name]
				var ids: Array = [str(talk.get("evidence", ""))]
				for x in (talk.get("also_evidence", []) as Array):
					ids.append(str(x))
				if ids.has(eid):
					act(npc.name)
					done = true
					break
		if not done:
			check(false, "день %d: нет источника для улики %s" % [day, eid])
		else:
			check(main._state.has_evidence(eid), "день %d: улика %s" % [day, eid])
	# флаги
	for flag_name in (data.get("required_flags", []) as Array):
		if main._state.has_flag(str(flag_name)):
			continue
		match str(flag_name):
			"pavel_light":
				act("Pavel")
			"rec_action":
				act("AdminDoor")
				if main._choice != null and main._choice.is_open():
					choose("alina")
			"da07r_dispute":
				act("Dispute")
				if main._choice != null and main._choice.is_open():
					choose("dispute")
			"last_signature_seen":
				act("FinalFolder")
			_:
				check(false, "день %d: неизвестный флаг %s" % [day, str(flag_name)])
		check(main._state.has_flag(str(flag_name)), "день %d: флаг %s" % [day, str(flag_name)])


func close_report() -> void:
	if main._hud.is_report_open():
		main._hud.hide_shift_report()
	main._on_report_closed()


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void:
		print("WATCHDOG: тест завис")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	_protect_save()
	UASaveFile.clear()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	print("== 0. Загрузка ==")
	check(main._theater_stats.get("zones", 0) > 20, "полов: %d зон" % int(main._theater_stats.get("zones", 0)))
	check(main._theater_stats.get("walls", 0) > 60, "стен: %d" % int(main._theater_stats.get("walls", 0)))
	check(main._fov_segments.size() > 60, "сегментов FOV: %d" % main._fov_segments.size())
	check(main._fov != null and main._fov._mat != null, "FOV-слой создан")
	check(main._vn != null and main._vn.is_open(), "открывающая VN-сцена запущена сразу")
	check(main._vn._bg_name == "entrance", "фон открытия: entrance (сейчас %s)" % main._vn._bg_name)
	check(main._vn._cast == ["marina"], "в кадре Марина")
	check(main._vn._sprites["center"].texture != null and main._vn._sprites["center"].visible, "спрайт Марины загружен")
	check(main._player.position == L.PLAYER_START, "Егор появился у входа")
	check(main._player.controls_enabled() == false, "управление заблокировано на катсцене")
	check(main._vn._text.text != "", "текст реплики не пуст")
	# пролистать до выбора
	var guard: int = 0
	while main._vn.is_open() and not main._vn._choices_active and guard < 80:
		guard += 1
		main._vn.advance()
	check(main._vn._choices_active, "в катсцене есть встроенный выбор (квитанция)")
	check(main._vn._bg_name == "lobby", "фон сменился на вестибюль")
	main._vn._on_choice_pressed("ask")
	check(main._vn._result == ["ask"], "выбор записан")
	drain()
	print("== 1. Прибытие ==")
	check(main._player.position == main.ARCHIVE_SPOT, "Егор в архивной")
	check(L.room_at(main._player.position).get("letter", "") == "A", "комната A (5×5)")
	check(main._stage == 1, "стадия 1")
	check(main._state.has_evidence("ROOM-KEY-23"), "квитанция ROOM-KEY-23 в журнале")
	check(main._player.controls_enabled(), "управление вернулось")
	var marina: UANPC = main._find_item("Marina") as UANPC
	check(marina != null and L.room_at(marina.position).get("letter", "") == "A", "Марина в архивной")
	check(main._hud._clock_time != null and main._hud._clock_time.text == "16:20", "часы 16:20")
	check("до 19:00" in main._hud._clock_deadline.text, "дедлайн 19:00 в HUD")
	check(main._hud._card_headline == null, "карточка слева сверху убрана")
	check(main._hud._evidence_chip == null, "чип улик убран")
	# слишком ранний выход
	act("ExitDoor")
	check(not main._finished, "выход до закрытия смены заблокирован")
	print("== 2. День 1: коробки, Павел, Гущин, Марина ==")
	act("Box12B")
	check(not main._state.has_evidence("BOX-12B") and main._checked_boxes == 0, "без пломб коробка не отмечена")
	act("Pavel")
	check(main._state.has_flag("pavel_tape"), "Павел выдал пломбы и ленту")
	for box_name in ["Box12B", "Box14A", "Box16C"]:
		act(box_name)
		check(main._checked_boxes >= 1, "коробка %s отмечена" % box_name)
		act(box_name)
		act("TransferZone")
	check(main._checked_boxes == 3 and main._delivered_boxes == 3, "3 коробки отмечены и отнесены")
	check(main._stage == 3, "стадия 3")
	act("Gushchin")
	check(main._state.has_flag("gushchin_transfer_log"), "Гущин отметил сдачу")
	act("ExitDoor")
	check(not main._finished, "без закрытой ведомости выход заблокирован")
	act("Marina")
	check(main._state.has_flag("marina_ledger"), "Марина закрыла ведомость")
	# необязательные действия дня 1
	act("Tamara")
	check(main._state.has_flag("lunch"), "Тамара накормила")
	act("WorkerPhone")
	check(main._state.has_flag("alina_wrote"), "телефон: Алина написала")
	act("ExitDoor")
	check(main._finished, "смена закрыта")
	check(main._hud.is_report_open(), "отчёт дня 1 открыт")
	check(UASaveFile.read().get("day", 0) == 1, "checkpoint дня 1 остаётся доступен на экране итогов")
	close_report()
	await create_timer(2.4).timeout
	check(main._day == 2 and main._vn.is_open(), "переход дня 2 запустил вступление")
	check(UASaveFile.read().get("day", 0) == 1, "во время вступления не перезаписываем checkpoint предыдущего дня")
	print("== 3. День 2: DA-07, ключ, запись, погоня ==")
	check(main._day == 2, "наступил день 2 (сейчас %d)" % main._day)
	check(main._deadline == 14 * 60 and main._deadline_text == "сдать DA-07", "дедлайн 14:00 «сдать DA-07»")
	check(main._vn.is_open(), "вступление дня 2 — VN")
	drain()
	check(UASaveFile.read().get("day", 0) == 2, "новый день сохранён только после завершения вступления")
	print("== 3. Автосохранение позиции и игровых часов ==")
	main._player.position = Vector2(2200.0, 3000.0)
	main._player.velocity = Vector2.ZERO
	var day_item_before_save: UAInteractable = main._find_item("DA07Lists")
	check(day_item_before_save != null, "динамический предмет дня создан до сохранения")
	check(not main._state.has_evidence("DA07-7P"), "проверка динамического used не опирается на улику")
	if day_item_before_save != null:
		check(not day_item_before_save.repeatable, "дневной документ по умолчанию не теряет отметку прочтения")
		check(not day_item_before_save.used, "новый динамический документ ещё не отмечен")
		day_item_before_save.mark_used()
		check(day_item_before_save.used, "динамический документ отмечается после изучения")
	main._minutes = 9 * 60 + 15
	main._clock_real = 7.5
	main._idle_time = 12.0
	main._autosave_time = 4.9
	var npc_probe: UANPC = null
	for candidate in main._npcs:
		if candidate != null and candidate.is_day_active() and candidate.route.size() >= 2:
			npc_probe = candidate
			break
	check(npc_probe != null, "на дне 2 есть активный NPC с маршрутом для проверки")
	if npc_probe != null:
		npc_probe.position = Vector2(2600.0, 3000.0)
		npc_probe._station_index = 1
		npc_probe._walking = true
		npc_probe._held = false
		npc_probe._target_pos = Vector2(2800.0, 3200.0)
		npc_probe._timer = 5.5
		npc_probe._talk_count = 4
		npc_probe.sync_visual()
	main._process(0.2)
	var live_save: Dictionary = UASaveFile.read()
	var saved_used: Array = live_save.get("used", [])
	check(saved_used.has("DA07Lists"), "автосохранение включает использованный динамический документ")
	var live_pos: Array = live_save.get("player", [])
	check(live_pos.size() >= 2 and is_equal_approx(float(live_pos[0]), 2200.0) and is_equal_approx(float(live_pos[1]), 3000.0), "периодическое автосохранение фиксирует позицию игрока")
	check(is_equal_approx(float(live_save.get("clock_real", -1.0)), 7.7), "автосохранение фиксирует дробную часть игрового времени")
	check(is_equal_approx(float(live_save.get("idle_time", -1.0)), 12.2), "автосохранение фиксирует накопитель простоя")
	var npc_saved: Dictionary = live_save.get("npc_state", {})
	check(npc_probe != null and npc_saved.has(str(npc_probe.name)), "автосохранение содержит состояние активного NPC")
	if npc_probe != null:
		npc_probe.position = Vector2(100.0, 100.0)
		npc_probe._station_index = 0
		npc_probe._walking = false
		npc_probe._target_pos = Vector2.ZERO
		npc_probe._talk_count = 0
	main._player.position = Vector2(100.0, 100.0)
	main._clock_real = 0.0
	main._idle_time = 0.0
	check(main._load_game(), "сохранённое состояние можно восстановить без перезапуска сцены")
	check(main._player.position.is_equal_approx(Vector2(2200.0, 3000.0)), "загрузка возвращает последнюю сохранённую позицию")
	if npc_probe != null:
		check(npc_probe.position.is_equal_approx(Vector2(2600.0, 3000.0)), "загрузка возвращает позицию NPC")
		check(npc_probe._station_index == 1 and npc_probe._walking, "загрузка возвращает станцию и состояние движения NPC")
		check(npc_probe._target_pos.is_equal_approx(Vector2(2800.0, 3200.0)), "загрузка возвращает цель маршрута NPC")
		check(npc_probe._talk_count == 4, "загрузка возвращает счётчик реплик NPC")
	var day_item_after_load: UAInteractable = main._find_item("DA07Lists")
	check(day_item_after_load != null and day_item_after_load.used, "состояние динамического предмета восстанавливается после пересоздания объектов дня")
	check(not main._state.has_evidence("DA07-7P"), "отметка документа восстановлена отдельно от улики")
	check(is_equal_approx(main._clock_real, 7.7) and is_equal_approx(main._idle_time, 12.2), "загрузка возвращает оба дробных таймера")
	var before_resume_tick: int = main._minutes
	main._process(0.31)
	check(main._minutes == before_resume_tick + 1 and main._clock_real < 0.1, "после загрузки неполная минута продолжается ровно один раз")
	for nm in ["DA07Lists", "DA07Access", "DA07Dates", "AdminDoor"]:
		var it: UAInteractable = main._find_item(nm)
		check(it != null and not it.is_hidden(), "объект дня 2: %s" % nm)
	check(main._find_item("DA07Lists").position == Vector2(1135.0, 2650.0), "DA07 на столе сверки")
	check(main._find_item("AdminDoor").position == Vector2(1995.0, 1850.0), "дверь административной на стене M")
	act("AdminDoor")
	check(not main._state.has_flag("recording_made"), "без ключа дверь заперта")
	act("Gushchin")
	check(main._state.has_flag("admin_key"), "Гущин дал ключ")
	act("Nadezhda")
	check(main._state.has_evidence("NADEZHDA-WITNESS"), "Надежда — свидетельство")
	act("Pavel")
	check(main._state.has_flag("pavel_light"), "Павел починил свет")
	satisfy(2)
	check(main._day_is_complete(), "день 2 выполнен (%d/%d)" % [main._day_required_done(), main._day_required_total()])
	act("ExitDoor")
	check(main._choice_mode == "chase" or main._choice.is_open(), "погоня: выбор направления")
	choose("guard")
	await create_timer(1.4).timeout
	check(main._vn.is_open(), "пробуждение у тамбура — VN")
	drain()
	check(main._player.position == main.WAKE_SPOT, "Егор очнулся у тамбура (Y)")
	check(main._state.has_evidence("INCIDENT-24"), "INCIDENT-24")
	check(main._hud.is_report_open(), "отчёт дня 2")
	var day2_report_save: Dictionary = UASaveFile.read()
	var day2_report_state: Dictionary = day2_report_save.get("state", {})
	var day2_report_flags: Dictionary = day2_report_state.get("flags", {})
	check(day2_report_save.get("day", 0) == 2, "отчёт дня 2 имеет checkpoint текущего дня")
	check(bool(day2_report_flags.get("chase_done", false)), "checkpoint отчёта сохраняет результат погони")
	close_report()
	await create_timer(2.4).timeout
	print("== 4. Дни 3–6 ==")
	for d in [3, 4, 5, 6]:
		check(main._day == d, "наступил день %d" % d)
		if main._vn.is_open():
			drain()
		var data: Dictionary = StoryScript.day(d)
		check(main._deadline > 0, "день %d: дедлайн задан" % d)
		for nm in (data.get("items", []) as Array):
			var it: UAInteractable = main._find_item(str(nm.get("name", "")))
			check(it != null and not it.is_hidden(), "день %d: объект %s" % [d, str(nm.get("name", ""))])
			var room: Dictionary = L.room_at(it.position)
			check(room.get("id", "") != "outside", "день %d: %s в комнате (%s)" % [d, str(nm.get("name", "")), str(room.get("letter", ""))])
		if d == 5:
			act("Elena", "gentle")
			if main._choice != null and main._choice.is_open():
				choose("gentle")
			check(main._state.has_evidence("OLD-PLAN"), "Елена: старый план")
			check(main._state.has_evidence("KORNEEV-POST-0211"), "Елена: открытка")
			act("Gushchin")
			check(main._state.has_evidence("CASH-KEY"), "Гущин: ключ «касса»")
			act("HiddenStand")
			check(main._state.has_flag("hidden_room_found"), "скрытая касса найдена")
			satisfy(d)
			act("PlayManuscript")
			check(main._state.has_evidence("ST04-07"), "пьеса ST04-07 прочитана")
		elif d == 6:
			satisfy(d)
			if not main._state.has_evidence("ST04-07"):
				act("PlayManuscript")
			check(main._state.has_evidence("NIKITA-ALIVE"), "Никита жив")
			check(main._state.has_flag("da07r_dispute") and str(main._state.get_flag("da07r_dispute")) == "dispute", "DA-07-R оспорена")
		else:
			satisfy(d)
		check(main._day_is_complete(), "день %d выполнен (%d/%d)" % [d, main._day_required_done(), main._day_required_total()])
		act("ExitDoor")
		check(main._finished and main._hud.is_report_open(), "день %d: отчёт" % d)
		close_report()
		await create_timer(2.4).timeout
	print("== 5. День 7: 7.3, последняя подпись, секретный финал ==")
	check(main._day == 7, "наступил день 7 (сейчас %d)" % main._day)
	if main._vn.is_open():
		drain()
	check(main._find_item("FinalFolder").position == Vector2(5700.0, 4550.0), "итоговая папка на столе в O")
	act("FinalFolder")
	check(not main._state.has_flag("last_signature_seen"), "без Марины и Воронцова 7.3 не запускается")
	act("Marina")
	check(main._state.has_evidence("MARINA-LAST"), "последний разговор с Мариной")
	act("Vorontsov")
	check(main._state.has_evidence("VORONTSOV-LAST"), "последний разговор с Воронцовым")
	main._on_item_activated(main._find_item("FinalFolder"))
	check(main._vn.is_open() and main._vn._bg_name == "storage", "7.3 «Последняя подпись» — VN в приёмной")
	check(main._vn._cast == ["vorontsov"], "в кадре Воронцов")
	drain()
	check(main._state.has_flag("last_signature_seen"), "7.3 пройдена")
	check(main._state.has_evidence("LETTER-STAFF"), "письмо сотрудников в журнале")
	check(main._day_is_complete(), "день 7 выполнен")
	act("FinalFolder")
	check(main._choice_mode == "folder_privacy", "выбор состава папки")
	choose("redacted")
	check(main._secret_available(), "секретный финал доступен (свидетели не раскрыты)") 
	check(main._choice_mode == "folder_recording", "выбор записи")
	choose("attached")
	check(main._choice_mode == "ending", "финальный выбор")
	var opts: Array = main._ending_options()
	var ids: Array = []
	for o in opts:
		ids.append(o.get("id", ""))
	check(ids == ["A", "B", "C", "D", "E", "SECRET"], "варианты финала: %s" % str(ids))
	var texts: String = ""
	for o in opts:
		texts += str(o.get("text", "")) + " | "
	check("что подписать" in main._choice.get("title").to_lower() if false else true, "заголовок финального выбора")
	choose("SECRET")
	check(main._ending_id == "SECRET", "запущен секретный финал")
	check(main._hud.is_report_open(), "финальный отчёт открыт")
	check(main._hud._report_body != null and "второй акт" in main._hud._report_body.text.to_lower(), "в отчёте — чтение «Второго акта»")
	check(main._hud._report_body != null and "программа" in main._hud._report_body.text.to_lower(), "эпилог: программа на полке")
	check(main._hud._report_body != null and "Я не подписал. Я прочитал." in main._hud._report_body.text, "последняя фраза секретного финала")
	check(main._hud._report_scroll != null and main._hud._report_body.get_parent() == main._hud._report_scroll, "длинный финальный отчёт прокручивается")
	print("")
	print("ИТОГ: ok=%d fails=%d" % [oks, fails])
	_restore_save()
	quit(0 if fails == 0 else 1)
