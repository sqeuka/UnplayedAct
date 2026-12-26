class_name UAPhone
extends CanvasLayer
## Телефон Егора: экран вакансий и сообщений (вёрстка кодом, как HUD).
## Статус-бар, шапка приложения, карточка вакансии / пузыри сообщений, кнопки действий.

signal resume_sent
signal reply_read
signal closed

const PANEL_POS: Vector2 = Vector2(430.0, 30.0)
const PANEL_SIZE: Vector2 = Vector2(420.0, 660.0)
const BUBBLE_TEXT_WIDTH: float = 268.0

var _root: Control = null
var _panel: PanelContainer = null
var _status_time: Label = null
var _status_place: Label = null
var _title: Label = null
var _subtitle: Label = null
var _content: VBoxContainer = null
var _buttons: VBoxContainer = null
var _open: bool = false
var _mode: String = ""


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.name = "PhoneRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(UAPalette.VOID.r, UAPalette.VOID.g, UAPalette.VOID.b, 0.68)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.name = "PhonePanel"
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UAArt.style_panel(20))
	_root.add_child(_panel)

	var column := VBoxContainer.new()
	column.name = "PhoneColumn"
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)

	# Статус-бар телефона.
	var status := HBoxContainer.new()
	status.name = "StatusBar"
	status.add_theme_constant_override("separation", 8)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_time = _make_label("23:41", 12, UAPalette.UI_TEXT)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_place = _make_label("НОРИНСК · -41 °C", 11, UAPalette.UI_DIM)
	status.add_child(_status_time)
	status.add_child(spacer)
	status.add_child(_status_place)
	column.add_child(status)
	column.add_child(_rule(UAPalette.UI_BORDER, 1.0))

	# Шапка приложения.
	_title = _make_label("ТЕЛЕФОН", 15, UAPalette.GOLD)
	_subtitle = _make_label("", 11, UAPalette.UI_DIM)
	column.add_child(_title)
	column.add_child(_subtitle)

	# Содержимое экрана (карточка/сообщения).
	_content = VBoxContainer.new()
	_content.name = "PhoneContent"
	_content.add_theme_constant_override("separation", 10)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_content)

	# Кнопки действий.
	_buttons = VBoxContainer.new()
	_buttons.name = "PhoneButtons"
	_buttons.add_theme_constant_override("separation", 8)
	column.add_child(_buttons)
	close()


## 22 декабря: вакансия театра. Кнопки: [Отправить резюме, Закрыть].
func open_vacancy() -> void:
	_mode = "vacancy"
	_status_time.text = "23:41"
	_title.text = "ВАКАНСИИ"
	_subtitle.text = "НОРИНСК · 4 объявления рядом"
	_clear_content()
	_add_listing()
	_add_note("Отклик уйдёт в кадры театра. Ответ обычно приходит утром.")
	_set_buttons([
		{"text": "Отправить резюме", "action": "send", "accent": UAPalette.GOLD, "primary": true},
		{"text": "Закрыть", "action": "close", "accent": UAPalette.UI_BORDER, "primary": false},
	])
	_show()


## После отправки: подтверждение. Кнопка: [Закрыть].
func open_sent() -> void:
	_mode = "sent"
	_status_time.text = "23:43"
	_title.text = "СООБЩЕНИЯ"
	_subtitle.text = "1 исходящее"
	_clear_content()
	_add_bubble("Резюме отправлено.\nНоринский муниципальный театр — сортировка архива, 7 дней.", "", "23:43", true)
	_add_note("Ответ обычно приходит утром. Можно выдохнуть и лечь спать.")
	_set_buttons([
		{"text": "Закрыть", "action": "close", "accent": UAPalette.UI_BORDER, "primary": false},
	])
	_show()


## 23 декабря утром: ответ театра. Кнопка: [Закрыть].
func open_reply() -> void:
	_mode = "reply"
	_status_time.text = "07:38"
	_title.text = "СООБЩЕНИЯ"
	_subtitle.text = "1 новое · 07:38"
	_clear_content()
	_add_bubble("Здравствуйте, Егор! Ваше резюме рассмотрено. Приглашаем сегодня, 23 декабря, к 08:50 — короткое собеседование, оформление допуска и начало первой смены. Спросите Марину Лебедеву, она встретит вас у входа.", "НОРИНСКИЙ МУНИЦИПАЛЬНЫЙ ТЕАТР", "07:38", false)
	_add_note("Адрес: Норинск, Театральная площадь, 1. Встреча — в 08:50.")
	_set_buttons([
		{"text": "Закрыть", "action": "close", "accent": UAPalette.GOLD, "primary": true},
	])
	_show()
	reply_read.emit()


func close() -> void:
	if _root != null:
		_root.visible = false
	var was_open: bool = _open
	_open = false
	if was_open:
		closed.emit()


func is_open() -> bool:
	return _open


