class_name UAAtmosphere
extends Node2D
## Атмосфера холодного северного театра: тёплые лампы в холодном воздухе,
## окна с инеем, пыль в свете, экранная виньетка с зерном.
##
## Всё строится кодом, внешние ассеты — только через UAArt и только если файл
## реально существует; иначе рисуются процедурные заглушки (AGENTS.md §2).
##
## Мир живёт в top-down координатах: PointLight2D кладётся внутрь
## изометрического контейнера (parent), который сжимает Y примерно вдвое,
## поэтому круглое световое пятно ложится эллипсом по плоскости пола.
##
## Порядок слоёв: мир (canvas 0) -> виньетка/зерно (CanvasLayer 5) -> HUD (10).

## Слой экранной виньетки: ниже HUD (10), выше мира.
const VIGNETTE_LAYER: int = 5
## Разрешение процедурной радиальной текстуры света.
const RADIAL_RESOLUTION: int = 256
## Предел амплитуды мерцания — деликатное «дыхание» лампы, а не строб.
const FLICKER_MAX: float = 0.12
const DUST_ALPHA_MIN: float = 0.10
const DUST_ALPHA_MAX: float = 0.25
const DUST_SIZE_MIN: float = 2.0
const DUST_SIZE_MAX: float = 3.0
## Зона плавного затухания пылинки у границы rect — прячет момент обёртки.
const DUST_EDGE_FADE: float = 0.12
const MOTE_SWAY: float = 4.0
## Слабый холодный отблеск окна на полу.
const WINDOW_REFLECTION_ENERGY: float = 0.22


## Состояние одной лампы. Ссылки кэшируются здесь, чтобы _process не звал get_node.
class LampState extends RefCounted:
	var light: PointLight2D = null
	var base_energy: float = 1.0
	var amplitude: float = 0.0
	var phase: float = 0.0
	var speed: float = 0.8


## Состояние одной пылинки.
class MoteState extends RefCounted:
	var rect: ColorRect = null
	var color: Color = Color.WHITE
	var area: Rect2 = Rect2()
	var offset: Vector2 = Vector2.ZERO
	var drift: Vector2 = Vector2.ZERO
	var phase: float = 0.0
	var speed: float = 0.6
	var base_alpha: float = 0.15


## Детерминированный seed для пыли: при одном и том же вызове картина повторяема.
@export var dust_seed: int = 231127
## Пыль рисуется поверх пола, но остаётся в мировом canvas — HUD её не касается.
@export var dust_z_index: int = 1
## Холодный отблеск окна на полу.
@export var window_reflection: bool = true

static var _procedural_light: Texture2D = null

var _ambient: CanvasModulate = null
var _lamps: Array[LampState] = []
var _motes: Array[MoteState] = []
var _overlay_layer: CanvasLayer = null
var _overlay_rect: Control = null
var _time: float = 0.0


func _ready() -> void:
	# Пересчитываем, а не гасим: add_lamp/add_dust могли быть вызваны
	# до входа ноды в дерево, и тогда _ready не должен глушить _process.
	_refresh_process()


func _process(delta: float) -> void:
	_time += delta
	_update_lamps()
	_update_motes(delta)


# --- публичный API ---------------------------------------------------------


## Холодные сумерки зала: один CanvasModulate на всю сцену.
## energy входит множителем в цвет (отдельного поля energy у ноды нет).
## HUD живёт на своём CanvasLayer и этим модификатором не затрагивается.
func set_ambient(color: Color, energy: float) -> void:
	if _ambient == null or not is_instance_valid(_ambient):
		_ambient = CanvasModulate.new()
		_ambient.name = "AtmosphereAmbient"
		add_child(_ambient)
	var factor: float = clampf(energy, 0.0, 4.0)
	_ambient.color = Color(
		clampf(color.r * factor, 0.0, 1.0),
		clampf(color.g * factor, 0.0, 1.0),
		clampf(color.b * factor, 0.0, 1.0),
		1.0
	)


