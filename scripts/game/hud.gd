class_name UAHud
extends CanvasLayer
## Кинематографичный HUD «северного театра»: тёмные панели, тонкая рамка,
## золотой акцент. Вся иерархия собирается кодом на стандартной теме Godot
## (AGENTS.md §2 — никаких внешних шрифтов и текстур), арт подтягивается
## только через UAArt (пока файла нет — рисуется greybox-заглушка).
##
## Публичный API рассчитан на вызовы из main.gd: карточка смены, часы, улики,
## подсказка действия, диалог с портретом, журнал, служебная строка, toast.

const VIEW_SIZE: Vector2 = Vector2(1280.0, 720.0)

# карточка смены (слева сверху)
const CARD_POS: Vector2 = Vector2(24.0, 20.0)
const CARD_SIZE: Vector2 = Vector2(432.0, 158.0)

# чип улик (справа сверху)
const EVIDENCE_POS: Vector2 = Vector2(1016.0, 20.0)
const EVIDENCE_SIZE: Vector2 = Vector2(240.0, 68.0)

# подсказка действия (низ по центру, «пилюля»)
const PROMPT_POS: Vector2 = Vector2(0.0, 466.0)
const PROMPT_ROW_SIZE: Vector2 = Vector2(1280.0, 46.0)
const KEY_CAP_SIZE: Vector2 = Vector2(28.0, 28.0)
const KEY_ICON_SIZE: Vector2 = Vector2(24.0, 24.0)

# toast (центр снизу, выше подсказки и диалога)
const TOAST_POS: Vector2 = Vector2(370.0, 402.0)
const TOAST_SIZE: Vector2 = Vector2(540.0, 58.0)

# меню (титульный экран)
const MENU_PANEL_POS: Vector2 = Vector2(360.0, 132.0)
const MENU_PANEL_SIZE: Vector2 = Vector2(560.0, 464.0)

# диалоговая панель (низ)
const DIALOG_POS: Vector2 = Vector2(200.0, 536.0)
const DIALOG_SIZE: Vector2 = Vector2(880.0, 148.0)
const PORTRAIT_SIZE: Vector2 = Vector2(96.0, 96.0)
const PORTRAIT_FRAME_SIZE: Vector2 = Vector2(100.0, 100.0)

# журнал (по Tab)
const JOURNAL_POS: Vector2 = Vector2(250.0, 120.0)
const JOURNAL_SIZE: Vector2 = Vector2(780.0, 480.0)
const JOURNAL_BODY_MIN_HEIGHT: float = 384.0
## Ширина текста журнала (внутри ScrollContainer, с запасом под полосу прокрутки).
const JOURNAL_TEXT_WIDTH: float = 700.0

# служебная строка (низ слева)
const FOOTER_POS: Vector2 = Vector2(24.0, 694.0)
const FOOTER_SIZE: Vector2 = Vector2(780.0, 18.0)

const OUTLINE_SMALL: int = 4
const OUTLINE_NORMAL: int = 5
const OUTLINE_TITLE: int = 6

@export var journal_title: String = "ЖУРНАЛ"
@export var journal_hint: String = "Tab / Esc — закрыть · стрелки или колесо — листать"

var _root: Control = null

var _card_eyebrow: Label = null
var _card_headline: Label = null
var _card_clock: Label = null
var _card_body: Label = null

var _evidence_chip: PanelContainer = null
var _evidence_count: Label = null
var _evidence_note: Label = null

var _prompt_row: Control = null
var _prompt_key: Label = null
var _prompt_text: Label = null
var _prompt_label: String = ""

var _dialogue: PanelContainer = null
var _dialogue_speaker: Label = null
var _dialogue_text: Label = null
var _dialogue_hint: Label = null
var _portrait_frame: Panel = null
var _portrait_slot: String = ""

var _toast: PanelContainer = null
var _toast_text: Label = null

var _footer: Label = null
var _footer_tag: Label = null

var _journal_scrim: ColorRect = null
var _journal: PanelContainer = null
var _journal_header: Label = null
var _journal_rule: ColorRect = null
var _journal_scroll: ScrollContainer = null
var _journal_body: Label = null
var _journal_hint: Label = null

