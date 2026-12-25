class_name UAPalette
extends RefCounted
## Единая палитра прототипа: холодный северный театр, тёплые лампы, золото бумаг.
## Тона подобраны так, чтобы greybox читался в изометрии и под холодным светом:
## базовые цвета поверхностей достаточно светлые, их гасит CanvasModulate,
## а тёплые пятна ламп возвращают объём.

# --- тьма и воздух ---
const VOID: Color = Color("04060a")
const NIGHT: Color = Color("0c1420")
const AIR_COLD: Color = Color("62799c")
const AMBIENT: Color = Color("8ea6c8")

# --- пол и стены ---
const FLOOR: Color = Color("3a4351")
const FLOOR_ALT: Color = Color("444e5e")
const FLOOR_SEAM: Color = Color("4c5766")
const WALL_TOP: Color = Color("939cae")
const WALL_SIDE: Color = Color("525b6a")
const DIVIDER_TOP: Color = Color("7f8898")
const DIVIDER_SIDE: Color = Color("4a5260")

# --- мебель ---
const SHELF_TOP: Color = Color("848d9e")
const SHELF_SIDE: Color = Color("4b5361")
const DESK_TOP: Color = Color("93856a")
const DESK_SIDE: Color = Color("524a37")
const METAL_TOP: Color = Color("8f99ab")
const METAL_SIDE: Color = Color("535b68")
const BOX_TOP: Color = Color("a08e6d")
const BOX_SIDE: Color = Color("5b503c")
const BOX_MARK: Color = Color("d9a441")
const DOOR_TOP: Color = Color("a08259")
const DOOR_SIDE: Color = Color("574833")

# --- бумаги, золото, ткань ---
const PAPER: Color = Color("e9dfc8")
const PAPER_DARK: Color = Color("c7bba0")
const PAPER_INK: Color = Color("2a2118")
const GOLD: Color = Color("d9a441")
const GOLD_DIM: Color = Color("8b6a2d")
const CREAM: Color = Color("e8dcc4")
const CREAM_DIM: Color = Color("b9ae95")

# --- холод, лёд, окно ---
const ICE: Color = Color("8fb3c9")
const FROST: Color = Color("cfe3ef")
const WINDOW_NIGHT: Color = Color("16283c")
const WINDOW_GLOW: Color = Color("3c5c78")
const LAMP_WARM: Color = Color("ffcf8a")

# --- фигуры ---
const PLAYER: Color = Color("4f93d8")
const PLAYER_ACCENT: Color = Color("e4f1fb")
const NPC: Color = Color("d3bd8f")
const NPC_COLD: Color = Color("aebfd2")
const NPC_GUARD: Color = Color("93a2ba")

# --- интерфейс ---
const UI_PANEL: Color = Color(0.035, 0.055, 0.082, 0.92)
const UI_PANEL_SOFT: Color = Color(0.05, 0.075, 0.11, 0.86)
const UI_BORDER: Color = Color("3a4a5e")
const UI_BORDER_WARM: Color = Color("8b6a2d")
const UI_TEXT: Color = Color("e8dcc4")
const UI_DIM: Color = Color("94a2b3")
const UI_ACCENT: Color = Color("d9a441")
const UI_ALERT: Color = Color("c14a4a")
const RED: Color = Color("c14a4a")
const RED_DEEP: Color = Color("7b2b30")
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.28)
