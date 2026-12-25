class_name UALayout
extends RefCounted
## Планировка Норинского муниципального театра (23–29 декабря 2026).
##
## Театр собран по сетке 100 px = 1 м: 72×52 клетки (7200×5200).
## MAP — план этажа (буквы = помещения, «.» = коридоры, пробел = вне здания).
## Полы, стены, лампы, пыль и сегменты для угла зрения выводятся из MAP автоматически.
## Мебель, предметы и NPC — отдельными таблицами (координаты мировые, top-down).

const CELL: float = 100.0
const GRID_W: int = 72
const GRID_H: int = 52
const ROOM_SIZE: Vector2 = Vector2(7200.0, 5200.0)
const PLAYER_START: Vector2 = Vector2(3150.0, 5000.0)

## Опорные точки сценария.
const SPOTS: Dictionary = {
	"entrance": Vector2(3150.0, 5000.0),
	"archive": Vector2(1180.0, 2550.0),
	"wake": Vector2(1950.0, 4980.0),
	"wake_nadezhda": Vector2(1900.0, 5020.0),
	"wake_gushchin": Vector2(2030.0, 5000.0),
	"reception": Vector2(5700.0, 4680.0),
}

const MAP: Array[String] = [
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"        ...........................................                     ",
	"        ...........................................                     ",
	"        .. KKKKKK XXXXXX TTTTTT RRRRRR GGGGGGLLLL..VVVVVVV              ",
	"        .. KKKKKK XXXXXX TTTTTT RRRRRR GGGGGGLLLL..VVVVVVV              ",
	"        .. KKKKKK XXXXXX TTTTTT RRRRRR GGGGGGLLLL..VVVVVVV              ",
	"        .. KKKKKK XXXXXX TTTTTT RRRRRR GGGGGGLLLL..VVVVVVV              ",
	"        .. KKKKKK XXXXXX TTTTTT RRRRRR GGGGGGLLLL..VVVVVVV              ",
	"        ...........................................VVVVVVV              ",
	"        ...........................................                     ",
	"        ..          ..     SSSSSSSSSSSSSS        ..                     ",
	"        ..          ..     SSSSSSSSSSSSSS        ..                     ",
	"        ..      MMMM..     SSSSSSSSSSSSSS        ..BBBBBBB              ",
	"        ..      MMMM..     SSSSSSSSSSSSSS        ..BBBBBBB              ",
	"        ..      MMMM..     SSSSSSSSSSSSSS        ..BBBBBBB              ",
	"        ..      MMMM..     SSSSSSSSSSSSSS        ..BBBBBBB              ",
	"        ..............HHHHHHHHHHHHHHHHHHHHHHHHHHH..BBBBBBB              ",
	"        ..............HHHHHHHHHHHHHHHHHHHHHHHHHHH..BBBBBBB              ",
	"        ..............HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..AAAAA DDDD..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..AAAAA DDDD..HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..AAAAA DDDD..HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..AAAAA DDDD..HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..AAAAA DDDD..HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..............HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..............HHHHHHHHHHHHHHHHHHHHHHHHHHH..NNNNNNN              ",
	"        ..          ..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..WWWW      ..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..WWWW      ..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..WWWW      ..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        ..WWWW      ..HHHHHHHHHHHHHHHHHHHHHHHHHHH..                     ",
	"        .......FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..                     ",
	"        .......FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..                     ",
	"        .......FFFFFFFFFFFFFFFFFFFFFFFFFFFF........                     ",
	"        .......FFFFFFFFFFFFFFFFFFFFFFFFFFFF........                     ",
	"               FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..OOOOOOOOOOO          ",
	"               FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..OOOOOOOOOOO          ",
	"               FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..OOOOOOOOOOO          ",
	"               FFFFFFFFFFFFFFFFFFFFFFFFFFFF      ..OOOOOOOOOOO          ",
	"                        EEEEEEEEEEEEEEEE         ..OOOOOOOOOOO          ",
	"                        EEEEEEEEEEEEEEEE         ..OOOOOOOOOOO          ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE         ..OOOOOOOOOOO          ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE...........OOOOOOOOOOO          ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE...........                     ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE                                ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE                                ",
	"                 YYYYYYYEEEEEEEEEEEEEEEE                                ",
]

