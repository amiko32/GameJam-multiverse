extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
const SHEETS := [
	preload("res://assets/base_creatures/lantern_snail.png"),
	preload("res://assets/base_creatures/leafwing.png"),
	preload("res://assets/base_creatures/lantern_snail_fault.png"),
	preload("res://assets/base_creatures/leafwing_fault.png"),
]
const AIM_RADIUS := 0.54
const CORAL := Color("#ff845c")
const ICE := Color("#8ae4dc")
const CORRUPTION_DURATION := 0.75
const CALM_FRAMES := 4
const COMBAT_FRAMES := 8
const MORPH_FRAMES := 5
const CALM_FRAME_WIDTH := 56.0
const FAULT_FRAME_WIDTH := 128.0
enum Kind { LANTERN_SNAIL, LEAFWING, FAULT_SNAIL, FAULT_LEAFWING }
enum Action { ROAM, WINDUP, STRIKE, RECOVER, CORRUPTING }

var kind: int
var health := 28.0
var home := Vector3.ZERO
var clock := 0.0
var idle_offset := 0.0
var action := Action.ROAM
var remaining := 0.0
var direction := Vector3.RIGHT
var attack_origin := Vector3.ZERO
var reach := 0.0
var distance_travelled := 0.0
var already_hit := false
var hurt_flash := 0.0
var morph_from_frame := 0
var sprite := Sprite3D.new()
var guide: Node3D
var pulse: Node3D

func configure(species: int, world_position: Vector3) -> void:
	kind = species
	position = world_position
	home = world_position
	idle_offset = fposmod(home.x * 1.73 + home.z * 0.40, TAU)
	remaining = 0.75 + idle_offset * 0.17

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	_set_appearance()
	if kind >= Kind.FAULT_SNAIL:
		_arm()
	var shadow := Art.cylinder(self,Vector3.UP * 0.024,0.37,0.37,0.015,Art.material(Color(0.08,0.10,0.14,0.42),0,0,true),12)
	shadow.scale.z = 0.58
	_pose()

func _set_appearance() -> void:
	sprite.frame = 0
	sprite.texture = SHEETS[kind]
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.hframes = CALM_FRAMES
	sprite.pixel_size = 0.026 if kind % 2 == 0 else 0.029
	if kind >= Kind.FAULT_SNAIL:
		sprite.hframes = COMBAT_FRAMES + CALM_FRAMES * MORPH_FRAMES
		sprite.pixel_size *= CALM_FRAME_WIDTH / FAULT_FRAME_WIDTH

func corrupt(immediate := false) -> void:
	if health <= 0 or (kind >= Kind.FAULT_SNAIL and action != Action.CORRUPTING):
		return
	if kind < Kind.FAULT_SNAIL:
		morph_from_frame = sprite.frame
		kind += 2
		action = Action.CORRUPTING
		remaining = CORRUPTION_DURATION
		_set_appearance()
	if immediate:
		_arm()
	_pose()

func _arm() -> void:
	action = Action.ROAM
	remaining = 0.75 + idle_offset * 0.17
	collision_layer = 4
	var height := 1.74 if kind == Kind.FAULT_LEAFWING else 1.27
	Art.collider(self, Vector3.UP * height * 0.5, Vector3(0.94, height, 0.78))
	_make_attack_art()

func is_hostile() -> bool:
	return health > 0 and kind >= Kind.FAULT_SNAIL and action != Action.CORRUPTING

func _make_attack_art() -> void:
	guide = Node3D.new()
	add_child(guide)
	guide.top_level = true
	var warning := Art.material(Color(CORAL, 0.65), 0, 0, true)
	var light := Art.material(Color("#ffe6a8"), 0.9)
	var ticks := 3 if kind == Kind.FAULT_SNAIL else 7
	for i in ticks:
		var z := -(float(i) + 0.54) / ticks
		Art.box(guide,Vector3(0,0.015,z),Vector3(0.15 if kind==Kind.FAULT_SNAIL else 0.09,0.022,0.66/ticks),warning)
	for side in [-1,1]:
		Art.box(guide,Vector3(side*0.17,0.023,-0.98),Vector3(0.21,0.032,0.027),light)
	guide.hide()
	if kind == Kind.FAULT_LEAFWING:
		pulse = Node3D.new()
		add_child(pulse)
		pulse.top_level = true
		var core := Art.material(Color("#ffe6a8"),1.2)
		var border := Art.material(CORAL,0.7)
		Art.box(pulse,Vector3.ZERO,Vector3(0.33,0.22,0.32),border)
		Art.box(pulse,Vector3.ZERO,Vector3(0.16,0.25,0.42),core)
		pulse.hide()

