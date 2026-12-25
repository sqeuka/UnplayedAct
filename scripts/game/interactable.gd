class_name UAInteractable
extends Area2D
## Интерактивный объект прототипа.
##
## Разделён на две части (из-за изометрии):
##  - этот Area2D — хитбокс в физическом мире (обычные top-down координаты);
##  - визуал (блок/плоскость/билборд, тень, кольцо фокуса, бирка) живёт
##    в изометрическом контейнере и строится через build_visual(world).
## Изометрия — только рендер; коллизии считаются в прямых координатах,
## поэтому физика не «ложно перекрывается» на скошенной матрице.

signal activated(target: UAInteractable)

@export var title: String = "Объект"
@export var hint: String = "осмотреть"
## Размер хитбокса и следа объекта на полу (мировые top-down координаты).
@export var body_size: Vector2 = Vector2(56.0, 56.0)
## Цвет верхней грани / заглушки.
@export var body_color: Color = UAPalette.BOX_TOP
## Цвет боковой грани блока.
@export var side_color: Color = UAPalette.BOX_SIDE
## Ключ арт-слота UAArt (пусто — только заглушка).
@export var art_slot: String = ""
## "block" (ящик с высотой), "flat" (папка/лист на полу), "billboard" (фигура).
@export var visual_mode: String = "block"
## Высота блока или рост фигуры.
@export var visual_height: float = 30.0
## Подъём объекта над полом (например, папка лежит на столе).
@export var lift: float = 0.0
@export var evidence_id: String = ""
@export var effects: Array[String] = []
@export var lines: Array[String] = []
@export var counts_for_objective: bool = false
@export var repeatable: bool = false
## Имя говорящего для диалогового окна (пусто — обычная реплика-сообщение).
@export var speaker: String = ""
## Ключ арт-слота портрета для диалогового окна.
@export var portrait_slot: String = ""
## Насколько высоко поднять бирку над полом.
@export var marker_offset: float = 34.0
## Звук взаимодействия (ключ UAArt.AUDIO).
@export var sound: String = "paper"
## Лёгкое покачивание «стоячих» фигур, чтобы сцена дышала.
@export var sway: bool = true
@export var sway_speed: float = 1.35

var used: bool = false

var _visual_root: Node2D = null
var _anchor: Node2D = null
var _visual: Node2D = null
var _shadow: ColorRect = null
var _ring: ColorRect = null
var _marker_holder: Node2D = null
var _marker: Label = null
var _focused: bool = false
var _hidden: bool = false
var _sway_enabled: bool = false
var _sway_time: float = 0.0
var _sway_phase: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true

	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = body_size
	shape.shape = rect
	add_child(shape)


## Визуал в изометрическом контейнере: та же точка, но уже как рендер.
func build_visual(world: Node2D) -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "Visual_" + name
	_visual_root.position = position
	world.add_child(_visual_root)

	_shadow = UAArt.placeholder(body_size * 1.15, UAPalette.SHADOW)
	_shadow.name = "Shadow"
	_visual_root.add_child(_shadow)

	_ring = UAArt.placeholder(body_size + Vector2(12.0, 12.0), Color(0.0, 0.0, 0.0, 0.0))
	_ring.name = "FocusRing"
	_visual_root.add_child(_ring)

	_anchor = Node2D.new()
	_anchor.name = "Anchor"
	if lift > 0.0:
		_anchor.position = UAIso.height_offset(lift)
	_visual_root.add_child(_anchor)

	_visual = _make_visual()
	_anchor.add_child(_visual)

	# Подписи над объектами и имена в мире не показываем: только подсветка и подсказка внизу.
	_marker_holder = null
	_marker = null

	_sway_enabled = sway and visual_mode == "billboard"
	_sway_phase = fmod(absf(position.x * 0.017 + position.y * 0.031), TAU)
	if used:
		_apply_used_look()


