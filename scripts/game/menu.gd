class_name UAMenu
extends CanvasLayer
## Главное меню и меню паузы: «Продолжить», «Новая игра», «Настройки», «Титры», «Выход»,
## а также пауза в игре (Esc): продолжить, журнал, настройки, выход в главное меню, выход.
## Слой 30, работает при поставленной на паузу сцене (process_mode = ALWAYS).

signal new_game
signal continue_game
signal resume
signal open_journal
signal exit_to_menu
signal quit_game

const SettingsScript: GDScript = preload("res://scripts/game/settings.gd")

const MAIN_PANEL_POS: Vector2 = Vector2(70.0, 62.0)
const MAIN_PANEL_SIZE: Vector2 = Vector2(560.0, 596.0)
const PAUSE_PANEL_POS: Vector2 = Vector2(390.0, 158.0)
const PAUSE_PANEL_SIZE: Vector2 = Vector2(500.0, 444.0)
const SUB_PANEL_POS: Vector2 = Vector2(280.0, 78.0)
const SUB_PANEL_SIZE: Vector2 = Vector2(720.0, 566.0)

var _root: Control = null
var _bg: TextureRect = null
var _scrim: ColorRect = null
var _pause_scrim: ColorRect = null
var _main_panel: PanelContainer = null
var _pause_panel: PanelContainer = null
var _sub_panel: PanelContainer = null
var _sub_column: VBoxContainer = null
var _mode: String = ""
var _sub: String = ""
var _has_save: bool = false
var _btn_continue: Button = null
var _btn_new: Button = null
var _btn_pause_resume: Button = null
var _save_info_label: Label = null
var _pause_info_label: Label = null
var _sub_title: Label = null
var _seg_refs: Dictionary = {}
var _tween: Tween = null


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	set_process_unhandled_input(true)


func _build() -> void:
	_root = Control.new()
	_root.name = "MenuRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	_bg = TextureRect.new()
	_bg.name = "MenuBg"
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_tex: Texture2D = UAArt.texture("bg_title")
	if bg_tex != null:
		_bg.texture = bg_tex
	_root.add_child(_bg)
	_scrim = ColorRect.new()
	_scrim.name = "MenuScrim"
	_scrim.color = Color(0.015, 0.022, 0.034, 0.66)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_scrim)
	_pause_scrim = ColorRect.new()
	_pause_scrim.name = "PauseScrim"
	_pause_scrim.color = Color(0.015, 0.022, 0.034, 0.68)
	_pause_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_scrim.visible = false
	_root.add_child(_pause_scrim)
	_build_main()
	_build_pause()
	_build_sub()


func _build_main() -> void:
	_main_panel = PanelContainer.new()
	_main_panel.name = "MainPanel"
	_main_panel.position = MAIN_PANEL_POS
	_main_panel.size = MAIN_PANEL_SIZE
	_main_panel.custom_minimum_size = MAIN_PANEL_SIZE
	_main_panel.add_theme_stylebox_override("panel", UAArt.style_panel(30))
	_root.add_child(_main_panel)
	var col := VBoxContainer.new()
	col.name = "MainColumn"
	col.add_theme_constant_override("separation", 8)
	_main_panel.add_child(col)
	col.add_child(_label("НОРИНСКИЙ МУНИЦИПАЛЬНЫЙ ТЕАТР · 22–29 ДЕКАБРЯ 2026", 11, UAPalette.GOLD_DIM))
	var title := _label("UNPLAYED ACT", 44, UAPalette.GOLD)
	title.add_theme_color_override("font_outline_color", UAPalette.VOID)
	title.add_theme_constant_override("outline_size", 10)
	col.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(UAPalette.GOLD_DIM.r, UAPalette.GOLD_DIM.g, UAPalette.GOLD_DIM.b, 0.7)
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)
	col.add_child(_label("Семь дней. Один архив. Одна подпись.", 17, UAPalette.CREAM))
	col.add_child(_label("Визуальная новелла · детектив · изометрический театр", 12, UAPalette.UI_DIM))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 10.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)
	_btn_continue = _make_button("Продолжить", UAPalette.GOLD)
	_btn_continue.pressed.connect(_on_continue)
	col.add_child(_btn_continue)
	_btn_new = _make_button("Новая игра", UAPalette.GOLD)
	_btn_new.pressed.connect(_on_new_game)
	col.add_child(_btn_new)
	var b_settings := _make_button("Настройки", UAPalette.UI_BORDER_WARM)
	b_settings.pressed.connect(_open_sub.bind("settings"))
	col.add_child(b_settings)
	var b_credits := _make_button("Титры", UAPalette.UI_BORDER_WARM)
	b_credits.pressed.connect(_open_sub.bind("credits"))
	col.add_child(b_credits)
	var b_quit := _make_button("Выход", UAPalette.UI_BORDER_WARM)
	b_quit.pressed.connect(_on_quit)
	col.add_child(b_quit)
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(grow)
	col.add_child(_label("↑ ↓ / W S — выбор · Enter — подтвердить · Esc — назад", 10, UAPalette.UI_DIM))
	# Информация о сохранении справа внизу
	var info_panel := PanelContainer.new()
	info_panel.name = "SaveInfo"
	info_panel.position = Vector2(824.0, 596.0)
	info_panel.size = Vector2(392.0, 76.0)
	info_panel.add_theme_stylebox_override("panel", UAArt.style_flat(Color(0.04, 0.065, 0.095, 0.86), UAPalette.UI_BORDER, 10, 14))
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(info_panel)
	var info_col := VBoxContainer.new()
	info_col.add_theme_constant_override("separation", 3)
	info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_panel.add_child(info_col)
	_save_info_label = _label("", 12, UAPalette.CREAM)
	_save_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(_save_info_label)
	info_col.add_child(_label("v1.0 · Director’s Cut · канон v3.6 + v3.7", 10, UAPalette.UI_DIM))


