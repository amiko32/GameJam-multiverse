extends CharacterBody3D

signal attack_swept(attack: Node3D, before: float, after: float, game: Node3D)

const Art = preload("res://scripts/art.gd")
const Attack = preload("res://scripts/arcade_attack.gd")
const Motion = preload("res://scripts/arcade_motion.gd")
const ATTACK_INTERVAL := [3.05, 2.70, 2.40]
const WALK_SPEED := [2.60, 2.95, 3.25]
const GUEST_HEALTH := 72.0

enum Guest { BILL_RAINER, PIK_MAN, ALBER, RYUDO, BLAZE_KEATON, MARINO }

const MODELS := [
	preload("res://assets/arcade_enemies/beacon/model.tscn"),
	preload("res://assets/arcade_enemies/keywalker/model.tscn"),
	preload("res://assets/arcade_enemies/chicane/model.tscn"),
	preload("res://assets/arcade_enemies/braid/model.tscn"),
	preload("res://assets/arcade_enemies/swift/model.tscn"),
	preload("res://assets/arcade_enemies/rivet/model.tscn"),
]
const NAMES := ["Билл Райнер", "Пик-Ман", "Альбер", "Рюдо", "Блейз Кейтон", "Марино"]
const LINES := [
	"«Мой отряд остался на том берегу. Покажи переправу!»",
	"«Я за последней точкой свернул. А где мой лабиринт?»",
	"«До финиша был один поворот. Как я съехал в подвал?»",
	"«За этими воротами был мой зал. Пропусти».",
	"«Вышка, ответьте! Под крылом каменный пол».",
	"«Я за братом в трубу полез. Ты его здесь не видел?»",
]
const SIGNALS := [
	Color("#87b4ff"), Color("#d6ef79"), Color("#84cfaa"),
	Color("#edb456"), Color("#fa8b76"), Color("#dca8cd"),
]

var guest_slot := Guest.BILL_RAINER
var home := Vector3.ZERO
var health := GUEST_HEALTH
var max_health := GUEST_HEALTH
var tint := Color.WHITE
var clock := 0.0
var snare_time := 0.0
var aim := Vector3.FORWARD
var rig: Node3D
var completed_moves := 0
var last_impact := Vector3.ZERO
var activation_number := 0
var rescue_stage := 0
var maze_lure: Node3D
var frame_height := 0.0
var next_activation := 0.95
var active_attack: Node3D
var disarmed := false
var motion_effect: Node3D
var body_hitbox: CollisionShape3D
var original_box: Vector3
var original_center: Vector3
var original_mask := 0
var vehicle_pixels: Sprite3D
var vehicle_pose := Transform3D.IDENTITY
var vehicle_flip := false
var rig_pose := Transform3D.IDENTITY
var pilot_visible := true
var travelling_facing := 1.0
var animation := Motion.new()
var departure_age := -1.0
var attack_facing := 1.0

func configure(slot: int, room_center: Vector3, offset: Vector3) -> void:
	guest_slot = slot as Guest
	home = room_center
	position = home + offset

func display_name() -> String:
	return NAMES[guest_slot]

func label_position() -> Vector3:
	return rig.to_global(Vector3.UP * frame_height)

func _build() -> void:
	tint = SIGNALS[guest_slot]
	rig = MODELS[guest_slot].instantiate()
	var canvas: Vector2i = rig.get_meta("canvas_pixels")
	frame_height = canvas.y * float(rig.get_meta("metres_per_pixel"))
	# Face the fixed orthographic camera and leave the joint transforms untouched.
	rig.rotation.x = -atan2(14.0, 15.8)
	add_child(rig)
	var footprint := Art.ring(self, Vector3.UP * 0.035, 0.48, 0.045, Art.material(tint.darkened(0.27), 0.42))
	footprint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var width := 0.77 if guest_slot in [Guest.PIK_MAN, Guest.ALBER] else 0.62
	Art.collider(self, Vector3.UP * 0.64, Vector3(width, 1.28, width))
	_build()
	for child in get_children():
		if child is CollisionShape3D:
			body_hitbox = child
			break
	original_box = body_hitbox.shape.size
	original_center = body_hitbox.position
	rig_pose = rig.transform
	if guest_slot == Guest.ALBER:
		vehicle_pixels = rig.get_node("car/Pixels")
	elif guest_slot == Guest.BLAZE_KEATON:
		vehicle_pixels = rig.get_node("aircraft/Pixels")
	if vehicle_pixels:
		vehicle_pose = vehicle_pixels.transform
		vehicle_flip = vehicle_pixels.flip_h
	rig.add_child(animation)
	animation.setup(rig, guest_slot, vehicle_pixels)
	refresh_animation()