## Двери: пары соседних клеток, между которыми нет стены.
const DOORS: Array = [
	[Vector2i(13, 7), Vector2i(13, 8)],
	[Vector2i(14, 7), Vector2i(14, 8)],
	[Vector2i(13, 12), Vector2i(13, 13)],
	[Vector2i(14, 12), Vector2i(14, 13)],
	[Vector2i(20, 12), Vector2i(20, 13)],
	[Vector2i(21, 12), Vector2i(21, 13)],
	[Vector2i(27, 7), Vector2i(27, 8)],
	[Vector2i(28, 7), Vector2i(28, 8)],
	[Vector2i(34, 12), Vector2i(34, 13)],
	[Vector2i(35, 12), Vector2i(35, 13)],
	[Vector2i(41, 7), Vector2i(41, 8)],
	[Vector2i(42, 7), Vector2i(42, 8)],
	[Vector2i(46, 12), Vector2i(46, 13)],
	[Vector2i(47, 12), Vector2i(47, 13)],
	[Vector2i(29, 14), Vector2i(29, 15)],
	[Vector2i(30, 14), Vector2i(30, 15)],
	[Vector2i(37, 14), Vector2i(37, 15)],
	[Vector2i(38, 14), Vector2i(38, 15)],
	[Vector2i(30, 20), Vector2i(30, 21)],
	[Vector2i(31, 20), Vector2i(31, 21)],
	[Vector2i(32, 20), Vector2i(32, 21)],
	[Vector2i(33, 20), Vector2i(33, 21)],
	[Vector2i(34, 20), Vector2i(34, 21)],
	[Vector2i(35, 20), Vector2i(35, 21)],
	[Vector2i(36, 20), Vector2i(36, 21)],
	[Vector2i(37, 20), Vector2i(37, 21)],
	[Vector2i(29, 35), Vector2i(29, 36)],
	[Vector2i(30, 35), Vector2i(30, 36)],
	[Vector2i(31, 35), Vector2i(31, 36)],
	[Vector2i(32, 35), Vector2i(32, 36)],
	[Vector2i(33, 35), Vector2i(33, 36)],
	[Vector2i(34, 35), Vector2i(34, 36)],
	[Vector2i(21, 26), Vector2i(22, 26)],
	[Vector2i(21, 27), Vector2i(22, 27)],
	[Vector2i(21, 28), Vector2i(22, 28)],
	[Vector2i(48, 24), Vector2i(49, 24)],
	[Vector2i(48, 25), Vector2i(49, 25)],
	[Vector2i(48, 26), Vector2i(49, 26)],
	[Vector2i(20, 35), Vector2i(20, 36)],
	[Vector2i(21, 35), Vector2i(21, 36)],
	[Vector2i(14, 38), Vector2i(15, 38)],
	[Vector2i(14, 39), Vector2i(15, 39)],
	[Vector2i(42, 38), Vector2i(43, 38)],
	[Vector2i(42, 39), Vector2i(43, 39)],
	[Vector2i(29, 43), Vector2i(29, 44)],
	[Vector2i(30, 43), Vector2i(30, 44)],
	[Vector2i(31, 43), Vector2i(31, 44)],
	[Vector2i(32, 43), Vector2i(32, 44)],
	[Vector2i(33, 43), Vector2i(33, 44)],
	[Vector2i(34, 43), Vector2i(34, 44)],
	[Vector2i(39, 47), Vector2i(40, 47)],
	[Vector2i(39, 48), Vector2i(40, 48)],
	[Vector2i(23, 48), Vector2i(24, 48)],
	[Vector2i(23, 49), Vector2i(24, 49)],
	[Vector2i(11, 23), Vector2i(11, 24)],
	[Vector2i(12, 23), Vector2i(12, 24)],
	[Vector2i(18, 20), Vector2i(18, 21)],
	[Vector2i(19, 20), Vector2i(19, 21)],
	[Vector2i(17, 23), Vector2i(17, 24)],
	[Vector2i(18, 23), Vector2i(18, 24)],
	[Vector2i(11, 35), Vector2i(11, 36)],
	[Vector2i(12, 35), Vector2i(12, 36)],
	[Vector2i(50, 10), Vector2i(51, 10)],
	[Vector2i(50, 11), Vector2i(51, 11)],
	[Vector2i(50, 19), Vector2i(51, 19)],
	[Vector2i(50, 20), Vector2i(51, 20)],
	[Vector2i(50, 28), Vector2i(51, 28)],
	[Vector2i(50, 29), Vector2i(51, 29)],
	[Vector2i(50, 43), Vector2i(51, 43)],
	[Vector2i(50, 44), Vector2i(51, 44)],
]

## Проёмы наружу (главный вход): нижние рёбра этих клеток открыты.
const OUTSIDE_OPEN: Array = [Vector2i(30, 51), Vector2i(31, 51), Vector2i(32, 51), Vector2i(33, 51)]

## Помещения: буква → id, название, тайл пола, цвет-подложка, фон для VN-сцен.
const ROOM_DEFS: Dictionary = {
	"E": {"id": "entrance", "title": "Вестибюль", "tile": "tile_floor_entrance", "color": Color("4a5568"), "bg": "lobby"},
	"Y": {"id": "tambur", "title": "Служебный тамбур", "tile": "tile_floor_worker", "color": Color("3f4856"), "bg": "corridor"},
	"F": {"id": "foyer", "title": "Фойе", "tile": "tile_floor_foyer", "color": Color("4a5464"), "bg": "foyer"},
	"H": {"id": "hall", "title": "Зрительный зал", "tile": "tile_floor_hall", "color": Color("2f3743"), "bg": "hall"},
	"S": {"id": "stage", "title": "Сцена", "tile": "tile_floor_stage", "color": Color("525c6d"), "bg": "stage"},
	"A": {"id": "archive", "title": "Архивная", "tile": "tile_floor_archive", "color": Color("3a4351"), "bg": "archive"},
	"M": {"id": "admin", "title": "Административная", "tile": "tile_floor_corridor", "color": Color("434c5a"), "bg": "office"},
	"D": {"id": "director", "title": "Кабинет Воронцова", "tile": "tile_floor_foyer", "color": Color("4a4f5c"), "bg": "office"},
	"W": {"id": "worker", "title": "Комната работника", "tile": "tile_floor_worker", "color": Color("3b4452"), "bg": "home"},
	"K": {"id": "kitchen", "title": "Кухня", "tile": "tile_floor_kitchen", "color": Color("4a4e55"), "bg": "kitchen"},
	"X": {"id": "workshop", "title": "Мастерская", "tile": "tile_floor_workshop", "color": Color("3f4652"), "bg": "stage"},
	"T": {"id": "dressing", "title": "Костюмерная", "tile": "tile_floor_dressing", "color": Color("48414c"), "bg": "stage"},
	"R": {"id": "props", "title": "Реквизитная", "tile": "tile_floor_props", "color": Color("39424f"), "bg": "stage"},
	"G": {"id": "tech", "title": "Техническая зона", "tile": "tile_floor_tech", "color": Color("333b47"), "bg": "corridor"},
	"L": {"id": "storage", "title": "Склад", "tile": "tile_floor_props", "color": Color("3d424c"), "bg": "storage"},
	"V": {"id": "viktor", "title": "Кабинет директора", "tile": "tile_floor_foyer", "color": Color("4b4e58"), "bg": "office"},
	"B": {"id": "elena", "title": "Музейная комната", "tile": "tile_floor_dressing", "color": Color("464750"), "bg": "office"},
	"N": {"id": "lvov", "title": "Бухгалтерия", "tile": "tile_floor_worker", "color": Color("484a50"), "bg": "office"},
	"O": {"id": "reception", "title": "Приёмная хранилища", "tile": "tile_floor_lobby", "color": Color("4c5562"), "bg": "storage"},
	".": {"id": "corridor", "title": "Коридор", "tile": "tile_floor_corridor", "color": Color("3c4454"), "bg": "corridor"},
}