var _dialogue_tween: Tween = null
var _toast_tween: Tween = null
var _journal_tween: Tween = null

var _evidence_ids: Array[String] = []
var _journal_lines: Array[String] = []

# меню смены и итоговый экран
var _menu_bg: TextureRect = null
var _menu_scrim: ColorRect = null
var _menu_panel: PanelContainer = null
var _menu_tagline: Label = null
var _menu_title: Label = null
var _menu_subtitle: Label = null
var _menu_rule: ColorRect = null
var _menu_hint: Label = null
var _menu_buttons: VBoxContainer = null
var _menu_open: bool = false
var _menu_tween: Tween = null
var _report_scrim: ColorRect = null
var _report_panel: PanelContainer = null
var _report_title: Label = null
var _report_scroll: ScrollContainer = null
var _report_body: Label = null
var _report_close: Button = null
var _report_open: bool = false
var _report_tween: Tween = null
var _clock_time: Label = null
var _clock_date: Label = null
var _clock_deadline: Label = null


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.name = "HudRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_clock_panel()
	_build_prompt()
	_build_dialogue()
	_build_toast()
	_build_footer()
	_build_journal()
	_build_menu()
	_build_report()


# ---------- публичный API ----------


## Карточка-подсказка убрана: цели и улики — в журнале (Tab). Метод оставлен пустым для совместимости.
func set_objective(_headline: String, _body: String) -> void:
	pass


## Часы и дата в правом верхнем углу.
func set_clock(text: String) -> void:
	if _clock_time == null:
		return
	if text.contains(" · "):
		var parts: PackedStringArray = text.split(" · ", true, 1)
		if _clock_date != null:
			_clock_date.text = parts[0]
		_clock_time.text = parts[1]
	else:
		_clock_time.text = text


## Дедлайн дня: «до 19:00 · закрыть смену» (или «срок вышел»).
func set_deadline(text: String, late: bool = false) -> void:
	if _clock_deadline == null:
		return
	_clock_deadline.text = text
	_clock_deadline.visible = text != ""
	_clock_deadline.add_theme_color_override("font_color", UAPalette.UI_ALERT if late else UAPalette.GOLD_DIM)


## Чип улик убран; метод для совместимости.
func set_evidence(_ids: Array[String]) -> void:
	pass


## Панель часов/дедлайна в правом верхнем углу.
func _build_clock_panel() -> void:
	var panel: PanelContainer = _make_panel_styled(Vector2(1000.0, 16.0), Vector2(260.0, 88.0), "panel", 12)
	panel.name = "ClockPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.name = "ClockColumn"
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	_clock_time = _make_label("16:20", 23, UAPalette.CREAM, false, OUTLINE_SMALL)
	_clock_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_clock_time)
	_clock_date = _make_label("23 ДЕКАБРЯ", 11, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	_clock_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_clock_date)
	_clock_deadline = _make_label("", 11, UAPalette.GOLD_DIM, false, OUTLINE_SMALL)
	_clock_deadline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_deadline.visible = false
	column.add_child(_clock_deadline)


## Подсказка действия. Пустой text — подсказка скрыта.
## Пока открыт диалог, подсказка не показывается, чтобы не спорить с репликой.
func set_prompt(text: String, key_hint: String = "E") -> void:
	_prompt_label = text
	if _prompt_text != null:
		_prompt_text.text = text
	if _prompt_key != null:
		_prompt_key.text = key_hint
	if _prompt_row != null:
		_prompt_row.visible = text != "" and not _dialogue_visible()


## Диалоговая панель: говорящий золотым, текст кремовым, портрет 96x96 слева.
func show_dialogue(speaker: String, text: String, portrait_slot: String = "", hint: String = "") -> void:
	if _dialogue == null:
		return
	if _dialogue_speaker != null:
		_dialogue_speaker.text = speaker
		_dialogue_speaker.visible = speaker != ""
	if _dialogue_text != null:
		_dialogue_text.text = text
	if _dialogue_hint != null:
		_dialogue_hint.text = hint
		_dialogue_hint.visible = hint != ""
	_update_portrait(portrait_slot)
	_dialogue.visible = true
	if _prompt_row != null:
		_prompt_row.visible = false
	_kill_tween(_dialogue_tween)
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_property(_dialogue, "modulate:a", 1.0, 0.18)


