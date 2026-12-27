class_name UANPC
extends UAInteractable
## Живой персонаж театра: у каждого свой маршрут по «станциям».
##
## На станции персонаж занят делом: над головой подпись, чем именно; он
## работает (лёгкое движение), издаёт рабочие звуки и изредка комментирует
## происходящее, когда Егор рядом. Между станциями идёт по маршруту.
## Дополнительно: сценарный режим (hold_at / walk_path / resume_route) —
## Марина встречает Егора, провожает в архивную и ждёт, пока он подойдёт.
## Хитбокс — тот же Area2D (PhysicsWorld), визуал — в IsoWorld.

signal bark(text: String)
signal work_sound(key: String)
## Сценарный маршрут (walk_path) доведён до последней точки.
signal escort_finished

## Станции маршрута:
## {"pos": Vector2, "activity": String, "duration": float, "sound": String, "lines": Array[String]}
## duration <= 0 — проходная точка: персонаж не задерживается.
var route: Array[Dictionary] = []
## Короткие реплики «в воздух», когда игрок рядом.
var barks: Array[String] = []
var move_speed: float = 62.0
## Средний интервал рабочих реплик, секунды.
var bark_interval: float = 50.0
## Радиус, в котором персонаж замечает Егора и может что-то сказать.
var bark_radius: float = 250.0
## Насколько далеко Егор может отстать, чтобы персонаж его подождал (сценарный маршрут).
var escort_wait_distance: float = 340.0
## Текущее дело (перекрывает подпись станции; пусто — обычная жизнь по маршруту).
var activity_override: String = ""

var _station_index: int = 0
var _walking: bool = false
var _timer: float = 0.0
var _work_clock: float = 0.0
var _work_tick: float = 2.0
var _bark_timer: float = 30.0
var _talk_count: int = 0
var _last_bark: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _player: Node2D = null
var _activity_label: Label = null
var _target_pos: Vector2 = Vector2.ZERO
var _walk_phase: float = 0.0
var _facing_left: bool = false
# сценарный режим ( escort )
var _held: bool = false
var _day_active: bool = true
var _escort_mode: bool = false
var _escort_points: Array[Vector2] = []
var _escort_index: int = 0
var _escort_end_activity: String = ""
var _escort_waiting: bool = false


func _ready() -> void:
	super._ready()
	sway = false
	_rng.seed = hash(name)
	_bark_timer = _rng.randf_range(bark_interval * 0.35, bark_interval * 0.8)
	if not route.is_empty():
		position = route[0].get("pos", position)


## Визуал: билборд + бирка имени + подпись занятия + тень.
func build_visual(world: Node2D) -> void:
	super.build_visual(world)
	_sway_enabled = false
	# Подписи «кто чем занят» в мире не показываем.
	_activity_label = null
	if not route.is_empty():
		position = route[0].get("pos", position)
		sync_visual()
		_enter_station()


## Присутствие персонажа в текущем дне: лишние в этот день скрываются целиком.
func set_day_active(active: bool) -> void:
	_day_active = active
	if not active:
		set_hidden(true)
		set_physics_process(false)
		set_process(false)
		return
	reset_state()
	set_hidden(false)
	set_physics_process(true)
	set_process(true)


func is_day_active() -> bool:
	return _day_active


func set_player(player: Node2D) -> void:
	_player = player


## Сценарно перекрыть подпись занятия (пусто — обычная жизнь по маршруту).
func set_activity_override(text: String) -> void:
	activity_override = text
	_refresh_activity_label()


## Чем персонаж занят прямо сейчас (пусто, если просто идёт).
func current_activity() -> String:
	if activity_override != "":
		return activity_override
	if route.is_empty() or _walking:
		return ""
	return str(route[_station_index].get("activity", ""))


func is_walking() -> bool:
	return _walking


func is_escorting() -> bool:
	return _escort_mode


## Сценарно: встать в точку с делом «activity» (маршрут на паузе).
func hold_at(pos: Vector2, activity: String = "") -> void:
	_held = true
	_escort_mode = false
	_escort_waiting = false
	_walking = false
	position = pos
	sync_visual()
	activity_override = activity
	_work_clock = 0.0
	_refresh_activity_label()


## Сценарно: пройти по точкам и остановиться с делом end_activity.
## Если Егор отстал — персонаж ждёт его.
func walk_path(points: Array[Vector2], end_activity: String = "") -> void:
	if points.is_empty():
		return
	_escort_points = points.duplicate()
	_escort_index = 0
	_held = false
	_escort_mode = true
	_escort_waiting = false
	_walking = true
	_escort_end_activity = end_activity
	_target_pos = points[0]
	activity_override = ""
	_refresh_activity_label()


