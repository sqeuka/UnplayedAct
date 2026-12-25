class_name UAAmbience
extends Node
## Бытовая жизнь театра во время спокойной смены (библия §7.3, §7.6).
##
## Раз в случайный интервал (по умолчанию 22-55 с) модуль выдаёт ОДНУ короткую
## рабочую реплику-событие: тележка в коридоре, посуда на кухне, шуршание бумаги,
## стук тамбурной двери. Это не хоррор: никаких скримеров, силуэтов и «шагов за
## спиной». Звук модуль не играет сам — он только просит об этом сигналом
## sound_requested, а играет его main через UAArt.audio(key).
##
## Детерминированность: RandomNumberGenerator сеется rng_seed, поэтому при одном и
## том же seed и одном и том же времени кадров последовательность событий
## воспроизводима (удобно для отладки и тестов).
##
## В _process нет get_node(): всё состояние лежит в полях, точки локаций
## приходят один раз через setup().

## Текст события для тоста в HUD.
signal announce(text: String)
## Просьба проиграть звук: ключ из UAArt.AUDIO (move/door/paper/pickup/blip).
signal sound_requested(key: String)

## Допустимые звуковые ключи — подмножество UAArt.AUDIO.
const SOUND_KEYS: Array[String] = ["move", "door", "paper", "pickup", "blip"]
## Индексы локаций в массиве setup(): 0 коридор, 1 кухня, 2 пост охраны, 3 архив.
## zone = -1 — событие слышно «где-то в театре» и точки ему не нужны.
const EVENT_TABLE: Array[Dictionary] = [
	{"text": "В коридоре проехала рабочая тележка.", "sound": "move", "zone": 0},
	{"text": "Из кухни слышно посуду: Тамара Петровна моет чашки.", "sound": "pickup", "zone": 1},
	{"text": "В трубе отопления зашумела вода.", "sound": "move", "zone": -1},
	{"text": "Далеко за стеной стукнула дверь тамбура.", "sound": "door", "zone": 0},
	{"text": "Кто-то прошёл по коридору и остановился у стойки охраны.", "sound": "move", "zone": 0},
	{"text": "Павел прошёл мимо с инструментом и что-то проворчал про коробку на пути.", "sound": "move", "zone": 0},
	{"text": "В архиве зашуршала бумага: сквозняк от входной двери.", "sound": "paper", "zone": 3},
	{"text": "На кухне звякнула ложка о край кружки.", "sound": "pickup", "zone": 1},
	{"text": "У поста охраны коротко щёлкнуло радио.", "sound": "blip", "zone": 2},
	{"text": "Гущин переложил журнал и закрыл его: смена идёт как обычно.", "sound": "paper", "zone": 2},
	{"text": "Где-то в зале провернули кран: отопление спускает воздух.", "sound": "move", "zone": -1},
	{"text": "Входная дверь отворилась и снова закрылась: кто-то вышел покурить.", "sound": "door", "zone": 0},
	{"text": "Тамара Петровна вынесла ведро и поставила его у стены.", "sound": "move", "zone": 1},
	{"text": "По коридору протащили коробку — слышно, как задели косяк.", "sound": "move", "zone": 0},
	{"text": "Денис на ходу перелистал папку и что-то отметил карандашом.", "sound": "paper", "zone": -1},
	{"text": "В архиве на столе шевельнулся верхний лист: сквозняк.", "sound": "paper", "zone": 3},
	{"text": "За стеной докатили ведро до кухни и поставили под раковину.", "sound": "move", "zone": 1},
	{"text": "На посту охраны пискнуло радио и смолкло.", "sound": "blip", "zone": 2},
	{"text": "Кто-то поставил кружку на стол в архиве и ушёл.", "sound": "pickup", "zone": 3},
	{"text": "Из кухни слышно, как открыли и закрыли дверцу шкафчика.", "sound": "door", "zone": 1},
]

