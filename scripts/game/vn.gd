class_name UAVN
extends CanvasLayer
## Визуально-новелльный слой: фон, спрайты с эмоциями, имя говорящего, текст «печатной машинкой»,
## встроенные выборы и крупные планы. Используется и в прологе, и в театре.
##
## Сцена (Dictionary):
##   bg: String — имя фона (assets/gen/v2/vn/bg_<bg>.png) или путь res://
##   place: String, time: String — подпись локации и времени вверху слева
##   cast: Array[String] — id персонажей в кадре (например ["marina"] или ["marina", "vorontsov"])
##   lines: Array — реплики:
##     {"who": "marina", "emotion": "serious", "text": "...", "closeup": true}
##     {"who": "egor", "text": "..."}   — мысли/реплики Егора (без таблички)
##     {"who": "", "text": "..."}       — нарация (без таблички)
##     {"bg": "corridor"} / {"cast": ["denis"]} — смена фона/состава по ходу сцены
##     {"choice": [{"id": "sign", "text": "Подписать"}], "prompt": "..."} — встроенный выбор
##
## play(scene, on_done) — on_done.call(result) после последней реплики.
## result = {"choices": Array[String]}

signal finished(result: Dictionary)

const LAYER: int = 14
const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")
const CHAR_DIR: String = "res://assets/gen/v2/vn/chars/"
const BG_DIR: String = "res://assets/gen/v2/vn/bg_"
const PANEL_RECT: Rect2 = Rect2(110.0, 500.0, 1060.0, 210.0)
const SPRITE_SIZE: Vector2 = Vector2(440.0, 640.0)
const SLOT_POS: Dictionary = {"left": Vector2(50.0, 84.0), "center": Vector2(420.0, 84.0), "right": Vector2(790.0, 84.0)}
const SLOT_CLOSE: Dictionary = {"left": Vector2(30.0, 8.0), "center": Vector2(380.0, 8.0), "right": Vector2(700.0, 8.0)}

## Имя в реплике -> id персонажа. Обратный словарь — для таблички.
const NAME_TO_ID: Dictionary = {
	"Марина": "marina", "Егор": "egor", "Павел": "pavel", "Гущин": "gushchin",
	"Тамара Петровна": "tamara", "Тамара": "tamara", "Денис": "denis", "Чистов": "chistov",
	"Воронцов": "vorontsov", "Алина": "alina", "Надежда Григорьевна": "nadezhda", "Надежда": "nadezhda",
	"Виктор": "viktor", "Елена": "elena", "Лев": "lvov",
	"Ветров": "vetrov", "Илья Ветров": "vetrov", "Никита": "nikita", "Корнеев": "korneev",
}
const ID_TO_NAME: Dictionary = {
	"marina": "Марина", "egor": "Егор", "pavel": "Павел", "gushchin": "Гущин",
	"tamara": "Тамара Петровна", "denis": "Денис", "chistov": "Чистов",
	"vorontsov": "Воронцов", "alina": "Алина", "nadezhda": "Надежда Григорьевна",
	"viktor": "Виктор", "elena": "Елена", "lvov": "Лев",
	"vetrov": "Ветров", "nikita": "Никита", "korneev": "Корнеев",
}
## Тональность реплик в диалоговых выборах. Это не «правильные» и «неправильные»
## варианты, а способ, которым Егор пытается говорить с человеком.
const TONE_LABELS: Dictionary = {
	"press": "НАДАВИТЬ", "empathy": "ПОНЯТЬ", "fact": "ФАКТ", "evade": "УКЛОНИТЬСЯ",
	"bluff": "СЫГРАТЬ", "silent": "ПРОМОЛЧАТЬ", "support": "ПОДДЕРЖАТЬ",
}
const TONE_COLORS: Dictionary = {
	"press": Color("c96c5c"), "empathy": Color("7fb6a4"), "fact": Color("d7b46a"),
	"evade": Color("7f8ea3"), "bluff": Color("b08ac4"), "silent": Color("8d8d8d"),
	"support": Color("8fb07a"),
}

