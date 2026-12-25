extends SceneTree
## Статическая проверка сборки: планировка, достижимость, данные дней, канон v3.7, ассеты v2, следы старой версии.
const L: GDScript = preload("res://scripts/game/layout.gd")
const StoryScript: GDScript = preload("res://scripts/game/story.gd")
var fails: int = 0
var oks: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		oks += 1
	else:
		fails += 1
		print("  FAIL  " + msg)

func _read(path: String) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var s: String = f.get_as_text()
	f.close()
	return s

func _initialize() -> void:
	var world: Dictionary = L.world()
	var rooms: Array = world["rooms"]
	var fov: Array = world["fov"]
	print("== Планировка ==")
	check(rooms.size() >= 19, "помещений: %d" % rooms.size())
	check(fov.size() > 60, "сегментов стен для FOV: %d" % fov.size())
	# архивная 5×5 метров
	var arch_rect: Rect2 = Rect2()
	for r in rooms:
		if str(r.get("letter", "")) == "A":
			arch_rect = Rect2(r["pos"], r["size"])
	check(arch_rect.size == Vector2(500.0, 500.0), "архивная 5×5 м (%s)" % str(arch_rect.size))
	# достижимость клеток от входа
	var doorset: Dictionary = {}
	for pair in L.DOORS:
		doorset[L._edge_key(pair[0], pair[1])] = true
		doorset[L._edge_key(pair[1], pair[0])] = true
	var start_cell: Vector2i = Vector2i(int(L.PLAYER_START.x / L.CELL), int(L.PLAYER_START.y / L.CELL))
	var seen: Dictionary = {start_cell: true}
	var queue: Array[Vector2i] = [start_cell]
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= L.GRID_W or n.y >= L.GRID_H:
				continue
			if not L._edge_open(c.x, c.y, n.x, n.y, doorset):
				continue
			seen[n] = true
			queue.append(n)
	var floor_cells: Array[Vector2i] = []
	for y in L.GRID_H:
		for x in L.GRID_W:
			var ch: String = L.MAP[y][x]
			if ch != " ":
				floor_cells.append(Vector2i(x, y))
	var unreachable: int = 0
	for c in floor_cells:
		if not seen.has(c):
			unreachable += 1
	check(unreachable == 0, "недостижимых клеток пола: %d из %d" % [unreachable, floor_cells.size()])
	print("== Объекты и NPC ==")
	var names: Dictionary = {}
	for entry in L.PROPS:
		names[str(entry["name"])] = "prop"
	var placed_ok: int = 0
	var total_obj: int = 0
	for group in [L.ITEMS, L.NPCS]:
		for entry in group:
			total_obj += 1
			var p: Vector2 = entry["pos"]
			var room: Dictionary = L.room_at(p)
			if room.get("id", "outside") != "outside":
				placed_ok += 1
			else:
				print("  ВНЕ КОМНАТ: ", entry["name"], " ", p)
			check(not names.has(str(entry["name"])), "уникальное имя %s" % str(entry["name"]))
			names[str(entry["name"])] = "obj"
	check(placed_ok == total_obj, "объектов/NPC в помещениях: %d/%d" % [placed_ok, total_obj])
	for npc_name in ["Marina", "Pavel", "Gushchin", "Tamara", "Denis", "Chistov", "Vorontsov", "Nadezhda", "Alina", "Viktor", "Elena", "Lvov"]:
		check(names.has(npc_name), "NPC %s на карте" % npc_name)
	check(L.room_at(L.SPOTS["archive"]).get("letter", "") == "A", "SPOTS.archive в архивной")
	check(L.room_at(L.SPOTS["wake"]).get("letter", "") == "Y", "SPOTS.wake в тамбуре")
	check(L.room_at(L.SPOTS["reception"]).get("letter", "") == "O", "SPOTS.reception в приёмной")
	check(L.room_at(L.SPOTS["entrance"]).get("letter", "") == "E", "SPOTS.entrance в вестибюле")
	# свет: в каждом помещении есть лампа
	var dark_rooms: int = 0
	for r in rooms:
		var rc: Vector2 = (r["pos"] as Vector2) + (r["size"] as Vector2) * 0.5
		var lit: bool = false
		for lp in world["lamps"]:
			if (lp["pos"] as Vector2).distance_to(rc) < float(lp["radius"]) * 1.05:
				lit = true
				break
		if not lit:
			dark_rooms += 1
			print("  ТЕМНО: ", r.get("title", "?"))
	check(dark_rooms == 0, "помещений без лампы: %d" % dark_rooms)
	print("== Данные дней ==")
	for d in range(2, 8):
		var data: Dictionary = StoryScript.day(d)
		var item_names: Dictionary = {}
		for it in (data.get("items", []) as Array):
			item_names[str(it.get("name", ""))] = true
			check(L.room_at(it["pos"]).get("id", "outside") != "outside", "день %d: %s в помещении" % [d, str(it.get("name", ""))])
		check(data.get("required", []).size() > 0, "день %d: есть required" % d)
		if d < 7:
			check(int(data.get("deadline", 0)) > 0 and str(data.get("deadline_text", "")) != "", "день %d: дедлайн задан" % d)
		for ev in (data.get("required", []) as Array):
			var found: bool = false
			for it in (data.get("items", []) as Array):
				if str(it.get("evidence", "")) == str(ev):
					found = true
			for talk in (data.get("talks", {}) as Dictionary).values():
				if str(talk.get("evidence", "")) == str(ev) or (talk.get("also_evidence", []) as Array).has(ev):
					found = true
			# evidence от NPC-действий/сцен
			if ["NADEZHDA-WITNESS", "REC-24", "ST04-07", "LETTER-STAFF"].has(str(ev)):
				found = true
			check(found, "день %d: у улики %s есть источник" % [d, str(ev)])
	check(StoryScript.day(2).get("deadline") == 14 * 60, "день 2: дедлайн 14:00")
	check((StoryScript.day(2).get("required_flags", []) as Array).has("pavel_light"), "день 2: флаг pavel_light")
	check((StoryScript.day(2).get("required", []) as Array).has("NADEZHDA-WITNESS"), "день 2: улика Надежды")
	check((StoryScript.day(7).get("required_flags", []) as Array).has("last_signature_seen"), "день 7: флаг последней подписи")
	check(StoryScript.day(7).get("deadline", -1) == 0, "день 7: без дедлайна")
	var d5names: Array = []
	for it in (StoryScript.day(5).get("items", []) as Array):
		d5names.append(str(it.get("name", "")))
	check(d5names.has("PlayManuscript"), "день 5: папка «Второй акт»")
	var pm_ok: bool = false
	for it in (StoryScript.day(5).get("items", []) as Array):
		if str(it.get("name", "")) == "PlayManuscript":
			pm_ok = L.room_at(it["pos"]).get("letter", "") == "R"
	check(pm_ok, "ST04-07 в реквизитной")
	var ff_ok: bool = false
	for it in (StoryScript.day(7).get("items", []) as Array):
		if str(it.get("name", "")) == "FinalFolder":
			ff_ok = L.room_at(it["pos"]).get("letter", "") == "O"
	check(ff_ok, "итоговая папка в приёмной O")
	var adm: Dictionary = StoryScript.day(2)
	var adm_ok: bool = false
	for it in (adm.get("items", []) as Array):
		if str(it.get("name", "")) == "AdminDoor":
			adm_ok = L.room_at(it["pos"]).get("letter", "") == "M"
	check(adm_ok, "AdminDoor на стене административной")
	print("== Финал v3.7 ==")
	var endings: Dictionary = StoryScript.ENDINGS
	for eid in ["A", "B", "C", "D", "E", "SECRET"]:
		check(endings.has(eid), "финал %s" % eid)
		if endings.has(eid):
			var e: Dictionary = endings[eid]
			check(str(e.get("last_phrase", "")) != "" and str(e.get("last_frame", "")) != "", "финал %s: последний кадр и фраза" % eid)
	var sec_text: String = " ".join(PackedStringArray(endings["SECRET"].get("lines", [])))
	check("Мать. Ты подписал?" in sec_text and "А мы будем жить" in sec_text, "SECRET: чтение «Второго акта»")
	check("второй акт" in sec_text.to_lower(), "SECRET: «Это был второй акт»")
	var sec_epi: String = " ".join(PackedStringArray(endings["SECRET"].get("epilogue", [])))
	check("программа" in sec_epi.to_lower(), "SECRET: программа на полке в эпилоге")
	check(str(endings["SECRET"].get("last_phrase", "")) == "Я не подписал. Я прочитал.", "SECRET: последняя фраза")
	print("== Канон и текст ==")
	var main_src: String = _read("res://main.gd")
	var story_src: String = _read("res://scripts/game/story.gd")
	var cin_src: String = _read("res://scripts/game/cinematics.gd")
	var cast_src: String = _read("res://scripts/game/cast.gd")
	var dial_src: String = _read("res://scripts/game/dialogues.gd")
	check("Два миллиона четыреста шестьдесят?" in (main_src + cin_src), "запись: «Два миллиона четыреста шестьдесят?»")
	check("Два четыреста шестьдесят?" not in (main_src + cin_src), "убрано «Два четыреста шестьдесят?»")
	check("func recording_scene" in cin_src and "func chase_scene" in cin_src and "func secret_coda_scene" in cin_src, "кинематографические сцены записи, погони и второго акта")
	check("func day_intro" in cin_src and "func day_outro" in cin_src, "открытия и вечерние крючки дней")
	check("const PROFILES" in cast_src and "const BARKS" in cast_src and "const ROUTES" in cast_src, "характеры: цели, реплики, маршруты")
	check("func talk_scene" in dial_src and "_marina_d3" in dial_src and "_vorontsov_d6" in dial_src and "_tamara_d4" in dial_src, "ветвящиеся разговоры персонажей")
	check("func _play_vn_scene" in main_src and "_on_vn_action" in main_src and "_vn_profile" in main_src, "VN-сцены, доверие и карточки целей подключены")
	check("func _apply_day_life" in main_src and "func _finish_day_with_outro" in main_src, "живая жизнь NPC и вечерние сцены подключены")
	check("JOURNAL" in "" or "ЛЮДИ:" in main_src, "журнал показывает людей и их цели")
	check("три взаимосвязанных элемента" in main_src or "три взаимосвязанных элемента" in story_src, "формулировка «три взаимосвязанных элемента»")
	check('_hud.set_prompt(target.hint, "E")' in main_src, "подсказка без имени/названия")
	check("_hud.set_objective" not in main_src or "_hud.set_objective(StoryScript.headline" not in main_src, "карточка цели не обновляется")
	check("UAFOV" in main_src and "fov_segments" in main_src, "FOV подключён в main")
	check("UAVN" in main_src and "_vn.play" in main_src, "VN подключён в main")
	check("func _arrival_vn" in main_src and "func _play_last_signature_scene" in main_src, "катсцены прибытия и 7.3 в main")
	check("func _on_play_manuscript" in main_src, "чтение пьесы в main")
	check("func _day2_action" in main_src, "действия дня 2 в main")
	check("func _hide" not in main_src, "нет заглушек")
	# старые координаты не должны встречаться
	for old_coord in ["Vector2(980.0, 880.0)", "Vector2(330.0, 1900.0)", "Vector2(240.0, 2060.0)", "Vector2(700.0, 766.0)", "Vector2(790.0, 766.0)", "Vector2(880.0, 766.0)", "Vector2(1750.0, 2500.0)", "Vector2(1800.0, 2320.0)", "Vector2(2100.0, 2260.0)", "Vector2(1600.0, 2250.0)"]:
		check(not main_src.contains(old_coord) and not story_src.contains(old_coord), "старая координата %s удалена" % old_coord)
	# технические комментарии-стадии в старых репликах
	for bad in ["открылась служебная дверь", "кто-то вышел покурить", "кто то вышел покурить"]:
		check(not main_src.to_lower().contains(bad) and not story_src.to_lower().contains(bad), "нет технического комментария: %s" % bad)
	print("== Меню, пауза, настройки, VN-слои ==")
	var menu_src: String = _read("res://scripts/game/menu.gd")
	var settings_src: String = _read("res://scripts/game/settings.gd")
	var vn_src: String = _read("res://scripts/game/vn.gd")
	var pro_src: String = _read("res://scripts/game/prologue.gd")
	check("func show_main" in menu_src and "func show_pause" in menu_src and "func _fill_settings" in menu_src and "func _fill_credits" in menu_src, "меню: главное, пауза, настройки, титры")
	check("func _focus_step" in menu_src and "KEY_S" in menu_src and "KEY_W" in menu_src, "меню: навигация W/S и стрелками")
	check("SettingsScript.load_settings()" in pro_src and "func _show_main_menu" in pro_src and "func _on_menu_new_game" in pro_src, "пролог: главное меню при старте")
	check("MenuScript.new()" in main_src and "func _open_pause" in main_src and "func _on_pause_exit_to_menu" in main_src, "main: пауза по Esc и выход в меню")
	check("MenuScript.new()" in pro_src, "меню подключено в прологе")
	check("text_cps" in vn_src and "SettingsScript" in vn_src, "скорость печати из настроек")
	check("SettingsScript.fov_enabled" in main_src, "FOV переключается настройкой")
	check("_panel.z_index = 5" in vn_src and "_name_panel.z_index = 6" in vn_src and "_agenda_panel.z_index = 7" in vn_src and "_banner.z_index = 9" in vn_src and "_flash_rect.z_index = 8" in vn_src, "VN: панель/карточка/баннер выше спрайтов")
	check("func _set_panel_height" in vn_src and "func _multiline_h" in vn_src and "_set_panel_height(_multiline_h" in vn_src and "prompt_h" in vn_src, "VN: панель растёт под длинный текст и выбор")
	check("_text_holder" in vn_src, "VN: текст в держателе, не ломает высоту панели")
	check("ui_cancel" in main_src and "_open_pause()" in main_src, "Esc открывает паузу")
	check("KEY_TAB" in main_src and "_is_journal_key" in main_src, "Tab управляет журналом")
	check("UASettings" not in menu_src and "const SettingsScript" in menu_src, "menu.gd использует preload настроек")
	for f in ["res://scripts/game/menu.gd", "res://scripts/game/settings.gd", "res://scripts/game/vn.gd", "res://scripts/game/prologue.gd"]:
		check(ResourceLoader.exists(f), "файл " + f)
	check(FileAccess.file_exists("res://UNPLAYED_ACT_v3.8_LIVING_DIALOGUE.md"), "документ v3.8")
	check("class_name UASettings" in settings_src and "static func apply" in settings_src and "static func text_cps" in settings_src, "UASettings: загрузка, применение, скорость")
	print("== Ассеты v2 ==")
	var bgs: Array = ["entrance", "lobby", "corridor", "archive", "foyer", "hall", "stage", "kitchen", "yard", "office", "storage", "home", "title"]
	for b in bgs:
		check(ResourceLoader.exists("res://assets/gen/v2/vn/bg_%s.png" % b), "фон bg_%s" % b)
	var chars: Array = ["egor", "marina", "pavel", "gushchin", "tamara", "denis", "chistov", "vorontsov", "alina", "nadezhda", "viktor", "elena", "lvov"]
	for c in chars:
		for e in ["neutral", "serious", "soft"]:
			check(ResourceLoader.exists("res://assets/gen/v2/vn/chars/%s_%s.png" % [c, e]), "спрайт %s_%s" % [c, e])
		check(ResourceLoader.exists("res://assets/gen/v2/portraits/%s.png" % c), "портрет %s" % c)
	for w in ["egor", "marina", "pavel", "gushchin", "tamara", "denis", "chistov", "vorontsov", "alina", "nadezhda", "viktor", "elena", "lvov", "nikita", "vetrov"]:
		check(ResourceLoader.exists("res://assets/gen/v2/chars/%s.png" % w), "world-спрайт %s" % w)
	for t in ["floor_archive", "floor_corridor", "floor_kitchen", "floor_vestibule", "floor_lobby", "floor_entrance", "floor_foyer", "floor_hall", "floor_stage", "floor_props", "floor_workshop", "floor_dressing", "floor_tech", "floor_backstage", "floor_worker", "floor_home", "floor_canteen", "floor_studio", "floor_storage", "mat_plaster_top", "mat_plaster_side", "mat_wood_top", "mat_wood_side", "mat_desk_top", "mat_desk_side", "mat_shelf_top", "mat_shelf_side", "mat_metal_top", "mat_metal_side", "mat_card_top", "mat_card_side", "mat_fabric_top", "mat_fabric_side", "mat_paper_top", "mat_paper_side", "mat_curtain_side", "mat_stone_top", "mat_stone_side"]:
		check(ResourceLoader.exists("res://assets/gen/v2/tiles/%s.png" % t), "тайл %s" % t)
	for u in ["panel", "paper", "key"]:
		check(ResourceLoader.exists("res://assets/gen/v2/ui/%s.png" % u), "UI %s" % u)
	var man: String = _read("res://assets/gen/v2/manifest.json")
	check(man.length() > 500 and "vn_chars" in man, "manifest.json v2")
	var scenes: String = _read("res://SCENES_VN.md")
	check(scenes.length() > 40000 and "7.3" in scenes and "Второй акт" in scenes, "SCENES_VN.md (v3.7)")
	print("")
	print("VERIFY: ok=%d fails=%d" % [oks, fails])
	quit(0 if fails == 0 else 1)