## Зал: ряд кресел.
const SEATS: Dictionary = {
	"origin": Vector2(2700.0, 2540.0),
	"rows": 6,
	"cols": 10,
	"step": Vector2(112.0, 96.0),
	"size": Vector2(58.0, 46.0),
	"aisle_after": 5,
	"aisle": 120.0,
}

## Лестница в фойе.
const STAIRS: Dictionary = {
	"origin": Vector2(1720.0, 3760.0),
	"steps": 5,
	"size": Vector2(320.0, 62.0),
	"step_depth": 66.0,
	"step_height": 18.0,
}

## Окна (декоративные панели у наружных стен).
const WINDOWS: Array[Dictionary] = [
	{"pos": Vector2(1900.0, 4320.0), "size": Vector2(190.0, 40.0)},
	{"pos": Vector2(3900.0, 4320.0), "size": Vector2(190.0, 40.0)},
	{"pos": Vector2(2500.0, 5110.0), "size": Vector2(160.0, 40.0)},
	{"pos": Vector2(830.0, 900.0), "size": Vector2(40.0, 160.0)},
	{"pos": Vector2(830.0, 2100.0), "size": Vector2(40.0, 160.0)},
	{"pos": Vector2(830.0, 3300.0), "size": Vector2(40.0, 160.0)},
]

## Служебные надписи и подсказки: prompt-глаголы без имён и «кто что делает».

