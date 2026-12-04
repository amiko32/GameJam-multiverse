extends RefCounted

const STEP := 26.0
const CABINETS := ["Contr Revolution", "Binge Eater", "Mad Steve", "Keyboard Warrior", "Rendezuk", "Pipe Cleaner", "DungeonStein"]
const MAGE_CABINET := 6
const ROOMS := [
	{"name": "Бастион Костницы", "color": Color("#72c4b1"), "guest": 0, "spawn": Vector3(-3.6, 0, -1.6)},
	{"name": "Неоновый лабиринт", "color": Color("#edca69"), "guest": 1, "spawn": Vector3(-4.9, 0, -2.1)},
	{"name": "Приморское шоссе", "color": Color("#ef9b81"), "guest": 2, "spawn": Vector3(-2.8, 0, -3.4)},
	{"name": "Вечернее додзё", "color": Color("#e4af87"), "guest": 3, "spawn": Vector3(2.4, 0, -3.4)},
	{"name": "Аэродром Инкубатора", "color": Color("#87bbdc"), "guest": 4, "spawn": Vector3(-4, 0, -3.65)},
	{"name": "Кирпичный водопровод", "color": Color("#eda16c"), "guest": 5, "spawn": Vector3(4.75, 0, -4.3)},
]

static func center(room: int) -> Vector3:
	return Vector3(0, 0, -room * STEP)

static func tint(room: int) -> Color:
	return ROOMS[room].color
