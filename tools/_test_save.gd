extends SceneTree
## Регрессия атомарной записи и чтения user://save.json.
## Запуск: godot --headless --path . -s res://tools/_test_save.gd

const Save: GDScript = preload("res://scripts/core/save_file.gd")

const SAVE_ARTIFACTS: Array[String] = [
	"user://save.json",
	"user://save.json.tmp",
	"user://save.json.bak",
]

var _original_files: Dictionary = {}
var _fails: int = 0
var _oks: int = 0


func _check(condition: bool, message: String) -> void:
	if condition:
		_oks += 1
	else:
		_fails += 1
		push_error("FAIL: " + message)


func _protect_save() -> void:
	_original_files.clear()
	for path in SAVE_ARTIFACTS:
		if not FileAccess.file_exists(path):
			_original_files[path] = null
			continue
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file != null:
			_original_files[path] = file.get_as_text()
			file.close()
	Save.clear()


func _restore_save() -> void:
	for path in SAVE_ARTIFACTS:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var original: Variant = _original_files.get(path, null)
		if original is String:
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_string(original)
				file.flush()
				file.close()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_protect_save()
	var sample: Dictionary = {
		"version": 1,
		"day": 3,
		"arrival_step": 3,
		"stage": 2,
		"checked": 1,
		"delivered": 1,
		"carrying": 0,
		"minutes": 742,
		"clock_real": 7.25,
		"idle_time": 12.5,
		"player": [1200.0, 2400.0],
		"notes": ["test-note"],
		"used": [],
		"taken": [],
		"npc_state": {"Pavel": {"position": [120.0, 240.0], "station_index": 2, "walking": true}},
		"state": {
			"flags": {"trust_marina": 3},
			"evidence": ["TEST-EVIDENCE"],
			"met": {"marina": true}
		}
	}
	_check(Save.write(sample), "запись возвращает true")
	_check(Save.exists(), "валидное сохранение распознаётся")
	var loaded: Dictionary = Save.read()
	_check(not loaded.is_empty(), "сохранение читается обратно")
	_check(int(loaded.get("day", 0)) == 3, "день сохраняется")
	_check(int(loaded.get("minutes", 0)) == 742, "время сохраняется")
	_check(is_equal_approx(float(loaded.get("clock_real", -1.0)), 7.25), "дробная часть игрового таймера сохраняется")
	_check(is_equal_approx(float(loaded.get("idle_time", -1.0)), 12.5), "таймер простоя сохраняется")
	_check((loaded.get("npc_state", {}) as Dictionary).get("Pavel", {}).get("station_index", -1) == 2, "снимок NPC сохраняется и читается")

	# Старые сохранения без npc_state и повреждённое поле остаются совместимыми.
	var legacy_sample: Dictionary = sample.duplicate(true)
	legacy_sample.erase("npc_state")
	_check(Save.write(legacy_sample), "старый формат без npc_state записывается")
	var legacy_loaded: Dictionary = Save.read()
	_check(legacy_loaded.get("npc_state", {}) is Dictionary and (legacy_loaded.get("npc_state", {}) as Dictionary).is_empty(), "старое сохранение получает пустой npc_state")
	legacy_sample["npc_state"] = "broken"
	_check(Save.write(legacy_sample), "сохранение с некорректным npc_state записывается для проверки")
	var malformed_loaded: Dictionary = Save.read()
	_check(malformed_loaded.get("npc_state", {}) is Dictionary and (malformed_loaded.get("npc_state", {}) as Dictionary).is_empty(), "некорректный npc_state безопасно нормализуется")
	_check((loaded.get("state", {}) as Dictionary).get("evidence", []).has("TEST-EVIDENCE"), "улики сохраняются")
	_check(not FileAccess.file_exists("user://save.json.tmp"), "временный файл удалён после commit")
	_check(not FileAccess.file_exists("user://save.json.bak"), "резервный файл удалён после commit")

	# Имитируем аварийное завершение после переноса старого save в .bak.
	Save.clear()
	var recovery_file: FileAccess = FileAccess.open("user://save.json.bak", FileAccess.WRITE)
	if recovery_file != null:
		recovery_file.store_string(JSON.stringify(sample))
		recovery_file.close()
	var recovered: Dictionary = Save.read()
	_check(int(recovered.get("day", 0)) == 3, "резервная копия восстанавливается после прерывания")
	_check(FileAccess.file_exists("user://save.json"), "восстановленный файл возвращён на место")
	_check(not FileAccess.file_exists("user://save.json.bak"), "резервная копия переименована при восстановлении")

	# Очистка новой игры должна убрать основной, временный и резервный файлы.
	var stale_temp: FileAccess = FileAccess.open("user://save.json.tmp", FileAccess.WRITE)
	if stale_temp != null:
		stale_temp.store_string("unfinished")
		stale_temp.close()
	var stale_backup: FileAccess = FileAccess.open("user://save.json.bak", FileAccess.WRITE)
	if stale_backup != null:
		stale_backup.store_string(JSON.stringify(sample))
		stale_backup.close()
	Save.clear()
	_check(not FileAccess.file_exists("user://save.json"), "clear удаляет основное сохранение")
	_check(not FileAccess.file_exists("user://save.json.tmp"), "clear удаляет незавершённый временный файл")
	_check(not FileAccess.file_exists("user://save.json.bak"), "clear удаляет устаревшую резервную копию")
	_check(Save.read().is_empty(), "после clear старое сохранение не восстанавливается")
	_restore_save()
	print("SAVE TEST: ok=%d fails=%d" % [_oks, _fails])
	quit(0 if _fails == 0 else 1)
