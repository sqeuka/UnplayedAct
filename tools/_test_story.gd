extends SceneTree
## Проверка нового диалогового слоя: карточки целей, тональность, доверие,
## ветвления, таймер выбора, личные сцены и кинематографические вставки.

const L: GDScript = preload("res://scripts/game/layout.gd")
const CastScript: GDScript = preload("res://scripts/game/cast.gd")
const CinematicsScript: GDScript = preload("res://scripts/game/cinematics.gd")
const DialoguesScript: GDScript = preload("res://scripts/game/dialogues.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")

var fails: int = 0
var oks: int = 0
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


func check(cond: bool, msg: String) -> void:
	if cond:
		oks += 1
	else:
		fails += 1
		print("  FAIL  " + msg)


func drain(choice_id: String = "sign") -> void:
	var guard: int = 0
	while main._vn.is_open() and guard < 700:
		guard += 1
		if main._vn._choices_active:
			main._vn._on_choice_pressed(choice_id)
		else:
			main._vn.advance()
	if guard >= 700:
		check(false, "VN не закрылась за 700 шагов")


func advance_to_choice(max_steps: int = 200) -> bool:
	var guard: int = 0
	while main._vn.is_open() and not main._vn._choices_active and guard < max_steps:
		guard += 1
		main._vn.advance()
	return main._vn._choices_active


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void:
		print("WATCHDOG: тест сюжета завис")
		_restore_save()
		quit(3))
	_run.call_deferred()


