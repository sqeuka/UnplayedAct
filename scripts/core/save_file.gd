class_name UASaveFile
extends RefCounted
## Автосохранение смены: user://save.json.
##
## Чтение проверяет структуру файла: битый, недописанный или чужой JSON не должен
## ломать главное меню и не должен давать «Продолжить» для смены, которая ещё не
## началась (открывающая катсцена не пройдена). Пустой словарь из read() значит
## «продолжать нечего».

const PATH: String = "user://save.json"
const TEMP_PATH: String = "user://save.json.tmp"
const BACKUP_PATH: String = "user://save.json.bak"
const VERSION: int = 1
const MAX_DAY: int = 7
const L: GDScript = preload("res://scripts/game/layout.gd")


## Есть ли пригодное для продолжения сохранение.
static func exists() -> bool:
	return not read().is_empty()


## Прочитать и проверить сохранение. Пустой словарь — файла нет, он битый или продолжать нечего.
static func read() -> Dictionary:
	# Если процесс завершился между переносом старого файла и установкой
	# нового, восстанавливаем предыдущую целую копию.
	if not FileAccess.file_exists(PATH) and FileAccess.file_exists(BACKUP_PATH):
		var restore_error: Error = DirAccess.rename_absolute(
			ProjectSettings.globalize_path(BACKUP_PATH),
			ProjectSettings.globalize_path(PATH)
		)
		if restore_error != OK:
			return {}
	if not FileAccess.file_exists(PATH):
		return {}
	var file: FileAccess = FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return {}
	var raw: String = file.get_as_text()
	file.close()
	# JSON.parse() (в отличие от JSON.parse_string) не пишет ошибку в консоль на битом файле.
	var json := JSON.new()
	if json.parse(raw) != OK or not (json.data is Dictionary):
		return {}
	return _validate(json.data as Dictionary)


## Записать сохранение. false — файл открыть не удалось.
static func write(data: Dictionary) -> bool:
	# Не перезаписываем единственный рабочий файл напрямую: при аварийном
	# завершении процесса сохранение останется либо старым, либо новым.
	var file: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		_remove_file(TEMP_PATH)
		return false

	var save_abs: String = ProjectSettings.globalize_path(PATH)
	var temp_abs: String = ProjectSettings.globalize_path(TEMP_PATH)
	var backup_abs: String = ProjectSettings.globalize_path(BACKUP_PATH)
	if FileAccess.file_exists(PATH):
		_remove_file(BACKUP_PATH)
		var backup_error: Error = DirAccess.rename_absolute(save_abs, backup_abs)
		if backup_error != OK:
			_remove_file(TEMP_PATH)
			return false

	var commit_error: Error = DirAccess.rename_absolute(temp_abs, save_abs)
	if commit_error != OK:
		# Если новый файл не удалось поставить на место, возвращаем предыдущий.
		if FileAccess.file_exists(BACKUP_PATH):
			DirAccess.rename_absolute(backup_abs, save_abs)
		_remove_file(TEMP_PATH)
		return false

	_remove_file(BACKUP_PATH)
	return true


static func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Удалить сохранение (новая игра, конец смены).
static func clear() -> void:
	# Новая игра/завершение прохождения должны убрать всю транзакцию.
	# Иначе read() может восстановить старый .bak после удаления основного файла.
	_remove_file(PATH)
	_remove_file(TEMP_PATH)
	_remove_file(BACKUP_PATH)


## Строка для главного меню: «День 2 · 24 ДЕКАБРЯ · 10:42».
static func summary() -> String:
	var data: Dictionary = read()
	if data.is_empty():
		return ""
	var day: int = int(data.get("day", 1))
	var dates: Array[String] = ["23 ДЕКАБРЯ", "24 ДЕКАБРЯ", "25 ДЕКАБРЯ", "26 ДЕКАБРЯ", "27 ДЕКАБРЯ", "28 ДЕКАБРЯ", "29 ДЕКАБРЯ"]
	var minutes: int = int(data.get("minutes", 0))
	return "День %d · %s · %02d:%02d" % [day, dates[clampi(day, 1, MAX_DAY) - 1], int(minutes / 60), minutes % 60]


