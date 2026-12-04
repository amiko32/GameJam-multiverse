extends Control

const Data = preload("res://scripts/codex_data.gd")


const ArcadeEnemy = preload("res://scripts/arcade_enemy.gd")
const SIGILS = preload("res://assets/interface/sigils.svg")
const CREAM := Color("#f1e4c9")
const SUBTLE := Color("#a9b7c7")
const GOLD := Color("#e1be83")
const MINT := Color("#80eada")
const DARK := Color("#0a121e")
const PANEL := Color(0.039, 0.066, 0.104, 0.94)
const BORDER := Color("#344454")
const SKILLS := ["ЛКМ", "ПРОБЕЛ", "Q"]
const NORMAL_NAMES := ["Искра", "Рывок", "Печать"]

var game: Node3D
var damage_flash := 0.0
var entry_fade := 0.0
var primary := Rect2()
var secondary := Rect2()
var sans: SystemFont
var serif: SystemFont

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sans = SystemFont.new()
	sans.font_names = PackedStringArray(["Segoe UI", "Inter", "Noto Sans", "DejaVu Sans"])
	sans.font_weight = 500
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])

func _process(delta: float) -> void:
	damage_flash = maxf(damage_flash - delta, 0.0)
	entry_fade = maxf(entry_fade - delta, 0.0)

func click(mouse: Vector2) -> void:
	if game.mode != game.Mode.PLAY and primary.has_point(mouse):
		game.primary_action()
	elif game.mode == game.Mode.PAUSE and secondary.has_point(mouse):
		game.return_to_title()

func _draw() -> void:
	if not is_instance_valid(game) or sans == null:
		return
	primary = Rect2()
	secondary = Rect2()
	match game.mode:
		game.Mode.TITLE:
			_title()
		game.Mode.PLAY:
			_play()
		game.Mode.PAUSE:
			_play()
			_modal("ПАУЗА", "Бой приостановлен", "Esc или Enter — продолжить. F1 — приёмы и правила боя.", "Продолжить", "В главное меню")
		game.Mode.REBIRTH:
			_play()
			var retry := "Маг очнётся у переправы, рядом с местом схватки." if game.base_active else "Маг вернётся ко входу на эту арену. Пройденные бои засчитаны."
			_modal("ПОТЕРЯНА ЖИЗНЬ", "Ещё одна попытка", retry, "")

		game.Mode.END:
			_ending()
		game.Mode.CINEMA:
			_cinematic()
		game.Mode.GUIDE:
			_guide()
		game.Mode.BUILD:
			_play()
			_body_sheet()
	if entry_fade > 0.0 and game.mode == game.Mode.PLAY:
		draw_rect(Rect2(Vector2.ZERO,size),Color(DARK,entry_fade/0.32))

func _title() -> void:
	var left_edge := Color("#0a1019")
	var shade_end := size.x * 0.29
	_shade(Rect2(0, 0, shade_end, size.y), Color(left_edge, 0.97), Color(left_edge, 0.90), true)
	_shade(Rect2(shade_end, 0, size.x * 0.38, size.y), Color(left_edge, 0.90), Color(left_edge, 0), true)
	var left := maxf(52, size.x * 0.083)
	var y := size.y * 0.255
	_label("ШЕСТЬ АРКАДНЫХ БОССОВ   ·   СРЕДНЯЯ СЛОЖНОСТЬ", Vector2(left + 2, y + 1), 14, GOLD)
	_label("Последний", Vector2(left - 3, y + 101), 76, CREAM, serif)
	_label("жетон", Vector2(left - 3, y + 182), 76, CREAM, serif)
	_wrap("У Ильи в кармане последний жетон. В зале Ямаги ещё горит экран DungeonStein.", Vector2(left + 2, y + 246), 425, 20, SUBTLE, 29)
	primary = Rect2(left + 2, y + 331, 278, 56)
	_button(primary, "Начать игру", "↵")
	_label("WASD / СТРЕЛКИ   ХОДЬБА     ·     МЫШЬ   ПРИЦЕЛ", Vector2(left + 3, size.y - 92), 13, SUBTLE)
	_label("ЛКМ   ИСКРА     ·     ПРОБЕЛ   РЫВОК     ·     Q   ПЕЧАТЬ", Vector2(left + 3, size.y - 65), 13, SUBTLE)

