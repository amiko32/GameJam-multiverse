extends Node3D

const Art = preload("res://scripts/art.gd")

var air := Environment.new()
var stucco := Art.material(Color("#a7957c"))
var paving := Art.material(Color("#7f8580"))
var asphalt := Art.material(Color("#464f54"))
var trim := Art.material(Color("#3e514f"), 0.0, 0.16)
var lamp_glass := Art.material(Color("#ffd294"), 0.8)
var upstairs_glass := Art.material(Color("#9baab0"), 0.3)
var sun: MeshInstance3D
var moon: MeshInstance3D
var stars := Node3D.new()
var entrance := Node3D.new()

func _ready() -> void:
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var ochre := Art.material(Color("#ac8050"))
	var ink := Art.material(Color("#343a3d"))
	var green := Art.material(Color("#254846"))
	# The existing arcade and its seven cabinets sit directly inside this shopfront.
	Art.box(self, Vector3(0, -0.28, 6), Vector3(91, 0.28, 21), paving)
	Art.box(self, Vector3(0, -0.46, 29), Vector3(91, 0.25, 31), asphalt)
	Art.box(self, Vector3(0, -0.15, 14.35), Vector3(91, 0.17, 0.21), stucco)
	for i in range(-6, 7):
		Art.box(self, Vector3(i * 6, -0.32, 24.9), Vector3(2.4, 0.024, 0.17), paving)
	for i in range(-4, 5):
		Art.box(self, Vector3(i * 2.5, -0.13, 10.4), Vector3(0.032, 0.02, 7.7), trim)

	Art.box(self, Vector3(0, 5.3, 1.15), Vector3(19.7, 0.36, 11.2), stucco)
	Art.box(self, Vector3(0, 5.53, 1.15), Vector3(19.9, 0.13, 11.4), trim)
	Art.box(self, Vector3(-9.40, 2.58, 1.0), Vector3(0.34, 5.24, 11.1), stucco)
	Art.box(self, Vector3(9.40, 2.58, 1.0), Vector3(0.34, 5.24, 11.1), stucco)
	Art.box(self, Vector3(0, 4.35, 6.25), Vector3(19.1, 1.60, 0.46), stucco)
	Art.box(self, Vector3(0, 4.28, 6.54), Vector3(15.8, 1.14, 0.16), green)
	Art.box(self, Vector3(0, 3.82, 6.66), Vector3(15.4, 0.07, 0.09), ochre)
	Art.box(self, Vector3(0, 4.75, 6.66), Vector3(15.4, 0.045, 0.09), ochre)
	var letters := Label3D.new()
	letters.text = "ЗАЛ   АВТОМАТОВ"
	letters.font_size = 88
	letters.pixel_size = 0.011
	letters.modulate = Color("#ffe5aa")
	letters.outline_size = 3
	letters.outline_modulate = green.albedo_color
	letters.position = Vector3(0, 4.29, 6.70)
	add_child(letters)
	for x: float in [-8.85, -5.75, -2.62, 0.58, 3.66, 6.05, 8.85]:
		Art.box(self, Vector3(x, 1.80, 6.23), Vector3(0.15, 3.6, 0.30), green)
	for bay: Vector2 in [Vector2(-2.59, 12.4), Vector2(7.47, 2.82)]:
		Art.box(self, Vector3(bay.x, 0.42, 6.25), Vector3(bay.y, 0.84, 0.35), green)
		Art.box(self, Vector3(bay.x, 0.87, 6.29), Vector3(bay.y, 0.10, 0.46), ochre)
	Art.box(self, Vector3(0, 3.22, 6.24), Vector3(18.2, 0.11, 0.23), green)
	Art.box(self, Vector3(4.85, 3.28, 6.32), Vector3(2.60, 0.18, 0.38), ochre)
	entrance.position = Vector3(6.0, 0, 6.18)
	add_child(entrance)
	for x in [0.0, -2.28]:
		Art.box(entrance, Vector3(x, 1.57, 0), Vector3(0.085, 3.15, 0.095), ochre)
	for y in [0.10, 1.06, 3.08]:
		Art.box(entrance, Vector3(-1.14, y, 0), Vector3(2.33, 0.115, 0.10), ochre)
	Art.box(entrance, Vector3(-1.92, 1.22, 0.11), Vector3(0.062, 0.51, 0.065), ink)

	for x: float in [-11.0, 10.9]:
		Art.cylinder(self, Vector3(x, 2.10, 11.1), 0.085, 0.13, 4.2, trim)
		Art.cylinder(self, Vector3(x, 4.30, 11.1), 0.13, 0.40, 0.23, trim)
		Art.cylinder(self, Vector3(x, 4.15, 11.1), 0.29, 0.19, 0.15, lamp_glass)
		Art.cylinder(self, Vector3(x, 0.15, 11.1), 0.21, 0.26, 0.46, ink)
	for x: float in [-7.45, -5.85]:
		Art.box(self, Vector3(x, 0.21, 7.33), Vector3(0.11, 0.42, 0.63), trim)
	for i in 3:
		Art.box(self, Vector3(-6.65, 0.47, 7.05 + i * 0.22), Vector3(2.62, 0.10, 0.17), ochre)

	for i in 7:
		var x := -33.0 + 10.4 * i
		var height := 4.4 + float((i * 7) % 5) * 0.87
		var at := Vector3(x, 0, -9.8 - float(i % 3) * 3.0)
		var brick := Art.material(Color("#746762") if i % 2 else Color("#837a70"))
		Art.box(self, at + Vector3.UP * height * 0.5, Vector3(9.9, height, 5.9), brick)
		Art.box(self, at + Vector3.UP * height, Vector3(10.15, 0.21, 6.1), trim)
		for column in 4:
			for row in 2:
				var wall := at + Vector3(-3.5 + column * 2.30, 1.60 + row * 2.0, 3.0)
				Art.box(self, wall, Vector3(0.98, 1.11, 0.08), ink)
				Art.box(self, wall + Vector3(0, 0, 0.065), Vector3(0.78, 0.90, 0.04), upstairs_glass if (row + column + i) % 3 != 0 else trim)
	# The shot from inside the entrance sees the opposite side of the road.
	for i in 5:
		var x := -26.0 + i * 13.0
		var h := 5.0 + float(i % 3) * 1.2
		Art.box(self, Vector3(x, h * 0.5, 34.3), Vector3(12.5, h, 5.1), stucco)
		Art.box(self, Vector3(x, h, 34.3), Vector3(12.75, 0.17, 5.3), green)
		for bay in 5:
			var at := Vector3(x - 4.6 + 2.3 * bay, 2.15, 31.69)
			Art.box(self, at, Vector3(1.45, 2.83, 0.11), trim)
			Art.box(self, at + Vector3.FORWARD * 0.08, Vector3(1.21, 2.54, 0.03), upstairs_glass)
	Art.box(self, Vector3(4.70, 5.91, -1.70), Vector3(1.4, 0.62, 0.81), trim)
	for n in 5:
		Art.box(self, Vector3(4.2 + n * 0.24, 5.89, -1.26), Vector3(0.1, 0.36, 0.045), ink)

	var sunlit := Art.material(Color("#ffe2a9"))
	var moonlit := Art.material(Color("#ebe9d6"))
	sunlit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moonlit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun = Art.orb(self, Vector3.ZERO, 1.37, sunlit, 20)
	moon = Art.orb(self, Vector3.ZERO, 0.98, moonlit, 18)
	add_child(stars)
	for i in 26:
		var x := -36.0 + fmod(i * 17.41, 72.0)
		var y := 10.8 + fmod(i * 3.76, 17.0)
		Art.box(stars, Vector3(x, y, -25.0), Vector3.ONE * (0.048 + 0.028 * (i % 3)), moonlit)
	set_time(0.40)