func _build_pause() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.name = "PausePanel"
	_pause_panel.position = PAUSE_PANEL_POS
	_pause_panel.size = PAUSE_PANEL_SIZE
	_pause_panel.custom_minimum_size = PAUSE_PANEL_SIZE
	_pause_panel.add_theme_stylebox_override("panel", UAArt.style_panel(28))
	_pause_panel.visible = false
	_root.add_child(_pause_panel)
	var col := VBoxContainer.new()
	col.name = "PauseColumn"
	col.add_theme_constant_override("separation", 8)
	_pause_panel.add_child(col)
	col.add_child(_label("ПАУЗА", 11, UAPalette.GOLD_DIM))
	var title := _label("Смена приостановлена", 27, UAPalette.CREAM)
	title.add_theme_color_override("font_outline_color", UAPalette.VOID)
	title.add_theme_constant_override("outline_size", 6)
	col.add_child(title)
	_pause_info_label = _label("", 12, UAPalette.GOLD_DIM)
	col.add_child(_pause_info_label)
	var rule := ColorRect.new()
	rule.color = Color(UAPalette.GOLD_DIM.r, UAPalette.GOLD_DIM.g, UAPalette.GOLD_DIM.b, 0.5)
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 6.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_btn_pause_resume = _make_button("Продолжить", UAPalette.GOLD)
	_btn_pause_resume.pressed.connect(_on_resume)
	col.add_child(_btn_pause_resume)
	var b_journal := _make_button("Журнал", UAPalette.UI_BORDER_WARM)
	b_journal.pressed.connect(_on_journal)
	col.add_child(b_journal)
	var b_settings := _make_button("Настройки", UAPalette.UI_BORDER_WARM)
	b_settings.pressed.connect(_open_sub.bind("settings"))
	col.add_child(b_settings)
	var b_menu := _make_button("Выйти в главное меню", UAPalette.UI_BORDER_WARM)
	b_menu.pressed.connect(_on_exit_to_menu)
	col.add_child(b_menu)
	var b_quit := _make_button("Выход в Windows", UAPalette.UI_BORDER_WARM)
	b_quit.pressed.connect(_on_quit)
	col.add_child(b_quit)
	col.add_child(_label("Esc — продолжить игру", 10, UAPalette.UI_DIM))


func _build_sub() -> void:
	_sub_panel = PanelContainer.new()
	_sub_panel.name = "SubPanel"
	_sub_panel.position = SUB_PANEL_POS
	_sub_panel.size = SUB_PANEL_SIZE
	_sub_panel.custom_minimum_size = SUB_PANEL_SIZE
	_sub_panel.add_theme_stylebox_override("panel", UAArt.style_panel(28))
	_sub_panel.visible = false
	_root.add_child(_sub_panel)
	_sub_column = VBoxContainer.new()
	_sub_column.name = "SubColumn"
	_sub_column.add_theme_constant_override("separation", 10)
	_sub_panel.add_child(_sub_column)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UAArt.apply_font(l, size, color)
	return l