var _root: Control = null
var _bg: TextureRect = null
var _bg_prev: TextureRect = null
var _shade: ColorRect = null
var _sprites: Dictionary = {}
var _name_panel: PanelContainer = null
var _name_label: Label = null
var _panel: PanelContainer = null
var _text: Label = null
var _text_holder: Control = null
var _hint: Label = null
var _place: Label = null
var _choice_box: VBoxContainer = null
var _choice_buttons: Array[Button] = []
var _open: bool = false
## Временно скрыта и заморожена (например, поверх открыт журнал).
var _suspended: bool = false
var _scene: Dictionary = {}
var _lines: Array = []
var _index: int = 0
var _cast: Array[String] = []
var _bg_name: String = ""
var _who: String = ""
var _emotion: String = "neutral"
var _typing: bool = false
var _type_chars: float = 0.0
var _total_chars: int = 0
var _choices: Array = []
var _choices_active: bool = false
var _choice_branch: Dictionary = {}
var _result: Array[String] = []
var _on_done: Callable = Callable()
var _action_cb: Callable = Callable()
var _profile_cb: Callable = Callable()
var _blink: float = 0.0
## Диалоговый слой: цели персонажей, доверие, тональность, таймер, ветвления.
var _labels: Dictionary = {}
var _agenda_panel: PanelContainer = null
var _agenda_name: Label = null
var _agenda_role: Label = null
var _agenda_goal: Label = null
var _agenda_trust_row: HBoxContainer = null
var _agenda_pips: Array[ColorRect] = []
var _agenda_who: String = ""
var _current_options: Array = []
var _timer_bar: ProgressBar = null
var _choice_timer: float = 0.0
var _choice_timer_total: float = 0.0
var _choice_timer_active: bool = false
var _choice_timeout_id: String = ""
var _reaction_panel: PanelContainer = null
var _reaction_label: Label = null
var _reaction_tween: Tween = null
var _flash_rect: ColorRect = null
var _banner: ColorRect = null
var _banner_kicker: Label = null
var _banner_title: Label = null
var _banner_sub: Label = null
var _banner_active: bool = false
var _banner_elapsed: float = 0.0
var _banner_duration: float = 1.8
var _shake_time: float = 0.0
var _shake_total: float = 0.0
var _shake_amp: float = 0.0
var _voice_player: AudioStreamPlayer = null
var _cue_player: AudioStreamPlayer = null
var _sprite_tweens: Dictionary = {}
var _type_speed: float = 62.0
var _blip_clock: float = 0.0
var _last_who: String = ""
var _base_panel_pos: Vector2 = Vector2.ZERO
var _base_panel_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = LAYER
	_build()
	set_process(true)
	set_process_unhandled_input(true)


func _build() -> void:
	_root = Control.new()
	_root.name = "VN"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	_root.gui_input.connect(_on_root_gui_input)
	add_child(_root)
	_bg_prev = TextureRect.new()
	_bg_prev.name = "BgPrev"
	_bg_prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_prev.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bg_prev)
	_bg = TextureRect.new()
	_bg.name = "Bg"
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bg)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.color = Color(0.02, 0.03, 0.05, 0.30)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	for slot in ["left", "center", "right"]:
		var spr := TextureRect.new()
		spr.name = "Sprite_" + slot
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.size = SPRITE_SIZE
		spr.visible = false
		_root.add_child(spr)
		_sprites[slot] = spr
	# Подпись локации/времени
	_place = Label.new()
	_place.name = "Place"
	_place.position = Vector2(44.0, 30.0)
	_place.size = Vector2(900.0, 26.0)
	_place.z_index = 6
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_place, 13, UAPalette.GOLD)
	_place.add_theme_color_override("font_outline_color", UAPalette.VOID)
	_place.add_theme_constant_override("outline_size", 6)
	_root.add_child(_place)
	# Табличка с именем
	_name_panel = PanelContainer.new()
	_name_panel.name = "Nameplate"
	_name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_panel.add_theme_stylebox_override("panel", UAArt.style_flat(Color("0c1622"), UAPalette.GOLD_DIM, 6, 10, 1))
	_name_panel.position = Vector2(PANEL_RECT.position.x + 26.0, PANEL_RECT.position.y - 34.0)
	_name_panel.z_index = 6
	_root.add_child(_name_panel)
	_name_label = Label.new()
	_name_label.name = "Name"
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_name_label, 14, UAPalette.GOLD)
	_name_panel.add_child(_name_label)
	# Панель текста
	_panel = PanelContainer.new()
	_panel.name = "TextPanel"
	_panel.position = PANEL_RECT.position
	_panel.size = PANEL_RECT.size
	_panel.z_index = 5
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UAArt.style_panel(24))
	_root.add_child(_panel)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_text_holder = Control.new()
	_text_holder.name = "TextHolder"
	_text_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_holder.clip_contents = false
	column.add_child(_text_holder)
	_text = Label.new()
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_text, 17, UAPalette.UI_TEXT)
	_text.add_theme_constant_override("line_spacing", 6)
	_text_holder.add_child(_text)
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Полоска времени для срочных выборов.
	_timer_bar = ProgressBar.new()
	_timer_bar.name = "ChoiceTimer"
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_timer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_bar.visible = false
	_timer_bar.add_theme_stylebox_override("background", UAArt.style_flat(Color("09101a"), UAPalette.UI_BORDER, 3, 0, 1))
	_timer_bar.add_theme_stylebox_override("fill", UAArt.style_flat(UAPalette.GOLD, UAPalette.GOLD, 3, 0, 0))
	column.add_child(_timer_bar)
	_choice_box = VBoxContainer.new()
	_choice_box.name = "Choices"
	_choice_box.add_theme_constant_override("separation", 7)
	_choice_box.visible = false
	_choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_choice_box)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(foot)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_hint, 11, UAPalette.UI_DIM)
	_hint.text = "E / клик — далее"
	foot.add_child(_hint)
	_base_panel_pos = PANEL_RECT.position
	_base_panel_size = PANEL_RECT.size
	_build_overlays()