func _ending() -> void:
	var panel := Rect2(32, size.y - 218, 445, 186)
	_panel(panel, BORDER, PANEL)
	var left := panel.position + Vector2(22, 0)
	_label("По эту сторону стекла", left + Vector2(0, 43), 34, CREAM, serif)
	_wrap("Илья убирает руку с джойстика DungeonStein. В соседних автоматах все шестеро снова на своих местах.", left + Vector2(0, 77), panel.size.x - 46, 16, SUBTLE, 21)
	primary = Rect2(left + Vector2(0, 124), Vector2(196, 42))
	_button(primary, "Сыграть снова", "↵")
	_label(_home_counter(), Vector2(panel.end.x - 20, primary.get_center().y + 5), 14, MINT, sans, HORIZONTAL_ALIGNMENT_RIGHT)

func _cinematic() -> void:
	var beat: Dictionary = game.story.beat()
	var margin := maxf(24.0,size.x*0.044)
	draw_rect(Rect2(0,0,size.x,40),Color("#0c1018"))
	_label(beat.place,Vector2(margin,26),13,SUBTLE)
	_label("Enter / ЛКМ   Дальше     ·     Esc   Пропустить",Vector2(size.x-margin,26),13,SUBTLE,sans,HORIZONTAL_ALIGNMENT_RIGHT)
	if beat.line.is_empty():
		return
	var h := 90.0
	draw_rect(Rect2(0,size.y-h,size.x,h),Color(0.029,0.042,0.062,0.95))
	var width := minf(size.x-margin*2,970)
	var at := Vector2((size.x-width)*0.5,size.y-h+24)
	_label(beat.speaker,at,13,GOLD)
	_wrap(beat.line,at+Vector2(0,27),width,20,CREAM,25)