## Вернуться к обычной жизни по маршруту (с первой станции).
func resume_route() -> void:
	_held = false
	_escort_mode = false
	_escort_waiting = false
	_walking = false
	activity_override = ""
	_station_index = 0
	if route.is_empty():
		_refresh_activity_label()
		return
	position = route[0].get("pos", position)
	sync_visual()
	_enter_station()


## Ход жизни: идёт к станции, работает на ней или ведёт Егора (сценарно).
func _physics_process(delta: float) -> void:
	if not _day_active or route.is_empty():
		return
	# Сценарная «стойка»: маршрут на паузе (Марина ждёт у гардероба / в архивной).
	if _held and not _escort_mode:
		_update_bark(delta)
		return
	if _escort_mode:
		_process_escort(delta)
		_update_bark(delta)
		return
	if _walking:
		var to_target: Vector2 = _target_pos - position
		var distance: float = to_target.length()
		var step: float = move_speed * delta
		if distance <= step + 0.5:
			position = _target_pos
			_enter_station()
		else:
			position += to_target / distance * step
			_update_facing(to_target)
		sync_visual()
	else:
		_timer -= delta
		_work_tick -= delta
		if _work_tick <= 0.0:
			_work_tick = _rng.randf_range(4.0, 7.5)
			var key: String = str(route[_station_index].get("sound", ""))
			if key != "" and _is_near_player(560.0):
				work_sound.emit(key)
		if _timer <= 0.0:
			_next_station()
	_update_bark(delta)


## Сценарный маршрут: идём за Егором (или ждём, если он отстал).
func _process_escort(delta: float) -> void:
	if _escort_waiting:
		if _player == null or _player.global_position.distance_to(global_position) <= escort_wait_distance:
			_escort_waiting = false
			_walking = true
			activity_override = ""
			_refresh_activity_label()
		else:
			_walking = false
			sync_visual()
			return
	if _player != null and _player.global_position.distance_to(global_position) > escort_wait_distance:
		_escort_waiting = true
		_walking = false
		activity_override = "ждёт Егора"
		_refresh_activity_label()
		return
	var to_target: Vector2 = _target_pos - position
	var distance: float = to_target.length()
	var step: float = move_speed * 1.15 * delta
	if distance <= step + 0.5:
		position = _target_pos
		_escort_index += 1
		if _escort_index >= _escort_points.size():
			_escort_mode = false
			_escort_waiting = false
			_walking = false
			# Ждём Егора в конечной точке, пока сценарий не позовёт на маршрут (resume_route).
			_held = true
			activity_override = _escort_end_activity
			_refresh_activity_label()
			sync_visual()
			escort_finished.emit()
			return
		_target_pos = _escort_points[_escort_index]
	else:
		position += to_target / distance * step
		_update_facing(to_target)
	sync_visual()


## Анимация: при ходьбе — шаг-покачивание, на станции — «рабочее» движение.
func _process(delta: float) -> void:
	if not _day_active or _visual == null:
		return
	if _walking:
		_walk_phase += delta * 9.0
		var bob: float = absf(sin(_walk_phase)) * 1.9
		_visual.position = UAIso.from_screen(Vector2(0.0, -bob))
	else:
		_work_clock += delta
		var sway_x: float = sin(_work_clock * 3.1 + _sway_phase) * 1.3
		var lift: float = absf(sin(_work_clock * 1.55 + _sway_phase)) * 1.5
		_visual.position = UAIso.from_screen(Vector2(sway_x, -lift))


func _refresh_activity_label() -> void:
	if _activity_label == null:
		return
	_activity_label.visible = false


func _enter_station() -> void:
	_walking = false
	_work_clock = 0.0
	_work_tick = _rng.randf_range(1.5, 3.5)
	_timer = float(route[_station_index].get("duration", 8.0))
	_refresh_activity_label()
	if _timer <= 0.0:
		_next_station()


func _next_station() -> void:
	if route.is_empty():
		return
	_station_index = (_station_index + 1) % route.size()
	_target_pos = route[_station_index].get("pos", position)
	_walking = true
	_refresh_activity_label()


func _update_facing(direction: Vector2) -> void:
	if _visual == null:
		return
	var screen_dir: Vector2 = UAIso.to_screen(direction)
	var should_flip: bool = screen_dir.x < -8.0
	if should_flip == _facing_left:
		return
	_facing_left = should_flip
	var sign_x: float = -1.0 if should_flip else 1.0
	for child in _visual.get_children():
		if child is Node2D:
			var node: Node2D = child as Node2D
			node.scale = Vector2(absf(node.scale.x) * sign_x, node.scale.y)
		elif child is Control:
			var control: Control = child as Control
			control.scale = Vector2(absf(control.scale.x) * sign_x, control.scale.y)