## Карточка цели персонажа, реплика-реакция, вспышка, кинематографическая плашка и звук.
func _build_overlays() -> void:
	# Карточка текущего персонажа: кто он, чего добивается сегодня и насколько доверяет.
	_agenda_panel = PanelContainer.new()
	_agenda_panel.name = "Agenda"
	_agenda_panel.position = Vector2(918.0, 18.0)
	_agenda_panel.z_index = 7
	_agenda_panel.custom_minimum_size = Vector2(336.0, 0.0)
	_agenda_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agenda_panel.add_theme_stylebox_override("panel", UAArt.style_flat(Color(0.035, 0.06, 0.10, 0.93), UAPalette.GOLD_DIM, 9, 11, 1))
	_agenda_panel.visible = false
	_root.add_child(_agenda_panel)
	var av := VBoxContainer.new()
	av.name = "AgendaColumn"
	av.add_theme_constant_override("separation", 2)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agenda_panel.add_child(av)
	_agenda_name = Label.new()
	_agenda_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_agenda_name, 15, UAPalette.GOLD)
	av.add_child(_agenda_name)
	_agenda_role = Label.new()
	_agenda_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_agenda_role, 10, UAPalette.UI_DIM)
	av.add_child(_agenda_role)
	_agenda_goal = Label.new()
	_agenda_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agenda_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_agenda_goal.custom_minimum_size = Vector2(310.0, 0.0)
	UAArt.apply_font(_agenda_goal, 12, UAPalette.CREAM)
	av.add_child(_agenda_goal)
	_agenda_trust_row = HBoxContainer.new()
	_agenda_trust_row.add_theme_constant_override("separation", 4)
	_agenda_trust_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_child(_agenda_trust_row)
	var tl := Label.new()
	tl.text = "ДОВЕРИЕ"
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(tl, 9, UAPalette.UI_DIM)
	_agenda_trust_row.add_child(tl)
	_agenda_pips.clear()
	for i in 5:
		var pip := ColorRect.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.custom_minimum_size = Vector2(17.0, 6.0)
		pip.size = Vector2(17.0, 6.0)
		pip.color = Color(0.18, 0.22, 0.28)
		_agenda_trust_row.add_child(pip)
		_agenda_pips.append(pip)
	# Реплика-реакция после выбора.
	_reaction_panel = PanelContainer.new()
	_reaction_panel.name = "Reaction"
	_reaction_panel.position = Vector2(390.0, 62.0)
	_reaction_panel.z_index = 7
	_reaction_panel.custom_minimum_size = Vector2(500.0, 0.0)
	_reaction_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reaction_panel.add_theme_stylebox_override("panel", UAArt.style_flat(Color(0.04, 0.07, 0.11, 0.94), UAPalette.UI_BORDER, 8, 9, 1))
	_reaction_panel.visible = false
	_root.add_child(_reaction_panel)
	_reaction_label = Label.new()
	_reaction_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reaction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reaction_label.custom_minimum_size = Vector2(470.0, 0.0)
	UAArt.apply_font(_reaction_label, 12, UAPalette.CREAM)
	_reaction_panel.add_child(_reaction_label)
	# Вспышка / молния для острых сцен.
	_flash_rect = ColorRect.new()
	_flash_rect.name = "Flash"
	_flash_rect.z_index = 8
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 0.94, 0.84, 0.0)
	_root.add_child(_flash_rect)
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Полноэкранная кинематографическая плашка (день / темнота / «второй акт»).
	_banner = ColorRect.new()
	_banner.name = "Banner"
	_banner.z_index = 9
	_banner.color = Color(0.015, 0.025, 0.045, 0.97)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_root.add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bv := VBoxContainer.new()
	bv.name = "BannerColumn"
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 8)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(bv)
	_banner_kicker = Label.new()
	_banner_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_banner_kicker, 12, UAPalette.GOLD)
	bv.add_child(_banner_kicker)
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(_banner_title, 34, UAPalette.CREAM)
	bv.add_child(_banner_title)
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_sub.custom_minimum_size = Vector2(840.0, 0.0)
	UAArt.apply_font(_banner_sub, 15, UAPalette.UI_TEXT)
	bv.add_child(_banner_sub)
	# Звук: голосовые «блипы» и короткие кью.
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoiceBlip"
	_voice_player.volume_db = -21.0
	add_child(_voice_player)
	_cue_player = AudioStreamPlayer.new()
	_cue_player.name = "Cue"
	_cue_player.volume_db = -8.0
	add_child(_cue_player)


