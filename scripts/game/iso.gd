class_name UAIso
extends RefCounted
## Изометрическая проекция 2:1 (dimetric) для UNPLAYED ACT.
## Мир описывается в обычных top-down координатах; рендер даёт поворот на 45°
## и сжатие по вертикали. Совпадает с библией §7.1: «вид сверху с умеренным наклоном».

## Общий масштаб проекции. 1 мировая единица по X = SCALE пикселей по экрану.
const SCALE: float = 0.82
## Сжатие вертикали (половина — классические 2:1).
const Y_SQUASH: float = 0.5

## Матрица мира: x_axis и y_axis — образы базисных векторов.
static func transform() -> Transform2D:
	return Transform2D(Vector2(SCALE, SCALE * Y_SQUASH), Vector2(-SCALE, SCALE * Y_SQUASH), Vector2.ZERO)


## Мир -> экран.
static func to_screen(world: Vector2) -> Vector2:
	return transform() * world


## Экран -> мир.
static func from_screen(screen: Vector2) -> Vector2:
	return transform().affine_inverse() * screen


## Экранное направление ввода -> направление движения в мире.
## Без нормализации: так экранная скорость героя одинакова во всех направлениях,
## а «вверх» по экрану не становится медленнее.
## Внимание: Transform2D.basis_xform_inv() здесь даёт транспонированную матрицу
## и ломает направление, поэтому берём честный affine_inverse().
static func input_to_world(screen_dir: Vector2) -> Vector2:
	return transform().affine_inverse() * screen_dir


## Матрица-«билборд»: отменяет изометрию для спрайтов, подписей и портретов,
## чтобы персонажи и текст оставались вертикальными и читаемыми.
static func billboard() -> Transform2D:
	return transform().affine_inverse()


## Габариты комнаты на экране — для лимитов камеры.
static func screen_bounds(world_rect: Rect2) -> Rect2:
	var corners: Array[Vector2] = [
		to_screen(world_rect.position),
		to_screen(world_rect.position + Vector2(world_rect.size.x, 0.0)),
		to_screen(world_rect.position + Vector2(0.0, world_rect.size.y)),
		to_screen(world_rect.end),
	]
	var min_point: Vector2 = corners[0]
	var max_point: Vector2 = corners[0]
	for point in corners:
		min_point = min_point.min(point)
		max_point = max_point.max(point)
	return Rect2(min_point, max_point - min_point)


## Смещение «вверх» на экране, выраженное в мировых координатах (для высоты объектов).
static func height_offset(height: float) -> Vector2:
	return Vector2(-height, -height)
