class_name UAChoice
extends CanvasLayer
## Панель выбора для сюжетных развилок (что делать с записью, как закончить день, финал).
## Выбор обязателен: Esc панель не закрывает, нужен клик или Enter по варианту.

signal chosen(option_id: String)

const PANEL_POS: Vector2 = Vector2(250.0, 80.0)
const PANEL_SIZE: Vector2 = Vector2(780.0, 560.0)

var _root: Control = null
var _panel: PanelContainer = null
var _title: Label = null
var _body: Label = null
var _buttons: VBoxContainer = null
var _hint: Label = null
var _open: bool = false
var _option_ids: Array[String] = []


func _ready() -> void:
	layer = 22
	_root = Control.new()
	_root.name = "ChoiceRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(UAPalette.VOID.r, UAPalette.VOID.g, UAPalette.VOID.b, 0.72)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.name = "ChoicePanel"
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UAArt.style_panel(22))
	_root.add_child(_panel)

	var column := VBoxContainer.new()
	column.name = "ChoiceColumn"
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)

	column.add_child(_make_label("ВЫБОР", 11, UAPalette.GOLD_DIM))
	_title = _make_label("", 19, UAPalette.GOLD)
	_body = _make_label("", 14, UAPalette.UI_TEXT, true)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buttons = VBoxContainer.new()
	_buttons.name = "ChoiceButtons"
	_buttons.add_theme_constant_override("separation", 7)
	_hint = _make_label("Esc панель не закрывает — выберите вариант (клик или Enter).", 11, UAPalette.UI_DIM)
	column.add_child(_title)
	column.add_child(_body)
	column.add_child(_buttons)
	column.add_child(_hint)
	close()


## title — заголовок, text — пояснение, options — [{"id": String, "text": String}].
func present(title_text: String, text: String, options: Array) -> void:
	_title.text = title_text
	_body.text = text
	_option_ids.clear()
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	for option in options:
		var entry: Dictionary = option
		var option_id: String = str(entry.get("id", ""))
		var button: Button = _make_button(str(entry.get("text", "Выбрать")))
		button.pressed.connect(_on_pressed.bind(option_id))
		_buttons.add_child(button)
		_option_ids.append(option_id)
	_root.visible = true
	_open = true
	if _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).call_deferred("grab_focus")


func close() -> void:
	if _root != null:
		_root.visible = false
	_open = false


func is_open() -> bool:
	return _open


func option_count() -> int:
	return _option_ids.size()


func _on_pressed(option_id: String) -> void:
	if not _open:
		return
	close()
	chosen.emit(option_id)


func _make_button(button_text: String) -> Button:
	var button := Button.new()
	button.text = button_text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UAArt.apply_font(button, 15, UAPalette.UI_TEXT)
	button.add_theme_color_override("font_hover_color", Color("#fff6e2"))
	button.add_theme_color_override("font_focus_color", Color("#fff6e2"))
	button.add_theme_color_override("font_pressed_color", UAPalette.VOID)
	button.add_theme_stylebox_override("normal", UAArt.style_flat(Color("14202f"), UAPalette.UI_BORDER, 8, 12))
	button.add_theme_stylebox_override("hover", UAArt.style_flat(Color("#1b2c42"), UAPalette.GOLD, 8, 12))
	button.add_theme_stylebox_override("focus", UAArt.style_flat(Color("#1b2c42"), UAPalette.GOLD, 8, 12))
	button.add_theme_stylebox_override("pressed", UAArt.style_flat(UAPalette.GOLD, UAPalette.GOLD, 8, 12))
	return button


func _make_label(text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(label, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return label