func _is_near_player(max_distance: float) -> bool:
	if _player == null:
		return false
	return _player.global_position.distance_to(global_position) <= max_distance


## Редкие рабочие реплики, только когда Егор рядом.
func _update_bark(delta: float) -> void:
	if barks.is_empty():
		return
	_bark_timer -= delta
	if _bark_timer > 0.0:
		return
	_bark_timer = _rng.randf_range(bark_interval * 0.8, bark_interval * 1.3)
	if not _is_near_player(bark_radius):
		return
	var index: int = _rng.randi_range(0, barks.size() - 1)
	if barks.size() > 1 and index == _last_bark:
		index = (index + 1) % barks.size()
	_last_bark = index
	bark.emit(barks[index])


## Реплика в диалоге: сначала чем занят (контекст), потом канонические фразы по кругу.
func context_lines() -> Array[String]:
	var out: Array[String] = []
	if route.is_empty() or _walking or activity_override != "":
		return out
	var station: Dictionary = route[_station_index]
	for line in station.get("lines", []):
		out.append(str(line))
	return out


func pick_line(_repeated: bool) -> String:
	if lines.is_empty():
		return title
	var index: int = _talk_count % lines.size()
	_talk_count += 1
	return lines[index]


## Снимок динамического состояния для автосохранения.
## Маршрут остаётся каноническим в Cast; сохраняем только текущую позицию и фазу.
func snapshot_runtime_state() -> Dictionary:
	return {
		"position": [position.x, position.y],
		"station_index": _station_index,
		"walking": _walking,
		"timer": _timer,
		"target": [_target_pos.x, _target_pos.y],
		"held": _held,
		"activity": activity_override,
		"work_clock": _work_clock,
		"work_tick": _work_tick,
		"bark_timer": _bark_timer,
		"talk_count": _talk_count,
		"last_bark": _last_bark,
	}


## Восстановить NPC после пересоздания дневного состояния.
## Активность дня и маршрут берутся из канона; динамическая фаза — из сохранения.
func restore_runtime_state(data: Dictionary) -> void:
	if not _day_active:
		return
	var raw_position: Variant = data.get("position", [])
	if raw_position is Array and (raw_position as Array).size() >= 2:
		var px: Variant = (raw_position as Array)[0]
		var py: Variant = (raw_position as Array)[1]
		if (px is int or px is float) and (py is int or py is float):
			position = Vector2(float(px), float(py))
	var raw_target: Variant = data.get("target", [])
	if raw_target is Array and (raw_target as Array).size() >= 2:
		var tx: Variant = (raw_target as Array)[0]
		var ty: Variant = (raw_target as Array)[1]
		if (tx is int or tx is float) and (ty is int or ty is float):
			_target_pos = Vector2(float(tx), float(ty))
	_station_index = clampi(int(data.get("station_index", 0)), 0, maxi(route.size() - 1, 0))
	_walking = bool(data.get("walking", false)) and not route.is_empty()
	_held = bool(data.get("held", false))
	_escort_mode = false
	_escort_waiting = false
	_escort_points.clear()
	_escort_index = 0
	_timer = clampf(float(data.get("timer", 0.0)), 0.0, 3600.0)
	activity_override = str(data.get("activity", ""))
	_work_clock = maxf(float(data.get("work_clock", 0.0)), 0.0)
	_work_tick = clampf(float(data.get("work_tick", 2.0)), 0.05, 60.0)
	_bark_timer = clampf(float(data.get("bark_timer", bark_interval)), 0.0, 3600.0)
	_talk_count = maxi(int(data.get("talk_count", 0)), 0)
	_last_bark = int(data.get("last_bark", -1))
	sync_visual()
	_refresh_activity_label()
	if _walking:
		_update_facing(_target_pos - position)


## Сброс к началу смены: снова на первой станции, подписи и фокус чистые.
func reset_state() -> void:
	super.reset_state()
	_station_index = 0
	_held = false
	_walking = false
	_escort_mode = false
	_escort_waiting = false
	_escort_points.clear()
	_escort_index = 0
	_escort_end_activity = ""
	activity_override = ""
	_work_clock = 0.0
	_talk_count = 0
	_last_bark = -1
	_facing_left = false
	_walk_phase = 0.0
	_bark_timer = _rng.randf_range(bark_interval * 0.35, bark_interval * 0.8)
	if _visual != null:
		_visual.position = Vector2.ZERO
		for child in _visual.get_children():
			if child is Node2D:
				(child as Node2D).scale.x = absf((child as Node2D).scale.x)
			elif child is Control:
				(child as Control).scale.x = absf((child as Control).scale.x)
	if route.is_empty():
		_refresh_activity_label()
		return
	position = route[0].get("pos", position)
	sync_visual()
	_enter_station()
