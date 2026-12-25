class_name UAPlayer
extends CharacterBody2D
## Игрок-Егор в изометрии UNPLAYED ACT.
##
## Мир top-down, проекцию даёт UAIso: ввод с экрана переводится в мировое
## направление, визуал собран билбордом (не заваливается вместе с полом),
## на полу — мягкое теневое пятно. Скорость ощущается одинаковой во все
## стороны экрана, потому что после UAIso.input_to_world() вектор НЕ
## нормализуется заново.
##
## Слои: игрок — 1, интерактивные объекты — 2. InteractZone видит только
## объекты и ведёт список; ближайший подсвечивается через set_focus().
## Взаимодействие не выполняется здесь — только сигнал наверх
## (Call down, signal up). Шаги также отдаются сигналом: звук ставит main.
##
## Иерархия создаётся в _ready():
##   UAPlayer (CharacterBody2D)
##   ├── CollisionShape2D (RectangleShape2D 28x28, слой 1)
##   ├── Shadow (ColorRect, пятно на полу)
##   ├── Visual (билборд из UAArt.make_billboard, качается при ходьбе)
##   └── InteractZone (Area2D, маска 2, CircleShape2D R=78)

signal target_changed(target: UAInteractable)
signal interact_requested(target: UAInteractable)
signal footstep(step_index: int)

@export var art_slot: String = "char_egor"
@export var fallback_color: Color = UAPalette.PLAYER
@export var speed: float = 250.0

## Габарит хитбокса на полу (мировые единицы).
const BODY_SIZE: Vector2 = Vector2(28.0, 28.0)
## Радиус зоны взаимодействия.
const REACH: float = 78.0
## Размер визуала: ширина/рост фигуры в пикселях экрана.
const VISUAL_SIZE: Vector2 = Vector2(52.0, 78.0)
const ACCELERATION: float = 1900.0
const FRICTION: float = 2400.0
## Ниже этой скорости герой считается стоящим (шаги и покачивание меняются).
const MOVE_EPS: float = 30.0
## Интервал между шагами, секунды.
const STEP_INTERVAL: float = 0.42
## Амплитуда покачивания при ходьбе, пиксели экрана.
const BOB_WALK: float = 1.6
## Амплитуда «дыхания» в покое, пиксели экрана.
const BOB_IDLE: float = 0.9

var _visual_root: Node2D = null
var _visual: Node2D = null
var _shadow: ColorRect = null
var _interact_zone: Area2D = null
var _targets: Array[UAInteractable] = []
var _current: UAInteractable = null
var _step_timer: float = 0.0
var _step_index: int = 0
var _bob_time: float = 0.0
var _facing_left: bool = false
var _controls_enabled: bool = true
var _speed_scale: float = 1.0
var _carried_box: Node2D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	var body_shape := CollisionShape2D.new()
	body_shape.name = "CollisionShape2D"
	var body_rect := RectangleShape2D.new()
	body_rect.size = BODY_SIZE
	body_shape.shape = body_rect
	add_child(body_shape)

	_interact_zone = Area2D.new()
	_interact_zone.name = "InteractZone"
	_interact_zone.collision_layer = 0
	_interact_zone.collision_mask = 2
	_interact_zone.monitoring = true
	_interact_zone.monitorable = false
	var zone_shape := CollisionShape2D.new()
	zone_shape.name = "CollisionShape2D"
	var zone_circle := CircleShape2D.new()
	zone_circle.radius = REACH
	zone_shape.shape = zone_circle
	_interact_zone.add_child(zone_shape)
	_interact_zone.area_entered.connect(_on_area_entered)
	_interact_zone.area_exited.connect(_on_area_exited)
	add_child(_interact_zone)




## Визуал Егора живёт в изометрическом контейнере: тело и коллизии — в физическом
## мире (top-down), а спрайт, тень и коробка в руках — в рендере. Вызывать после
## add_child(player) и до первого кадра.
func attach_visual(world: Node2D) -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "PlayerVisual"
	_visual_root.position = position
	world.add_child(_visual_root)

	_shadow = UAArt.placeholder(BODY_SIZE * 1.25, UAPalette.SHADOW)
	_shadow.name = "Shadow"
	_visual_root.add_child(_shadow)

	# Заглушка-фигура (тело + голова) приходит из UAArt.make_billboard.
	_visual = UAArt.make_billboard(art_slot, VISUAL_SIZE, fallback_color, true)
	_visual.name = "Visual"
	_visual_root.add_child(_visual)


## Синхронизация спрайта с телом (тело движется в top-down координатах).
func _sync_visual() -> void:
	if _visual_root != null:
		_visual_root.position = position


## Смещение для коробки в руках задаётся в экранных пикселях.
func _carried_box_position() -> Vector2:
	return UAIso.from_screen(Vector2(0.0, -VISUAL_SIZE.y - 10.0))

## Пока открыта реплика, Егор не ходит и не хватает предметы.
func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO


func controls_enabled() -> bool:
	return _controls_enabled