## Тёплая лампа: PointLight2D внутри изометрического контейнера мира.
## radius — радиус пятна в мировых единицах; flicker 0..0.12 — деликатное мерцание.
func add_lamp(world_position: Vector2, radius: float, color: Color, energy: float, flicker: float, parent: Node) -> PointLight2D:
	if parent == null:
		return null
	var light: PointLight2D = _build_light(world_position, radius, color, energy)
	parent.add_child(light)
	var amplitude: float = clampf(flicker, 0.0, FLICKER_MAX)
	if amplitude > 0.0:
		var state: LampState = LampState.new()
		state.light = light
		state.base_energy = light.energy
		state.amplitude = amplitude
		state.phase = _phase_for(world_position)
		state.speed = 0.55 + fposmod(absf(world_position.x) * 0.013 + absf(world_position.y) * 0.017, 0.45)
		_lamps.append(state)
		_refresh_process()
	return light


## Окно с инеем: рама, тёмное ночное стекло, морозные полосы и слабый
## холодный отблеск на полу. Всё внутри parent, в точке world_position.
func add_window(world_position: Vector2, size: Vector2, parent: Node) -> void:
	if parent == null or size.x <= 1.0 or size.y <= 1.0:
		return
	var holder: Node2D = Node2D.new()
	holder.name = "Window"
	holder.position = world_position
	parent.add_child(holder)
	_build_window_glass(holder, world_position, size)
	_build_window_frame(holder, size)
	if window_reflection:
		var reflection: PointLight2D = add_lamp(
			Vector2(0.0, size.y * 0.55),
			maxf(size.x, size.y) * 1.05,
			UAPalette.ICE,
			WINDOW_REFLECTION_ENERGY,
			0.0,
			holder
		)
		if reflection != null:
			reflection.name = "WindowGlow"


## Пыль в свете: мелкие ColorRect 2-3 px внутри rect, медленный дрейф,
## плавная обёртка по границам, детерминированный seed.
func add_dust(rect: Rect2, amount: int, parent: Node) -> void:
	if parent == null or amount <= 0:
		return
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = dust_seed + int(rect.position.x * 3.0 + rect.position.y * 7.0 + rect.size.x * 5.0) + amount * 131
	for i in amount:
		var mote_size: float = rng.randf_range(DUST_SIZE_MIN, DUST_SIZE_MAX)
		var base_color: Color = UAPalette.FROST if rng.randf() < 0.6 else UAPalette.CREAM
		var base_alpha: float = rng.randf_range(DUST_ALPHA_MIN, DUST_ALPHA_MAX)
		var dot: ColorRect = UAArt.placeholder(
			Vector2(mote_size, mote_size),
			Color(base_color.r, base_color.g, base_color.b, base_alpha)
		)
		dot.name = "Dust"
		dot.z_index = dust_z_index
		parent.add_child(dot)
		var state: MoteState = MoteState.new()
		state.rect = dot
		state.color = base_color
		state.area = rect
		state.offset = Vector2(rng.randf_range(0.0, rect.size.x), rng.randf_range(0.0, rect.size.y))
		state.drift = Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-5.5, 5.5))
		state.phase = rng.randf_range(0.0, TAU)
		state.speed = rng.randf_range(0.35, 0.85)
		state.base_alpha = base_alpha
		dot.position = rect.position + state.offset - Vector2(mote_size, mote_size) * 0.5
		_motes.append(state)
	_refresh_process()


## Экранный слой: виньетка + мелкое зерно + лёгкий холодный тон.
## Слот fx_vignette (если появится) предпочитается шейдеру.
func attach_overlay(parent: Node) -> void:
	if parent == null:
		return
	if _overlay_rect != null and is_instance_valid(_overlay_rect):
		_overlay_rect.queue_free()
		_overlay_rect = null
	if _overlay_layer != null and is_instance_valid(_overlay_layer):
		_overlay_layer.queue_free()
	_overlay_layer = null
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "AtmosphereOverlay"
	layer.layer = VIGNETTE_LAYER
	parent.add_child(layer)
	_overlay_layer = layer
	var vignette_texture: Texture2D = UAArt.texture("fx_vignette")
	if vignette_texture != null:
		var art: TextureRect = TextureRect.new()
		art.name = "VignetteArt"
		art.texture = vignette_texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay_rect = art
		return
	var rect: ColorRect = ColorRect.new()
	rect.name = "VignetteGrain"
	rect.color = Color.WHITE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = _vignette_shader_code()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_rect = rect