## Мебель. mat: wood | desk | shelf | metal | card | fabric | paper | plaster.
const PROPS: Array[Dictionary] = [
	{"name": "CloakCounter", "pos": Vector2(2650.0, 4700.0), "size": Vector2(360.0, 100.0), "height": 88.0, "mat": "desk"},
	{"name": "CloakRack", "pos": Vector2(2450.0, 4560.0), "size": Vector2(70.0, 160.0), "height": 110.0, "mat": "wood"},
	{"name": "GuardPost", "pos": Vector2(3500.0, 4680.0), "size": Vector2(260.0, 90.0), "height": 90.0, "mat": "desk"},
	{"name": "EntranceBench", "pos": Vector2(2720.0, 5030.0), "size": Vector2(220.0, 64.0), "height": 46.0, "mat": "fabric"},
	{"name": "PosterStandE", "pos": Vector2(3860.0, 4480.0), "size": Vector2(100.0, 40.0), "height": 96.0, "mat": "wood"},
	{"name": "FoyerBenchA", "pos": Vector2(3980.0, 4260.0), "size": Vector2(240.0, 70.0), "height": 48.0, "mat": "fabric"},
	{"name": "FoyerBenchB", "pos": Vector2(3950.0, 3680.0), "size": Vector2(240.0, 70.0), "height": 48.0, "mat": "fabric"},
	{"name": "PosterStandF", "pos": Vector2(1640.0, 3680.0), "size": Vector2(90.0, 50.0), "height": 96.0, "mat": "wood"},
	{"name": "ControlBooth", "pos": Vector2(4520.0, 3440.0), "size": Vector2(200.0, 80.0), "height": 84.0, "mat": "metal"},
	{"name": "CurtainBack", "pos": Vector2(3400.0, 1555.0), "size": Vector2(1200.0, 70.0), "height": 150.0, "mat": "fabric"},
	{"name": "CurtainL", "pos": Vector2(2750.0, 1830.0), "size": Vector2(70.0, 300.0), "height": 150.0, "mat": "fabric"},
	{"name": "CurtainR", "pos": Vector2(4050.0, 1830.0), "size": Vector2(70.0, 300.0), "height": 150.0, "mat": "fabric"},
	{"name": "ShelfA_W", "pos": Vector2(1036.0, 2640.0), "size": Vector2(56.0, 400.0), "height": 112.0, "mat": "shelf"},
	{"name": "ShelfA_N", "pos": Vector2(1385.0, 2436.0), "size": Vector2(110.0, 50.0), "height": 112.0, "mat": "shelf"},
	{"name": "ShelfA_E", "pos": Vector2(1462.0, 2620.0), "size": Vector2(56.0, 260.0), "height": 112.0, "mat": "shelf"},
	{"name": "ShelfA_S", "pos": Vector2(1210.0, 2874.0), "size": Vector2(150.0, 50.0), "height": 112.0, "mat": "shelf"},
	{"name": "TableCheck", "pos": Vector2(1180.0, 2665.0), "size": Vector2(190.0, 80.0), "height": 62.0, "mat": "desk"},
	{"name": "TableMarina", "pos": Vector2(1380.0, 2540.0), "size": Vector2(130.0, 64.0), "height": 62.0, "mat": "desk"},
	{"name": "PaperHeapA", "pos": Vector2(1460.0, 2820.0), "size": Vector2(70.0, 80.0), "height": 90.0, "mat": "paper"},
	{"name": "AdminDesk", "pos": Vector2(1760.0, 1800.0), "size": Vector2(200.0, 80.0), "height": 62.0, "mat": "desk"},
	{"name": "AdminSafe", "pos": Vector2(1935.0, 2030.0), "size": Vector2(100.0, 80.0), "height": 100.0, "mat": "metal"},
	{"name": "DirDesk", "pos": Vector2(1760.0, 2640.0), "size": Vector2(220.0, 90.0), "height": 62.0, "mat": "desk"},
	{"name": "DirCabinet", "pos": Vector2(1900.0, 2500.0), "size": Vector2(100.0, 80.0), "height": 110.0, "mat": "wood"},
	{"name": "WorkerBed", "pos": Vector2(1130.0, 3310.0), "size": Vector2(180.0, 90.0), "height": 50.0, "mat": "fabric"},
	{"name": "WorkerDesk", "pos": Vector2(1170.0, 3455.0), "size": Vector2(150.0, 70.0), "height": 58.0, "mat": "desk"},
	{"name": "WorkerCabinet", "pos": Vector2(1330.0, 3300.0), "size": Vector2(90.0, 80.0), "height": 96.0, "mat": "wood"},
	{"name": "KitchenTable", "pos": Vector2(1370.0, 1090.0), "size": Vector2(200.0, 86.0), "height": 60.0, "mat": "wood"},
	{"name": "KitchenStove", "pos": Vector2(1180.0, 880.0), "size": Vector2(110.0, 90.0), "height": 62.0, "mat": "metal"},
	{"name": "KitchenFridge", "pos": Vector2(1620.0, 860.0), "size": Vector2(110.0, 90.0), "height": 96.0, "mat": "metal"},
	{"name": "KitchenCabinet", "pos": Vector2(1230.0, 1190.0), "size": Vector2(110.0, 80.0), "height": 88.0, "mat": "wood"},
	{"name": "Workbench", "pos": Vector2(2100.0, 900.0), "size": Vector2(300.0, 90.0), "height": 62.0, "mat": "wood"},
	{"name": "WerkShelf", "pos": Vector2(1870.0, 1140.0), "size": Vector2(90.0, 240.0), "height": 104.0, "mat": "shelf"},
	{"name": "ToolBox", "pos": Vector2(2280.0, 1180.0), "size": Vector2(100.0, 80.0), "height": 60.0, "mat": "metal"},
	{"name": "DressCabinetA", "pos": Vector2(2560.0, 960.0), "size": Vector2(90.0, 260.0), "height": 112.0, "mat": "wood"},
	{"name": "DressCabinetB", "pos": Vector2(3020.0, 960.0), "size": Vector2(90.0, 260.0), "height": 112.0, "mat": "wood"},
	{"name": "DressChest", "pos": Vector2(2800.0, 1170.0), "size": Vector2(160.0, 90.0), "height": 54.0, "mat": "fabric"},
	{"name": "StudioStand", "pos": Vector2(3450.0, 1020.0), "size": Vector2(220.0, 100.0), "height": 80.0, "mat": "wood"},
	{"name": "PropShelfR", "pos": Vector2(3260.0, 980.0), "size": Vector2(90.0, 240.0), "height": 104.0, "mat": "shelf"},
	{"name": "TechPanel", "pos": Vector2(4080.0, 850.0), "size": Vector2(170.0, 60.0), "height": 92.0, "mat": "metal"},
	{"name": "TechTable", "pos": Vector2(4140.0, 1010.0), "size": Vector2(120.0, 66.0), "height": 60.0, "mat": "metal"},
	{"name": "TechCabinet", "pos": Vector2(4300.0, 960.0), "size": Vector2(110.0, 80.0), "height": 96.0, "mat": "metal"},
	{"name": "TechBoxes", "pos": Vector2(3960.0, 1170.0), "size": Vector2(110.0, 90.0), "height": 76.0, "mat": "card"},
	{"name": "StorageShelfA", "pos": Vector2(4610.0, 880.0), "size": Vector2(200.0, 80.0), "height": 104.0, "mat": "shelf"},
	{"name": "StorageShelfB", "pos": Vector2(4660.0, 1200.0), "size": Vector2(200.0, 80.0), "height": 104.0, "mat": "shelf"},
	{"name": "StorageStack", "pos": Vector2(4560.0, 1060.0), "size": Vector2(100.0, 80.0), "height": 84.0, "mat": "card"},
	{"name": "ViktorDesk", "pos": Vector2(5450.0, 1000.0), "size": Vector2(240.0, 100.0), "height": 62.0, "mat": "desk"},
	{"name": "ViktorCabinet", "pos": Vector2(5680.0, 880.0), "size": Vector2(100.0, 80.0), "height": 112.0, "mat": "wood"},
	{"name": "ElenaDesk", "pos": Vector2(5450.0, 1900.0), "size": Vector2(220.0, 90.0), "height": 62.0, "mat": "desk"},
	{"name": "ElenaShelf", "pos": Vector2(5680.0, 1820.0), "size": Vector2(100.0, 240.0), "height": 104.0, "mat": "shelf"},
	{"name": "LvovDesk", "pos": Vector2(5450.0, 2800.0), "size": Vector2(220.0, 90.0), "height": 62.0, "mat": "desk"},
	{"name": "LvovSafe", "pos": Vector2(5680.0, 2680.0), "size": Vector2(100.0, 80.0), "height": 100.0, "mat": "metal"},
	{"name": "RecDesk", "pos": Vector2(5560.0, 4200.0), "size": Vector2(300.0, 90.0), "height": 88.0, "mat": "desk"},
	{"name": "RecRacksA", "pos": Vector2(6080.0, 4240.0), "size": Vector2(100.0, 320.0), "height": 112.0, "mat": "shelf"},
	{"name": "RecRacksB", "pos": Vector2(6060.0, 4700.0), "size": Vector2(100.0, 160.0), "height": 112.0, "mat": "shelf"},
	{"name": "RecBoxesA", "pos": Vector2(5250.0, 4680.0), "size": Vector2(140.0, 100.0), "height": 96.0, "mat": "card"},
	{"name": "RecBoxesB", "pos": Vector2(5250.0, 4120.0), "size": Vector2(120.0, 90.0), "height": 84.0, "mat": "card"},
	{"name": "FinalTable", "pos": Vector2(5700.0, 4550.0), "size": Vector2(160.0, 70.0), "height": 58.0, "mat": "desk"},
	{"name": "CorrBench", "pos": Vector2(1950.0, 2180.0), "size": Vector2(180.0, 60.0), "height": 48.0, "mat": "wood"},
	{"name": "CorrCart", "pos": Vector2(860.0, 1900.0), "size": Vector2(80.0, 70.0), "height": 62.0, "mat": "metal"},
	{"name": "CorrRadiatorA", "pos": Vector2(900.0, 1620.0), "size": Vector2(150.0, 34.0), "height": 46.0, "mat": "metal"},
	{"name": "CorrRadiatorB", "pos": Vector2(3200.0, 1380.0), "size": Vector2(150.0, 34.0), "height": 46.0, "mat": "metal"},
	{"name": "CorrBenchS", "pos": Vector2(4200.0, 4820.0), "size": Vector2(160.0, 50.0), "height": 48.0, "mat": "wood"},
]