## Плавно скрыть диалоговую панель.
func hide_dialogue() -> void:
	if _dialogue == null:
		return
	_kill_tween(_dialogue_tween)
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_property(_dialogue, "modulate:a", 0.0, 0.22)
	_dialogue_tween.tween_callback(_finish_hide_dialogue)


## Строки журнала (приходят из main.gd целиком).
func set_journal(lines: Array[String]) -> void:
	_journal_lines = lines.duplicate()
	if _journal_body != null:
		_journal_body.text = "\n".join(_journal_lines)
	if _journal_scroll != null:
		_journal_scroll.scroll_vertical = 0


## Показать/скрыть чип улик (в прологе улик ещё нет — чип не нужен).
func set_evidence_visible(_visible_now: bool) -> void:
	pass


## Tab / Esc: открыть или закрыть журнал.
func toggle_journal() -> void:
	set_journal_open(not is_journal_open())


func set_journal_open(open: bool) -> void:
	if _journal == null or _journal_scrim == null:
		return
	if open == _journal.visible and _journal.modulate.a > 0.99:
		return
	if open:
		_journal.visible = true
		_journal_scrim.visible = true
		_journal.modulate.a = 0.0
		if _journal_scroll != null:
			_journal_scroll.scroll_vertical = 0
		_kill_tween(_journal_tween)
		_journal_tween = create_tween()
		_journal_tween.tween_property(_journal, "modulate:a", 1.0, 0.16)
	else:
		_journal_scrim.visible = false
		_journal.modulate.a = 1.0
		_kill_tween(_journal_tween)
		_journal_tween = create_tween()
		_journal_tween.tween_property(_journal, "modulate:a", 0.0, 0.14)
		_journal_tween.tween_callback(_finish_hide_journal)


func is_journal_open() -> bool:
	return _journal != null and _journal.visible


## Мелкая служебная строка внизу слева (управление).
func set_footer(text: String) -> void:
	if _footer != null:
		_footer.text = text


## Короткое всплывающее сообщение по центру снизу.
func show_toast(text: String) -> void:
	if _toast == null or text.strip_edges() == "":
		return
	if _toast_text != null:
		_toast_text.text = text
	_toast.visible = true
	_kill_tween(_toast_tween)
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.45)
	_toast_tween.tween_callback(_finish_hide_toast)


# ---------- сборка ----------