func aim_point() -> Vector3:
	return global_position + Vector3.UP * sprite.position.y

func tick(delta: float, game: Node3D) -> void:
	if health <= 0.0 or not visible:
		return
	clock += delta
	hurt_flash = maxf(0, hurt_flash - delta)
	if kind < Kind.FAULT_SNAIL:
		_wander(delta)
	elif action == Action.CORRUPTING:
		remaining -= delta
		if remaining <= 0.00001:
			_arm()
	else:
		_fight(delta,game)
	_pose()

func _wander(delta: float) -> void:
	var t := clock * 0.48 + idle_offset
	var goal := home + Vector3(sin(t)*0.88,0,cos(t*1.45)*0.39)
	var offset := goal - global_position
	offset.y = 0.0
	var pace := 0.89 if kind == Kind.LEAFWING else 0.61
	var motion := offset.limit_length(pace * delta)
	if absf(motion.x) > 0.002:
		sprite.flip_h = motion.x < 0.0
	_slide(motion)

func _slide(motion: Vector3) -> void:
	if motion.length_squared() < 0.000001:
		return
	var hit := move_and_collide(motion)
	if hit:
		var tangent := hit.get_remainder().slide(hit.get_normal())
		if tangent.length_squared() > 0.000001:
			move_and_collide(tangent)

func _fight(delta: float,game: Node3D) -> void:
	var target: Vector3 = game.mage.global_position
	var offset := target - global_position
	offset.y = 0.0
	remaining -= delta
	match action:
		Action.ROAM:
			var distance := offset.length()
			var close_enough := 4.65 if kind==Kind.FAULT_SNAIL else 8.5
			var heading := offset.normalized()
			if absf(heading.x)>0.12:
				sprite.flip_h = heading.x<0
			if remaining<=0 and distance<=close_enough and distance<=_clear_length(heading,distance)+0.05:
				_prepare_strike(heading,game)
				return
			if kind==Kind.FAULT_SNAIL or distance>6.4:
				_slide(heading*delta*(2.10 if kind==Kind.FAULT_SNAIL else 1.35))
			elif distance<3.35:
				_slide(-heading*delta*1.45)
		Action.WINDUP:
			if remaining<=0:
				guide.hide()
				action = Action.STRIKE
				distance_travelled = 0
				already_hit = false
				if kind==Kind.FAULT_LEAFWING:
					pulse.global_position = attack_origin + Vector3.UP * 0.68
					pulse.show()
					game.spark(aim_point(),ICE,0.52)
		Action.STRIKE:
			_advance_strike(delta,game)
		Action.RECOVER:
			if remaining<=0:
				action = Action.ROAM
				remaining = 0.72 + idle_offset * 0.08