func _play() -> void:
	_vignette()
	if damage_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.77, 0.15, 0.09, damage_flash * 0.44))
	var mage: CharacterBody3D = game.mage
	var stage: int = game.room
	var tone := GOLD if game.base_active else Data.tint(stage)
	var origin := Vector2(32, 30)
	_panel(Rect2(origin, Vector2(225, 83)), BORDER, PANEL)
	_label("ЗДОРОВЬЕ МАГА", origin + Vector2(15, 24), 13, SUBTLE)
	_label("%d / %d" % [ceili(mage.health), int(mage.max_health)], origin + Vector2(210, 25), 17, CREAM, sans, HORIZONTAL_ALIGNMENT_RIGHT)
	_meter(Rect2(origin + Vector2(16, 38), Vector2(193, 8)), mage.health / mage.max_health, MINT)
	for division in range(1, 4):
		var cut := origin + Vector2(16 + roundf(193.0 * division / 4.0), 38)
		draw_line(cut, cut + Vector2.DOWN * 8, Color(DARK, 0.82), 1)
	_label("Возрождений  %02d" % game.returns, origin + Vector2(15, 68), 13, SUBTLE)
	var side_width := minf(245, size.x * 0.23)
	var room_box := Rect2(size.x-32-side_width,30,side_width,83)
	_panel(room_box,BORDER,PANEL)
	var location := "УРОВЕНЬ  1   ·   DUNGEONSTEIN" if game.base_active else "АРЕНА  %d / %d" % [stage + 1,Data.ROOMS.size()]
	_label(location,room_box.position+Vector2(15,24),13,tone)
	var room_text: String = game.base_level.area_name(game.mage.global_position) if game.base_active else Data.ROOMS[stage].name
	var title_size := 25
	while title_size > 15 and serif.get_string_size(room_text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x > side_width-30:
		title_size -= 1
	_label(room_text,room_box.position+Vector2(14,55),title_size,CREAM,serif)
	var stride := (side_width-30)/Data.ROOMS.size()
	if not game.base_active:
		for i in Data.ROOMS.size():
			draw_rect(Rect2(room_box.position.x+15+i*stride, room_box.end.y-10,stride-3,2),tone if i <= stage else BORDER)
	_boss_status(room_box)
	_bottom(mage)
	if game.message_time > 0.0:
		var alpha := minf(1.0, game.message_time * 2.6)
		var width := minf(size.x - 90, maxf(424, sans.get_string_size(game.message, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 62))
		var p := Rect2(size.x * 0.5 - width * 0.5, size.y - 157.0, width, 37.0)
		_panel(p, Color(BORDER, alpha), Color(PANEL, alpha * 0.88))
		_label(game.message, p.get_center() + Vector2(0, 5), 15, Color(CREAM, alpha), sans, HORIZONTAL_ALIGNMENT_CENTER)

func _boss_status(room_box: Rect2) -> void:
	var guest = game.boss
	if not is_instance_valid(guest) or not game.arcade_trials.has(guest):
		return
	var phase: int = game.arcade_trials[guest].stage
	var tone: Color = guest.tint
	var left := 271.0
	var top := 30.0
	var right := room_box.position.x-14
	if right-left < 260.0:
		left = 32
		right = size.x-32
		top = room_box.end.y+9
	var width := minf(288.0,right-left)
	var box := Rect2((left+right-width)*0.5,top,width,43)
	_panel(box,BORDER,PANEL)
	_label(guest.display_name(),box.position+Vector2(14,28),21,CREAM,serif)
	for i in 3:
		var center := Vector2(box.end.x-53+i*17, box.get_center().y)
		_diamond(center,6.5 if i == phase else 4.5,tone if i <= phase else BORDER)
	if guest.health < guest.max_health:
		var hp := Rect2(box.position.x,box.end.y+3,width,23)
		_panel(hp,BORDER,PANEL)
		_label("Здоровье босса",hp.position+Vector2(10,16),12,SUBTLE)
		_meter(Rect2(hp.position+Vector2(115,9),Vector2(width-170,5)),guest.health/guest.max_health,tone)
		_label("%d/%d" % [ceili(guest.health),int(guest.max_health)],Vector2(hp.end.x-8,hp.position.y+16),12,CREAM,sans,HORIZONTAL_ALIGNMENT_RIGHT)

func _bottom(mage: CharacterBody3D) -> void:
	var y := size.y-99
	var cell := minf(151,(size.x-150)/5.0)
	var charge := [1.0-mage.cast_wait/mage.cast_recharge(),1.0-mage.dash_wait/mage.dash_recharge(),1.0-mage.seal_wait/mage.seal_recharge()]
	# Keep optional abilities out of the playfield until the player uses one.
	var combat_controls: bool = game.room <= 0 or is_instance_valid(game.patrol)
	if combat_controls or mage.cast_wait > 0 or mage.dash_wait > 0 or mage.seal_wait > 0:
		var basic := Rect2(32,y,cell*3,62)
		_panel(basic,BORDER,PANEL)
		for i in 3:
			_ability(Rect2(basic.position+Vector2(cell*i,0),Vector2(cell,62)),i,SKILLS[i],NORMAL_NAMES[i],charge[i],GOLD)
	if not game.base_active:
		var logbook := Rect2(size.x-201,y,169,62)
		_panel(logbook,BORDER,PANEL)
		_label(_home_counter(),logbook.position+Vector2(13,24),14,CREAM)
		for i in game.arcade_returned.size():
			var color: Color = ArcadeEnemy.SIGNALS[i] if game.arcade_returned[i] else BORDER
			var x: float = logbook.position.x+14+i*24
			draw_rect(Rect2(x,logbook.position.y+36,18,9),color)
	var bindings := "WASD  Ходьба     Мышь  Прицел     " if combat_controls else ""
	_label(bindings+"Tab  Автоматы     Esc  Пауза     F1  Приёмы",Vector2(35,size.y-15),13,SUBTLE)

func _ability(bounds: Rect2, index: int, button: String, title: String, charge: float, shade: Color) -> void:
	var p := bounds.position
	if index:
		draw_line(p+Vector2(0,10),p+Vector2(0,52),BORDER,1)
	var icon := Rect2(p+Vector2(9,14),Vector2(33,33))
	draw_texture_rect_region(SIGILS,icon,Rect2(index*48,0,48,48),shade)
	_label(button,p+Vector2(47,21),12,shade)
	_label(title,p+Vector2(46,43),16,CREAM)
	_meter(Rect2(p+Vector2(12,54),Vector2(bounds.size.x-24,2)),charge,shade)

func _home_counter() -> String:
	return "Дома   %d / %d" % [game.arcade_returned.count(true),game.arcade_returned.size()]

func _guide() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(DARK,0.94))
	var pane_size := Vector2(minf(850,size.x-50),481)
	var pane := Rect2((size-pane_size)*0.5,pane_size)
	_panel(pane,BORDER,PANEL)
	var start := pane.position+Vector2(32,54)
	_label("Приёмы мага",start,34,CREAM,serif)
	_label("F1 / Esc   Закрыть",Vector2(pane.end.x-32,start.y),14,SUBTLE,sans,HORIZONTAL_ALIGNMENT_RIGHT)
	var lines := [
		["WASD / стрелки","Илья оказался внутри игры в теле мага. Ходи по арене и целься мышью."],
		["ЛКМ · Искра","Удерживай левую кнопку мыши для стрельбы."],
		["Пробел / Shift","Рывок в сторону движения. Пока длится рывок, маг неуязвим."],
		["Q / ПКМ · Печать","Маг выпускает волну вокруг себя."],
		["Гости автоматов","Все шестеро хотят попасть домой. Смертельный удар по такому гостю выводит автомат из строя."],
		["После гибели","Маг начинает текущий бой заново. Гости, которых он уже вернул, остаются дома."],
	]
	for i in lines.size():
		var y := start.y+49+i*52
		_label(lines[i][0],Vector2(start.x,y),15,GOLD)
		_wrap(lines[i][1],Vector2(start.x+158,y),pane.size.x-222,15,CREAM,18)
		draw_line(Vector2(start.x,y+31),Vector2(pane.end.x-32,y+31),BORDER,1)

func _body_sheet() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(DARK,0.95))
	var pane_size := Vector2(minf(729,size.x-56),535)
	var pane := Rect2((size-pane_size)*0.5,pane_size)
	_panel(pane,Color(GOLD,0.55),DARK)
	var start := pane.position+Vector2(31,54)
	_label("Автоматы Ямаги",start,34,CREAM,serif)
	_label(_home_counter(),Vector2(pane.end.x-30,start.y-2),15,MINT,sans,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in ArcadeEnemy.NAMES.size():
		var row := Rect2(pane.position+Vector2(30,79+i*57),Vector2(pane.size.x-60,50))
		var done: bool = game.arcade_returned[i]
		var current: bool = i == game.room and not done
		var shade: Color = ArcadeEnemy.SIGNALS[i] if done or current else SUBTLE
		_panel(row,Color(shade,0.55) if current else BORDER,PANEL)
		_label(ArcadeEnemy.NAMES[i],row.position+Vector2(15,22),17,shade)
		_label("%s  ·  %s" % [Data.CABINETS[i], Data.ROOMS[i].name],row.position+Vector2(15,41),13,SUBTLE)
		_label("Дома" if done else ("В бою" if current else "Впереди"),Vector2(row.end.x-16,row.position.y+31),15,shade,sans,HORIZONTAL_ALIGNMENT_RIGHT)
	primary = Rect2(Vector2(start.x,pane.end.y-77),Vector2(224,45))
	_button(primary,"Вернуться в бой","↵")

func _modal(eyebrow: String, title: String, body: String, action: String, other := "") -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.026, 0.042, 0.74))
	var wide := minf(620, size.x - 80)
	var tall := 297.0
	var bounds := Rect2((size - Vector2(wide, tall)) * 0.5, Vector2(wide, tall))
	_panel(bounds, Color(GOLD, 0.55), Color(DARK, 0.98))
	_diamond(Vector2(bounds.get_center().x, bounds.position.y), 5, GOLD)
	var left := bounds.position + Vector2(30, 37)
	_label(eyebrow, left, 13, GOLD)
	_label(title, left + Vector2(0, 55), 43, CREAM, serif)
	_wrap(body, left + Vector2(0, 96), wide - 60, 17, SUBTLE, 25)
	if action.is_empty():
		var progress: float = 1.0 - game.revive_time / 1.6
		_meter(Rect2(bounds.position + Vector2(30, tall - 52), Vector2(wide - 60, 5)), progress, MINT)
		return
	primary = Rect2(bounds.position + Vector2(30, tall - 68), Vector2(211, 42))
	_button(primary, action, "↵")
	if not other.is_empty():
		secondary = Rect2(primary.end.x + 14, primary.position.y, 185, 42)
		_button(secondary, other, "")