## Интерактивные объекты (день 1; на других днях часть скрывается через UAStory.DAY1_ITEMS).
const ITEMS: Array[Dictionary] = [
	{"name": "Box12B", "title": "Коробка 12-B", "hint": "сверить бирку", "pos": Vector2(1110.0, 2560.0), "size": Vector2(64.0, 64.0), "mode": "block", "height": 54.0, "color": UAPalette.BOX_TOP, "side": UAPalette.BOX_SIDE, "art": "prop_box", "sound": "pickup", "evidence": "BOX-12-B", "effects": ["set:box_12b=checked"], "objective": true, "lines": ["Бирка 12-B сходится с описью. Пломба целая."]},
	{"name": "Box14A", "title": "Коробка 14-A", "hint": "сверить бирку", "pos": Vector2(1378.0, 2640.0), "size": Vector2(64.0, 64.0), "mode": "block", "height": 54.0, "color": UAPalette.BOX_TOP, "side": UAPalette.BOX_SIDE, "art": "prop_box", "sound": "pickup", "evidence": "BOX-14-A", "effects": ["set:box_14a=checked"], "objective": true, "lines": ["Бирка 14-A. Внутри — корешки ST-04."]},
	{"name": "Box16C", "title": "Коробка 16-C", "hint": "сверить бирку", "pos": Vector2(1110.0, 2800.0), "size": Vector2(64.0, 64.0), "mode": "block", "height": 54.0, "color": UAPalette.BOX_TOP, "side": UAPalette.BOX_SIDE, "art": "prop_box", "sound": "pickup", "evidence": "BOX-16-C", "effects": ["set:box_16c=checked"], "objective": true, "lines": ["Бирка 16-C. Внутри — папки с корешками ST-04."]},
	{"name": "FolderSt04", "title": "Папка ST-04", "hint": "открыть карточку", "pos": Vector2(1385.0, 2535.0), "size": Vector2(56.0, 40.0), "mode": "flat", "lift": 62.0, "color": UAPalette.PAPER, "art": "item_folder", "marker": 86.0, "sound": "paper", "evidence": "ST-04-CARD", "effects": ["set:st04_seen=true"], "lines": ["Карточка ST-04: «спектакль не состоялся». Рядом — уведомление от 16 октября об отмене публичной премьеры 24 октября.", "Марина: «Сначала подпиши то, что точно видишь. Не расширяй фразу за автора»."]},
	{"name": "NoticeCancel", "title": "Уведомление об отмене", "hint": "прочитать", "pos": Vector2(1425.0, 2532.0), "size": Vector2(52.0, 36.0), "mode": "flat", "lift": 62.0, "color": UAPalette.PAPER_DARK, "art": "item_folder", "marker": 86.0, "sound": "paper", "evidence": "NOTICE-CANCEL-16", "lines": ["Уведомление от 16 октября: публичная премьера «Дома на краю» 24 октября отменена."]},
	{"name": "FolderDa07", "title": "Папка DA-07", "hint": "посмотреть титул", "pos": Vector2(1340.0, 2535.0), "size": Vector2(56.0, 40.0), "mode": "flat", "lift": 62.0, "color": UAPalette.PAPER, "art": "item_folder", "marker": 86.0, "sound": "paper", "evidence": "INV-CLOSE-28-A", "effects": ["set:da07_seen=true"], "speaker": "Воронцов", "lines": ["Титульный лист INV-CLOSE-28-A. В поле «планируемый последний хранитель» — моя фамилия, 22 декабря.", "«Формы готовят заранее, чтобы к концу срока не собирать подписи в последний момент»."]},
	{"name": "GuardLog", "title": "Журнал поста", "hint": "пролистать отметки", "pos": Vector2(3470.0, 4665.0), "size": Vector2(56.0, 40.0), "mode": "flat", "lift": 90.0, "color": UAPalette.PAPER, "art": "item_journal", "marker": 116.0, "sound": "paper", "evidence": "GUARD-LOG-23", "speaker": "Гущин", "lines": ["Журнал поста: отметки 23 декабря, время и подписи дежурного.", "Последняя отметка сделана ровно, но не рукой Гущина."]},
	{"name": "TransferZone", "title": "Зона передачи", "hint": "поставить коробку", "pos": Vector2(1600.0, 2260.0), "size": Vector2(300.0, 160.0), "mode": "flat", "color": Color(0.85, 0.64, 0.25, 0.20), "art": "", "marker": 26.0, "repeatable": true, "sound": "pickup", "lines": ["Размеченная зона в коридоре: сюда складывают коробки к вывозу."]},
	{"name": "DocHeap", "title": "Гора документов", "hint": "разобрать", "pos": Vector2(1085.0, 2872.0), "size": Vector2(86.0, 52.0), "mode": "flat", "lift": 84.0, "color": UAPalette.PAPER_DARK, "art": "item_folder", "marker": 108.0, "repeatable": true, "sound": "paper", "lines": ["Описи, накладные, ведомости. Часть подписана, часть ждёт очереди.", "Марина: «Коробки — первыми. Остальное разберём после»."]},
	{"name": "WorkerPhone", "title": "Телефон", "hint": "посмотреть сообщения", "pos": Vector2(1150.0, 3450.0), "size": Vector2(36.0, 28.0), "mode": "flat", "lift": 58.0, "color": Color("1d2530"), "art": "", "marker": 82.0, "repeatable": true, "sound": "blip", "lines": ["Алина: «Ну что, добрался?»"]},
	{"name": "ExitDoor", "title": "Служебный выход", "hint": "выйти", "pos": Vector2(1735.0, 4890.0), "size": Vector2(96.0, 40.0), "mode": "billboard", "height": 92.0, "color": UAPalette.DOOR_TOP, "art": "prop_door", "marker": 122.0, "repeatable": true, "sound": "door", "lines": ["Служебный выход на мороз."]},
	{"name": "EntranceDoor", "title": "Входная дверь", "hint": "осмотреть", "pos": Vector2(3150.0, 5140.0), "size": Vector2(110.0, 40.0), "mode": "billboard", "height": 92.0, "color": UAPalette.DOOR_TOP, "art": "prop_door", "marker": 122.0, "repeatable": true, "sound": "door", "lines": ["Главные двери. На улице мороз и снег."]},
	{"name": "StageView", "title": "Сцена", "hint": "посмотреть на зал", "pos": Vector2(3400.0, 1790.0), "size": Vector2(460.0, 240.0), "mode": "flat", "color": Color(0.48, 0.17, 0.19, 0.18), "art": "", "marker": 24.0, "repeatable": true, "sound": "blip", "lines": ["Пустой зал и сцена «Дома на краю». Публичной премьеры не было, но закрытый прогон состоялся.", "Денис помнит боковой свет и стул у левого края."]},
	{"name": "AntiPoster", "title": "Афиша «Дом на краю»", "hint": "рассмотреть афишу", "pos": Vector2(1640.0, 4060.0), "size": Vector2(70.0, 90.0), "mode": "billboard", "height": 96.0, "color": UAPalette.PAPER_DARK, "art": "prop_poster", "marker": 126.0, "repeatable": true, "sound": "paper", "lines": ["Афиша «Дома на краю» с датой, которой не случилось.", "Рядом записка: «снять после решения по зданию»."]},
	{"name": "WindowFoyer", "title": "Окно в инее", "hint": "посмотреть на улицу", "pos": Vector2(1910.0, 4320.0), "size": Vector2(170.0, 30.0), "mode": "billboard", "height": 88.0, "color": UAPalette.WINDOW_NIGHT, "art": "prop_window", "marker": 118.0, "repeatable": true, "sound": "blip", "lines": ["За стеклом сухой снег и мороз под пятьдесят.", "В декабре темнеет рано."]},
	{"name": "TechZone", "title": "Техническая зона", "hint": "осмотреть", "pos": Vector2(4280.0, 1210.0), "size": Vector2(200.0, 140.0), "mode": "flat", "color": Color(0.78, 0.62, 0.28, 0.16), "art": "", "marker": 24.0, "repeatable": true, "sound": "blip", "lines": ["Техническая зона: кабели, стремянка, следы ремонта."]},
	{"name": "PropAfterCancel", "title": "Реквизит после отмены", "hint": "прочитать бирку", "pos": Vector2(3620.0, 1160.0), "size": Vector2(130.0, 100.0), "mode": "block", "height": 96.0, "color": UAPalette.BOX_TOP, "side": UAPalette.BOX_SIDE, "art": "prop_box_stack", "marker": 124.0, "sound": "paper", "evidence": "PROPS-AFTER-CANCEL", "lines": ["Бирка на штабеле: «реквизит после отмены».", "Денис поправил бы: реквизит выносили после закрытого прогона, а не после отмены."]},
]