## Seed генератора: одна и та же последовательность событий при одном и том же seed.
@export var rng_seed: int = 231223
## Минимальная пауза между бытовыми репликами, секунды.
@export var min_interval: float = 22.0
## Максимальная пауза между бытовыми репликами, секунды.
@export var max_interval: float = 55.0
## Стартовать ли «жизнь театра» сразу; main может переключить через set_enabled().
@export var enabled_on_ready: bool = true

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _world_points: Array[Vector2] = []
var _time_to_next: float = 0.0
var _last_index: int = -1
var _enabled: bool = true
var _running: bool = false
var _enabled_overridden: bool = false


func _init() -> void:
	_rng.seed = rng_seed


func _ready() -> void:
	_rng.seed = rng_seed
	if not _enabled_overridden:
		_enabled = enabled_on_ready
	_running = true
	_time_to_next = _roll_interval()


func _process(delta: float) -> void:
	if not _enabled or not _running:
		return
	_time_to_next -= delta
	if _time_to_next > 0.0:
		return
	_fire_event()
	_time_to_next = _roll_interval()


# --- публичный API ---------------------------------------------------------


## Мировые точки, где «происходит» событие: коридор, кухня, пост охраны, архив.
## Точки — подсказка о существующих локациях: событие с zone попадает в выборку,
## только если такая точка передана. При пустом массиве доступны все события.
func setup(world_points: Array[Vector2]) -> void:
	_world_points.clear()
	_world_points.append_array(world_points)


## Включить/выключить бытовой фон. При включении пауза пересчитывается заново,
## чтобы событие не сработало в тот же кадр.
func set_enabled(enabled: bool) -> void:
	_enabled_overridden = true
	_enabled = enabled
	if _enabled:
		_time_to_next = _roll_interval()


func is_enabled() -> bool:
	return _enabled


## Принудительно выдать событие прямо сейчас (отладка); таймер перезапускается.
func trigger_now() -> void:
	_fire_event()
	_time_to_next = _roll_interval()


## Сколько секунд осталось до следующего бытового события (для отладки/HUD).
func time_until_next() -> float:
	return maxf(_time_to_next, 0.0)


## Копия переданных точек локаций.
func get_world_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.append_array(_world_points)
	return out


# --- внутреннее ------------------------------------------------------------


## Одно событие: сигнал звука + текст для тоста. Тележка/бумага выбираются без
## повтора предыдущей реплики подряд.
func _fire_event() -> void:
	if EVENT_TABLE.is_empty():
		return
	var index: int = _pick_index()
	if index < 0:
		return
	_last_index = index
	var event: Dictionary = EVENT_TABLE[index]
	var key: String = str(event.get("sound", "blip"))
	if not SOUND_KEYS.has(key):
		key = "blip"
	sound_requested.emit(key)
	announce.emit(str(event.get("text", "")))


## Выбор события: сперва ограничиваем список локациями из setup(), затем берём
## случайный индекс и при совпадении с прошлым берём следующий по кругу.
func _pick_index() -> int:
	var candidates: Array[int] = _candidate_indices()
	if candidates.is_empty():
		return -1
	var slot: int = _rng.randi_range(0, candidates.size() - 1)
	var index: int = candidates[slot]
	if index == _last_index and candidates.size() > 1:
		slot = (slot + 1) % candidates.size()
		index = candidates[slot]
	return index


## Индексы событий, локация которых существует в _world_points. События zone = -1
## доступны всегда; при пустом списке точек доступны все.
func _candidate_indices() -> Array[int]:
	var out: Array[int] = []
	if _world_points.is_empty():
		for i: int in EVENT_TABLE.size():
			out.append(i)
		return out
	var known: int = _world_points.size()
	for i: int in EVENT_TABLE.size():
		var zone: int = int(EVENT_TABLE[i].get("zone", -1))
		if zone < 0 or zone < known:
			out.append(i)
	return out


## Случайная пауза в [min_interval, max_interval]; значения терпимы к перепутанным
## export-полям (min > max) и к нулю.
func _roll_interval() -> float:
	var lo: float = maxf(minf(min_interval, max_interval), 0.5)
	var hi: float = maxf(maxf(min_interval, max_interval), lo)
	return _rng.randf_range(lo, hi)