## Открыть сцену. on_done(result) вызывается после завершения. force_close() — без вызова.
## action_cb(action_dict) — действия выборов (например, доверие), profile_cb(id) — карточка цели.
func play(scene: Dictionary, on_done: Callable = Callable(), action_cb: Callable = Callable(), profile_cb: Callable = Callable()) -> void:
	_scene = scene
	_lines = (scene.get("lines", []) as Array).duplicate()
	_choice_branch = {}
	_on_done = on_done
	_action_cb = action_cb
	_profile_cb = profile_cb
	_result = []
	_choices = []
	_open = true
	_suspended = false
	_index = 0
	_bg_name = ""
	_type_speed = 62.0
	_cast = _to_string_array(scene.get("cast", []))
	_place.text = str(scene.get("place", ""))
	if str(scene.get("time", "")) != "":
		_place.text = (_place.text + "  ·  " + str(scene.get("time", ""))).strip_edges()
	_labels.clear()
	for i in _lines.size():
		var it: Variant = _lines[i]
		if it is Dictionary and (it as Dictionary).has("label"):
			_labels[str((it as Dictionary)["label"])] = i
	_agenda_who = ""
	_last_who = ""
	_current_options = []
	_choice_timer_active = false
	_choice_timer = 0.0
	_choice_timeout_id = ""
	_timer_bar.visible = false
	_agenda_panel.visible = false
	_reaction_panel.visible = false
	_banner.visible = false
	_banner_active = false
	_flash_rect.color.a = 0.0
	_shake_time = 0.0
	_root.position = Vector2.ZERO
	_set_panel_mode(false)
	_root.visible = true
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.16)
	_apply_bg(str(scene.get("bg", "corridor")), false)
	_show_current()


var _opened: bool = false


func is_open() -> bool:
	return _open


## Принудительно закрыть (без on_done).
func force_close() -> void:
	_finish(false)


## Скрыть и заморозить сцену, не теряя место в ней (журнал/настройки поверх VN).
## Печать текста, таймер срочного выбора и ввод при этом стоят.
func set_suspended(on: bool) -> void:
	if not _open:
		_suspended = false
		return
	_suspended = on
	_root.visible = not on
	if on and _voice_player != null:
		_voice_player.stop()


func is_suspended() -> bool:
	return _suspended


func _finish(emit: bool) -> void:
	if not _open:
		return
	_open = false
	_suspended = false
	_typing = false
	_choices_active = false
	_banner_active = false
	_choice_timer_active = false
	_action_cb = Callable()
	_profile_cb = Callable()
	_root.position = Vector2.ZERO
	_root.visible = false
	_agenda_panel.visible = false
	_reaction_panel.visible = false
	_banner.visible = false
	_timer_bar.visible = false
	_flash_rect.color.a = 0.0
	_shake_time = 0.0
	if _voice_player != null:
		_voice_player.stop()
	for slot in _sprites:
		(_sprites[slot] as TextureRect).visible = false
	var cb: Callable = _on_done
	_on_done = Callable()
	var res: Dictionary = {"choices": _result.duplicate()}
	if emit:
		finished.emit(res)
		if cb.is_valid():
			cb.call(res)


## Продвинуть сцену (клик/E): сначала дописать текст, потом следующая реплика.
func advance() -> void:
	if not _open or _suspended:
		return
	if _banner_active:
		_dismiss_banner()
		return
	if _choices_active:
		return
	if _typing:
		_typing = false
		_text.visible_characters = -1
		_hint.text = _default_hint()
		return
	_index += 1
	_show_current()


## Высота текста в одну колонку (для автоподбора высоты панели).
func _multiline_h(text: String, fsize: int) -> float:
	var f: Font = _text.get_theme_font("font")
	if f == null:
		return float(fsize) * 2.0
	var sz: Vector2 = f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, PANEL_RECT.size.x - 48.0, fsize)
	return maxf(sz.y, float(fsize) * 1.4)


## Панель растёт вверх под длинную реплику или список выбора.
func _set_panel_height(h: float) -> void:
	var hh: float = clampf(h, 176.0, 474.0)
	_panel.size = Vector2(PANEL_RECT.size.x, hh)
	_panel.position = Vector2(PANEL_RECT.position.x, 710.0 - hh)
	if _name_panel != null:
		_name_panel.position = Vector2(_panel.position.x + 26.0, _panel.position.y - 36.0)


func _default_hint() -> String:
	return "E / клик — далее"


func _show_current() -> void:
	_choices_active = false
	_choice_timer_active = false
	_choice_box.visible = false
	_timer_bar.visible = false
	for b in _choice_buttons:
		if is_instance_valid(b):
			b.queue_free()
	_choice_buttons.clear()
	var guard: int = 0
	while _index < _lines.size() and guard < 600:
		guard += 1
		var item: Variant = _lines[_index]
		if not (item is Dictionary):
			_index += 1
			continue
		var d: Dictionary = item
		if d.has("bg") and not d.has("text") and not d.has("choice") and not d.has("banner"):
			_apply_bg(str(d["bg"]), true)
			_index += 1
			continue
		if d.has("cast") and not d.has("text") and not d.has("choice") and not d.has("banner"):
			_cast = _to_string_array(d["cast"])
			_layout_sprites()
			_index += 1
			continue
		if d.has("label") and not d.has("text") and not d.has("choice") and not d.has("banner"):
			_index += 1
			continue
		if d.has("goto") and not d.has("text") and not d.has("choice") and not d.has("banner"):
			_goto_label(str(d["goto"]))
			continue
		if d.has("agenda") and not d.has("text") and not d.has("choice") and not d.has("banner"):
			_set_agenda(str(d["agenda"]))
			_index += 1
			continue
		if d.has("banner"):
			_show_banner(d)
			return
		if d.has("choice"):
			_show_choices(d)
			return
		_show_line(d)
		return
	if guard >= 600:
		push_warning("UAVN: похоже, в сцене зациклены label/goto")
	_finish(true)