func _build_shift_card() -> void:
	var card: PanelContainer = _make_panel_styled(CARD_POS, CARD_SIZE, "panel", 15)
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "ShiftColumn"
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)

	_card_eyebrow = _make_label("UNPLAYED ACT", 10, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	_card_headline = _make_label("СМЕНА 1", 17, UAPalette.GOLD, false, OUTLINE_TITLE)
	_card_clock = _make_label("23 ДЕКАБРЯ · 23:40", 12, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	_card_body = _make_label("", 14, UAPalette.CREAM, true, OUTLINE_NORMAL)
	column.add_child(_card_eyebrow)
	column.add_child(_card_headline)
	column.add_child(_card_clock)
	column.add_child(_card_body)


func _build_evidence_chip() -> void:
	var chip: PanelContainer = _make_panel_styled(EVIDENCE_POS, EVIDENCE_SIZE, "panel", 13)
	_evidence_chip = chip
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "EvidenceColumn"
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(column)

	_evidence_count = _make_label("УЛИКИ · 0", 16, UAPalette.UI_ACCENT, false, OUTLINE_NORMAL)
	_evidence_note = _make_label("Tab — журнал улик", 11, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	column.add_child(_evidence_count)
	column.add_child(_evidence_note)


func _build_prompt() -> void:
	_prompt_row = Control.new()
	_prompt_row.name = "PromptRow"
	_prompt_row.position = PROMPT_POS
	_prompt_row.size = PROMPT_ROW_SIZE
	_prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.visible = false
	_root.add_child(_prompt_row)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "PromptBox"
	row.position = Vector2.ZERO
	row.size = PROMPT_ROW_SIZE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.add_child(row)

	# Тёмная «пилюля» вокруг клавиши и подписи — читается на любом фоне.
	var pill := PanelContainer.new()
	pill.name = "PromptPill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UAArt.style_flat(UAPalette.UI_PANEL, UAPalette.UI_BORDER, 13, 8, 1))
	row.add_child(pill)

	var inner := HBoxContainer.new()
	inner.name = "PromptInner"
	inner.add_theme_constant_override("separation", 9)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(inner)

	var key_cap: Control = Control.new()
	key_cap.name = "KeyCap"
	key_cap.custom_minimum_size = KEY_CAP_SIZE
	key_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(key_cap)

	var icon: Control = UAArt.make_ui_icon("ui_key", KEY_ICON_SIZE, UAPalette.UI_BORDER)
	icon.position = (KEY_CAP_SIZE - KEY_ICON_SIZE) * 0.5
	icon.size = KEY_ICON_SIZE
	key_cap.add_child(icon)

	_prompt_key = _make_label("E", 13, UAPalette.GOLD, false, OUTLINE_SMALL)
	_prompt_key.position = Vector2.ZERO
	_prompt_key.size = KEY_CAP_SIZE
	_prompt_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_cap.add_child(_prompt_key)

	_prompt_text = _make_label("", 15, UAPalette.CREAM, false, OUTLINE_SMALL)
	_prompt_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(_prompt_text)


func _build_dialogue() -> void:
	_dialogue = _make_panel_styled(DIALOG_POS, DIALOG_SIZE, "panel", 16)
	_dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue.visible = false
	_dialogue.modulate.a = 0.0

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "DialogueBox"
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(row)

	_portrait_frame = Panel.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.custom_minimum_size = PORTRAIT_FRAME_SIZE
	_portrait_frame.size = PORTRAIT_FRAME_SIZE
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_theme_stylebox_override("panel", UAArt.style_flat(Color("111c2a"), UAPalette.GOLD_DIM, 4, 0))
	_portrait_frame.visible = false
	row.add_child(_portrait_frame)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "DialogueColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)

	_dialogue_speaker = _make_label("", 14, UAPalette.GOLD, false, OUTLINE_NORMAL)
	_dialogue_text = _make_label("", 15, UAPalette.CREAM, true, OUTLINE_NORMAL)
	_dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dialogue_hint = _make_label("", 11, UAPalette.UI_DIM, false, 0)
	_dialogue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dialogue_hint.visible = false
	column.add_child(_dialogue_speaker)
	column.add_child(_dialogue_text)
	column.add_child(_dialogue_hint)


func _build_toast() -> void:
	_toast = _make_panel_styled(TOAST_POS, TOAST_SIZE, "panel", 12)
	_toast.visible = false
	_toast.modulate.a = 0.0
	_toast_text = _make_label("", 14, UAPalette.CREAM, true, OUTLINE_NORMAL)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_text)


func _build_footer() -> void:
	_footer = _make_label("", 11, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	_footer.position = FOOTER_POS
	_footer.size = FOOTER_SIZE
	_root.add_child(_footer)
	_footer_tag = _make_label("UNPLAYED ACT · ALPHA", 10, UAPalette.GOLD_DIM, false, OUTLINE_SMALL)
	_footer_tag.position = Vector2(1040.0, 695.0)
	_footer_tag.size = Vector2(216.0, 18.0)
	_footer_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_footer_tag)


func _build_journal() -> void:
	_journal_scrim = ColorRect.new()
	_journal_scrim.name = "JournalScrim"
	_journal_scrim.color = Color(UAPalette.VOID.r, UAPalette.VOID.g, UAPalette.VOID.b, 0.55)
	_journal_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal_scrim.visible = false
	_root.add_child(_journal_scrim)
	_journal_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_journal = _make_panel_styled(JOURNAL_POS, JOURNAL_SIZE, "paper", 18)
	_journal.clip_contents = true
	_journal.visible = false

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "JournalColumn"
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal.add_child(column)

	_journal_header = _make_label(journal_title, 18, Color("5a4322"), false)
	_journal_rule = ColorRect.new()
	_journal_rule.color = Color(0.55, 0.43, 0.2, 0.45)
	_journal_rule.custom_minimum_size = Vector2(0.0, 2.0)
	_journal_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journal_scroll = ScrollContainer.new()
	_journal_scroll.name = "JournalScroll"
	_journal_scroll.custom_minimum_size = Vector2(0.0, JOURNAL_BODY_MIN_HEIGHT)
	_journal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_journal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_journal_scroll.follow_focus = false
	_journal_body = _make_label("", 13, UAPalette.PAPER_INK, true)
	_journal_body.custom_minimum_size = Vector2(JOURNAL_TEXT_WIDTH, 0.0)
	_journal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_journal_scroll.add_child(_journal_body)
	_journal_hint = _make_label(journal_hint, 11, Color("6c5a3a"), false)
	column.add_child(_journal_header)
	column.add_child(_journal_rule)
	column.add_child(_journal_scroll)
	column.add_child(_journal_hint)


# ---------- служебное ----------


func _update_portrait(slot: String) -> void:
	if _portrait_frame == null:
		return
	if slot == _portrait_slot and _portrait_frame.get_child_count() > 0:
		_portrait_frame.visible = slot != ""
		return
	for child in _portrait_frame.get_children():
		_portrait_frame.remove_child(child)
		child.queue_free()
	_portrait_slot = slot
	_portrait_frame.visible = slot != ""
	if slot == "":
		return
	var icon: Control = UAArt.make_ui_icon(slot, PORTRAIT_SIZE, UAPalette.UI_PANEL)
	icon.position = Vector2(2.0, 2.0)
	icon.size = PORTRAIT_SIZE
	_portrait_frame.add_child(icon)


func _dialogue_visible() -> bool:
	return _dialogue != null and _dialogue.visible


func _finish_hide_dialogue() -> void:
	if _dialogue != null and _dialogue.modulate.a <= 0.01:
		_dialogue.visible = false
	if _prompt_row != null:
		_prompt_row.visible = _prompt_label != ""


func _finish_hide_toast() -> void:
	if _toast != null and _toast.modulate.a <= 0.01:
		_toast.visible = false


func _finish_hide_journal() -> void:
	if _journal != null and _journal.modulate.a <= 0.01:
		_journal.visible = false


## Выбор в стартовом меню: "continue" или "new".
signal menu_choice(choice: String)


## Стартовое меню: продолжить сохранённую смену или начать заново.
func show_start_menu(has_save: bool, headline: String, subtitle: String) -> void:
	if _menu_scrim == null:
		_build_menu()
	_menu_title.text = headline
	_menu_subtitle.text = subtitle
	for child in _menu_buttons.get_children():
		_menu_buttons.remove_child(child)
		child.queue_free()
	var first: Button = null
	if has_save:
		first = _make_menu_button("Продолжить смену", UAPalette.GOLD, "continue")
		_menu_buttons.add_child(first)
	var new_button: Button = _make_menu_button("Новая смена", UAPalette.UI_BORDER_WARM, "new")
	_menu_buttons.add_child(new_button)
	if first == null:
		first = new_button
	_menu_open = true
	if _menu_bg != null:
		_menu_bg.visible = _menu_bg.texture != null
	_menu_scrim.visible = true
	_menu_panel.visible = true
	_menu_scrim.modulate.a = 0.0
	_menu_panel.modulate.a = 0.0
	_kill_tween(_menu_tween)
	_menu_tween = create_tween()
	_menu_tween.tween_property(_menu_scrim, "modulate:a", 1.0, 0.18)
	_menu_tween.parallel().tween_property(_menu_panel, "modulate:a", 1.0, 0.18)
	first.call_deferred("grab_focus")


func hide_start_menu() -> void:
	_menu_open = false
	if _menu_bg != null:
		_menu_bg.visible = false
	if _menu_scrim != null:
		_menu_scrim.visible = false
	if _menu_panel != null:
		_menu_panel.visible = false


func is_menu_open() -> bool:
	return _menu_open


## Итоги смены: только чтение, закрывается кнопкой.
func show_shift_report(headline: String, lines: Array[String]) -> void:
	if _report_scrim == null:
		_build_report()
	_report_title.text = headline
	_report_body.text = "\n".join(lines)
	if _report_scroll != null:
		_report_scroll.scroll_vertical = 0
	_report_open = true
	_report_scrim.visible = true
	_report_panel.visible = true
	_report_scrim.modulate.a = 0.0
	_report_panel.modulate.a = 0.0
	_kill_tween(_report_tween)
	_report_tween = create_tween()
	_report_tween.tween_property(_report_scrim, "modulate:a", 1.0, 0.2)
	_report_tween.parallel().tween_property(_report_panel, "modulate:a", 1.0, 0.2)
	_report_close.call_deferred("grab_focus")


func hide_shift_report() -> void:
	_report_open = false
	if _report_scrim != null:
		_report_scrim.visible = false
	if _report_panel != null:
		_report_panel.visible = false


func is_report_open() -> bool:
	return _report_open


## Прокрутка журнала и отчёта: колесо мыши, стрелки, PgUp/PgDn.
func _unhandled_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	var target: ScrollContainer = null
	if is_report_open() and _report_scroll != null:
		target = _report_scroll
	elif is_journal_open() and _journal_scroll != null:
		target = _journal_scroll
	else:
		return
	var step: int = 0
	if event is InputEventMouseButton and event.pressed:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 1
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -1
	elif event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event as InputEventKey
		match key_event.keycode:
			KEY_DOWN:
				step = 1
			KEY_UP:
				step = -1
			KEY_PAGEDOWN:
				step = 5
			KEY_PAGEUP:
				step = -5
	if step == 0:
		return
	target.scroll_vertical += step * 66
	if is_inside_tree():
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _on_menu_button(choice: String) -> void:
	menu_choice.emit(choice)


func _build_menu() -> void:
	# Фон титульного экрана (иллюстрация театра), затемняется скримом.
	_menu_bg = TextureRect.new()
	_menu_bg.name = "MenuBackdrop"
	var bg_tex: Texture2D = UAArt.texture("bg_title")
	if bg_tex != null:
		_menu_bg.texture = bg_tex
	_menu_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_menu_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_menu_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_bg.visible = false
	_root.add_child(_menu_bg)
	_root.move_child(_menu_bg, 0)
	_menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_menu_scrim = ColorRect.new()
	_menu_scrim.name = "MenuScrim"
	_menu_scrim.color = Color(UAPalette.VOID.r, UAPalette.VOID.g, UAPalette.VOID.b, 0.56)
	_menu_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_scrim.visible = false
	_root.add_child(_menu_scrim)
	_menu_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_menu_panel = _make_panel_styled(MENU_PANEL_POS, MENU_PANEL_SIZE, "panel", 26)
	_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_panel.visible = false

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "MenuColumn"
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_panel.add_child(column)

	_menu_tagline = _make_label("НОРИНСК · 22–29 ДЕКАБРЯ 2026", 11, UAPalette.GOLD_DIM, false, OUTLINE_SMALL)
	_menu_title = _make_label("", 36, UAPalette.GOLD, false, OUTLINE_TITLE)
	_menu_rule = ColorRect.new()
	_menu_rule.name = "MenuRule"
	_menu_rule.color = Color(UAPalette.GOLD_DIM.r, UAPalette.GOLD_DIM.g, UAPalette.GOLD_DIM.b, 0.75)
	_menu_rule.custom_minimum_size = Vector2(0.0, 2.0)
	_menu_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_subtitle = _make_label("", 13, UAPalette.UI_DIM, true)
	_menu_subtitle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_menu_buttons = VBoxContainer.new()
	_menu_buttons.name = "MenuButtons"
	_menu_buttons.add_theme_constant_override("separation", 9)
	_menu_hint = _make_label("Enter или клик — выбрать", 10, UAPalette.UI_DIM, false, OUTLINE_SMALL)
	column.add_child(_menu_tagline)
	column.add_child(_menu_title)
	column.add_child(_menu_rule)
	column.add_child(_menu_subtitle)
	column.add_child(_menu_buttons)
	column.add_child(_menu_hint)


func _build_report() -> void:
	_report_scrim = ColorRect.new()
	_report_scrim.name = "ReportScrim"
	_report_scrim.color = Color(UAPalette.VOID.r, UAPalette.VOID.g, UAPalette.VOID.b, 0.72)
	_report_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_report_scrim.visible = false
	_root.add_child(_report_scrim)
	_report_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_report_panel = _make_panel_styled(Vector2(300.0, 66.0), Vector2(680.0, 588.0), "paper", 22)
	_report_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_report_panel.visible = false

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "ReportColumn"
	column.add_theme_constant_override("separation", 8)
	_report_panel.add_child(column)

	_report_title = _make_label("", 19, Color("5a4322"), false, 0)
	var report_rule := ColorRect.new()
	report_rule.name = "ReportRule"
	report_rule.color = Color(0.55, 0.43, 0.2, 0.45)
	report_rule.custom_minimum_size = Vector2(0.0, 2.0)
	report_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_report_scroll = ScrollContainer.new()
	_report_scroll.name = "ReportScroll"
	_report_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report_scroll.custom_minimum_size = Vector2(0.0, 420.0)
	_report_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_report_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_report_scroll.follow_focus = false
	_report_body = _make_label("", 12, UAPalette.PAPER_INK, true)
	_report_body.custom_minimum_size = Vector2(630.0, 0.0)
	_report_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_report_scroll.add_child(_report_body)
	_report_close = _make_menu_button("Закрыть", UAPalette.UI_BORDER_WARM, "")
	_report_close.pressed.connect(hide_shift_report)
	column.add_child(_report_title)
	column.add_child(report_rule)
	column.add_child(_report_scroll)
	column.add_child(_report_close)


func _make_menu_button(button_text: String, accent: Color, choice: String) -> Button:
	var button: Button = Button.new()
	button.text = button_text
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, 46.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UAArt.apply_font(button, 17, UAPalette.UI_TEXT)
	button.add_theme_color_override("font_hover_color", Color("#fff6e2"))
	button.add_theme_color_override("font_focus_color", Color("#fff6e2"))
	button.add_theme_color_override("font_pressed_color", UAPalette.VOID)
	button.add_theme_stylebox_override("normal", _make_style(UAPalette.UI_PANEL_SOFT, UAPalette.UI_BORDER, 12))
	button.add_theme_stylebox_override("hover", _make_style(Color("#18283d"), accent, 12))
	button.add_theme_stylebox_override("focus", _make_style(Color("#18283d"), accent, 12))
	button.add_theme_stylebox_override("pressed", _make_style(accent, accent, 12))
	if choice != "":
		button.pressed.connect(_on_menu_button.bind(choice))
	return button


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


## Панель с текстурированным стилем: "panel" (тёмная) или "paper" (бумага).
func _make_panel_styled(box_position: Vector2, box_size: Vector2, kind: String, margin: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = box_position
	panel.size = box_size
	panel.custom_minimum_size = box_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "paper":
		panel.add_theme_stylebox_override("panel", UAArt.style_paper(margin))
	else:
		panel.add_theme_stylebox_override("panel", UAArt.style_panel(margin))
	_root.add_child(panel)
	return panel


func _make_panel(box_position: Vector2, box_size: Vector2, bg_color: Color, border_color: Color, margin: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = box_position
	panel.size = box_size
	panel.custom_minimum_size = box_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_style(bg_color, border_color, margin))
	_root.add_child(panel)
	return panel


func _make_style(bg_color: Color, border_color: Color, margin: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(margin)
	return style


func _make_label(font_text: String, font_size: int, font_color: Color, wrap: bool = false, outline_size: int = 0) -> Label:
	var label: Label = Label.new()
	label.text = font_text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(label, font_size, font_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	if outline_size > 0:
		label.add_theme_color_override("font_outline_color", UAPalette.VOID)
		label.add_theme_constant_override("outline_size", outline_size)
	return label