func _make_button(text: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0.0, 46.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UAArt.apply_font(b, 16, UAPalette.UI_TEXT)
	b.add_theme_color_override("font_hover_color", Color("#fff6e2"))
	b.add_theme_color_override("font_focus_color", Color("#fff6e2"))
	b.add_theme_color_override("font_pressed_color", UAPalette.VOID)
	b.add_theme_stylebox_override("normal", UAArt.style_flat(Color("122031"), accent, 9, 14, 1))
	b.add_theme_stylebox_override("hover", UAArt.style_flat(Color("#1c2e46"), UAPalette.GOLD, 9, 14, 2))
	b.add_theme_stylebox_override("focus", UAArt.style_flat(Color("#1c2e46"), UAPalette.GOLD, 9, 14, 2))
	b.add_theme_stylebox_override("pressed", UAArt.style_flat(UAPalette.GOLD, UAPalette.GOLD, 9, 14, 2))
	return b


## Открыть главное меню. has_save — есть ли сохранение; save_info — строка «День 2 · 24 декабря · 10:42».
func show_main(has_save: bool, save_info: String = "") -> void:
	_mode = "main"
	_sub = ""
	_has_save = has_save
	_btn_continue.visible = has_save
	if has_save:
		_save_info_label.text = ("Сохранение: " + save_info) if save_info != "" else "Сохранение есть — можно продолжить смену."
	else:
		_save_info_label.text = "Сохранения нет — начните новую смену."
	_show_root()
	var first: Button = _btn_continue if has_save else _btn_new
	if first != null:
		first.call_deferred("grab_focus")


## Открыть паузу поверх игры. day_text — «День 2 · 24 декабря», time_text — «10:42 · до 14:00 сдать DA-07».
func show_pause(day_text: String, time_text: String = "") -> void:
	_mode = "pause"
	_sub = ""
	_pause_info_label.text = day_text + (("  ·  " + time_text) if time_text != "" else "")
	_show_root()
	if _btn_pause_resume != null:
		_btn_pause_resume.call_deferred("grab_focus")


func _show_root() -> void:
	_root.visible = true
	_sub = ""
	_bg.visible = _mode == "main"
	_scrim.visible = _mode == "main"
	_pause_scrim.visible = _mode == "pause"
	_main_panel.visible = _mode == "main"
	_pause_panel.visible = _mode == "pause"
	_sub_panel.visible = false
	_root.modulate.a = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 1.0, 0.18)


func _show_sub(sub: String) -> void:
	_sub = sub
	_main_panel.visible = false
	_pause_panel.visible = false
	_sub_panel.visible = true
	for child in _sub_column.get_children():
		_sub_column.remove_child(child)
		child.queue_free()
	_seg_refs.clear()
	if sub == "settings":
		_fill_settings()
	elif sub == "credits":
		_fill_credits()


func _open_sub(sub: String) -> void:
	_show_sub(sub)
	var back: Button = _sub_column.get_meta("back_button", null)
	if back != null and is_instance_valid(back):
		back.call_deferred("grab_focus")