func _show_line(d: Dictionary) -> void:
	if d.has("bg"):
		_apply_bg(str(d["bg"]), true)
	if d.has("cast"):
		_cast = _to_string_array(d["cast"])
	_who = str(d.get("who", ""))
	_emotion = str(d.get("emotion", "neutral"))
	var closeup: bool = bool(d.get("closeup", false))
	_type_speed = float(d.get("speed", 62.0)) * (SettingsScript.text_cps() / 62.0)
	_set_panel_mode(false)
	var line_text: String = str(d.get("text", ""))
	_text.text = line_text
	var fsize: int = 17
	if line_text.length() > 460:
		fsize = 14
	elif line_text.length() > 340:
		fsize = 15
	elif line_text.length() > 230:
		fsize = 16
	var line_color: Color = UAPalette.UI_TEXT
	if _who == "" or _who == "egor":
		line_color = UAPalette.CREAM if _who == "egor" else UAPalette.UI_TEXT
	UAArt.apply_font(_text, fsize, line_color)
	_set_panel_height(_multiline_h(line_text, fsize) + 82.0)
	_text.visible_characters = 0
	_total_chars = _text.get_total_character_count()
	_type_chars = 0.0
	_blip_clock = 0.0
	_typing = _total_chars > 0
	# Табличка и цвет текста
	var display: String = str(ID_TO_NAME.get(_who, ""))
	if _who == "egor":
		display = ""
	if d.has("as"):
		display = str(d["as"])
	if display != "":
		_name_label.text = display
		_name_panel.visible = true
		_name_panel.reset_size()
		_name_panel.position = Vector2(_panel.position.x + 26.0, _panel.position.y - 36.0)
	else:
		_name_panel.visible = false
	_hint.text = _default_hint()
	if d.has("agenda"):
		_set_agenda(str(d["agenda"]))
	elif _who != "" and _who != "egor":
		_set_agenda(_who)
	_layout_sprites(closeup)
	_trigger_effects(d)
	_last_who = _who


func _show_choices(d: Dictionary) -> void:
	_choices_active = true
	_set_panel_mode(true)
	_text.text = str(d.get("prompt", "Что выберете?"))
	_text.visible_characters = -1
	_typing = false
	_name_panel.visible = false
	UAArt.apply_font(_text, 16, UAPalette.CREAM)
	_hint.text = "клик или 1–6"
	_choice_box.visible = true
	_current_options = d.get("choice", [])
	if not (_current_options is Array):
		_current_options = []
	for i in _current_options.size():
		var o: Dictionary = _current_options[i]
		var b := _make_choice_button(_option_text(o), i, str(o.get("tone", "")))
		b.pressed.connect(_on_choice_pressed.bind(str(o.get("id", str(i)))))
		_choice_box.add_child(b)
		_choice_buttons.append(b)
	# Таймер — только для срочных выборов. Без таймера игрок думает сколько нужно.
	_choice_timeout_id = str(d.get("timeout", ""))
	if _choice_timeout_id == "":
		for raw_opt in _current_options:
			if raw_opt is Dictionary and bool((raw_opt as Dictionary).get("default", false)):
				_choice_timeout_id = str((raw_opt as Dictionary).get("id", ""))
				break
	if _choice_timeout_id == "" and not _current_options.is_empty() and _current_options[0] is Dictionary:
		_choice_timeout_id = str((_current_options[0] as Dictionary).get("id", "0"))
	var t: float = float(d.get("timer", 0.0))
	if t > 0.0:
		_choice_timer_total = t
		_choice_timer = t
		_choice_timer_active = true
		_timer_bar.max_value = 1.0
		_timer_bar.value = 1.0
		_timer_bar.visible = true
		_hint.text = "ВРЕМЯ ИДЁТ — %s" % _timeout_hint(d)
	else:
		_choice_timer_active = false
		_choice_timer = 0.0
		_timer_bar.visible = false
	var prompt_h: float = _multiline_h(str(d.get("prompt", "Что выберете?")), 16)
	var timer_extra: float = 14.0 if _choice_timer_active else 0.0
	_set_panel_height(prompt_h + 92.0 + float(_current_options.size()) * 43.0 + timer_extra)
	if not _choice_buttons.is_empty():
		_choice_buttons[0].call_deferred("grab_focus")


func _option_text(o: Dictionary) -> String:
	var tone: String = str(o.get("tone", ""))
	var text: String = str(o.get("text", ""))
	if tone != "" and TONE_LABELS.has(tone):
		return "[%s]  %s" % [str(TONE_LABELS[tone]), text]
	return text


func _timeout_hint(d: Dictionary) -> String:
	var sec: float = float(d.get("timer", 0.0))
	return str(int(ceil(sec))) + " с"