func set_time(day: float) -> void:
	var angle := day * TAU
	var level := sin(angle)
	var light := smoothstep(-0.31, 0.47, level)
	var dusk := 1.0 - smoothstep(0.04, 0.47, absf(level))
	air.background_color = Color("#121e38").lerp(Color("#91c9d3"), light).lerp(Color("#db9b78"), dusk * 0.76)
	air.ambient_light_color = Color("#6687ad").lerp(Color("#ffddb0"), light)
	air.ambient_light_energy = lerpf(0.27, 0.78, light)
	stucco.albedo_color = Color("#465163").lerp(Color("#c2b29a"), light)
	paving.albedo_color = Color("#434851").lerp(Color("#92988c"), light)
	asphalt.albedo_color = Color("#252e37").lerp(Color("#626e72"), light)
	upstairs_glass.albedo_color = Color("#e1a969").lerp(Color("#72888e"), light)
	upstairs_glass.emission = Color("#ffb873")
	upstairs_glass.emission_energy_multiplier = 0.60 * (1.0 - light)
	lamp_glass.emission_energy_multiplier = 0.85 * (1.0 - light)
	sun.position = Vector3(-21.0 * cos(angle), 4.0 + 11.5 * level, -23.0)
	moon.position = Vector3(21.0 * cos(angle), 4.0 - 11.5 * level, -23.0)
	sun.visible = level > -0.15
	moon.visible = level < 0.15
	stars.visible = light < 0.25
