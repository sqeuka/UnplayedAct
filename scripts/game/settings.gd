class_name UASettings
extends RefCounted
## Настройки игры: скорость текста, угол зрения, громкость, полный экран. Хранятся в user://settings.cfg.

const PATH: String = "user://settings.cfg"
const TEXT_SPEED_NAMES: Array[String] = ["Медленно", "Обычно", "Быстро"]
const TEXT_CPS: Array[float] = [34.0, 62.0, 98.0]

static var text_speed: int = 1
static var fov_enabled: bool = true
static var master_volume: int = 80
static var fullscreen: bool = false
static var _loaded: bool = false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	text_speed = clampi(int(cfg.get_value("game", "text_speed", 1)), 0, 2)
	fov_enabled = bool(cfg.get_value("game", "fov_enabled", true))
	master_volume = clampi(int(cfg.get_value("game", "master_volume", 80)), 0, 100)
	fullscreen = bool(cfg.get_value("game", "fullscreen", false))


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "text_speed", text_speed)
	cfg.set_value("game", "fov_enabled", fov_enabled)
	cfg.set_value("game", "master_volume", master_volume)
	cfg.set_value("game", "fullscreen", fullscreen)
	cfg.save(PATH)


static func text_cps() -> float:
	return TEXT_CPS[clampi(text_speed, 0, 2)]


## Применить настройки к звуку и окну. Вызывать после load_settings() и при каждом изменении.
static func apply() -> void:
	if AudioServer.get_bus_index("Master") >= 0:
		var vol: float = clampf(float(master_volume) / 100.0, 0.0, 1.0)
		AudioServer.set_bus_mute(0, vol <= 0.001)
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.001)))
	if DisplayServer.get_name() != "headless":
		var want: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)


static func set_text_speed(value: int) -> void:
	text_speed = clampi(value, 0, 2)
	save_settings()


static func set_fov(enabled: bool) -> void:
	fov_enabled = enabled
	save_settings()


static func set_volume(value: int) -> void:
	master_volume = clampi(value, 0, 100)
	apply()
	save_settings()


static func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply()
	save_settings()