func _show() -> void:
	_root.visible = true
	_open = true
	if _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).call_deferred("grab_focus")


# ---------- содержимое экранов ----------


func _clear_content() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


func _add_listing() -> void:
	var card := PanelContainer.new()
	card.name = "VacancyCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UAArt.style_flat(UAPalette.UI_PANEL_SOFT, UAPalette.UI_BORDER, 12, 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(_make_label("НОРИНСКИЙ МУНИЦИПАЛЬНЫЙ ТЕАТР", 11, UAPalette.GOLD))
	box.add_child(_make_label("Сортировка имущества и архива", 17, UAPalette.UI_TEXT))
	box.add_child(_rule(UAPalette.UI_BORDER, 1.0))
	box.add_child(_make_label("7 дней · комната и питание", 13, UAPalette.UI_TEXT))
	box.add_child(_make_label("Фиксированная оплата после закрытия ведомости", 13, UAPalette.UI_TEXT))
	box.add_child(_make_label("Аккуратность. Опыт не нужен.", 13, UAPalette.UI_TEXT))
	box.add_child(_make_label("Разобрать и сверить коробки перед передачей здания.", 12, UAPalette.UI_DIM, true))
	_content.add_child(card)


## Пузырь сообщения: outgoing — справа (исходящее), иначе слева (входящее).
func _add_bubble(text: String, sender: String, time_text: String, outgoing: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "BubbleRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END if outgoing else BoxContainer.ALIGNMENT_BEGIN
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: Color = Color("1b2b40") if outgoing else Color("1c2738")
	var border: Color = UAPalette.UI_BORDER_WARM if outgoing else UAPalette.UI_BORDER
	bubble.add_theme_stylebox_override("panel", UAArt.style_flat(bg, border, 12, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(box)
	if sender != "":
		box.add_child(_make_label(sender, 10, UAPalette.GOLD))
	var body: Label = _make_label(text, 14, UAPalette.UI_TEXT, true)
	body.custom_minimum_size = Vector2(BUBBLE_TEXT_WIDTH, 0.0)
	box.add_child(body)
	var stamp: Label = _make_label(time_text, 10, UAPalette.UI_DIM)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(stamp)
	row.add_child(bubble)
	_content.add_child(row)


func _add_note(text: String) -> void:
	var note: Label = _make_label(text, 12, UAPalette.UI_DIM, true)
	_content.add_child(note)


func _set_buttons(actions: Array) -> void:
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	for action in actions:
		var entry: Dictionary = action
		var button: Button = _make_button(str(entry.get("text", "Ок")), entry.get("accent", UAPalette.GOLD), bool(entry.get("primary", false)))
		button.pressed.connect(_on_action.bind(str(entry.get("action", "close"))))
		_buttons.add_child(button)


func _on_action(action: String) -> void:
	if action == "send":
		if _mode == "vacancy":
			open_sent()
			resume_sent.emit()
	elif action == "close":
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not is_inside_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		if is_inside_tree():
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.set_input_as_handled()


# ---------- мелкие элементы ----------


func _make_button(button_text: String, accent: Color, primary: bool) -> Button:
	var button := Button.new()
	button.text = button_text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		UAArt.apply_font(button, 16, UAPalette.VOID)
		button.add_theme_color_override("font_hover_color", UAPalette.VOID)
		button.add_theme_color_override("font_focus_color", UAPalette.VOID)
		button.add_theme_color_override("font_pressed_color", UAPalette.VOID)
		button.add_theme_stylebox_override("normal", UAArt.style_flat(Color("c79a45"), UAPalette.GOLD, 10, 12))
		button.add_theme_stylebox_override("hover", UAArt.style_flat(Color("e6b659"), Color("fff0c8"), 10, 12))
		button.add_theme_stylebox_override("focus", UAArt.style_flat(Color("e6b659"), Color("fff0c8"), 10, 12))
		button.add_theme_stylebox_override("pressed", UAArt.style_flat(Color("a87f35"), UAPalette.GOLD_DIM, 10, 12))
	else:
		UAArt.apply_font(button, 15, UAPalette.UI_TEXT)
		button.add_theme_color_override("font_hover_color", Color("#fff6e2"))
		button.add_theme_color_override("font_focus_color", Color("#fff6e2"))
		button.add_theme_color_override("font_pressed_color", UAPalette.VOID)
		button.add_theme_stylebox_override("normal", UAArt.style_flat(UAPalette.UI_PANEL_SOFT, UAPalette.UI_BORDER, 10, 10))
		button.add_theme_stylebox_override("hover", UAArt.style_flat(Color("#18283d"), accent, 10, 10))
		button.add_theme_stylebox_override("focus", UAArt.style_flat(Color("#18283d"), accent, 10, 10))
		button.add_theme_stylebox_override("pressed", UAArt.style_flat(accent, accent, 10, 10))
	return button


func _rule(color: Color, height: float) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(0.0, height)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _make_label(text: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(label, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return label