## Основание визуала совпадает с хитбоксом (body_size):
##  flat      — прямоугольник body_size в плоскости пола;
##  billboard — фигура шириной body_size.x, ноги в центре хитбокса;
##  block     — изо-блок с основанием body_size.
func _make_visual() -> Node2D:
	match visual_mode:
		"flat":
			return UAArt.make_flat(art_slot, body_size, body_color)
		"billboard":
			return UAArt.make_billboard(art_slot, Vector2(body_size.x, visual_height), body_color, true)
		_:
			return UAArt.make_block(body_size, visual_height, body_color, side_color, UAArt.material_for_art(art_slot))


## Дыхание фигуры: смещает только билборд, хитбокс и тень остаются на полу.
func _process(delta: float) -> void:
	if not _sway_enabled or _visual == null:
		return
	_sway_time += delta
	var offset: float = sin(_sway_time * sway_speed + _sway_phase) * 0.9
	_visual.position = UAIso.from_screen(Vector2(0.0, offset))


func activate() -> void:
	activated.emit(self)


func mark_used() -> void:
	if repeatable:
		return
	used = true
	_apply_used_look()


## Вернуть отметку при загрузке сохранённой смены (без повторного учёта).
func restore_used() -> void:
	used = true
	_apply_used_look()


## Скрыть объект (коробку взяли в руки): визуал гаснет, хитбокс выключается.
func set_hidden(hidden: bool) -> void:
	_hidden = hidden
	if _visual_root != null:
		_visual_root.visible = not hidden
	set_deferred("monitorable", not hidden)
	set_deferred("collision_layer", 0 if hidden else 2)
	if hidden:
		# Сбрасываем фокус и кольцо сразу: set_focus(false) уже не пройдёт из-за _hidden.
		_focused = false
		if _ring != null:
			_ring.color = Color(0.0, 0.0, 0.0, 0.0)
		if _marker != null and not used:
			_marker.text = title
			_marker.add_theme_color_override("font_color", UAPalette.CREAM)


func is_hidden() -> bool:
	return _hidden


func _apply_used_look() -> void:
	if _visual != null:
		_visual.modulate = Color(0.66, 0.66, 0.7)
	if _marker != null:
		_marker.text = "[отмечено] %s" % title
		_marker.add_theme_color_override("font_color", UAPalette.UI_DIM)


## Подсветка объекта, на который сейчас наведён игрок.
func set_focus(on: bool) -> void:
	if _focused == on:
		return
	_focused = on
	if _hidden:
		return
	if _ring != null:
		_ring.color = Color(UAPalette.GOLD.r, UAPalette.GOLD.g, UAPalette.GOLD.b, 0.26) if on else Color(0.0, 0.0, 0.0, 0.0)
	if _marker != null and not used:
		_marker.text = ("> %s" % title) if on else title
		var color: Color = UAPalette.GOLD if on else UAPalette.CREAM
		_marker.add_theme_color_override("font_color", color)


func is_focused() -> bool:
	return _focused


func pick_line(repeated: bool) -> String:
	if lines.is_empty():
		return title
	if repeated and lines.size() > 1:
		return lines[lines.size() - 1]
	return lines[0]


## Дополнительные строки по текущей ситуации (у NPC — чем он занят сейчас).
func context_lines() -> Array[String]:
	return []


## Синхронизировать визуал с телом (для движущихся объектов).
func sync_visual() -> void:
	if _visual_root != null:
		_visual_root.position = position


## Убрать объект из мира (временный объект дня): визуал в IsoWorld и сам хитбокс.
func dispose() -> void:
	# Снимаем с дерева сразу, чтобы имя освободилось для объекта следующего дня.
	if _visual_root != null and is_instance_valid(_visual_root):
		if _visual_root.get_parent() != null:
			_visual_root.get_parent().remove_child(_visual_root)
		_visual_root.queue_free()
		_visual_root = null
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


## Сброс объекта к началу смены (новая смена, рестарт после отчёта).
func reset_state() -> void:
	used = false
	_focused = false
	if _hidden:
		set_hidden(false)
	if _visual != null:
		_visual.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _ring != null:
		_ring.color = Color(0.0, 0.0, 0.0, 0.0)
	if _marker != null:
		_marker.text = title
		_marker.add_theme_color_override("font_color", UAPalette.CREAM)