# --- внутреннее ------------------------------------------------------------


## Деликатное детерминированное «дыхание» ламп. Без стробоскопа и хоррора.
func _update_lamps() -> void:
	if _lamps.is_empty():
		return
	var t: float = _time
	for state in _lamps:
		var light: PointLight2D = state.light
		if light == null or not is_instance_valid(light):
			continue
		var sway: float = sin(t * state.speed + state.phase) * 0.72
		sway += sin(t * state.speed * 2.17 + state.phase * 1.61) * 0.28
		var factor: float = clampf(1.0 + state.amplitude * sway, 0.75, 1.25)
		light.energy = state.base_energy * factor


func _update_motes(delta: float) -> void:
	if _motes.is_empty():
		return
	var t: float = _time
	for state in _motes:
		var dot: ColorRect = state.rect
		if dot == null or not is_instance_valid(dot):
			continue
		state.offset += state.drift * delta
		state.offset.x = fposmod(state.offset.x, state.area.size.x)
		state.offset.y = fposmod(state.offset.y, state.area.size.y)
		var sway: Vector2 = Vector2(
			sin(t * 0.23 + state.phase),
			cos(t * 0.19 + state.phase * 1.31)
		) * MOTE_SWAY
		var dot_size: Vector2 = dot.size
		dot.position = state.area.position + state.offset + sway - dot_size * 0.5
		var u: float = state.offset.x / state.area.size.x
		var v: float = state.offset.y / state.area.size.y
		var fade: float = smoothstep(0.0, DUST_EDGE_FADE, u) * smoothstep(0.0, DUST_EDGE_FADE, 1.0 - u)
		fade *= smoothstep(0.0, DUST_EDGE_FADE, v) * smoothstep(0.0, DUST_EDGE_FADE, 1.0 - v)
		var shimmer: float = 0.72 + 0.28 * sin(t * state.speed + state.phase)
		var alpha: float = state.base_alpha * fade * shimmer
		dot.color = Color(state.color.r, state.color.g, state.color.b, alpha)


func _refresh_process() -> void:
	set_process(not _lamps.is_empty() or not _motes.is_empty())


func _build_light(world_position: Vector2, radius: float, color: Color, energy: float) -> PointLight2D:
	var light: PointLight2D = PointLight2D.new()
	light.name = "Lamp"
	var light_texture: Texture2D = _light_texture()
	light.texture = light_texture
	var source_width: float = maxf(float(light_texture.get_width()), 1.0)
	light.texture_scale = maxf(radius * 2.0, 8.0) / source_width
	light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	light.color = color
	light.energy = maxf(energy, 0.0)
	light.shadow_enabled = false
	light.blend_mode = Light2D.BLEND_MODE_MIX
	light.position = world_position
	return light


## Текстура света: файл из слота, если он есть, иначе процедурный радиальный градиент.
static func _light_texture() -> Texture2D:
	var art: Texture2D = UAArt.texture("fx_light_radial")
	if art != null:
		return art
	if _procedural_light == null:
		_procedural_light = _build_radial_texture()
	return _procedural_light


static func _build_radial_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.65, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.58),
		Color(1.0, 1.0, 1.0, 0.20),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = RADIAL_RESOLUTION
	texture.height = RADIAL_RESOLUTION
	texture.use_hdr = false
	return texture


## Детерминированная фаза по мировой позиции — лампы «дышат» вразнобой, но стабильно.
static func _phase_for(world_position: Vector2) -> float:
	return fposmod(world_position.x * 0.37 + world_position.y * 0.53, TAU)