func refresh_animation() -> void:
	var attacking: bool = is_instance_valid(active_attack) and active_attack.is_active()
	var age := maxf(0, active_attack.elapsed) if attacking else -1.0
	var heading := aim.x
	if attacking:
		heading = attack_facing
		if guest_slot == Guest.BILL_RAINER and active_attack.final_phase:
			# Replay the firing pose for each shot of the returning sweep.
			if age >= 1.20:
				age = 0.81 + (age - 1.20)
			elif age >= 1.05:
				age = 0.67 + (age - 1.05)
	elif guest_slot in [Guest.PIK_MAN, Guest.ALBER, Guest.MARINO] and absf(velocity.x) > 0.1:
		heading = velocity.x
	animation.sample(clock, heading, velocity.length_squared() > 0.02, age, is_instance_valid(motion_effect), departure_age)

func advance_departure(delta: float) -> bool:
	departure_age = maxf(0.0, departure_age) + delta
	refresh_animation()
	return departure_age < Motion.DEPARTURE

func can_attack() -> bool:
	return not disarmed and health > 0 and collision_layer != 0 and not is_queued_for_deletion()

func parry_window_open() -> bool:
	return can_attack() and guest_slot == Guest.RYUDO and is_instance_valid(active_attack) and active_attack.parry_window_open()

func parry_current_strike() -> bool:
	if not parry_window_open():
		return false
	active_attack.cancel()
	refresh_animation()
	return true

func pressure_phase() -> int:
	return clampi(rescue_stage + 1, 1, 3)

func tick(delta: float, game: Node3D) -> void:
	if not can_attack():
		return
	var previous := clock
	clock += delta
	snare_time = maxf(0.0, snare_time - delta)
	var target: Node3D = maze_lure if is_instance_valid(maze_lure) else game.mage
	var toward := target.global_position - global_position
	toward.y = 0
	var heading := toward.normalized()
	if toward.length_squared() > 0.001:
		aim = heading
	if clock >= next_activation:
		var cadence: float = ATTACK_INTERVAL[pressure_phase()-1]
		var scheduled := next_activation + floorf((clock - next_activation) / cadence) * cadence
		next_activation = scheduled + cadence
		_launch(game, maxf(0.0, scheduled - previous))
	if is_instance_valid(active_attack) and active_attack.is_active():
		velocity = Vector3.ZERO
		refresh_animation()
		return
	if is_instance_valid(motion_effect):
		end_attack_motion(motion_effect)
	var pace: float = WALK_SPEED[pressure_phase()-1] * (0.36 if snare_time > 0 else 1.0)
	velocity = _steer(heading, toward.length()) * pace
	move_and_slide()
	position.x = clampf(position.x, home.x - 8.8, home.x + 8.8)
	position.z = clampf(position.z, home.z - 8.25, home.z + 8.25)
	refresh_animation()

func _steer(heading: Vector3, distance: float) -> Vector3:
	if distance < 1.05:
		return Vector3.ZERO
	if guest_slot == Guest.PIK_MAN:
		return Vector3(signf(heading.x), 0, 0) if absf(heading.x) > absf(heading.z) else Vector3(0, 0, signf(heading.z))
	if guest_slot == Guest.BILL_RAINER or guest_slot == Guest.BLAZE_KEATON:
		return heading * clampf((distance - 5.2) * 0.7, -1.0, 1.0)
	return heading

