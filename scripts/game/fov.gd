class_name UAFOV
extends CanvasLayer
## Конус зрения: тёмная пелена вне сектора обзора, стены перекрывают луч.
## Работает в экранных координатах (камера без зума), сегменты стен приходят из UALayout.world()["fov"].

const MAX_SEGS: int = 48
## Радиус и ближняя зона в логических пикселях вьюпорта 1280x720.
const RADIUS_PX: float = 640.0
const NEAR_PX: float = 96.0
const COS_HALF: float = 0.53
const SHADER_CODE: String = """
shader_type canvas_item;
uniform vec2 u_view = vec2(1280.0, 720.0);
uniform vec2 u_player = vec2(640.0, 360.0);
uniform vec2 u_facing = vec2(0.0, -1.0);
uniform float u_radius = 640.0;
uniform float u_near = 96.0;
uniform float u_cos_half = 0.53;
uniform vec2 u_a[48];
uniform vec2 u_b[48];
uniform int u_count = 0;
uniform float u_dark = 0.80;
uniform vec4 u_tint : source_color = vec4(0.012, 0.018, 0.032, 1.0);

float cross2(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }

bool visible_point(vec2 p) {
	vec2 d = p - u_player;
	float dist = length(d);
	if (dist < u_near) {
		return true;
	}
	if (dist > u_radius) {
		return false;
	}
	vec2 dir = d / max(dist, 0.001);
	if (dot(dir, u_facing) < u_cos_half) {
		return false;
	}
	for (int i = 0; i < 48; i++) {
		if (i >= u_count) {
			break;
		}
		vec2 a = u_a[i];
		vec2 b = u_b[i];
		vec2 ab = b - a;
		float denom = cross2(d, ab);
		if (abs(denom) < 0.0001) {
			continue;
		}
		vec2 e = a - u_player;
		float t = cross2(e, ab) / denom;
		float u = cross2(e, d) / denom;
		if (t > 0.0 && t < 1.0 && u >= 0.0 && u <= 1.0) {
			return false;
		}
	}
	return true;
}

void fragment() {
	// UV — логические координаты вьюпорта: не зависят от масштаба окна и зума камеры.
	vec2 p = UV * u_view;
	float dist = length(p - u_player);
	vec2 d = (p - u_player) / max(dist, 0.001);
	float ang = dot(d, u_facing);
	float edge = smoothstep(u_cos_half - 0.05, u_cos_half + 0.05, ang);
	float r_edge = 1.0 - smoothstep(u_radius - 70.0, u_radius, dist);
	float near_edge = 1.0 - smoothstep(u_near - 26.0, u_near + 10.0, dist);
	float alpha = u_dark * (1.0 - max(edge * r_edge, near_edge));
	if (visible_point(p)) {
		alpha = 0.0;
	}
	// мягкая виньетка по углам кадра
	vec2 q = UV - vec2(0.5);
	alpha = max(alpha, smoothstep(0.42, 0.78, length(q)) * 0.28);
	COLOR = vec4(u_tint.rgb, alpha);
}
"""

var _rect: ColorRect = null
var _shader: Shader = null
var _mat: ShaderMaterial = null
var _facing: Vector2 = Vector2(0.18, -1.0).normalized()
var _view: Vector2 = Vector2(1280.0, 720.0)


func _ready() -> void:
	layer = 9
	_shader = Shader.new()
	_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_rect = ColorRect.new()
	_rect.name = "FOVRect"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_rect.visible = false


## Включить/выключить слой (например, в прологе не используется).
func set_active(on: bool) -> void:
	if _rect != null:
		_rect.visible = on


## Обновить маску: где игрок и стены на экране с учётом зума и фактического центра камеры.
## world_player — позиция в мире; facing_screen — направление взгляда в пикселях экрана;
## cam_center — Camera2D.get_screen_center_position(); view_size — логический размер вьюпорта;
## zoom — Camera2D.zoom; segments — стены в мировых координатах.
func update_view(world_player: Vector2, facing_screen: Vector2, cam_center: Vector2, view_size: Vector2, zoom: Vector2, segments: Array) -> void:
	if _mat == null:
		return
	if facing_screen.length() > 0.05:
		_facing = facing_screen.normalized()
	_view = view_size
	var half: Vector2 = view_size * 0.5
	var player_vp: Vector2 = (UAIso.to_screen(world_player) - cam_center) * zoom + half
	var nearest: Array = []
	for seg in segments:
		var s: PackedVector2Array = seg
		if s.size() != 2:
			continue
		var a: Vector2 = (UAIso.to_screen(s[0]) - cam_center) * zoom + half
		var b: Vector2 = (UAIso.to_screen(s[1]) - cam_center) * zoom + half
		# Расстояние до самого отрезка, а не до его середины: длинная стена может
		# проходить вплотную к игроку, пока её середина далеко за экраном.
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(player_vp, a, b)
		var dist: float = closest.distance_to(player_vp)
		if dist <= RADIUS_PX + 1.0:
			nearest.append([dist, a, b])
	nearest.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var count: int = mini(nearest.size(), MAX_SEGS)
	var arr_a: PackedVector2Array = PackedVector2Array()
	var arr_b: PackedVector2Array = PackedVector2Array()
	arr_a.resize(MAX_SEGS)
	arr_b.resize(MAX_SEGS)
	for i in count:
		arr_a[i] = nearest[i][1]
		arr_b[i] = nearest[i][2]
	_mat.set_shader_parameter("u_view", view_size)
	_mat.set_shader_parameter("u_player", player_vp)
	_mat.set_shader_parameter("u_facing", _facing)
	_mat.set_shader_parameter("u_a", arr_a)
	_mat.set_shader_parameter("u_b", arr_b)
	_mat.set_shader_parameter("u_count", count)
	_mat.set_shader_parameter("u_radius", RADIUS_PX)
	_mat.set_shader_parameter("u_near", NEAR_PX)
	_mat.set_shader_parameter("u_cos_half", COS_HALF)