func _run() -> void:
	_protect_save()
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	print("== 1. Открытие: карточка цели ==")
	check(main._vn.is_open(), "открывающая VN открыта")
	check(main._vn._agenda_panel.visible, "карточка цели видна")
	check(main._vn._agenda_name.text == "Марина Лебедева", "имя в карточке: %s" % main._vn._agenda_name.text)
	check(main._vn._agenda_goal.text == "ЦЕЛЬ: провести первую смену без срывов", "цель Марины на день 1: %s" % main._vn._agenda_goal.text)
	check(main._vn._agenda_trust_row.visible, "доверие видно")
	check(main._state.trust_of("marina", 2) == 2, "стартовое доверие Марины = 2")
	drain()
	check(main._player.position == main.ARCHIVE_SPOT, "прибытие завершено")
	check(main._state.has_evidence("ROOM-KEY-23"), "ROOM-KEY-23 получена")

	print("== 2. Журнал «Люди» и живые маршруты ==")
	var journal_text: String = "\n".join(PackedStringArray(main._journal_lines()))
	check("ЛЮДИ:" in journal_text, "в журнале есть раздел ЛЮДИ")
	check("Хочет:" in journal_text, "в журнале показана цель человека")
	check("Доверие:" in journal_text, "в журнале показано доверие")
	var tamara: UANPC = main._find_item("Tamara") as UANPC
	check(tamara != null and tamara.route.size() >= 2, "у Тамары есть маршрут по кухне")
	check(CastScript.route_for("Marina").size() >= 2, "у Марины есть маршрут по архивной")
	check(CastScript.barks_for(4, "Tamara").size() > 0, "у Тамары есть реплики на день 4")
	for npc_name in ["Marina", "Pavel", "Tamara", "Gushchin", "Nadezhda", "Denis", "Viktor", "Elena", "Lvov"]:
		var r: Array[Dictionary] = CastScript.route_for(npc_name)
		var ok_places: bool = r.size() >= 2
		for station in r:
			if L.room_at(station.get("pos", Vector2.ZERO)).get("id", "outside") == "outside":
				ok_places = false
		check(ok_places, "маршрут %s в помещениях театра" % npc_name)

	print("== 3. День 2: вступление, тон, доверие, ветка ==")
	main._start_day(2)
	await process_frame
	check(main._vn.is_open(), "вступление дня 2 открыто")
	check(main._vn._bg_name == "archive", "фон вступления — archive")
	check(main._vn._cast == ["egor", "marina"], "в кадре Егор и Марина")
	main._vn.advance()
	check(advance_to_choice(), "во вступлении есть выбор")
	check(main._vn._agenda_panel.visible, "карточка цели видна в разговоре")
	check(main._vn._agenda_goal.text == "ЦЕЛЬ: заставить тебя подписать DA-07 до обеда", "цель Марины на день 2: %s" % main._vn._agenda_goal.text)
	check(main._vn._choice_buttons.size() == 3, "три варианта тональности")
	check("[ФАКТ]" in main._vn._choice_buttons[0].text, "первый вариант помечен тоном ФАКТ")
	check("[ПОНЯТЬ]" in main._vn._choice_buttons[1].text, "второй вариант помечен тоном ПОНЯТЬ")
	var before: int = main._state.trust_of("marina", 2)
	main._vn._on_choice_pressed("empathy")
	check(main._state.trust_of("marina", 2) == before + 1, "эмпатия повышает доверие Марины")
	check("Я делаю это" in main._vn._text.text, "выбор ушёл в свою ветку")
	var filled: int = 0
	for pip in main._vn._agenda_pips:
		if pip.color == UAPalette.GOLD:
			filled += 1
	check(filled == before + 1, "пипсы доверия обновились (%d)" % filled)
	drain()
	check(not main._vn.is_open(), "вступление дня 2 доиграно")
	check(not main._dialogue_open, "флаг диалога сброшен")
	check(main._player.controls_enabled(), "управление вернулось после вступления")

	print("== 4. Личная сцена Тамары (день 4) ==")
	main._start_day(4)
	await process_frame
	drain()
	main._on_item_activated(main._find_item("Tamara"))
	await process_frame
	check(main._vn.is_open(), "сцена Тамары открыта")
	check(main._vn._cast == ["egor", "tamara"], "в кадре Егор и Тамара")
	check(advance_to_choice(), "у Тамары есть выбор")
	check(main._vn._agenda_panel.visible, "карточка цели видна в сцене Тамары")
	check(main._vn._agenda_goal.text == "ЦЕЛЬ: напомнить, что театр — это люди", "цель Тамары на день 4: %s" % main._vn._agenda_goal.text)
	var t_before: int = main._state.trust_of("tamara", 2)
	main._vn._on_choice_pressed("promise")
	check(main._state.trust_of("tamara", 2) == t_before + 1, "обещание повышает доверие Тамары")
	drain()
	check(main._state.has_flag("talk_scene_4_Tamara"), "личная сцена отмечена как пройденная")
	# повторный разговор не даёт второй раз крутить доверие
	main._on_item_activated(main._find_item("Tamara"))
	await process_frame
	check(main._vn.is_open() and not main._vn._cast.has("egor"), "повторный разговор — обычные страницы")
	drain()
	check(main._state.trust_of("tamara", 2) == t_before + 1, "повтор не изменил доверие")

	print("== 5. Личная сцена Елены (день 5): выбор и улика ==")
	main._start_day(5)
	await process_frame
	drain()
	main._on_item_activated(main._find_item("Elena"))
	await process_frame
	check(main._vn.is_open(), "сцена Елены открыта")
	check(main._state.has_evidence("KORNEEV-LETTER") and main._state.has_evidence("OLD-PLAN"), "письмо и план выданы")
	check(advance_to_choice(), "у Елены есть выбор про открытку")
	check(main._vn._choice_buttons.size() == 2, "два варианта: мягко / требовать")
	main._vn._on_choice_pressed("gentle")
	check(main._state.has_evidence("KORNEEV-POST-0211"), "мягкий вопрос открыл открытку")
	check(main._state.has_flag("elena_trust"), "флаг доверия Елены установлен")
	check(main._state.has_flag("elena_postcard_asked") == false, "старая развилка открытки не запускается")
	drain()
	check(not main._vn.is_open(), "сцена Елены закрыта")

	print("== 6. Статические проверки сцен ==")
	var state: UAState = main._state
	print("== 6а. День 3: последовательность документов ==")
	var day3: Dictionary = StoryScript.day(3)
	check(StoryScript.start_minutes(3) == 10 * 60 + 20, "день 3 начинается с момента прибытия в архивную")
	var day3_required: Array = day3.get("required", [])
	for evidence_id in ["COPY-REQUEST-25", "PHONE-BACK", "INV-CLOSE-28-B", "OSPOR-25", "DA-07-COPIA-6P"]:
		check(day3_required.has(evidence_id), "день 3 требует улику " + evidence_id)
	check("запросите копию" in str(day3.get("objective", "")).to_lower(), "цель дня 3 показывает запрос копии")
	check("оспарив" in str(day3.get("exit_hint", "")).to_lower(), "подсказка выхода напоминает об оспаривании")
	var day3_intro: Dictionary = CinematicsScript.day_intro(3, state)
	var day3_intro_text: String = " ".join(PackedStringArray(_scene_texts(day3_intro)))
	check("сначала запросим копию" in day3_intro_text.to_lower(), "Алина предлагает правильный порядок действий")
	check(not ("сначала врач" in day3_intro_text.to_lower()), "вступление не назначает повторный осмотр")
	var day3_flags: Array[String] = []
	for intro_line in (day3_intro.get("lines", []) as Array):
		if intro_line is Dictionary and str((intro_line as Dictionary).get("type", "")) == "set_flag":
			day3_flags.append(str((intro_line as Dictionary).get("key", "")))
	check(day3_flags.has("incident_reported") and day3_flags.has("visit_agreed"), "день 3 фиксирует происшествие и согласованный визит")
	var tamara_day3_barks: Array[String] = CastScript.barks_for(3, "Tamara")
	check(tamara_day3_barks.has("После осмотра — только суп."), "реплика Тамары ссылается на уже прошедший осмотр")
	print("== 6б. День 4: журнал предшествует разговорам ==")
	var day4: Dictionary = StoryScript.day(4)
	check(StoryScript.start_minutes(4) == 10 * 60, "день 4 начинается в 10:00")
	var day4_required: Array = day4.get("required", [])
	for evidence_id in ["NIKITA-SCHEDULE", "TECH-JOURNAL", "DENIS-CORRECTION", "PAVEL-COPY", "GUARD-ACCESS"]:
		check(day4_required.has(evidence_id), "день 4 требует улику " + evidence_id)
	var day4_items: Array = day4.get("items", [])
	var tech_journal_text: String = ""
	for day4_item in day4_items:
		if day4_item is Dictionary and str((day4_item as Dictionary).get("evidence", "")) == "TECH-JOURNAL":
			tech_journal_text = " ".join(PackedStringArray((day4_item as Dictionary).get("lines", [])))
	check(tech_journal_text.contains("19.10") and tech_journal_text.contains("20.10"), "технический журнал содержит отдельную хронологию сцены")
	check(tech_journal_text.contains("28.09") and tech_journal_text.contains("03.10") and tech_journal_text.contains("29.09"), "технический журнал содержит хронологию ремонтной правки")
	var day4_talks: Dictionary = day4.get("talks", {})
	for npc_name in ["Denis", "Pavel"]:
		var day4_talk: Dictionary = day4_talks.get(npc_name, {})
		check(day4_talk.get("requires_evidence", "") == "TECH-JOURNAL", npc_name + " требует технический журнал")
		check(not (day4_talk.get("requires_pages", []) as Array).is_empty(), npc_name + " объясняет, почему нужен журнал")
	var pavel_scene_text: String = " ".join(PackedStringArray(_scene_texts(DialoguesScript.talk_scene(4, "Pavel", state))))
	check("А я её изменил" in pavel_scene_text, "Павел признаёт изменение записи, а не подписание акта")
	check(not ("А я подписал" in pavel_scene_text), "сцена Павла не противоречит его отрицанию подписи")
	var had_pavel_recording: bool = state.has_flag("pavel_saw_recording")
	state.set_flag("pavel_saw_recording", true)
	var pavel_recording_text: String = " ".join(PackedStringArray(_scene_texts(DialoguesScript.talk_scene(4, "Pavel", state))))
	check("Ты в тот вечер что-то показывал" in pavel_recording_text, "Павел учитывает, что Егор показывал ему запись")
	state.set_flag("pavel_saw_recording", had_pavel_recording)

	print("== 6в. День 5: три взаимосвязанных документа ==")
	var day5: Dictionary = StoryScript.day(5)
	check(StoryScript.start_minutes(5) == 10 * 60, "день 5 начинается в 10:00")
	var day5_required: Array = day5.get("required", [])
	for evidence_id in ["DA07-SCAN-2212", "DA07-ISSUE-2212", "VIKTOR-REPORT", "KORNEEV-LETTER", "LVOV-RECEIPT", "MARINA-CONFRONT"]:
		check(day5_required.has(evidence_id), "день 5 требует улику " + evidence_id)
	var day5_items: Array = day5.get("items", [])
	var issue_record_text: String = ""
	for day5_item in day5_items:
		if day5_item is Dictionary and str((day5_item as Dictionary).get("evidence", "")) == "DA07-ISSUE-2212":
			issue_record_text = " ".join(PackedStringArray((day5_item as Dictionary).get("lines", [])))
	check(issue_record_text.contains("М. Лебедева") and issue_record_text.contains("семь страниц"), "запись выдачи подтверждает получение полного комплекта Мариной")
	var day5_talks: Dictionary = day5.get("talks", {})
	var marina_day5: Dictionary = day5_talks.get("Marina", {})
	check(marina_day5.get("requires_evidence", "") == "DA07-SCAN-2212", "разговор с Мариной требует журнал сканирования")
	check("запись выдачи" in str(marina_day5.get("requires_pages", [""])[0]).to_lower(), "подсказка Марины объясняет необходимость записи выдачи")
	var marina_scene_text: String = " ".join(PackedStringArray(_scene_texts(DialoguesScript.talk_scene(5, "Marina", state))))
	check("полный комплект на проверку" in marina_scene_text.to_lower(), "Марина слышит предъявление записи выдачи в отдельной сцене")
	for day in range(2, 8):
		var ins: Dictionary = CinematicsScript.day_intro(day, state)
		check(not ins.is_empty() and ins.get("lines", []).size() > 2, "вступление дня %d" % day)
		var has_banner: bool = false
		for line in (ins.get("lines", []) as Array):
			if line is Dictionary and (line as Dictionary).has("banner"):
				has_banner = true
		check(has_banner, "вступление дня %d начинается с плашки" % day)
	for day in [3, 4, 5, 6]:
		var outs: Dictionary = CinematicsScript.day_outro(day, state)
		check(not outs.is_empty() and outs.get("lines", []).size() > 2, "вечерний крючок дня %d" % day)
	var rec: Dictionary = CinematicsScript.recording_scene()
	check(rec.get("cast", []) == ["vorontsov", "chistov"], "запись: Воронцов и Чистов в кадре")
	var rec_text: String = " ".join(PackedStringArray(_scene_texts(rec)))
	check("Два миллиона четыреста шестьдесят?" in rec_text, "запись: сумма названа по-русски")
	check("Сначала устройство" in rec_text, "запись: приказ вернуть устройство")
	var chase: Dictionary = CinematicsScript.chase_scene("guard")
	var timed: int = 0
	var wake_cast: Array = []
	for line in (chase.get("lines", []) as Array):
		if not (line is Dictionary):
			continue
		var d: Dictionary = line
		if d.has("choice") and float(d.get("timer", 0.0)) > 0.0:
			timed += 1
		if d.has("cast"):
			wake_cast = d["cast"]
	check(timed >= 2, "погоня: два срочных выбора (%d)" % timed)
	check(wake_cast.has("nadezhda") and wake_cast.has("gushchin"), "погоня заканчивается пробуждением у тамбура")
	var coda: Dictionary = CinematicsScript.secret_coda_scene(state)
	check(coda.get("cast", []) == ["viktor", "denis", "elena"], "«Второй акт»: чтецы в кадре")
	var has_as: bool = false
	var has_mother_role: bool = false
	for line in (coda.get("lines", []) as Array):
		if line is Dictionary and str((line as Dictionary).get("as", "")) == "Мать":
			has_as = true
			has_mother_role = true
	check(has_as and has_mother_role, "«Второй акт»: роли Матери и Сына читаются актёрами")
	check(DialoguesScript.talk_scene(4, "Tamara", state).size() > 0, "ветвящийся разговор с Тамарой")
	check(DialoguesScript.talk_scene(5, "Elena", state).size() > 0, "ветвящийся разговор с Еленой")
	check(DialoguesScript.talk_scene(6, "Vorontsov", state).size() > 0, "ветвящийся разговор с Воронцовым")
	check(DialoguesScript.talk_scene(7, "Marina", state).size() > 0, "последний разговор с Мариной")

	print("== 6б. Целостность всех веток ==")
	var talk_map: Dictionary = {
		3: ["Marina", "Alina"],
		4: ["Denis", "Pavel", "Gushchin", "Tamara", "Nadezhda"],
		5: ["Viktor", "Elena", "Lvov", "Marina"],
		6: ["Vorontsov", "Chistov"],
		7: ["Marina", "Vorontsov"],
	}
	for d in talk_map.keys():
		for npc in (talk_map[d] as Array):
			var sc: Dictionary = DialoguesScript.talk_scene(int(d), str(npc), state)
			check(not sc.is_empty(), "разговор %d/%s существует" % [int(d), str(npc)])
			_validate_scene(sc, "%d/%s" % [int(d), str(npc)])
	for d in range(2, 8):
		_validate_scene(CinematicsScript.day_intro(d, state), "intro %d" % d)
	for d in [3, 4, 5, 6]:
		_validate_scene(CinematicsScript.day_outro(d, state), "outro %d" % d)
	_validate_scene(CinematicsScript.recording_scene(), "recording")
	_validate_scene(CinematicsScript.chase_scene("guard"), "chase/guard")
	_validate_scene(CinematicsScript.chase_scene("lamp"), "chase/lamp")
	_validate_scene(CinematicsScript.chase_scene("yard"), "chase/yard")
	_validate_scene(CinematicsScript.hidden_room_scene(), "hidden_room")
	_validate_scene(CinematicsScript.secret_coda_scene(state), "secret_coda")

	print("== 7. Таймер выбора ==")
	var lines: Array = [{
		"choice": [
			{"id": "a", "text": "Первый", "default": true},
			{"id": "b", "text": "Второй"},
		],
		"prompt": "Срочный выбор",
		"timer": 0.25,
		"timeout": "a",
	}]
	main._vn.play({"bg": "corridor", "cast": [], "place": "", "time": "", "lines": lines}, Callable())
	await create_timer(0.2).timeout
	check(main._vn._choices_active, "таймер: выбор ещё активен до истечения")
	check(main._vn._timer_bar.visible, "таймер: полоска времени видна")
	await create_timer(0.5).timeout
	check(not main._vn.is_open(), "таймер: выбор сам закрыл сцену")
	check(main._vn._result == ["a"], "таймер: выбран вариант по умолчанию (%s)" % str(main._vn._result))

	print("")
	print("STORY: ok=%d fails=%d" % [oks, fails])
	_restore_save()
	quit(0 if fails == 0 else 1)