func _fill_settings() -> void:
	_sub_column.add_child(_label("НАСТРОЙКИ", 11, UAPalette.GOLD_DIM))
	var title := _label("Игра и интерфейс", 26, UAPalette.CREAM)
	title.add_theme_color_override("font_outline_color", UAPalette.VOID)
	title.add_theme_constant_override("outline_size", 6)
	_sub_column.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(UAPalette.GOLD_DIM.r, UAPalette.GOLD_DIM.g, UAPalette.GOLD_DIM.b, 0.5)
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_column.add_child(rule)
	# --- скорость текста
	_sub_column.add_child(_label("Скорость печати текста в новелле", 13, UAPalette.CREAM))
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	_sub_column.add_child(row1)
	for i in 3:
		var b := _make_segment(SettingsScript.TEXT_SPEED_NAMES[i])
		b.pressed.connect(_on_text_speed.bind(i))
		row1.add_child(b)
		_seg_refs["text_%d" % i] = b
	# --- угол зрения
	_sub_column.add_child(_label("Угол зрения (тёмный конус и стены)", 13, UAPalette.CREAM))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	_sub_column.add_child(row2)
	var b_fov_on := _make_segment("Включён")
	b_fov_on.pressed.connect(_on_fov.bind(true))
	row2.add_child(b_fov_on)
	_seg_refs["fov_on"] = b_fov_on
	var b_fov_off := _make_segment("Выключен")
	b_fov_off.pressed.connect(_on_fov.bind(false))
	row2.add_child(b_fov_off)
	_seg_refs["fov_off"] = b_fov_off
	# --- громкость
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 12)
	row3.alignment = BoxContainer.ALIGNMENT_BEGIN
	_sub_column.add_child(row3)
	var vol_label := _label("Громкость", 13, UAPalette.CREAM)
	vol_label.custom_minimum_size = Vector2(150.0, 0.0)
	row3.add_child(vol_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = float(SettingsScript.master_volume)
	slider.custom_minimum_size = Vector2(340.0, 28.0)
	slider.focus_mode = Control.FOCUS_ALL
	row3.add_child(slider)
	var vol_value := _label("%d%%" % SettingsScript.master_volume, 13, UAPalette.GOLD_DIM)
	vol_value.custom_minimum_size = Vector2(60.0, 0.0)
	row3.add_child(vol_value)
	slider.value_changed.connect(func(v: float) -> void:
		SettingsScript.set_volume(int(v))
		vol_value.text = "%d%%" % int(v))
	_seg_refs["slider"] = slider
	# --- полный экран
	_sub_column.add_child(_label("Полный экран", 13, UAPalette.CREAM))
	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override("separation", 8)
	_sub_column.add_child(row4)
	var b_fs_on := _make_segment("Включён")
	b_fs_on.pressed.connect(_on_fullscreen.bind(true))
	row4.add_child(b_fs_on)
	_seg_refs["fs_on"] = b_fs_on
	var b_fs_off := _make_segment("Выключен")
	b_fs_off.pressed.connect(_on_fullscreen.bind(false))
	row4.add_child(b_fs_off)
	_seg_refs["fs_off"] = b_fs_off
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_column.add_child(grow)
	_sub_column.add_child(_label("Изменения сохраняются сразу. Угол зрения и громкость применяются и в текущей смене.", 10, UAPalette.UI_DIM))
	var back := _make_button("Назад", UAPalette.UI_BORDER_WARM)
	back.pressed.connect(_back_from_sub)
	_sub_column.add_child(back)
	_sub_column.set_meta("back_button", back)
	_refresh_segments()


func _fill_credits() -> void:
	_sub_column.add_child(_label("ТИТРЫ", 11, UAPalette.GOLD_DIM))
	var title := _label("UNPLAYED ACT", 34, UAPalette.GOLD)
	title.add_theme_color_override("font_outline_color", UAPalette.VOID)
	title.add_theme_constant_override("outline_size", 8)
	_sub_column.add_child(title)
	_sub_column.add_child(_label("Семь дней. Один архив. Одна подпись.", 14, UAPalette.CREAM))
	var rule := ColorRect.new()
	rule.color = Color(UAPalette.GOLD_DIM.r, UAPalette.GOLD_DIM.g, UAPalette.GOLD_DIM.b, 0.5)
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_column.add_child(rule)
	var lines: Array[String] = [
		"Визуальная новелла и изометрический театр · детектив о подписи, архиве и цене правоты.",
		"",
		"Канон: UNPLAYED ACT — полная библия v3.6 и режиссёрская версия v3.7 (7.3 «Последняя подпись», «Второй акт»).",
		"Сценарий: 61 сцена по шаблону «локация и время · участники · эмоции и позы · хронология реплик» (SCENES_VN.md).",
		"Движок: Godot 4.8 · GDScript · Mobile renderer.",
		"Графика: процедурный арт v2 — 13 фонов, 39 спрайтов с эмоциями, портреты, тайлы и материалы (tools/gen_art_*.py).",
		"Звук: синтезированные амбиенты, шаги и бытовые шумы театра.",
		"Интерфейс, VN-слой, угол зрения, система времени и дедлайнов, меню и настройки — в этой сборке.",
		"",
		"Спасибо, что дошли до конца смены. Подпись — за вами.",
	]
	for line in lines:
		var l := _label(line, 12, UAPalette.UI_TEXT if line != "" else UAPalette.UI_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sub_column.add_child(l)
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_column.add_child(grow)
	var back := _make_button("Назад", UAPalette.UI_BORDER_WARM)
	back.pressed.connect(_back_from_sub)
	_sub_column.add_child(back)
	_sub_column.set_meta("back_button", back)


func _make_segment(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(150.0, 36.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UAArt.apply_font(b, 13, UAPalette.UI_TEXT)
	b.add_theme_color_override("font_hover_color", Color("#fff6e2"))
	b.add_theme_color_override("font_focus_color", Color("#fff6e2"))
	return b


func _style_segment(b: Button, selected: bool) -> void:
	var border: Color = UAPalette.GOLD if selected else UAPalette.UI_BORDER
	var fill: Color = Color("#243a55") if selected else Color("122031")
	var col: Color = Color("#fff6e2") if selected else UAPalette.UI_TEXT
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", UAArt.style_flat(fill, border, 7, 10, 2 if selected else 1))
	b.add_theme_stylebox_override("hover", UAArt.style_flat(Color("#1c2e46"), UAPalette.GOLD, 7, 10, 2))
	b.add_theme_stylebox_override("focus", UAArt.style_flat(Color("#1c2e46"), UAPalette.GOLD, 7, 10, 2))
	b.add_theme_stylebox_override("pressed", UAArt.style_flat(UAPalette.GOLD, UAPalette.GOLD, 7, 10, 2))


func _refresh_segments() -> void:
	for i in 3:
		var b: Button = _seg_refs.get("text_%d" % i, null)
		if b != null and is_instance_valid(b):
			_style_segment(b, SettingsScript.text_speed == i)
	var fov_on: Button = _seg_refs.get("fov_on", null)
	var fov_off: Button = _seg_refs.get("fov_off", null)
	if fov_on != null and is_instance_valid(fov_on):
		_style_segment(fov_on, SettingsScript.fov_enabled)
	if fov_off != null and is_instance_valid(fov_off):
		_style_segment(fov_off, not SettingsScript.fov_enabled)
	var fs_on: Button = _seg_refs.get("fs_on", null)
	var fs_off: Button = _seg_refs.get("fs_off", null)
	if fs_on != null and is_instance_valid(fs_on):
		_style_segment(fs_on, SettingsScript.fullscreen)
	if fs_off != null and is_instance_valid(fs_off):
		_style_segment(fs_off, not SettingsScript.fullscreen)


func _on_text_speed(i: int) -> void:
	SettingsScript.set_text_speed(i)
	_refresh_segments()


func _on_fov(enabled: bool) -> void:
	SettingsScript.set_fov(enabled)
	_refresh_segments()


func _on_fullscreen(enabled: bool) -> void:
	SettingsScript.set_fullscreen(enabled)
	_refresh_segments()


func _back_from_sub() -> void:
	_show_root()
	var first: Button = null
	if _mode == "main":
		first = _btn_continue if _has_save else _btn_new
	else:
		first = _btn_pause_resume
	if first != null and is_instance_valid(first):
		first.call_deferred("grab_focus")


func _on_continue() -> void:
	if not _has_save:
		return
	_hide()
	continue_game.emit()


func _on_new_game() -> void:
	_hide()
	new_game.emit()


func _on_resume() -> void:
	_hide()
	resume.emit()


func _on_journal() -> void:
	_hide()
	open_journal.emit()


func _on_exit_to_menu() -> void:
	_hide()
	exit_to_menu.emit()


func _on_quit() -> void:
	quit_game.emit()


func _hide() -> void:
	_root.visible = false
	_mode = ""
	_sub = ""
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func close() -> void:
	_hide()


func is_open() -> bool:
	return _root != null and _root.visible


func current_mode() -> String:
	return _mode


func current_sub() -> String:
	return _sub


## Переместить фокус по видимым кнопкам текущей панели (W/S и стрелки, с зацикливанием).
func _focus_step(dir: int) -> void:
	var panel: Control = _main_panel
	if _sub != "":
		panel = _sub_panel
	elif _mode == "pause":
		panel = _pause_panel
	var list: Array[Button] = []
	_collect_buttons(panel, list)
	if list.is_empty():
		return
	var cur: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
	var idx: int = -1
	for i in list.size():
		if list[i] == cur:
			idx = i
			break
	if idx < 0:
		idx = 0 if dir > 0 else list.size() - 1
	else:
		idx = (idx + dir + list.size()) % list.size()
	list[idx].grab_focus()


func _collect_buttons(node: Node, out: Array[Button]) -> void:
	for ch in node.get_children():
		if ch is Button:
			var b: Button = ch as Button
			if b.is_visible_in_tree() and not b.disabled:
				out.append(b)
			continue
		if ch is Control:
			_collect_buttons(ch, out)


func _consume_menu_input() -> void:
	if is_inside_tree():
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not is_inside_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		var fo: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		var on_slider: bool = fo is HSlider
		if (k == KEY_DOWN or k == KEY_S) and not on_slider:
			_focus_step(1)
			_consume_menu_input()
			return
		if (k == KEY_UP or k == KEY_W) and not on_slider:
			_focus_step(-1)
			_consume_menu_input()
			return
	if event.is_action_pressed("ui_cancel"):
		if _sub != "":
			_back_from_sub()
		elif _mode == "pause":
			_on_resume()
		if is_inside_tree():
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return
