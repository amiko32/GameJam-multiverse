extends Sprite3D

const FOLDERS := ["beacon", "keywalker", "chicane", "braid", "swift", "rivet"]
const WALK_FPS := [10, 11, 8, 8, 9, 12]
const IDLE_FPS := [5, 6, 4, 7, 5, 6]
const DEPARTURE := 0.64

# Entry times of the eight drawn poses. Releases match the tracks in arcade_attack.
const ACTION_KEYS := [
	[0.0, 0.25, 0.53, 0.59, 0.67, 0.73, 0.81, 0.91],
	[0.0, 0.25, 0.40, 0.52, 0.58, 0.62, 0.65, 0.68],
	[0.0, 0.10, 0.20, 0.32, 0.44, 0.56, 0.65, 0.73],
	[0.0, 0.12, 0.21, 0.46, 0.72, 0.80, 0.96, 1.12],
	[0.0, 0.05, 0.10, 0.15, 0.20, 0.25, 0.29, 0.32],
	[0.0, 0.15, 0.29, 0.39, 0.57, 0.76, 1.02, 1.15],
]

var slot: int
var vehicle: Sprite3D
var parked_atlas: Texture2D
var parked_rect: Rect2
var driving_atlas: Texture2D
var facing_left := false
var hurt_until := -1.0

static func body_atlas(guest: int) -> Texture2D:
	return load("res://assets/arcade_enemies/%s/motion.png" % FOLDERS[guest])

func setup(rig: Node3D, guest: int, parked: Sprite3D) -> void:
	slot = guest
	texture = body_atlas(slot)
	hframes = 8
	vframes = 5
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_size = rig.get_meta("metres_per_pixel")
	position = Vector3(0, (texture.get_height() / 10.0 - 2.0) * pixel_size, 0.024)
	for cutout in rig.get_node("torso").find_children("*", "Sprite3D", true, false):
		cutout.hide()
	vehicle = parked
	if vehicle:
		parked_atlas = vehicle.texture
		parked_rect = vehicle.region_rect
		driving_atlas = load("res://assets/arcade_enemies/%s/vehicle_motion.png" % FOLDERS[slot])

func hurt(clock: float) -> void:
	hurt_until = clock + 0.22

func sample(clock: float, heading_x: float, walking: bool, attack_age: float, travelling: bool, farewell: float) -> void:
	if absf(heading_x) > 0.10:
		facing_left = heading_x < 0.0
	flip_h = facing_left and not (travelling and slot in [1, 5])
	visible = not (vehicle and travelling)
	if vehicle:
		if travelling:
			vehicle.texture = driving_atlas
			var wheel := posmod(floori(attack_age * 14), 8)
			vehicle.region_rect = Rect2(Vector2(wheel * parked_rect.size.x, 0), parked_rect.size)
		elif vehicle.texture != parked_atlas:
			vehicle.texture = parked_atlas
			vehicle.region_rect = parked_rect
	if farewell >= 0:
		frame = 32 + mini(3, int(farewell * 4.0 / DEPARTURE))
	elif clock < hurt_until:
		frame = 24 + clampi(3 - floori((hurt_until - clock) / 0.055), 0, 3)
	elif attack_age >= 0:
		frame = 16 + _attack_frame(attack_age, travelling)
	elif walking:
		frame = 8 + posmod(floori(clock * WALK_FPS[slot]), 8)
	else:
		frame = posmod(floori(clock * IDLE_FPS[slot]), 4)

func _attack_frame(age: float, travelling: bool) -> int:
	if slot == 1 and travelling:
		return 2 + posmod(floori((age - 0.68) * 13), 6)
	for i in range(7, 0, -1):
		if age >= ACTION_KEYS[slot][i]:
			return i
	return 0