func _clear_length(heading: Vector3, length: float) -> float:
	if heading.is_zero_approx() or length<=0.0:
		return 0.0
	var from := global_position + Vector3.UP * 0.68
	var end := from + heading * length
	var query := PhysicsRayQueryParameters3D.create(from,end,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return length if hit.is_empty() else from.distance_to(hit.position)

func _prepare_strike(heading: Vector3,game: Node3D) -> void:
	direction = Vector3.RIGHT if heading.is_zero_approx() else heading
	attack_origin = global_position
	reach = _clear_length(direction,5.25 if kind==Kind.FAULT_SNAIL else 10.0)
	action = Action.WINDUP
	remaining = 0.76 if kind==Kind.FAULT_SNAIL else 0.95
	guide.global_transform = Transform3D(Basis.looking_at(direction,Vector3.UP),attack_origin + Vector3.UP*0.066)
	guide.scale.z = maxf(0.01, reach)
	guide.show()
	game.wave(global_position,0.64 if kind==Kind.FAULT_SNAIL else 0.9,CORAL,0.28)

func _advance_strike(delta: float,game: Node3D) -> void:
	var before := attack_origin + direction * distance_travelled
	var distance := minf(reach-distance_travelled, delta*(9.1 if kind==Kind.FAULT_SNAIL else 11.3))
	var collided := false
	if kind==Kind.FAULT_SNAIL and distance>0:
		var hit := move_and_collide(direction*distance)
		if hit:
			distance = hit.get_travel().length()
			collided = true
	elif kind==Kind.FAULT_LEAFWING and distance>0:
		var origin := before + Vector3.UP * 0.68
		var ray := PhysicsRayQueryParameters3D.create(origin,origin+direction*distance,1)
		var wall := get_world_3d().direct_space_state.intersect_ray(ray)
		if not wall.is_empty():
			distance = origin.distance_to(wall.position)
			collided = true
	distance_travelled += distance
	var after := attack_origin + direction * distance_travelled
	if kind==Kind.FAULT_LEAFWING:
		pulse.global_position = after + Vector3.UP * 0.68
	var near := before if before.is_equal_approx(after) else Geometry3D.get_closest_point_to_segment(game.mage.global_position,before,after)
	var radius := 0.72 if kind==Kind.FAULT_SNAIL else 0.51
	if not already_hit and near.distance_to(game.mage.global_position)<=radius:
		var visible_contact := near.is_equal_approx(game.mage.global_position)
		if not visible_contact:
			var query := PhysicsRayQueryParameters3D.create(near+Vector3.UP*0.68,game.mage.global_position+Vector3.UP*0.68,1)
			visible_contact = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
		if visible_contact:
			already_hit = true
			game.hurt_mage(10.0 if kind==Kind.FAULT_SNAIL else 9.0)
	if collided or distance_travelled>=reach-0.002 or (kind==Kind.FAULT_LEAFWING and already_hit):
		action = Action.RECOVER
		remaining = 1.18
		if kind==Kind.FAULT_LEAFWING:
			game.spark(pulse.global_position,CORAL,0.40)
			pulse.hide()

func _pose() -> void:
	var age := clock+idle_offset
	var frame_index := posmod(floori(age*4.5),4)
	var height := 0.45 if kind % 2 == 0 else 0.97
	if kind % 2 != 0:
		height += 0.11*sin(age*3.65)
	sprite.position.x = 0.0
	sprite.scale = Vector3.ONE
	if action == Action.CORRUPTING:
		var ratio := clampf(1.0-remaining/CORRUPTION_DURATION,0,1)
		var step := mini(MORPH_FRAMES - 1, floori(ratio * MORPH_FRAMES))
		frame_index = COMBAT_FRAMES + morph_from_frame * MORPH_FRAMES + step
		# Only the painted frame slips. Feet and hit origin remain in world space.
		sprite.position.x = sin(floorf(ratio*9.0)*2.0) * sin(ratio*PI) * 0.105
	elif action == Action.WINDUP:
		frame_index = 4 if remaining > 0.34 else 5
		height += -0.12 if kind==Kind.FAULT_SNAIL else 0.10
		if kind==Kind.FAULT_SNAIL:
			sprite.scale = Vector3(1.06,0.86,1)
	elif action == Action.STRIKE:
		frame_index = 6+posmod(floori(age*15),2)
		if kind==Kind.FAULT_SNAIL:
			sprite.scale = Vector3(1.16,0.92,1)
	sprite.frame = frame_index
	sprite.position.y = height
	sprite.modulate = Color("#ffbbaa") if hurt_flash>0 else Color.WHITE

func hurt(amount: float, _style: String, game: Node3D) -> void:
	if not is_hostile() or amount<=0:
		return
	health = maxf(0,health-amount)
	hurt_flash = 0.19
	game.spark(aim_point(),CORAL,0.57)
	if health<=0:
		collision_layer = 0
		guide.hide()
		if kind==Kind.FAULT_LEAFWING:
			pulse.hide()
		game.wave(global_position,0.82,ICE,0.28)
		hide()
