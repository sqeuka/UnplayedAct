extends SceneTree
## Проверка нового диалогового слоя: карточки целей, тональность, доверие,
## ветвления, таймер выбора, личные сцены и кинематографические вставки.

const L: GDScript = preload("res://scripts/game/layout.gd")
const CastScript: GDScript = preload("res://scripts/game/cast.gd")
const CinematicsScript: GDScript = preload("res://scripts/game/cinematics.gd")
const DialoguesScript: GDScript = preload("res://scripts/game/dialogues.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")
const StateScript: GDScript = preload("res://scripts/core/state.gd")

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
	UASaveFile.clear()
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

	print("== 4. Порядок улик дня 4: Денис и Павел ==")
	main._start_day(4)
	await process_frame
	drain()
	var denis_target: UAInteractable = main._find_item("Denis") as UAInteractable
	var pavel_target: UAInteractable = main._find_item("Pavel") as UAInteractable
	main._on_item_activated(denis_target)
	await process_frame
	check(main._vn.is_open(), "до технического журнала доступен предварительный разговор с Денисом")
	check(not main._state.has_evidence("DENIS-CORRECTION"), "поправка памяти Дениса не выдаётся до изучения журнала")
	check(not main._state.has_flag("talk_scene_4_Denis"), "полная сцена Дениса не запускается без технического журнала")
	drain()
	main._on_item_activated(pavel_target)
	await process_frame
	check(main._vn.is_open(), "до технического журнала доступен предварительный разговор с Павлом")
	check(not main._state.has_evidence("PAVEL-COPY"), "копия Павла не выдаётся до изучения технического журнала")
	check(not main._state.has_flag("talk_scene_4_Pavel"), "полная сцена Павла не запускается без технического журнала")
	drain()
	main._on_item_activated(main._find_item("TechJournal"))
	await process_frame
	drain()
	check(main._state.has_evidence("TECH-JOURNAL"), "технический журнал получен")
	main._on_item_activated(denis_target)
	await process_frame
	check(main._vn.is_open() and main._vn._cast == ["egor", "denis"], "после журнала открывается полная сцена Дениса")
	check(main._state.has_evidence("DENIS-CORRECTION"), "после сверки выдаётся поправка памяти Дениса")
	drain()
	main._on_item_activated(pavel_target)
	await process_frame
	check(main._vn.is_open() and main._vn._cast == ["egor", "pavel"], "после журнала открывается полная сцена Павла")
	check(main._state.has_evidence("PAVEL-COPY"), "после сверки Павел выдаёт ограниченную копию")
	drain()

	print("== 4a. Личная сцена Тамары (день 4) ==")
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

	var day4_talks: Dictionary = StoryScript.day(4).get("talks", {})
	var denis_pre_pages: Array = day4_talks.get("Denis", {}).get("requires_pages", [])
	var denis_pre_text: String = " ".join(PackedStringArray(denis_pre_pages))
	check(denis_pre_text.contains("Ты помнишь, когда проверяли свет"), "предварительный вопрос Денису не предполагает прежнего заявления")
	check(not denis_pre_text.contains("Ты говорил"), "предварительная реплика не приписывает Денису несуществующую реплику")
	var nikita_schedule_text: String = ""
	for item in (StoryScript.day(4).get("items", []) as Array):
		if item is Dictionary and str((item as Dictionary).get("name", "")) == "NikitaSchedule":
			nikita_schedule_text = " ".join(PackedStringArray((item as Dictionary).get("lines", [])))
	check(nikita_schedule_text.contains("04–18.11") and nikita_schedule_text.contains("19.11"), "график Никиты совпадает с ноябрьской хронологией")
	check(nikita_schedule_text.contains("Личного заявления"), "график не выдаёт отсутствие Никиты за оформленное увольнение")
	print("== 4a. Статическая проверка остальных сцен дня 4 ==")
	for npc_name in ["Nadezhda", "Gushchin"]:
		var scene: Dictionary = DialoguesScript.talk_scene(4, npc_name, main._state)
		check(not scene.is_empty(), "личная сцена %s дня 4 существует" % npc_name)
		var scene_text: String = ""
		for line in (scene.get("lines", []) as Array):
			if line is Dictionary:
				scene_text += str((line as Dictionary).get("text", "")) + "\\n"
		check(scene_text.length() > 80, "сцена %s содержит диалог" % npc_name)
		if npc_name == "Nadezhda":
			check(scene_text.contains("Двадцать второй год"), "стаж Надежды согласован с её биографией")
			check(scene_text.contains("Технические приложения"), "Надежда отличает акт уборки от технических документов")
			check(not scene_text.contains("тридцать лет подписываю"), "у Надежды нет противоречивого стажа")
		else:
			check(scene_text.contains("девятнадцатого октября"), "Гущин называет каноническую дату внешнего осмотра")
			check(scene_text.contains("не его фамилия"), "Гущин отделяет запись журнала от памяти")
	var tamara_scene: Dictionary = DialoguesScript.talk_scene(4, "Tamara", main._state)
	var tamara_text: String = ""
	for line in (tamara_scene.get("lines", []) as Array):
		if line is Dictionary:
			tamara_text += str((line as Dictionary).get("text", "")) + "\\n"
	var denis_scene: Dictionary = DialoguesScript.talk_scene(4, "Denis", main._state)
	var denis_text: String = ""
	for line in (denis_scene.get("lines", []) as Array):
		if line is Dictionary:
			denis_text += str((line as Dictionary).get("text", "")) + "\\n"
	check(denis_text.contains("девятнадцатого") and denis_text.contains("двадцатое"), "Денис различает выход 19-го и проверку света 20-го")
	check(not denis_text.contains("свет включили до выхода"), "у Дениса убрана двусмысленная формулировка")
	check(not tamara_text.contains("похудел"), "реплика Тамары не комментирует внешность")
	check(tamara_text.contains("не обещай, что решишь за Воронцова"), "Тамара не требует от Егора невозможного обещания")

	print("== 4b. Проверка доказательств дня 5 ==")
	var day5_data: Dictionary = StoryScript.day(5)
	var day5_items: Array = day5_data.get("items", [])
	var scan_text: String = ""
	var issue_text: String = ""
	for item in day5_items:
		if item is Dictionary:
			var item_name: String = str((item as Dictionary).get("name", ""))
			var item_lines: String = " ".join(PackedStringArray((item as Dictionary).get("lines", [])))
			if item_name == "ScanLog":
				scan_text = item_lines
			elif item_name == "IssueRecord":
				issue_text = item_lines
	check(scan_text.contains("титульный лист 01") and scan_text.contains("приложения 02–07"), "журнал сканирования нумерует страницы корректно")
	check(scan_text.contains("не устанавливает, кто физически работал"), "учётная запись не считается доказательством личности оператора")
	check(issue_text.contains("Марина Олеговна Лебедева") and issue_text.contains("7 страниц"), "ведомость выдачи подтверждает передачу полного комплекта")
	var marina_talk: Dictionary = day5_data.get("talks", {}).get("Marina", {})
	var marina_requirements: Array = marina_talk.get("requires_all_evidence", [])
	check(marina_requirements.has("DA07-SCAN-2212") and marina_requirements.has("DA07-ISSUE-2212"), "разговор с Мариной требует обе выписки")
	var viktor_talk: Dictionary = day5_data.get("talks", {}).get("Viktor", {})
	check(viktor_talk.get("requires_evidence", "") == "DA07-ACCESS-1910", "Виктору нельзя предъявить лист доступа до его получения")
	check(not "седьмой лист" in str(day5_data.get("objective", "")), "цель дня не называет страницу 01 седьмым листом")
	check(not "седьмой лист" in str(day5_data.get("labels", {}).get("MARINA-CONFRONT", "")), "журнал задач не называет титульный лист седьмым")
	check(not "седьмой лист" in str(day5_data.get("talks", {}).get("Marina", {}).get("pages", [])), "конфронтация не путает номер страницы")
	main._start_day(5)
	await process_frame
	drain()
	var marina_target: UANPC = main._find_item("Marina") as UANPC
	main._on_item_activated(marina_target)
	await process_frame
	check(not main._state.has_evidence("MARINA-CONFRONT"), "без выписок разговор не выдаёт улику о конфронтации")
	check(not main._state.has_flag("talk_scene_5_Marina"), "полная сцена Марины закрыта до сбора обеих выписок")
	drain()
	main._on_item_activated(main._find_item("ScanLog"))
	await process_frame
	drain()
	main._on_item_activated(main._find_item("IssueRecord"))
	await process_frame
	drain()
	main._on_item_activated(marina_target)
	await process_frame
	check(main._state.has_evidence("MARINA-CONFRONT"), "после сбора обеих выписок открывается конфронтация")
	check(main._state.has_flag("talk_scene_5_Marina"), "после сбора обеих выписок запускается полная сцена Марины")
	drain()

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

	var day4_outro: Dictionary = CinematicsScript.day_outro(4, state)
	var day4_outro_text: String = ""
	for line in (day4_outro.get("lines", []) as Array):
		if line is Dictionary:
			day4_outro_text += str((line as Dictionary).get("text", "")) + "\\n"
	check(day4_outro_text.contains("после той истории у служебного двора"), "Чистов не путает день происшествия")
	check(not day4_outro_text.contains("вчера... упали"), "в вечерней сцене нет ошибки по хронологии")
	check(not day4_outro_text.contains("не слышу шагов"), "уход Чистова остаётся физически понятным")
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

	print("== 6a. Проверка причинности дня 6 ==")
	var day6_data: Dictionary = StoryScript.day(6)
	var day6_required: Array = day6_data.get("required", [])
	check(day6_required.has("DA-07-R") and day6_required.has("VERSIONLOG") and day6_required.has("VORONTSOV-TALK"), "обязательные улики дня 6 относятся к новой редакции и разговору")
	check(not day6_required.has("CHISTOV-APPEAR"), "разговор с Чистовым остаётся необязательным")
	check(not day6_required.has("VETROV-NOTE-1910"), "ответ Ветрова не блокирует завершение дня")
	check(not day6_required.has("NIKITA-ALIVE"), "подтверждение жизни Никиты не раскрывается в обычном прохождении")
	var day6_talks: Dictionary = day6_data.get("talks", {})
	var vorontsov_requirements: Array = day6_talks.get("Vorontsov", {}).get("requires_all_evidence", [])
	check(vorontsov_requirements.has("DA-07-R") and vorontsov_requirements.has("VERSIONLOG"), "Воронцов обсуждает даты только после изучения обоих документов")
	var day6_items: Array = day6_data.get("items", [])
	var vetrov_item: Dictionary = {}
	var nikita_contact_item: Dictionary = {}
	var version_log_text: String = ""
	for item in day6_items:
		if item is Dictionary:
			var item_name: String = str((item as Dictionary).get("name", ""))
			if item_name == "VetrovNote":
				vetrov_item = item
			elif item_name == "NikitaContact":
				nikita_contact_item = item
			elif item_name == "VersionLog":
				version_log_text = " ".join(PackedStringArray((item as Dictionary).get("lines", [])))
	check(vetrov_item.get("requires_flags", []).has("vetrov_request_sent"), "ответ Ветрова появляется только после отправленного запроса")
	check(nikita_contact_item.get("requires_evidence", "") == "NIKITA-SCHEDULE", "контакт Никиты строится на ранее найденном графике")
	check(version_log_text.contains("25.12.2026") and version_log_text.contains("27.12.2026"), "журнал различает дату административного утверждения и регистрацию файла")
	check(version_log_text.contains("INV-CLOSE-28-B") and version_log_text.contains("DA-07-R"), "журнал различает закрывающий лист и отдельную редакцию архива")
	check(version_log_text.contains("Физическая передача в муниципальное хранилище ещё не состоялась"), "полный приём утверждён до фактической передачи")
	var day7_items: Array = StoryScript.day(7).get("items", [])
	var nikita_note: Dictionary = {}
	for item in day7_items:
		if item is Dictionary and str((item as Dictionary).get("name", "")) == "NikitaNote":
			nikita_note = item
	check(nikita_note.get("requires_flags", []).has("nikita_contact_requested"), "сообщение о Никите появляется только после запроса посреднику")
	var nikita_note_text: String = " ".join(PackedStringArray(nikita_note.get("lines", [])))
	check(nikita_note_text.contains("независимая запись о сезонном найме") and nikita_note_text.contains("устроился на сезонную работу"), "подтверждение Никиты опирается на отдельную запись о его новом найме")
	check(nikita_note_text.contains("не объясняет, почему он прекратил выходить на смены") and not nikita_note_text.contains("по собственной инициативе"), "ответ TEMP-11 не выдаёт факт нового найма за объяснение прежнего ухода Никиты")
	check(not StoryScript.day(7).get("required", []).has("NIKITA-ALIVE"), "секретное подтверждение не является обязательной уликой финального дня")
	var day5_items: Array = StoryScript.day(5).get("items", [])
	var vetrov_request_item: Dictionary = {}
	for item in day5_items:
		if item is Dictionary and str((item as Dictionary).get("name", "")) == "VetrovRequest":
			vetrov_request_item = item
	check(vetrov_request_item.get("requires_evidence", "") == "DA07-ACCESS-1910", "запрос Ветрову доступен только после нахождения адреса")
	var day6_intro: Dictionary = CinematicsScript.day_intro(6, state)
	var day6_intro_text: String = " ".join(PackedStringArray(_scene_texts(day6_intro)))
	check(not day6_intro_text.contains("Где седьмая?") and not day6_intro_text.contains("Седьмую упаковали отдельно"), "вступление дня 6 больше не смешивает страницы и коробки")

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
	var secret_scene_text := str(CinematicsScript.secret_coda_scene(state).get("lines", []))
	check(secret_scene_text.contains("заранее отправил Виктору, Денису и Елене") and secret_scene_text.contains("Никто не обещал прийти"), "секретная читка объясняет, как актёры получили приглашение и пришли добровольно")
	check(secret_scene_text.contains("Ты подписал?") and secret_scene_text.contains("А мы будем жить."), "сама пьеса полностью разыгрывается в кинематографической сцене")

	print("== 7. Условия финалов ==")
	var ending_state = StateScript.new()
	ending_state.new_game()
	var ending_report: Dictionary = ending_state.ending_report()
	for ending_id in ["A", "C", "D", "E"]:
		check(bool(ending_report[ending_id]["available"]), "обычный финал %s доступен как осознанный выбор" % ending_id)
	check(not bool(ending_report["B"]["available"]), "финал B закрыт, если показания не обезличены")
	var saved_state = main._state
	main._state = ending_state
	check(main._folder_privacy_prompt().contains("только те показания, которые ты действительно собрал") and main._folder_privacy_prompt().contains("В C, D, E и секретном финале итоговая папка не передаётся"), "выбор приватности описывает только реально собранные показания и ограничивает действие выбора A/B")
	var initial_options: Array = main._ending_options()
	check(not initial_options.any(func(option): return str(option.get("id", "")) == "B"), "меню не предлагает B для открытой папки")
	var e_option = initial_options.filter(func(option): return str(option.get("id", "")) == "E")
	check(e_option.size() == 1 and str(e_option[0].get("text", "")).contains("без приложений 05 и 06"), "финал E заранее предупреждает об исключённых приложениях")
	ending_state.set_flag("da07r_dispute", "dispute")
	check(main._ending_choice_prompt().contains("отсутствуют приложения 05") and main._ending_choice_prompt().contains("06 (письмо Корнеева)"), "перед финальным выбором раскрывается состав пятистраничной DA-07-R")
	check(main._ending_choice_prompt().contains("возражение останется в деле"), "перед финальным выбором объясняется судьба ранее поданного возражения")
	ending_state.set_flag("da07r_dispute", "accept")
	check(main._ending_choice_prompt().contains("отдельного возражения в деле нет"), "перед финальным выбором объясняется отсутствие возражения")
	ending_state.set_flag("da07r_dispute", "")
	var a_text := str(StoryScript.ending("A").get("lines", []))
	var c_text := str(StoryScript.ending("C").get("lines", []))
	var e_text := str(StoryScript.ending("E").get("lines", []))
	check(a_text.contains("оспариваю подпись") and a_text.contains("отстраняют от единоличного закрытия"), "финал A описывает заявление и процедурное последствие без объявления виновности")
	check(c_text.contains("фамилия ещё остаётся") and c_text.contains("регистрации возражения") and not c_text.contains("Меня снимают с роли"), "финал C не обещает мгновенное снятие имени")
	check(e_text.contains("без приложений 05 и 06") and not e_text.contains("Расхождений в ней нет"), "финал E признаёт неполноту DA-07-R")
	var b_text := str(StoryScript.ending("B").get("lines", []))
	var c_last_frame := str(StoryScript.ending("C").get("last_frame", ""))
	var secret_text := str(StoryScript.ending("SECRET").get("lines", []))
	check(b_text.contains("Не все участники этой истории будут установлены") and not b_text.contains("виновные"), "финал B не объявляет неизвестных участников доказанными виновными")
	check(c_last_frame.contains("остаётся видимой") and not c_last_frame.contains("вычёркивают"), "последний кадр C не противоречит сохранению фамилии в ведомости")
	check(e_text.contains("трудный для последующего пересмотра") and not e_text.contains("необратимый"), "финал E не называет подпись юридически необратимой")
	check(secret_text.contains("не чтобы назвать всех участников") and not secret_text.contains("схема видна целиком"), "секретный финал ограничивает выводы уровнем подтверждённых документов")
	check(not secret_text.contains("Мать.") and not secret_text.contains("Сын.") and secret_text.contains("Итоговую папку я не передаю"), "отчёт секретного финала не повторяет уже сыгранную читку и фиксирует отказ от передачи папки")
	ending_state.set_flag("folder_privacy", "open")
	ending_state.set_flag("folder_recording", "attached")
	ending_state.set_flag("da07r_dispute", "dispute")
	var c_notes: Array[String] = main._ending_notes("C")
	var secret_notes: Array[String] = main._ending_notes("SECRET")
	var a_notes: Array[String] = main._ending_notes("A")
	check(c_notes.any(func(note): return note.contains("папка не передана")) and not c_notes.any(func(note): return note.contains("расшифровка") or note.contains("имена свидетелей")), "финал C не выдаёт собранную папку за переданную")
	ending_state.set_flag("da07r_dispute", "accept")
	var c_accept_notes: Array[String] = main._ending_notes("C")
	var d_notes: Array[String] = main._ending_notes("D")
	var secret_accept_notes: Array[String] = main._ending_notes("SECRET")
	check(c_accept_notes.any(func(note): return note.contains("решил не оспаривать")), "финал C сохраняет ранее принятое решение по DA-07-R")
	check(d_notes.any(func(note): return note.contains("папка не подписана")) and d_notes.any(func(note): return note.contains("не была оспорена")), "финал D отражает отказ от папки и прежнее решение по DA-07-R")
	check(secret_accept_notes.any(func(note): return note.contains("не была оспорена")), "секретный финал не стирает предыдущее решение по DA-07-R")
	ending_state.set_flag("da07r_dispute", "dispute")
	check(secret_notes.any(func(note): return note.contains("не подписана и не передана")) and not secret_notes.any(func(note): return note.contains("расшифровка") or note.contains("имена свидетелей")), "секретный финал не приписывает публичную передачу материалов")
	check(a_notes.any(func(note): return note.contains("расшифровка записи")) and a_notes.any(func(note): return note.contains("Имена свидетелей остались")), "финал A отражает реально выбранный состав переданной папки")
	check(not main._ending_epilogue_extra("C").any(func(note): return note.contains("созванивались")), "финал C не вызывает последствия публичного раскрытия свидетелей")
	ending_state.set_flag("folder_privacy", "redacted")
	ending_report = ending_state.ending_report()
	check(bool(ending_report["B"]["available"]), "финал B доступен для обезличенных свидетельств")
	var redacted_options: Array = main._ending_options()
	check(redacted_options.any(func(option): return str(option.get("id", "")) == "B"), "меню предлагает B после обезличивания")
	ending_state.set_flag("folder_privacy", "minimal")
	check(not bool(ending_state.ending_report()["B"]["available"]), "финал B закрыт, если свидетельства исключены полностью")
	main._state = saved_state
	ending_state.set_flag("folder_privacy", "open")
	check(not bool(ending_state.ending_report()["SECRET"]["available"]), "секретный финал закрывается при раскрытых именах")
	ending_state.set_flag("folder_privacy", "redacted")
	check(not bool(ending_state.ending_report()["SECRET"]["available"]), "секретный финал без набора условий остаётся закрытым")
	ending_state.set_flag("hidden_room_found", true)
	ending_state.add_evidence("FIN-COPIES")
	ending_state.add_evidence("NIKITA-ALIVE")
	ending_state.add_evidence("KORNEEV-POST-0211")
	ending_state.set_flag("elena_trust", true)
	ending_state.add_evidence("ST04-07")
	ending_state.set_flag("folder_privacy", "redacted")
	ending_report = ending_state.ending_report()
	check(bool(ending_report["SECRET"]["available"]), "секретный финал открывается при выполнении всех условий и вымаранных именах")
	ending_state.set_flag("folder_privacy", "minimal")
	check(bool(ending_state.ending_report()["SECRET"]["available"]), "секретный финал допускает папку без чужих показаний")
	ending_state.set_flag("folder_privacy", "open")
	check(not bool(ending_state.ending_report()["SECRET"]["available"]), "секретный финал закрывается при раскрытых именах")

	print("== 8. Таймер выбора ==")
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
