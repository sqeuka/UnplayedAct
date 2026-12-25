class_name UATheme
extends RefCounted

# Палитра игры: холодный театр, тёплые лампы, золото и тревожный красный.
const INK := Color("#070b12")
const NIGHT := Color("#0c1420")
const PANEL := Color("#101a28")
const PANEL_2 := Color("#162438")
const CREAM := Color("#e8dcc4")
const CREAM_DIM := Color("#c9b994")
const MUTED := Color("#94a2b3")
const GOLD := Color("#d9a441")
const GOLD_DIM := Color("#8b6a2d")
const RED := Color("#c14a4a")
const RED_DEEP := Color("#7b2b30")
const ICE := Color("#8fb3c9")
const FROST := Color("#cfe3ef")
const GREEN := Color("#7fa27a")
const PAPER := Color("#e9dfc8")
const PAPER_DARK := Color("#cfc2a4")
const PAPER_INK := Color("#2a2118")

const FONT_TITLE: FontFile = preload("res://assets/fonts/PressStart2P.ttf")
const FONT_BODY: FontFile = preload("res://assets/fonts/PixelifySans.ttf")
const FONT_DOC: FontFile = preload("res://assets/fonts/Handjet.ttf")

static func label(text: String, font: Font = FONT_BODY, size: int = 24, color: Color = CREAM) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_override("font", font)
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l

static func rich(text: String, font: Font = FONT_BODY, size: int = 24, color: Color = CREAM) -> RichTextLabel:
    var r := RichTextLabel.new()
    r.bbcode_enabled = true
    r.fit_content = false
    r.scroll_active = false
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    r.add_theme_font_override("normal_font", font)
    r.add_theme_font_size_override("normal_font_size", size)
    r.add_theme_color_override("default_color", color)
    r.text = text
    return r

static func style_box(bg: Color, border: Color = Color.TRANSPARENT, width: int = 2, pad_h: int = 18, pad_v: int = 12) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(width)
    s.set_content_margin_all(0)
    s.content_margin_left = pad_h
    s.content_margin_right = pad_h
    s.content_margin_top = pad_v
    s.content_margin_bottom = pad_v
    s.corner_radius_top_left = 0
    s.corner_radius_top_right = 0
    s.corner_radius_bottom_left = 0
    s.corner_radius_bottom_right = 0
    return s

static func style_button(btn: Button, accent: Color = GOLD, size: int = 24, min_width: float = 0.0) -> void:
    btn.focus_mode = Control.FOCUS_ALL
    btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    btn.add_theme_font_override("font", FONT_BODY)
    btn.add_theme_font_size_override("font_size", size)
    btn.add_theme_color_override("font_color", CREAM)
    btn.add_theme_color_override("font_hover_color", Color("#fff6e2"))
    btn.add_theme_color_override("font_focus_color", Color("#fff6e2"))
    btn.add_theme_color_override("font_pressed_color", NIGHT)
    btn.add_theme_color_override("font_disabled_color", Color("#5c6878"))
    btn.add_theme_stylebox_override("normal", style_box(Color("#0e1724"), Color("#34465c"), 2, 22, 12))
    btn.add_theme_stylebox_override("hover", style_box(Color("#18283d"), accent, 2, 22, 12))
    btn.add_theme_stylebox_override("focus", style_box(Color("#18283d"), accent, 2, 22, 12))
    btn.add_theme_stylebox_override("pressed", style_box(accent, accent, 2, 22, 12))
    btn.add_theme_stylebox_override("disabled", style_box(Color("#0a111b"), Color("#202c3a"), 2, 22, 12))
    if min_width > 0.0:
        btn.custom_minimum_size.x = min_width

static func button(text: String, accent: Color = GOLD, size: int = 24, min_width: float = 0.0) -> Button:
    var b := Button.new()
    b.text = text
    b.focus_mode = Control.FOCUS_ALL
    style_button(b, accent, size, min_width)
    return b

static func full_rect(c: Control) -> void:
    c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func tex(path: String) -> Texture2D:
    if ResourceLoader.exists(path):
        return load(path) as Texture2D
    return null

static func fmt_time(seconds: float) -> String:
    var s: int = int(max(0.0, seconds))
    return "%02d:%02d" % [s / 60, s % 60]
