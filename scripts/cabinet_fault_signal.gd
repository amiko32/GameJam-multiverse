extends Node2D

const Guests = preload("res://scripts/arcade_enemy.gd")
var slot := -2
var age := 0.0
var sheet: Texture2D
var canvas := Vector2i.ZERO

func show_frame(guest: int, clock: float) -> void:
	if guest != slot:
		slot = guest
		sheet = null
		if slot >= 0 and slot < Guests.MODELS.size():
			sheet = Guests.Motion.body_atlas(slot)
			canvas = Vector2i(sheet.get_width() / 8, sheet.get_height() / 5)
	age = floorf(clock * 14.0) / 14.0
	queue_redraw()

func _draw() -> void:
	var tint: Color = Guests.SIGNALS[slot] if slot >= 0 and slot < Guests.SIGNALS.size() else Color("#93e5d4")
	var shake := roundf(sin(age*16.0) * 2.0)
	if sheet:
		var scale_factor := minf(73.0/canvas.y, 94.0/canvas.x)
		var display := Vector2(canvas) * scale_factor
		var rect := Rect2(Vector2(56.0,58.0)-display*0.5, display)
		var source := Rect2(Vector2(canvas.x, 3 * canvas.y), Vector2(canvas))
		draw_texture_rect_region(sheet, Rect2(rect.position + Vector2(3 + shake,-2),rect.size), source, Color(tint,0.48))
		draw_texture_rect_region(sheet, rect, source, Color.WHITE)
	match slot:
		0:
			for i in 4:
				var x := 94+i*15
				draw_rect(Rect2(x,49+shake,10,3),Color(tint,0.30+i*0.14))
			draw_colored_polygon(PackedVector2Array([Vector2(151,43),Vector2(170,49),Vector2(151,57),Vector2(155,51)]),tint)
			draw_line(Vector2(138,50),Vector2(162,50),Color.WHITE,2)
			for y in [41,58]:
				draw_line(Vector2(168,y),Vector2(178,y),Color(tint,0.65),1)
		1:
			draw_polyline(PackedVector2Array([Vector2(89,39),Vector2(135,39),Vector2(135,64),Vector2(173,64)]),Color("#647897"),2)
			for i in 12:
				var x := 88.0+i*7
				var y := 48.0 if i<7 else 60.0
				var split := sin(age*4.0+i)*maxf(i-4,0.0)*1.9
				draw_rect(Rect2(x,roundf(y+split),4 if i%3==0 else 3,3),tint)
		2:
			for wheel in [-1,1]:
				for i in 14:
					var y := 31+i*3.7
					var x: float = 143.0 - 24.0*sin(i*0.16) + wheel*(3.0+i*0.55)
					draw_line(Vector2(x,y),Vector2(x-1.2,y+2.4),tint,3)
			draw_line(Vector2(119,74),Vector2(103,82),Color("#ead9ae"),2)
		3:
			var fist := PackedVector2Array([Vector2(0,9),Vector2(8,8),Vector2(8,2),Vector2(13,2),
				Vector2(15,0),Vector2(19,0),Vector2(20,3),Vector2(24,3),Vector2(25,6),Vector2(29,7),
				Vector2(28,18),Vector2(21,22),Vector2(5,21),Vector2(0,17)])
			for j in 2:
				var offset := Vector2(105+j*24+shake*j,44-j*5)
				draw_set_transform(offset)
				draw_colored_polygon(fist,Color(tint,0.46) if j==0 else tint)
				draw_polyline(PackedVector2Array([Vector2(8,14),Vector2(18,12),Vector2(20,9)]),Color("#5c4262"),2)
			draw_set_transform(Vector2.ZERO)
			draw_arc(Vector2(146,51),19,-0.8,0.8,10,Color("#e9d9ba"),2)
		4:
			var hub := Vector2(138,54)
			for radius in [16,28]:
				draw_arc(hub+Vector2(shake,0),radius,0.22,PI*1.52,41,Color(tint,0.63),1)
				draw_arc(hub-Vector2(shake,0),radius,PI*1.60,TAU,17,tint,1)
			draw_line(hub,hub+Vector2.from_angle(age*1.25-1.4)*30,tint,2)
			for i in 3:
				draw_rect(Rect2(122+i*9,47+i%2*9,3,2),Color("#f8d18f"))
			draw_line(Vector2(112,62),Vector2(164,62),Color(tint,0.40),1)
		5:
			for i in 6:
				var x := 101+i%3*17
				var y := 31.0+floorf(i/3.0)*17.0 + fmod(age*14+i*4.0,19.0)
				draw_rect(Rect2(x,y,15,13),tint)
				draw_line(Vector2(x,y),Vector2(x+13,y),Color("#fff0aa"),2)
				draw_line(Vector2(x+7,y+3),Vector2(x+7,y+9),Color("#a96949"),2)
				draw_line(Vector2(x+2,y+10),Vector2(x+13,y+10),Color("#a96949"),1)
		_:
			for i in 4:
				draw_arc(Vector2(95+shake*(i%2),51),12+i*7,i*1.6,i*1.6+3.4,24,tint,2)
	var band_y := 29+fmod(age*28,49)
	draw_rect(Rect2(30,band_y,51,1),Color(tint,0.70))
	draw_rect(Rect2(91,band_y+2,26,1),Color(tint,0.42))
