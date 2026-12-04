extends RefCounted

const CUTS := {
	&"interference": [
		{"place":"ЗАЛ АВТОМАТОВ · ПОД ВЕЧЕР","speaker":"ИЛЬЯ","line":"О, свободно. Как раз жетон остался.","seconds":3.55},
		{"place":"У АВТОМАТА DUNGEONSTEIN","speaker":"ИЛЬЯ","line":"Так. В прошлый раз я здесь свернул направо…","seconds":3.75},
		{"place":"УЛИЦА · ЗАЛ АВТОМАТОВ","speaker":"","line":"","seconds":3.9},
		{"place":"У АВТОМАТА DUNGEONSTEIN","speaker":"ИЛЬЯ","line":"Ну же. Я вправо жму.","seconds":4.0},
		{"place":"У АВТОМАТА DUNGEONSTEIN","speaker":"ИЛЬЯ","line":"Да сколько можно!","seconds":1.35},
		{"place":"ЗАЛ АВТОМАТОВ","speaker":"ИЛЬЯ","line":"Моя рука…","seconds":2.15},
		{"place":"ПО ТУ СТОРОНУ СТЕКЛА · БАЗА","speaker":"ИЛЬЯ","line":"Это я держу посох? Эй! Есть тут кто?","seconds":2.7},
	],
	&"cabinet_repair": [
		{"place":"АРЕНА","speaker":"МАГ","line":"Ямага, картинка застыла. Ты меня слышишь?","seconds":2.6},
		{"place":"ЗАЛ АВТОМАТОВ","speaker":"ЯМАГА","line":"Экран погас. Треск идёт снизу, из-под панели.","seconds":3.5},
		{"place":"У СЕРВИСНОЙ КРЫШКИ","speaker":"ЯМАГА","line":"Вот он. Разъём опять вышел из гнезда. Ещё пол-оборота… держит.","seconds":3.8},
		{"place":"ЗАЛ АВТОМАТОВ","speaker":"ЯМАГА","line":"Вижу тебя у входа. Давай ещё раз.","seconds":3.3},
	],
	&"outro": [
		{"place":"ЗАЛ АВТОМАТОВ · У ВХОДА","speaker":"ИЛЬЯ","line":"Билл на своём берегу. А это Пик-Ман хрустит за стенкой.","seconds":2.7},
		{"place":"ЗАЛ АВТОМАТОВ · СРЕДНИЙ РЯД","speaker":"ИЛЬЯ","line":"Альбер уже за поворотом. Рюдо всё-таки дождался реванша.","seconds":2.7},
		{"place":"ЗАЛ АВТОМАТОВ · У ОКНА","speaker":"ИЛЬЯ","line":"Блейз на полосе. Марино машет мне из трубы. Все на месте.","seconds":2.7},
		{"place":"ВНУТРИ DUNGEONSTEIN","speaker":"ИЛЬЯ","line":"А вот и мой джойстик, за стеклом. Теперь моя очередь.","seconds":3.5},
		{"place":"ЗАЛ АВТОМАТОВ · DUNGEONSTEIN","speaker":"ИЛЬЯ","line":"Дотянулся… Есть! Под ногами снова плитка.","seconds":3.4},
		{"place":"ЗАЛ АВТОМАТОВ · ПЕРЕД ОТКРЫТИЕМ","speaker":"ИЛЬЯ","line":"Как же тихо здесь без посоха.","seconds":2.8},
	],
}

const FAULT_LINES := [
	"Выстрел Билла завис над рекой. Ямага, у тебя экран тоже застыл?",
	"Точки Пик-Мана сыплются сквозь пол. Слышишь этот треск?",
	"Альбер затормозил, а следы от шин всё бегут. Ямага?",
	"Кулак Рюдо раздвоился. Ямага, у меня перед глазами всё плывёт.",
	"У Блейза съехали полосы на радаре. Он ещё нас слышит?",
	"Марино, пригнись! Сверху опять падают те же кирпичи.",
]

var id: StringName
var beats: Array = []
var index := 0
var age := 0.0
var fault_guest_slot := -1

func begin(sequence: StringName) -> void:
	id = sequence
	beats = CUTS[id]
	index = 0
	age = 0.0

func beat() -> Dictionary:
	if id == &"cabinet_repair" and index == 0 and fault_guest_slot >= 0 and fault_guest_slot < FAULT_LINES.size():
		var caption: Dictionary = beats[index].duplicate()
		caption.line = FAULT_LINES[fault_guest_slot]
		return caption
	return beats[index]

func next() -> bool:
	if index + 1 >= beats.size():
		return false
	index += 1
	age = 0.0
	return true

func duration() -> float:
	return beat().seconds