## Персонажи: стоят на своих местах, без подписей и «занятий»; взаимодействие — VN-сцена.
const NPCS: Array[Dictionary] = [
	{"name": "Marina", "title": "Марина", "hint": "поговорить", "npc": true,
		"pos": Vector2(1290.0, 2510.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_marina", "portrait": "portrait_marina", "speaker": "Марина", "repeatable": true, "sound": "confirm", "effects": ["person:marina"],
		"lines": ["Марина: «С описями аккуратно. Ничего не выбрасывайте без спроса»."],
		"route": [], "barks": []},
	{"name": "Pavel", "title": "Павел", "hint": "поговорить", "npc": true,
		"pos": Vector2(2080.0, 1040.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_pavel", "portrait": "portrait_pavel", "speaker": "Павел", "repeatable": true, "sound": "confirm", "effects": ["person:pavel"],
		"lines": ["Павел: «Коробка на пути. Кто её здесь поставил?»"],
		"route": [], "barks": []},
	{"name": "Vorontsov", "title": "Воронцов", "hint": "поговорить", "npc": true,
		"pos": Vector2(1290.0, 2790.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC_COLD, "art": "char_vorontsov", "portrait": "portrait_vorontsov", "speaker": "Воронцов", "repeatable": true, "sound": "confirm", "effects": ["person:vorontsov"],
		"lines": ["Воронцов: «Формы готовят заранее, чтобы к концу срока не собирать подписи в последний момент»."],
		"route": [], "barks": []},
	{"name": "Tamara", "title": "Тамара Петровна", "hint": "поговорить", "npc": true,
		"pos": Vector2(1520.0, 1070.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_tamara", "portrait": "portrait_tamara", "speaker": "Тамара Петровна", "repeatable": true, "sound": "confirm", "effects": ["person:tamara"],
		"lines": ["Тамара Петровна: «Поешь, пока горячее»."],
		"route": [], "barks": []},
	{"name": "Denis", "title": "Денис", "hint": "поговорить", "npc": true,
		"pos": Vector2(3400.0, 1100.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_denis", "portrait": "portrait_denis", "speaker": "Денис", "repeatable": true, "sound": "confirm", "effects": ["person:denis"],
		"lines": ["Денис: «Боковой свет, стул у левого края… Мы выходили. Не после отмены»."],
		"route": [], "barks": []},
	{"name": "Chistov", "title": "Чистов", "hint": "поговорить", "npc": true,
		"pos": Vector2(2730.0, 4800.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC_COLD, "art": "char_chistov", "portrait": "portrait_chistov", "speaker": "Чистов", "repeatable": true, "sound": "confirm", "effects": ["person:chistov"],
		"lines": ["Чистов: «Упаковочные материалы. Расписаться у охраны — кто принимает накладную?»"],
		"route": [], "barks": []},
	{"name": "Gushchin", "title": "Гущин", "hint": "поговорить", "npc": true,
		"pos": Vector2(3300.0, 4710.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC_GUARD, "art": "char_gushchin", "portrait": "portrait_gushchin", "speaker": "Гущин", "repeatable": true, "sound": "confirm", "effects": ["person:gushchin"],
		"lines": ["Гущин: «Ещё один человек, который будет спрашивать, где туалет»."],
		"route": [], "barks": []},
	{"name": "Nadezhda", "title": "Надежда Григорьевна", "hint": "поговорить", "npc": true,
		"pos": Vector2(900.0, 2260.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC_COLD, "art": "char_nadezhda", "portrait": "portrait_nadezhda", "speaker": "Надежда Григорьевна", "repeatable": true, "sound": "confirm", "effects": ["person:nadezhda"],
		"lines": ["Надежда Григорьевна: «Осторожно, пол мокрый — я только что помыла»."],
		"route": [], "barks": []},
	{"name": "Alina", "title": "Алина", "hint": "поговорить", "npc": true,
		"pos": Vector2(3800.0, 4850.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_alina", "portrait": "portrait_alina", "speaker": "Алина", "repeatable": true, "sound": "confirm", "effects": ["person:alina"],
		"lines": ["Алина: «Я приехала за тобой. Документы, адрес, зарядка — всё с собой?»"],
		"route": [], "barks": []},
	{"name": "Viktor", "title": "Виктор", "hint": "поговорить", "npc": true,
		"pos": Vector2(5400.0, 1120.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_viktor", "portrait": "portrait_viktor", "speaker": "Виктор", "repeatable": true, "sound": "confirm", "effects": ["person:viktor"],
		"lines": ["Виктор: «Публичная премьера не состоялась. Закрытый прогон был. Это разные вещи»."],
		"route": [], "barks": []},
	{"name": "Elena", "title": "Елена", "hint": "поговорить", "npc": true,
		"pos": Vector2(5400.0, 2020.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC, "art": "char_elena", "portrait": "portrait_elena", "speaker": "Елена", "repeatable": true, "sound": "confirm", "effects": ["person:elena"],
		"lines": ["Елена: «Корнеев отказался подписывать итоговый акт ремонта. Он видел расхождения»."],
		"route": [], "barks": []},
	{"name": "Lvov", "title": "Лев", "hint": "поговорить", "npc": true,
		"pos": Vector2(5400.0, 2930.0), "size": Vector2(34.0, 44.0), "mode": "billboard", "height": 74.0,
		"color": UAPalette.NPC_COLD, "art": "char_lvov", "portrait": "portrait_lvov", "speaker": "Лев", "repeatable": true, "sound": "confirm", "effects": ["person:lvov"],
		"lines": ["Лев: «Я подписал получение запечатанного конверта. Позже выяснилось, что внутри были документы»."],
		"route": [], "barks": []},
]

static var _cache: Dictionary = {}


## Полный разбор плана: полы, стены, лампы, пыль, сегменты для угла зрения.
static func world() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var doorset: Dictionary = {}
	for pair in DOORS:
		var a: Vector2i = pair[0]
		var b: Vector2i = pair[1]
		doorset[_edge_key(a, b)] = true
		doorset[_edge_key(b, a)] = true
	var rooms: Array[Dictionary] = []
	var visited: Dictionary = {}
	for r in GRID_H:
		for c in GRID_W:
			var ch: String = MAP[r][c]
			if ch == " " or visited.has(Vector2i(c, r)):
				continue
			var w: int = 0
			while c + w < GRID_W and MAP[r][c + w] == ch and not visited.has(Vector2i(c + w, r)):
				w += 1
			var h: int = 1
			while r + h < GRID_H:
				var ok: bool = true
				for x in range(c, c + w):
					if MAP[r + h][x] != ch or visited.has(Vector2i(x, r + h)):
						ok = false
						break
				if not ok:
					break
				h += 1
			for yy in range(r, r + h):
				for xx in range(c, c + w):
					visited[Vector2i(xx, yy)] = true
			var def: Dictionary = ROOM_DEFS.get(ch, ROOM_DEFS["."])
			var tile: String = str(def["tile"])
			if ch == "." and r >= 13 and r <= 14 and c >= 10 and c <= 48:
				tile = "tile_floor_backstage"
			rooms.append({"name": "Floor_%s_%d_%d" % [ch, c, r], "pos": Vector2(float(c) * CELL, float(r) * CELL), "size": Vector2(float(w) * CELL, float(h) * CELL), "tile": tile, "color": def["color"], "letter": ch})
	# --- стены: единичные рёбра -> длинные отрезки ---
	var hedges: Dictionary = {}
	var vedges: Dictionary = {}
	for r in GRID_H:
		for c in GRID_W:
			if MAP[r][c] == " ":
				continue
			if not _edge_open(c, r, c, r - 1, doorset):
				_put_edge(hedges, r, c)
			if not _edge_open(c, r, c, r + 1, doorset):
				_put_edge(hedges, r + 1, c)
			if not _edge_open(c, r, c - 1, r, doorset):
				_put_edge(vedges, c, r)
			if not _edge_open(c, r, c + 1, r, doorset):
				_put_edge(vedges, c + 1, r)
	var walls: Array[Dictionary] = []
	var fov: Array[PackedVector2Array] = []
	var index: int = 0
	var hkeys: Array = hedges.keys()
	hkeys.sort()
	for y in hkeys:
		for run in _merge_runs(hedges[y]):
			var from_h: Vector2 = Vector2(float(run.x) * CELL, float(y) * CELL)
			var to_h: Vector2 = Vector2(float(run.y) * CELL, float(y) * CELL)
			walls.append({"name": "WallH%d" % index, "from": from_h, "to": to_h, "gaps": []})
			fov.append(PackedVector2Array([from_h, to_h]))
			index += 1
	var vkeys: Array = vedges.keys()
	vkeys.sort()
	for x in vkeys:
		for run in _merge_runs(vedges[x]):
			var from_v: Vector2 = Vector2(float(x) * CELL, float(run.x) * CELL)
			var to_v: Vector2 = Vector2(float(x) * CELL, float(run.y) * CELL)
			walls.append({"name": "WallV%d" % index, "from": from_v, "to": to_v, "gaps": []})
			fov.append(PackedVector2Array([from_v, to_v]))
			index += 1
	# --- свет: в каждом помещении и вдоль каждого коридора ---
	var lamps: Array[Dictionary] = []
	for entry in rooms:
		var pos: Vector2 = entry["pos"]
		var size: Vector2 = entry["size"]
		if str(entry["letter"]) == ".":
			var count: int = clampi(int(ceil(maxf(size.x, size.y) / 800.0)), 1, 8)
			for i in count:
				var lp: Vector2
				if size.x >= size.y:
					lp = Vector2(pos.x + (float(i) + 0.5) / float(count) * size.x, pos.y + size.y * 0.5)
				else:
					lp = Vector2(pos.x + size.x * 0.5, pos.y + (float(i) + 0.5) / float(count) * size.y)
				lamps.append({"pos": lp, "radius": 560.0, "energy": 1.9, "flicker": 0.04})
		else:
			var nx: int = clampi(int(round(size.x / 700.0)), 1, 4)
			var ny: int = clampi(int(round(size.y / 700.0)), 1, 3)
			for j in ny:
				for i in nx:
					var p: Vector2 = pos + Vector2((float(i) + 0.5) / float(nx) * size.x, (float(j) + 0.5) / float(ny) * size.y)
					var rad: float = clampf(maxf(size.x / float(nx), size.y / float(ny)) * 0.95, 500.0, 720.0)
					lamps.append({"pos": p, "radius": rad, "energy": 2.0, "flicker": 0.04})
	var dust: Array[Dictionary] = []
	for entry in rooms:
		if str(entry["letter"]) == ".":
			continue
		var s: Vector2 = entry["size"]
		if s.x * s.y >= 380000.0:
			dust.append({"rect": Rect2((entry["pos"] as Vector2) + Vector2(40.0, 40.0), s - Vector2(80.0, 80.0)), "amount": clampi(int(s.x * s.y / 150000.0), 6, 20)})
	_cache = {"rooms": rooms, "walls": walls, "fov": fov, "lamps": lamps, "dust": dust, "seats": SEATS, "stairs": STAIRS, "windows": WINDOWS}
	return _cache


## Помещение в точке мира (для VN-фона, названия локации, времени и т. п.).
static func room_at(pos: Vector2) -> Dictionary:
	var c: int = int(floor(pos.x / CELL))
	var r: int = int(floor(pos.y / CELL))
	if c < 0 or c >= GRID_W or r < 0 or r >= GRID_H:
		return {"letter": " ", "id": "outside", "title": "Улица", "bg": "entrance"}
	var ch: String = MAP[r][c]
	if ch == " " or not ROOM_DEFS.has(ch):
		return {"letter": " ", "id": "outside", "title": "Улица", "bg": "entrance"}
	var def: Dictionary = (ROOM_DEFS[ch] as Dictionary).duplicate()
	def["letter"] = ch
	return def


static func room_title(pos: Vector2) -> String:
	return str(room_at(pos).get("title", "Театр"))


static func _edge_key(a: Vector2i, b: Vector2i) -> String:
	return "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]


static func _cell(c: int, r: int) -> String:
	if c < 0 or c >= GRID_W or r < 0 or r >= GRID_H:
		return " "
	return MAP[r][c]


static func _is_outside_open(c: int, r: int, nc: int, nr: int) -> bool:
	if nr == GRID_H and r == GRID_H - 1 and c >= 30 and c <= 33:
		return true
	return false


## Открыта ли граница между двумя соседними клетками (проход/дверь/коридор).
static func _edge_open(c: int, r: int, nc: int, nr: int, doorset: Dictionary) -> bool:
	var a: String = _cell(c, r)
	var b: String = _cell(nc, nr)
	if a == " ":
		return false
	if b == " ":
		return _is_outside_open(c, r, nc, nr)
	if a == b:
		return true
	if a == "." and b == ".":
		return true
	return doorset.has(_edge_key(Vector2i(c, r), Vector2i(nc, nr)))


static func _put_edge(buckets: Dictionary, key: int, value: int) -> void:
	if not buckets.has(key):
		buckets[key] = []
	(buckets[key] as Array).append(value)


## Сливает подряд идущие клетки в отрезки [start, end).
static func _merge_runs(values: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if values.is_empty():
		return out
	var sorted: Array = values.duplicate()
	sorted.sort()
	var start: int = int(sorted[0])
	var prev: int = start
	for i in range(1, sorted.size()):
		var v: int = int(sorted[i])
		if v == prev + 1:
			prev = v
		else:
			out.append(Vector2i(start, prev + 1))
			start = v
			prev = v
	out.append(Vector2i(start, prev + 1))
	return out