## Проверка и нормализация прочитанных полей. Любое нарушение структуры — пустой словарь.
static func _validate(raw: Dictionary) -> Dictionary:
	var version: Variant = raw.get("version", VERSION)
	if not _is_number(version) or int(version) > VERSION:
		return {}
	var state_raw: Variant = raw.get("state", null)
	if not (state_raw is Dictionary):
		return {}
	var state: Dictionary = state_raw
	if not (state.get("flags", null) is Dictionary):
		return {}
	if not (state.get("evidence", null) is Array):
		return {}
	if not (state.get("met", null) is Dictionary):
		return {}
	var day_raw: Variant = raw.get("day", 1)
	if not _is_number(day_raw):
		return {}
	var day: int = clampi(int(day_raw), 1, MAX_DAY)
	var arrival: int = _number(raw.get("arrival_step", 3), 3)
	# Смена, которая ещё не прошла открывающую катсцену, не продолжается:
	# лучше предложить «Новую игру», чем высадить Егора в театр без брифинга.
	if day == 1 and arrival < 3:
		return {}
	var out: Dictionary = raw.duplicate(true)
	out["version"] = VERSION
	out["day"] = day
	out["arrival_step"] = clampi(arrival, 0, 3)
	out["stage"] = clampi(_number(raw.get("stage", 0), 0), 0, 3)
	out["checked"] = clampi(_number(raw.get("checked", 0), 0), 0, 3)
	out["delivered"] = clampi(_number(raw.get("delivered", 0), 0), 0, 3)
	out["carrying"] = clampi(_number(raw.get("carrying", 0), 0), 0, 3)
	out["minutes"] = clampi(_number(raw.get("minutes", 0), 0), 0, 23 * 60 + 50)
	out["clock_real"] = clampf(_decimal(raw.get("clock_real", 0.0), 0.0), 0.0, 7.999999)
	out["idle_time"] = clampf(_decimal(raw.get("idle_time", 0.0), 0.0), 0.0, 44.999999)
	out["notes"] = _strings(raw.get("notes", []))
	out["used"] = _strings(raw.get("used", []))
	out["taken"] = _strings(raw.get("taken", []))
	out["player"] = _player_pos(raw.get("player", []))
	var npc_state: Variant = raw.get("npc_state", {})
	out["npc_state"] = (npc_state as Dictionary).duplicate(true) if npc_state is Dictionary else {}
	# state: улики и знакомые — только строки, чтобы старые/ручные сохранения не роняли сцену.
	var evidence: Array[String] = []
	for entry in (state.get("evidence", []) as Array):
		evidence.append(str(entry))
	state["evidence"] = evidence
	var met: Dictionary = {}
	for key in (state.get("met", {}) as Dictionary).keys():
		met[str(key)] = true
	state["met"] = met
	out["state"] = state
	return out


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _number(value: Variant, fallback: int) -> int:
	if _is_number(value):
		return int(value)
	return fallback


static func _decimal(value: Variant, fallback: float) -> float:
	if _is_number(value):
		return float(value)
	return fallback


static func _strings(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for entry in (value as Array):
			out.append(str(entry))
	return out


static func _player_pos(value: Variant) -> Array:
	if value is Array and (value as Array).size() >= 2:
		var x: Variant = (value as Array)[0]
		var y: Variant = (value as Array)[1]
		if _is_number(x) and _is_number(y):
			var pos: Vector2 = Vector2(float(x), float(y))
			pos.x = clampf(pos.x, 0.0, L.ROOM_SIZE.x)
			pos.y = clampf(pos.y, 0.0, L.ROOM_SIZE.y)
			return [pos.x, pos.y]
	return []