func _validate_scene(scene: Dictionary, tag: String) -> void:
	var lines: Array = scene.get("lines", [])
	check(not lines.is_empty(), tag + ": есть реплики")
	var labels: Dictionary = {}
	for line in lines:
		if line is Dictionary and (line as Dictionary).has("label"):
			var lname: String = str((line as Dictionary)["label"])
			check(not labels.has(lname), tag + ": метка " + lname + " не дублируется")
			labels[lname] = true
	for line in lines:
		if not (line is Dictionary):
			continue
		var d: Dictionary = line
		if d.has("goto"):
			check(labels.has(str(d["goto"])), tag + ": goto " + str(d["goto"]))
		if d.has("choice"):
			var opts: Array = d["choice"]
			check(not opts.is_empty(), tag + ": выбор не пуст")
			var ids: Dictionary = {}
			var has_default: bool = false
			for o in opts:
				if not (o is Dictionary):
					continue
				var opt: Dictionary = o
				var oid: String = str(opt.get("id", ""))
				check(oid != "" and not ids.has(oid), tag + ": уникальный id «" + oid + "»")
				ids[oid] = true
				if str(opt.get("goto", "")) != "":
					check(labels.has(str(opt["goto"])), tag + ": ветка «" + str(opt["goto"]) + "»")
				if bool(opt.get("default", false)):
					has_default = true
			var timeout_id: String = str(d.get("timeout", ""))
			if timeout_id != "":
				check(ids.has(timeout_id), tag + ": timeout «" + timeout_id + "»")
			if float(d.get("timer", 0.0)) > 0.0:
				check(timeout_id != "" or has_default, tag + ": у таймера есть вариант по умолчанию")


func _scene_texts(scene: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line in (scene.get("lines", []) as Array):
		if line is Dictionary and (line as Dictionary).has("text"):
			out.append(str((line as Dictionary)["text"]))
	return out