func _make_choice_button(text: String, index: int, tone: String = "") -> Button:
	var b := Button.new()
	b.text = "%d.  %s" % [index + 1, text]
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0.0, 36.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var accent: Color = TONE_COLORS.get(tone, UAPalette.UI_BORDER) if tone != "" else UAPalette.UI_BORDER
	UAArt.apply_font(b, 14, UAPalette.UI_TEXT)
	b.add_theme_color_override("font_hover_color", Color("#fff6e2"))
	b.add_theme_color_override("font_focus_color", Color("#fff6e2"))
	b.add_theme_stylebox_override("normal", UAArt.style_flat(Color("14202f"), accent, 7, 10))
	b.add_theme_stylebox_override("hover", UAArt.style_flat(Color("#1b2c42"), UAPalette.GOLD, 7, 10))
	b.add_theme_stylebox_override("focus", UAArt.style_flat(Color("#1b2c42"), UAPalette.GOLD, 7, 10))
	b.add_theme_stylebox_override("pressed", UAArt.style_flat(UAPalette.GOLD, UAPalette.GOLD, 7, 10))
	return b


func _on_choice_pressed(option_id: String) -> void:
	if not _open or not _choices_active or _suspended:
		return
	var chosen_id: String = option_id
	var chosen: Dictionary = {}
	for raw in _current_options:
		if raw is Dictionary and str((raw as Dictionary).get("id", "")) == option_id:
			chosen = raw as Dictionary
			break
	# Тесты и старые сохранения могут прислать id, которого нет в сцене. Не зависаем:
	# берём первый вариант. В обычной игре сюда приходит только id нажатой кнопки.
	if chosen.is_empty() and not _current_options.is_empty():
		var first: Variant = _current_options[0]
		if first is Dictionary:
			chosen = first as Dictionary
			chosen_id = str(chosen.get("id", "0"))
	_result.append(chosen_id)
	_choices_active = false
	_choice_timer_active = false
	_choice_box.visible = false
	_timer_bar.visible = false
	# Действия выбора (доверие, флаги) применяются сразу.
	for action in chosen.get("actions", []):
		if action is Dictionary and _action_cb.is_valid():
			_action_cb.call(action)
	var reaction: String = str(chosen.get("reaction", ""))
	if reaction != "":
		_show_reaction(reaction)
	if _agenda_who != "" and _profile_cb.is_valid():
		_set_agenda(_agenda_who)
	var target: String = str(chosen.get("goto", ""))
	if target != "" and _labels.has(target):
		_index = int(_labels[target])
	else:
		_index += 1
	_set_panel_mode(false)
	_show_current()


func _apply_bg(bg: String, crossfade: bool) -> void:
	if bg == _bg_name and _bg.texture != null:
		return
	_bg_name = bg
	var path: String = bg if bg.begins_with("res://") else (BG_DIR + bg + ".png")
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex != null:
		if crossfade and _bg.texture != null:
			_bg_prev.texture = _bg.texture
			_bg_prev.visible = true
			_bg_prev.modulate.a = 1.0
			_bg.texture = tex
			var tw := create_tween()
			tw.tween_property(_bg_prev, "modulate:a", 0.0, 0.35)
			tw.tween_callback(func() -> void: _bg_prev.visible = false)
		else:
			_bg.texture = tex
			_bg_prev.visible = false


func _layout_sprites(closeup: bool = false) -> void:
	var speaker: String = _who
	var slots: Array[String] = []
	if _cast.size() <= 1:
		slots = ["center"]
	elif _cast.size() == 2:
		slots = ["left", "right"]
	else:
		slots = ["left", "center", "right"]
	for slot in _sprites:
		(_sprites[slot] as TextureRect).visible = false
	for i in mini(_cast.size(), slots.size()):
		var cid: String = _cast[i]
		var slot: String = slots[i]
		var spr: TextureRect = _sprites[slot]
		var emo: String = _emotion if cid == speaker else "neutral"
		var tex: Texture2D = _char_tex(cid, emo)
		if tex == null:
			continue
		spr.texture = tex
		spr.visible = true
		var is_speaker: bool = cid == speaker
		var pos: Vector2 = SLOT_POS[slot]
		var sc: float = 1.0
		if closeup and is_speaker:
			pos = SLOT_CLOSE[slot]
			sc = 1.24
		elif _cast.size() == 1:
			sc = 1.02
		spr.position = pos
		spr.size = SPRITE_SIZE
		spr.scale = Vector2(sc, sc)
		spr.pivot_offset = Vector2.ZERO
		if is_speaker:
			spr.modulate = Color(1.0, 1.0, 1.0, 1.0)
			spr.z_index = 2
			# Лёгкий «кивок» говорящего: сцена дышит, даже когда реплика короткая.
			var old_tw: Variant = _sprite_tweens.get(slot)
			if old_tw is Tween and (old_tw as Tween).is_valid():
				(old_tw as Tween).kill()
			var btw := create_tween()
			btw.tween_property(spr, "position:y", pos.y - 5.0, 0.07)
			btw.tween_property(spr, "position:y", pos.y, 0.12)
			_sprite_tweens[slot] = btw
		else:
			spr.modulate = Color(0.56, 0.60, 0.68, 1.0) if not closeup else Color(0.34, 0.36, 0.42, 1.0)
			spr.z_index = 1


