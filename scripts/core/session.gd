class_name UASession
extends RefCounted
## Передача состояния между сценами (пролог -> театр) без autoload.
## main_scene = scenes/prologue.tscn: пролог (квартира, утро, машина) заканчивается
## переключением на scenes/main.tscn с одним из режимов ниже.

## "" | "arrival" (новая смена: встреча с Мариной) | "resume" (продолжить сохранение).
static var next_mode: String = ""


static func take_mode() -> String:
	var mode: String = next_mode
	next_mode = ""
	return mode