func _build_window_glass(holder: Node2D, world_position: Vector2, size: Vector2) -> void:
	var glass: ColorRect = UAArt.placeholder(size, UAPalette.WINDOW_NIGHT)
	glass.name = "Glass"
	holder.add_child(glass)
	_add_rect(
		holder,
		Vector2(size.x, size.y * 0.42),
		Vector2(0.0, -size.y * 0.26),
		Color(UAPalette.WINDOW_GLOW.r, UAPalette.WINDOW_GLOW.g, UAPalette.WINDOW_GLOW.b, 0.35),
		"GlassGlow"
	)
	_add_rect(
		holder,
		size * Vector2(1.0, 0.98),
		Vector2.ZERO,
		Color(UAPalette.FROST.r, UAPalette.FROST.g, UAPalette.FROST.b, 0.05),
		"FrostHaze"
	)
	if UAArt.has("fx_frost"):
		var frost_art: Node2D = UAArt.make_flat("fx_frost", size, Color(0.0, 0.0, 0.0, 0.0))
		frost_art.name = "FrostArt"
		frost_art.modulate = Color(1.0, 1.0, 1.0, 0.55)
		holder.add_child(frost_art)
	else:
		_add_procedural_frost(holder, world_position, size)


func _build_window_frame(holder: Node2D, size: Vector2) -> void:
	var half: Vector2 = size * 0.5
	var frame_color: Color = UAPalette.WALL_TOP.darkened(0.30)
	var mullion_color: Color = UAPalette.WALL_SIDE.darkened(0.12)
	var bar: float = clampf(minf(size.x, size.y) * 0.07, 2.0, 8.0)
	_add_rect(holder, Vector2(size.x, bar), Vector2(0.0, -half.y + bar * 0.5), frame_color, "FrameTop")
	_add_rect(holder, Vector2(size.x, bar), Vector2(0.0, half.y - bar * 0.5), frame_color, "FrameBottom")
	_add_rect(holder, Vector2(bar, size.y), Vector2(-half.x + bar * 0.5, 0.0), frame_color, "FrameLeft")
	_add_rect(holder, Vector2(bar, size.y), Vector2(half.x - bar * 0.5, 0.0), frame_color, "FrameRight")
	var mullion: float = maxf(bar * 0.55, 1.5)
	_add_rect(holder, Vector2(mullion, maxf(size.y - bar * 2.0, 1.0)), Vector2.ZERO, mullion_color, "MullionV")
	_add_rect(holder, Vector2(maxf(size.x - bar * 2.0, 1.0), mullion), Vector2.ZERO, mullion_color, "MullionH")
	var sill: Node2D = UAArt.make_block(
		Vector2(size.x + bar * 3.0, bar * 1.8),
		bar * 1.2,
		UAPalette.WALL_TOP.darkened(0.18),
		UAPalette.WALL_SIDE.darkened(0.05)
	)
	sill.name = "Sill"
	sill.position = Vector2(0.0, half.y + bar * 1.1)
	holder.add_child(sill)


