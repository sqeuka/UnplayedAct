extends SceneTree
## Регрессия атомарной записи и чтения user://save.json.
## Запуск: godot --headless --path . -s res://tools/_test_save.gd

const Save: GDScript = preload("res://scripts/core/save_file.gd")

var _had_save: bool = false
var _backup_text: String = ""
var _fails: int = 0
var _oks: int = 0


func _check(condition: bool, message: String) -> void:
	if condition:
		_oks += 1
	else:
		_fails += 1
		push_error("FAIL: " + message)


func _protect_save() -> void:
	_had_save = FileAccess.file_exists("user://save.json")
	if _had_save:
		var file: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
		if file != null:
			_backup_text = file.get_as_text()
			file.close()
	Save.clear()


func _restore_save() -> void:
	if _had_save:
		var file: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
		if file != null:
			file.store_string(_backup_text)
			file.flush()
			file.close()
	else:
		Save.clear()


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
		"player": [1200.0, 2400.0],
		"notes": ["test-note"],
		"used": [],
		"taken": [],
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
	_restore_save()
	print("SAVE TEST: ok=%d fails=%d" % [_oks, _fails])
	quit(0 if _fails == 0 else 1)