func _char_tex(cid: String, emo: String) -> Texture2D:
	for e in [emo, "neutral"]:
		var p: String = CHAR_DIR + "%s_%s.png" % [cid, e]
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	return null


func _process(delta: float) -> void:
	if not _open or _suspended:
		return
	_blink += delta
	if _banner_active:
		_banner_elapsed += delta
		if _banner_elapsed >= _banner_duration:
			_dismiss_banner()
		return
	if _choices_active and _choice_timer_active:
		_choice_timer -= delta
		_timer_bar.value = clampf(_choice_timer / maxf(_choice_timer_total, 0.01), 0.0, 1.0)
		_hint.text = "ВРЕМЯ ИДЁТ — %.1f" % maxf(_choice_timer, 0.0)
		if _choice_timer <= 0.0:
			_on_choice_pressed(_choice_timeout_id)
			return
	if _typing:
		_type_chars += delta * _type_speed
		var shown: int = int(_type_chars)
		_text.visible_characters = mini(shown, _total_chars)
		_blip_clock -= delta
		if _blip_clock <= 0.0 and _who != "" and _who != "egor":
			_blip_clock = 0.07
			_play_voice_blip()
		if shown >= _total_chars:
			_typing = false
			_text.visible_characters = -1
			_hint.text = _default_hint()
	if _shake_time > 0.0:
		_shake_time -= delta
		if _shake_time <= 0.0:
			_root.position = Vector2.ZERO
		else:
			var k: float = clampf(_shake_time / maxf(_shake_total, 0.01), 0.0, 1.0)
			_root.position = Vector2(sin(_blink * 113.0) * _shake_amp * k, cos(_blink * 89.0) * _shake_amp * 0.7 * k)


## Ширина текстовой панели: в обычной реплике она компактная, в выборе — выше.
func _set_panel_mode(choice: bool) -> void:
	if _panel == null:
		return
	if choice:
		_panel.position = Vector2(_base_panel_pos.x, 436.0)
		_panel.size = Vector2(_base_panel_size.x, 274.0)
	else:
		_panel.position = _base_panel_pos
		_panel.size = _base_panel_size


func _goto_label(target: String) -> void:
	if target != "" and _labels.has(target):
		_index = int(_labels[target])
	else:
		push_warning("UAVN: не найдена метка " + target)
		_index += 1


func _show_banner(d: Dictionary) -> void:
	var b: Dictionary = {}
	if d.get("banner", {}) is Dictionary:
		b = d["banner"] as Dictionary
	_banner_kicker.text = str(b.get("kicker", ""))
	_banner_kicker.visible = _banner_kicker.text != ""
	_banner_title.text = str(b.get("title", ""))
	_banner_sub.text = str(b.get("subtitle", ""))
	_banner_sub.visible = _banner_sub.text != ""
	_banner_duration = float(b.get("duration", 1.8))
	if _banner_duration <= 0.0:
		_banner_duration = 1.8
	_banner_elapsed = 0.0
	_banner_active = true
	_banner.visible = true
	_banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.18)
	_hint.text = "E / клик — пропустить"
	if d.has("sfx"):
		_play_cue(str(d["sfx"]))


func _dismiss_banner() -> void:
	if not _banner_active:
		return
	_banner_active = false
	_banner.visible = false
	_index += 1
	_show_current()


## Карточка цели: показываем, чего персонаж добивается сегодня, и его доверие.
func _set_agenda(who: String) -> void:
	_agenda_who = who
	if who == "" or not _profile_cb.is_valid():
		_agenda_panel.visible = false
		return
	var raw: Variant = _profile_cb.call(who)
	if not (raw is Dictionary):
		_agenda_panel.visible = false
		return
	var prof: Dictionary = raw
	if prof.is_empty():
		_agenda_panel.visible = false
		return
	_agenda_name.text = str(prof.get("name", who))
	_agenda_role.text = str(prof.get("role", ""))
	var goal_text: String = str(prof.get("goal", ""))
	_agenda_goal.text = "ЦЕЛЬ: " + goal_text
	_agenda_trust_row.visible = bool(prof.get("trustable", false))
	var tr: int = int(prof.get("trust", 0))
	for i in _agenda_pips.size():
		_agenda_pips[i].color = UAPalette.GOLD if i < tr else Color(0.18, 0.22, 0.28)
	_agenda_panel.visible = true
	_agenda_panel.reset_size()


func _show_reaction(text: String) -> void:
	if _reaction_panel == null:
		return
	if _reaction_tween != null and _reaction_tween.is_valid():
		_reaction_tween.kill()
	_reaction_label.text = text
	_reaction_panel.modulate.a = 1.0
	_reaction_panel.visible = true
	_reaction_panel.reset_size()
	_reaction_tween = create_tween()
	_reaction_tween.tween_interval(2.2)
	_reaction_tween.tween_property(_reaction_panel, "modulate:a", 0.0, 0.35)
	_reaction_tween.tween_callback(func() -> void: _reaction_panel.visible = false)


