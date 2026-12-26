class_name UAState
extends RefCounted

# Состояние одного прохождения. Сохраняется в user://save.json на старте каждого шага.
var flags: Dictionary = {}
var evidence: Array[String] = []
var met: Dictionary = {}
var step_index: int = 0
var ending: String = ""
var play_seconds: float = 0.0

func new_game() -> void:
	flags = {
		"sister_plan": "undecided",
		"witness_privacy": "protected",
		"departure_choice": "continue_temporarily",
		"signature_state": "unseen",
		"phone_state": "active",
		"marina_state": "neutral",
		"pavel_log": "none",
		"denis_statement": "partial",
		"nikita_evidence": "none",
		"korneev_evidence": "none",
		"guard_log": "none",
		"financial_evidence": "none",
		"inventory_copy": "none",
		"archive_version": "current",
		"hidden_room": "unknown",
		"fear": 0,
		# Доверие людей к Егору: 0–5. Влияет на реплики, личные сцены и эпилог.
		"trust_marina": 2, "trust_vorontsov": 0, "trust_pavel": 1, "trust_gushchin": 1,
		"trust_tamara": 2, "trust_denis": 1, "trust_chistov": 0, "trust_viktor": 1,
		"trust_elena": 1, "trust_lvov": 1, "trust_nadezhda": 1, "trust_alina": 3,
	}
	evidence.clear()
	met.clear()
	step_index = 0
	ending = ""
	play_seconds = 0.0

func has_evidence(id: String) -> bool:
	return evidence.has(id)

func add_evidence(id: String) -> bool:
	if id == "" or evidence.has(id):
		return false
	evidence.append(id)
	return true

func remove_evidence(id: String) -> void:
	evidence.erase(id)

func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value

func get_flag(key: String, fallback: Variant = null) -> Variant:
	return flags.get(key, fallback)

func trust_of(who: String, fallback: int = 0) -> int:
	return clampi(int(flags.get("trust_" + who, fallback)), 0, 5)

func add_trust(who: String, delta: int) -> int:
	var value: int = clampi(trust_of(who, 0) + delta, 0, 5)
	flags["trust_" + who] = value
	return value

func has_flag(key: String) -> bool:
	# Флаги бывают не только bool: например, rec_action = "keep" | "alina" | ...
	var value: Variant = flags.get(key, false)
	if value is bool:
		return value
	if value == null:
		return false
	var text: String = str(value)
	return text != "" and text != "false"

func mark_met(id: String) -> void:
	met[id] = true

func met_person(id: String) -> bool:
	return met.has(id)