func _button(bounds: Rect2, caption: String, key: String) -> void:
	var hovered := bounds.has_point(get_global_mouse_position())
	_panel(bounds, GOLD if hovered else Color(GOLD, 0.79), Color("#283e46") if hovered else Color("#172c37"))
	_label(caption, bounds.position + Vector2(15, bounds.size.y * 0.5 + 6), 17, CREAM)
	if not key.is_empty():
		_label(key, Vector2(bounds.end.x - 15, bounds.position.y + bounds.size.y * 0.5 + 5), 17, GOLD, sans, HORIZONTAL_ALIGNMENT_RIGHT)

func _vignette() -> void:
	var clear := Color(DARK, 0.0)
	_shade(Rect2(0, 0, size.x, 78), Color(DARK, 0.32), clear)
	_shade(Rect2(0, size.y - 122, size.x, 122), clear, Color(DARK, 0.93))

func _shade(bounds: Rect2, start: Color, finish: Color, horizontal := false) -> void:
	var corners := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	var colors := PackedColorArray([start, finish if horizontal else start, finish, start if horizontal else finish])
	draw_polygon(corners, colors)

func _panel(bounds: Rect2, stroke: Color, fill: Color) -> void:
	var a := bounds.position
	var b := bounds.end
	var corner := 7.0
	var poly := PackedVector2Array([a + Vector2(corner, 0), Vector2(b.x - corner, a.y), Vector2(b.x, a.y + corner), b - Vector2(0, corner), b - Vector2(corner, 0), Vector2(a.x + corner, b.y), Vector2(a.x, b.y - corner), a + Vector2(0, corner)])
	draw_colored_polygon(poly, fill)
	poly.append(poly[0])
	draw_polyline(poly, stroke, 1.0, true)

func _meter(bounds: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bounds, Color("#202d3b"))
	draw_rect(Rect2(bounds.position, Vector2(bounds.size.x * clampf(fraction, 0, 1), bounds.size.y)), color)

func _diamond(at: Vector2, extent: float, color: Color) -> void:
	var vertices := PackedVector2Array([at + Vector2.UP * extent, at + Vector2.RIGHT * extent, at + Vector2.DOWN * extent, at + Vector2.LEFT * extent])
	draw_colored_polygon(vertices, color)

func _label(value: String, at: Vector2, font_size: int, tint: Color, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face: Font = sans if font == null else font
	var p := at
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		var w := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		p.x -= w if align == HORIZONTAL_ALIGNMENT_RIGHT else w * 0.5
	draw_string(face, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _wrap(value: String, at: Vector2, max_width: float, font_size: int, tint: Color, height: int) -> void:
	var lines := _text_lines(value, max_width, font_size)
	for i in lines.size():
		_label(lines[i], at + Vector2(0, i * height), font_size, tint)

func _text_lines(value: String, max_width: float, font_size: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for paragraph in value.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line.is_empty() else line + " " + word
			if sans.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width and not line.is_empty():
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	return lines