func _launch(game: Node3D, start_delay: float) -> void:
	if is_instance_valid(active_attack):
		active_attack.cancel()
	activation_number += 1
	attack_facing = aim.x
	active_attack = Attack.new()
	game.anchor.add_child(active_attack)
	active_attack.configure(self, game, start_delay)
	game.fields.append(active_attack)
	game.audio.arcade_attack(guest_slot)

func travel_width() -> float:
	match guest_slot:
		Guest.ALBER: return 2.38
		Guest.BLAZE_KEATON: return 1.45
		Guest.PIK_MAN: return 1.37
		_: return 1.04

func begin_attack_motion(effect: Node3D) -> void:
	if motion_effect == effect:
		return
	motion_effect = effect
	travelling_facing = 1.0
	original_mask = collision_mask
	# The caster may cross the player's footprint. Damage is decided by the
	# same swept track with a shared budget. Scenery remains solid throughout.
	collision_mask = 1
	if vehicle_pixels:
		var pilot := rig.get_node("torso") as Node3D
		pilot_visible = pilot.visible
		pilot.hide()
		var parked := vehicle_pixels.get_parent() as Node3D
		vehicle_pixels.position = Vector3(-parked.position.x, 0.58 - parked.position.y, vehicle_pose.origin.z)
	body_hitbox.shape.size = Vector3(travel_width(), 1.58, travel_width() * 0.76)
	body_hitbox.position = Vector3.UP * 0.79

func move_attack_body(point: Vector3) -> bool:
	var motion := Vector3(point.x - global_position.x, 0, point.z - global_position.z)
	if motion.length_squared() <= 0.000001:
		return true
	var obstruction := move_and_collide(motion, false, 0.002)
	return obstruction == null or global_position.distance_squared_to(Vector3(point.x, global_position.y, point.z)) < 0.0004

func pose_attack_motion(heading: Vector2, height: float, progress: float, powered: bool) -> void:
	rig.position = rig_pose.origin + Vector3.UP * height
	# A horizontal player shot remains able to reach both the shadow and the
	# lifted figure. The body itself stays on the floor trajectory.
	var tall := 1.58 + height
	body_hitbox.shape.size.y = tall
	body_hitbox.position.y = tall * 0.5
	if guest_slot == Guest.ALBER:
		if absf(heading.x) > 0.08:
			vehicle_pixels.flip_h = heading.x > 0
		vehicle_pixels.rotation.z = -0.15 * heading.y + 0.09 * sin(progress * TAU)
	elif guest_slot == Guest.BLAZE_KEATON and heading.length_squared() > 0.01:
		vehicle_pixels.rotation.z = atan2(-heading.x, -heading.y * 0.72)
	elif guest_slot == Guest.PIK_MAN or guest_slot == Guest.MARINO:
		if absf(heading.x) > 0.10:
			travelling_facing = signf(heading.x)
		var grow := 1.10 if guest_slot == Guest.PIK_MAN and powered else 1.0
		rig.basis = rig_pose.basis * Basis.from_scale(Vector3(travelling_facing, 1, 1) * grow)

func end_attack_motion(effect: Node3D) -> void:
	if motion_effect != effect or not is_instance_valid(rig):
		return
	motion_effect = null
	rig.transform = rig_pose
	if vehicle_pixels:
		vehicle_pixels.transform = vehicle_pose
		vehicle_pixels.flip_h = vehicle_flip
		rig.get_node("torso").visible = pilot_visible
	body_hitbox.shape.size = original_box
	body_hitbox.position = original_center
	# A separate recall can already have disabled all collisions on the guest.
	if collision_mask == 1:
		collision_mask = original_mask
	if not is_queued_for_deletion() and is_instance_valid(animation) and animation.is_inside_tree():
		refresh_animation()

func hurt(amount: float, _style: String, _game: Node3D) -> void:
	health = maxf(0.0, health - amount)
	animation.hurt(clock)
	refresh_animation()
	if health <= 0:
		disarm()

func snare(seconds: float) -> void:
	snare_time = maxf(snare_time, seconds)

func disarm() -> void:
	disarmed = true
	velocity = Vector3.ZERO
	if is_instance_valid(active_attack):
		active_attack.cancel()

func _exit_tree() -> void:
	disarm()