# ---- условия ----
# Поддерживает: flag:x, flag:x=value, evidence:ID, person:ID, not:, & (И), | (ИЛИ).
func check(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is Array:
		for c in cond:
			if not check(c):
				return false
		return true
	var text: String = str(cond).strip_edges()
	if text == "" or text == "true":
		return true
	for or_part in text.split("|"):
		var ok: bool = true
		for and_part in or_part.split("&"):
			if not _check_atom(and_part.strip_edges()):
				ok = false
				break
		if ok:
			return true
	return false

func _check_atom(atom: String) -> bool:
	var neg: bool = false
	if atom.begins_with("not:"):
		neg = true
		atom = atom.substr(4)
	var res: bool = false
	if atom.begins_with("flag:"):
		var spec: String = atom.substr(5)
		if spec.contains("="):
			var kv: PackedStringArray = spec.split("=", true, 1)
			res = str(flags.get(kv[0], "")) == kv[1]
		else:
			var raw: Variant = flags.get(spec, false)
			res = raw is bool and raw or (not (raw is bool) and raw != null and str(raw) != "" and str(raw) != "false")
	elif atom.begins_with("evidence:"):
		res = evidence.has(atom.substr(9))
	elif atom.begins_with("person:"):
		res = met.has(atom.substr(7))
	elif atom == "false":
		res = false
	else:
		res = bool(flags.get(atom, false))
	if neg:
		return not res
	return res

# ---- эффекты ----
# evidence:ID | flag:name | set:name=value | unset:name | person:id | complete
func apply_effect(eff: String) -> bool:
	var e: String = eff.strip_edges()
	if e == "complete":
		return true
	var idx: int = e.find(":")
	if idx < 0:
		if e != "":
			flags[e] = true
		return false
	var key: String = e.substr(0, idx)
	var val: String = e.substr(idx + 1)
	match key:
		"evidence":
			add_evidence(val)
		"flag":
			flags[val] = true
		"set":
			var kv: PackedStringArray = val.split("=", true, 1)
			if kv.size() == 2:
				flags[kv[0]] = kv[1]
		"unset":
			flags.erase(val)
		"person":
			met[val] = true
		"person_remove":
			met.erase(val)
		_:
			pass
	return false

func apply_effects(effects: Variant) -> bool:
	# Возвращает true, если среди эффектов был complete.
	if effects == null:
		return false
	var arr: Array = effects if effects is Array else [effects]
	var complete: bool = false
	for e in arr:
		if apply_effect(str(e)):
			complete = true
	return complete

# ---- дедукция и финалы ----
func independent_channels() -> int:
	var count: int = 0
	if has_flag("recording_copy_alina") or has_flag("paper_notes"):
		count += 1
	for e in ["ROOM-KEY-23", "INV-CLOSE-28-B", "DA07-SCAN-2212", "INV-CLOSE-28-VERSIONLOG", "DA-07-R", "HIDDEN-CASH-SET", "VETROV-NOTE-1910", "PAVEL-LOG-COPY", "LEV-COPY"]:
		if has_evidence(e):
			count += 1
	return count

func witness_count() -> int:
	var count: int = 0
	if str(flags.get("denis_statement", "")) == "corrected":
		count += 1
	if str(flags.get("pavel_log", "")) == "confirmed":
		count += 1
	if str(flags.get("gushchin_log", "")) == "confirmed":
		count += 1
	if has_flag("elena_done"):
		count += 1
	if has_flag("lev_done"):
		count += 1
	if has_flag("victor_done"):
		count += 1
	if has_flag("vetrov_done"):
		count += 1
	if has_flag("korneev_postcard"):
		count += 1
	return count

func financial_sources() -> int:
	var count: int = 0
	for e in ["HIDDEN-CASH-SET", "VETROV-NOTE-1910", "PAVEL-LOG-COPY", "LEV-COPY"]:
		if has_evidence(e):
			count += 1
	return count

func ending_report() -> Dictionary:
	# Диагностика повторяет фактическое меню дня 7: A–E — осознанные варианты
	# решения, а не награды за набор улик. D выбирается здесь, не в ранней ветке.
	# Доступ к секретной сцене проверяется отдельно в main.gd с теми же условиями.
	var report: Dictionary = {}
	for ending_id in ["A", "C", "D", "E"]:
		report[ending_id] = {"available": true, "reasons": []}
	var b_reasons: Array[String] = []
	if str(flags.get("folder_privacy", "open")) != "redacted":
		b_reasons.append("для варианта B нужны показания свидетелей с сокращёнными именами")
	report["B"] = {"available": b_reasons.is_empty(), "reasons": b_reasons}
	var secret_reasons: Array[String] = []
	if not has_flag("hidden_room_found") or not has_evidence("FIN-COPIES"):
		secret_reasons.append("не найдена скрытая кассовая комната и её финансовые копии")
	if not has_evidence("NIKITA-ALIVE"):
		secret_reasons.append("нет подтверждения о Никите")
	if not has_evidence("KORNEEV-POST-0211") or not has_flag("elena_trust"):
		secret_reasons.append("нет открытки Корнеева или доверительного разговора с Еленой")
	if not has_evidence("ST04-07"):
		secret_reasons.append("не найден режиссёрский экземпляр второго акта")
	if str(flags.get("folder_privacy", "open")) == "open":
		secret_reasons.append("имена свидетелей не скрыты")
	report["SECRET"] = {"available": secret_reasons.is_empty(), "reasons": secret_reasons}
	return report

func to_dict() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"evidence": evidence.duplicate(),
		"met": met.duplicate(true),
		"step_index": step_index,
		"ending": ending,
		"play_seconds": play_seconds,
	}

func from_dict(data: Dictionary) -> void:
	var loaded: Variant = data.get("flags", {})
	flags = (loaded as Dictionary).duplicate(true) if loaded is Dictionary else {}
	# Старые сохранения могли не знать части ключей — добираем значения по умолчанию.
	var defaults: UAState = UAState.new()
	defaults.new_game()
	for key in defaults.flags.keys():
		if not flags.has(key):
			flags[key] = defaults.flags[key]
	# JSON не различает int и float: числовые флаги (доверие, страх) возвращаем к int.
	for key in flags.keys():
		var value: Variant = flags[key]
		if value is float and is_equal_approx(value, round(value)):
			flags[key] = int(value)
	evidence.clear()
	var raw_evidence: Variant = data.get("evidence", [])
	if raw_evidence is Array:
		for e in (raw_evidence as Array):
			evidence.append(str(e))
	var raw_met: Variant = data.get("met", {})
	met = (raw_met as Dictionary).duplicate(true) if raw_met is Dictionary else {}
	step_index = int(data.get("step_index", 0))
	ending = str(data.get("ending", ""))
	play_seconds = float(data.get("play_seconds", 0.0))