## Полосы инея по краям стекла: детерминированы позицией окна.
func _add_procedural_frost(holder: Node2D, world_position: Vector2, size: Vector2) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(world_position.x * 17.0 + world_position.y * 31.0) + 7919
	var half: Vector2 = size * 0.5
	for i in 10:
		var vertical: bool = rng.randf() < 0.5
		var thickness: float = rng.randf_range(1.0, 2.4)
		var length_ratio: float = rng.randf_range(0.16, 0.55)
		var strip_size: Vector2 = Vector2.ZERO
		if vertical:
			strip_size = Vector2(thickness, size.y * length_ratio)
		else:
			strip_size = Vector2(size.x * length_ratio, thickness)
		var edge_x: float = 0.0
		var edge_y: float = 0.0
		if vertical:
			if rng.randf() < 0.5:
				edge_x = -half.x + thickness * 0.6
			else:
				edge_x = half.x - thickness * 0.6
			edge_y = rng.randf_range(-half.y + strip_size.y * 0.5, half.y - strip_size.y * 0.5)
		else:
			if rng.randf() < 0.5:
				edge_y = -half.y + thickness * 0.6
			else:
				edge_y = half.y - thickness * 0.6
			edge_x = rng.randf_range(-half.x + strip_size.x * 0.5, half.x - strip_size.x * 0.5)
		var frost_tint: Color = Color(
			UAPalette.FROST.r,
			UAPalette.FROST.g,
			UAPalette.FROST.b,
			rng.randf_range(0.07, 0.20)
		)
		var strip: ColorRect = UAArt.placeholder(strip_size, frost_tint)
		strip.name = "Frost"
		strip.position = Vector2(edge_x, edge_y) - strip_size * 0.5
		holder.add_child(strip)
	for i in 4:
		var corner_size: Vector2 = Vector2(rng.randf_range(6.0, 14.0), rng.randf_range(5.0, 11.0))
		var corner_tint: Color = Color(
			UAPalette.FROST.r,
			UAPalette.FROST.g,
			UAPalette.FROST.b,
			rng.randf_range(0.06, 0.13)
		)
		var blob: ColorRect = UAArt.placeholder(corner_size, corner_tint)
		blob.name = "FrostCorner"
		var sign_x: float = -1.0 if (i % 2) == 0 else 1.0
		var sign_y: float = -1.0 if i < 2 else 1.0
		blob.position = Vector2(
			sign_x * (half.x - corner_size.x * 0.5 - 1.0),
			sign_y * (half.y - corner_size.y * 0.5 - 1.0)
		) - corner_size * 0.5
		holder.add_child(blob)


## Плоский прямоугольник-заглушка с центром в rect_position.
func _add_rect(parent: Node2D, rect_size: Vector2, rect_position: Vector2, color: Color, rect_name: String) -> void:
	var rect: ColorRect = UAArt.placeholder(rect_size, color)
	rect.name = rect_name
	rect.position = rect_position - rect_size * 0.5
	parent.add_child(rect)


## Простой canvas_item шейдер (mobile-совместимый): виньетка, зерно, холодный тон.
static func _vignette_shader_code() -> String:
	var lines: PackedStringArray = PackedStringArray([
		"shader_type canvas_item;",
		"",
		"uniform float vignette_strength : hint_range(0.0, 1.5) = 0.58;",
		"uniform float vignette_softness : hint_range(0.0, 1.0) = 0.46;",
		"uniform float vignette_reach : hint_range(0.1, 1.2) = 0.86;",
		"uniform float grain_strength : hint_range(0.0, 0.12) = 0.035;",
		"uniform float grain_speed : hint_range(0.0, 24.0) = 7.0;",
		"uniform vec2 grain_resolution = vec2(480.0, 270.0);",
		"uniform vec3 vignette_color : source_color = vec3(0.008, 0.014, 0.024);",
		"uniform vec3 cold_tint : source_color = vec3(0.62, 0.72, 0.90);",
		"uniform float cold_mix : hint_range(0.0, 0.5) = 0.14;",
		"",
		"float ua_grain(vec2 cell, float t) {",
		"\treturn fract(sin(dot(cell, vec2(127.1, 311.7)) + t * 0.017) * 43758.5453);",
		"}",
		"",
		"void fragment() {",
		"\tfloat aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.000001);",
		"\tvec2 centered = (UV - vec2(0.5)) * vec2(aspect / 1.7777778, 1.0);",
		"\tfloat dist = length(centered);",
		"\tfloat edge = smoothstep(vignette_softness, vignette_reach, dist) * vignette_strength;",
		"\tvec2 cell = floor(UV * grain_resolution);",
		"\tfloat noise = ua_grain(cell, TIME * grain_speed);",
		"\tfloat grain = (noise - 0.5) * grain_strength;",
		"\tfloat alpha = clamp(edge + max(grain, 0.0) * 0.85, 0.0, 1.0);",
		"\tvec3 tinted = mix(vignette_color, cold_tint, cold_mix * clamp(0.4 + noise, 0.0, 1.0));",
		"\tCOLOR = vec4(tinted, alpha);",
		"}",
	])
	return "\n".join(lines)