func _trigger_effects(d: Dictionary) -> void:
	var sfx: String = str(d.get("sfx", ""))
	if sfx != "":
		_play_cue(sfx)
	var fx_raw: Variant = d.get("fx", "")
	var fx_list: Array = fx_raw if fx_raw is Array else [fx_raw]
	for item in fx_list:
		match str(item):
			"shake":
				_shake(0.34, 10.0)
			"tremble":
				_shake(0.22, 4.0)
			"heartbeat":
				_play_cue("heartbeat")
				_shake(0.2, 3.0)
				_repeat_heartbeat()
			"flash":
				_flash(Color(1.0, 0.95, 0.84), 0.34)
			"flash_red":
				_flash(Color(0.95, 0.35, 0.28), 0.38)
			"sting":
				_play_cue("sting")
			"door":
				_play_cue("door")
			_:
				pass


func _shake(duration: float, amp: float) -> void:
	_shake_total = maxf(duration, 0.01)
	_shake_time = _shake_total
	_shake_amp = amp


func _flash(c: Color, peak: float) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = Color(c.r, c.g, c.b, peak)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, 0.38)


func _play_cue(key: String) -> void:
	if _cue_player == null or key == "":
		return
	var stream: AudioStream = UAArt.audio(key)
	if stream == null:
		return
	_cue_player.stream = stream
	_cue_player.play()


func _repeat_heartbeat() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_interval(0.26)
	tw.tween_callback(_heartbeat_if_open)


func _heartbeat_if_open() -> void:
	if _open:
		_play_cue("heartbeat")


func _play_voice_blip() -> void:
	if _voice_player == null:
		return
	var freqs: Array[int] = [440, 520, 600, 660, 720, 780, 860]
	var idx: int = absi(hash(_who)) % freqs.size()
	var stream: AudioStream = UAArt.audio("blip_%d" % freqs[idx])
	if stream == null:
		return
	_voice_player.stream = stream
	_voice_player.pitch_scale = 0.94 + 0.05 * float(absi(hash(_who)) % 3)
	_voice_player.play()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or _suspended or not is_inside_tree():
		return
	if _choices_active:
		if event is InputEventKey and event.pressed and not event.echo:
			var k: int = (event as InputEventKey).keycode
			if k >= KEY_1 and k <= KEY_6:
				var idx: int = k - KEY_1
				if idx < _choice_buttons.size():
					_choice_buttons[idx].emit_signal("pressed")
					_consume()
				return
			if k == KEY_E or k == KEY_ENTER or k == KEY_SPACE:
				var f: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
				if f is Button:
					(f as Button).emit_signal("pressed")
					_consume()
				return
		return
	var advance_now: bool = false
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		advance_now = true
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_E or kc == KEY_ENTER or kc == KEY_SPACE or kc == KEY_KP_ENTER:
			advance_now = true
	if advance_now:
		advance()
		_consume()


## Клик по сцене (вне кнопок выбора) продвигает реплику.
func _on_root_gui_input(event: InputEvent) -> void:
	if not _open or _choices_active or _suspended:
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		advance()
		_root.accept_event()


func _consume() -> void:
	if is_inside_tree():
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


static func _to_string_array(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for x in v:
			out.append(str(x))
	return out


## Разбор старых массивов страниц («Имя: «...» — Имя: «...»», нарация) в VN-сцену.
static func scene_from_pages(pages: Array, bg: String = "corridor", place: String = "", time: String = "") -> Dictionary:
	var out_lines: Array = []
	var cast_ids: Array[String] = []
	for page in pages:
		var raw: String = str(page)
		for chunk in raw.split(" — "):
			var t: String = chunk.strip_edges()
			if t == "":
				continue
			var who: String = ""
			var text: String = t
			var colon: int = t.find(":")
			if colon > 0 and colon <= 24:
				var cand: String = t.substr(0, colon).strip_edges()
				if NAME_TO_ID.has(cand):
					who = str(NAME_TO_ID[cand])
					text = t.substr(colon + 1).strip_edges()
			text = text.strip_edges()
			if text.begins_with("«") and text.ends_with("»"):
				text = text.substr(1, text.length() - 2)
			elif text.begins_with("«"):
				text = text.substr(1)
				if text.ends_with("»."):
					text = text.substr(0, text.length() - 1)
			elif text.ends_with("»"):
				text = text.substr(0, text.length() - 1)
			else:
				if text.begins_with("«"):
					text = text.substr(1)
			# убрать внешние кавычки-«остатки» и точки после закрывающей кавычки
			text = text.strip_edges()
			if text.begins_with("«"):
				text = text.substr(1)
			if text.ends_with("»."):
				text = text.substr(0, text.length() - 2) + "."
			elif text.ends_with("»"):
				text = text.substr(0, text.length() - 1)
			text = text.strip_edges()
			if text == "":
				continue
			if who != "" and who != "egor" and not cast_ids.has(who):
				cast_ids.append(who)
			out_lines.append({"who": who, "emotion": "neutral", "text": text})
	return {"bg": bg, "place": place, "time": time, "cast": cast_ids, "lines": out_lines}