## Множитель скорости: с коробкой в руках Егор идёт медленнее.
func set_speed_scale(value: float) -> void:
	_speed_scale = clampf(value, 0.3, 1.0)


## Коробка в руках: визуал над головой, коллизия и тень не меняются.
func show_carried_box(on: bool) -> void:
	if on:
		if _carried_box == null and _visual_root != null:
			var box: Node2D = UAArt.make_billboard("prop_box", Vector2(34.0, 34.0), UAPalette.BOX_TOP, false)
			box.name = "CarriedBox"
			box.position = _carried_box_position()
			_visual_root.add_child(box)
			_carried_box = box
		if _carried_box != null:
			_carried_box.visible = true
	elif _carried_box != null:
		_carried_box.visible = false


func _physics_process(delta: float) -> void:
	var screen_dir: Vector2 = _read_input() if _controls_enabled else Vector2.ZERO
	var desired: Vector2 = Vector2.ZERO
	if screen_dir != Vector2.ZERO:
		# Без нормализации: экранная скорость одинакова во все стороны.
		desired = UAIso.input_to_world(screen_dir) * speed
	var rate: float = ACCELERATION if screen_dir != Vector2.ZERO else FRICTION
	desired *= _speed_scale
	velocity = velocity.move_toward(desired, rate * delta)
	move_and_slide()
	_sync_visual()
	_update_visual(delta)
	_update_steps(delta)
	_refresh_target()


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled or not is_inside_tree():
		return
	if _current == null:
		return
	if not _is_interact_event(event):
		return
	# Вьюпорт берём до сигнала: обработчик может сменить сцену.
	var vp: Viewport = get_viewport()
	interact_requested.emit(_current)
	if vp != null and is_inside_tree():
		vp.set_input_as_handled()


## Текущая цель подсветки (ближайший интерактивный объект в радиусе).
func current_target() -> UAInteractable:
	return _current


func _is_interact_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept"):
		return true
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		return key.pressed and not key.echo and key.keycode == KEY_E
	return false


## Экранное направление: стрелки/UI-действия плюс сырые WASD.
func _read_input() -> Vector2:
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	return direction.limit_length(1.0)


## Покачивание билборда (не коллизии) и отражение визуала по экранному X.
func _update_visual(delta: float) -> void:
	if _visual == null:
		return
	var moving: bool = velocity.length() > MOVE_EPS
	_bob_time += delta
	var bob_screen: float = 0.0
	if moving:
		bob_screen = sin(_bob_time * 11.0) * BOB_WALK
	else:
		bob_screen = -(0.5 + 0.5 * sin(_bob_time * 1.9)) * BOB_IDLE
	_visual.position = UAIso.from_screen(Vector2(0.0, bob_screen))

	var screen_velocity: Vector2 = UAIso.to_screen(velocity)
	if screen_velocity.x > 6.0:
		_set_facing(false)
	elif screen_velocity.x < -6.0:
		_set_facing(true)


## Отражаем только внутренние ноды билборда: их локальные оси уже экранные.
func _set_facing(flip_left: bool) -> void:
	if _facing_left == flip_left or _visual == null:
		return
	_facing_left = flip_left
	var sign_x: float = -1.0 if flip_left else 1.0
	for child in _visual.get_children():
		if child is Node2D:
			var node: Node2D = child as Node2D
			node.scale = Vector2(absf(node.scale.x) * sign_x, node.scale.y)
		elif child is Control:
			var control: Control = child as Control
			control.scale = Vector2(absf(control.scale.x) * sign_x, control.scale.y)


## Шаги: пока герой реально идёт — раз в STEP_INTERVAL, чередуя 0/1.
func _update_steps(delta: float) -> void:
	if velocity.length() <= MOVE_EPS:
		_step_timer = 0.0
		return
	_step_timer += delta
	if _step_timer < STEP_INTERVAL:
		return
	_step_timer -= STEP_INTERVAL
	footstep.emit(_step_index)
	_step_index = 1 - _step_index


## Ближайший объект внутри InteractZone становится целью; меняем подсветку.
func _refresh_target() -> void:
	var previous_valid: bool = is_instance_valid(_current)
	if not previous_valid:
		_current = null
	var best: UAInteractable = null
	var best_distance: float = INF
	for node in _targets.duplicate():
		if not is_instance_valid(node) or node.is_hidden():
			_targets.erase(node)
			continue
		var distance: float = global_position.distance_squared_to(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node
	if best == _current and previous_valid:
		return
	if previous_valid:
		_current.set_focus(false)
	_current = best
	if is_instance_valid(_current):
		_current.set_focus(true)
	target_changed.emit(_current)


func _on_area_entered(area: Area2D) -> void:
	if area is UAInteractable and not _targets.has(area as UAInteractable):
		_targets.append(area as UAInteractable)


func _on_area_exited(area: Area2D) -> void:
	if area is UAInteractable:
		_targets.erase(area as UAInteractable)
		if area == _current:
			_refresh_target()

