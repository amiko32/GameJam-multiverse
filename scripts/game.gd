extends Node3D

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/codex_data.gd")
const Dungeon = preload("res://scripts/dungeon.gd")
const BasePrologue = preload("res://scripts/base_prologue.gd")
const BaseCreature = preload("res://scripts/base_creature.gd")
const Grunt = preload("res://scripts/arcade_grunt.gd")
const ArcadePatrol = preload("res://scripts/arcade_patrol.gd")
const Mage = preload("res://scripts/mage.gd")
const ArcadeEnemy = preload("res://scripts/arcade_enemy.gd")
const ArcadeTrial = preload("res://scripts/arcade_trial.gd")
const BastionMaze = preload("res://scripts/trial_bastion_maze.gd")
const RoadDojo = preload("res://scripts/trial_road_dojo.gd")
const AirPipe = preload("res://scripts/trial_air_pipe.gd")
const TRIALS := [BastionMaze, BastionMaze, RoadDojo, RoadDojo, AirPipe, AirPipe]
const Spell = preload("res://scripts/spell.gd")
const HUD = preload("res://scripts/hud.gd")
const Sound = preload("res://scripts/sound.gd")
const Cinema = preload("res://scripts/cinema.gd")
const Story = preload("res://scripts/story.gd")
const STRIKE := Color("#80f2df")
const FIRST_SPAWN := Vector3(0, 0, 7.45)
const BASE_CENTER := Vector3(0, 0, 88)
const BASE_SPAWN := Vector3(0, 0, 6)
enum Mode { TITLE, PLAY, PAUSE, REBIRTH, END, CINEMA, BUILD, GUIDE }

var guide_return := Mode.PLAY
var mode := Mode.TITLE
var arcade_returned: Array[bool] = [false, false, false, false, false, false]
var arcade_trials: Dictionary[ArcadeEnemy, ArcadeTrial] = {}
var departing_guests: Array[ArcadeEnemy] = []
var fault_guest_slot := -1
var fault_position := Vector3.ZERO
var fatal_hit: ArcadeEnemy
var story := Story.new()
var film_set := Cinema.new()
var after_cinema := Mode.PLAY
var dungeon: Node3D
var base_level: BasePrologue
var base_creatures: Array[BaseCreature] = []
var patrol: ArcadePatrol
var patrol_rosters := ArcadePatrol.draw_rosters()
var base_active: bool:
	get: return is_instance_valid(base_level)
var mage: CharacterBody3D
var boss: ArcadeEnemy
var enemies: Array[CharacterBody3D] = []
var camera: Camera3D
var hud: Control
var audio: Node
var bolts: Array[Node3D] = []
var fields: Array[Node3D] = []
var anchor: Node3D
var room := 0
var returns := 0
var revive_time := 0.0
var message := ""
var message_time := 0.0
var checkpoint := FIRST_SPAWN
var camera_focus := FIRST_SPAWN
var shake := 0.0
var dash_trail_time := 0.0
var previous_aim := Vector3.FORWARD
var room_cleared := false

func _ready() -> void:
	_bindings()
	_lighting()
	dungeon = Dungeon.new()
	add_child(dungeon)
	mage = Mage.new()
	mage.position = FIRST_SPAWN
	add_child(mage)
	anchor = Node3D.new()
	add_child(anchor)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.8
	camera.far = 85.0
	add_child(camera)
	camera.make_current()
	add_child(film_set)
	_move_camera(1.0)
	audio = Sound.new()
	add_child(audio)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud = HUD.new()
	hud.game = self
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if mode == Mode.CINEMA:
		story.age += delta
		if story.age >= story.duration():
			primary_action()
	elif mode == Mode.END:
		story.age += delta
	message_time = maxf(0.0, message_time - delta)
	shake = move_toward(shake, 0.0, delta * 1.4)
	_move_camera(delta)
	hud.queue_redraw()

func _physics_process(delta: float) -> void:
	if mode != Mode.PLAY:
		if mode != Mode.CINEMA:
			mage.idle(delta, mode == Mode.TITLE)
		if mode == Mode.REBIRTH:
			revive_time -= delta
			if revive_time <= 0.0:
				_restart_room()
		return
	if not base_active:
		dungeon.advance_stage(delta)
	for i in range(departing_guests.size() - 1, -1, -1):
		if not departing_guests[i].advance_departure(delta):
			departing_guests[i].queue_free()
			departing_guests.remove_at(i)
			_finish_rescue()
			if mode != Mode.PLAY:
				return
	var move := Input.get_vector("left", "right", "up", "down")
	var aim := _aim_at_cursor(get_viewport().get_mouse_position())
	mage.move(delta, move, aim)
	mage.aim_ring.visible = true
	mage.aim_ring.global_position = Vector3(aim.x, 0.055, aim.z)
	if Input.is_action_just_pressed("dash") and mage.start_dash(move):
		dash_trail_time = 0.0
		audio.play("dash")
	if mage.dash_time > 0:
		dash_trail_time -= delta
		if dash_trail_time <= 0:
			dash_trail_time = 0.045
			spark(mage.position + Vector3.UP * 0.38, STRIKE, 0.59)
	for guest: ArcadeEnemy in arcade_trials.keys():
		var trial := arcade_trials[guest]
		trial.tick(delta, self)
		if trial.solved:
			_return_arcade_guest(guest)
	if Input.is_action_pressed("cast") and mage.cast_wait <= 0:
		_cast()
	if Input.is_action_just_pressed("seal") and mage.seal_wait <= 0:
		_seal()
	if Input.is_action_just_pressed("interact"):
		_interact()
	for creature in base_creatures:
		if mage.health > 0.0:
			creature.tick(delta, self)
	if is_instance_valid(patrol):
		patrol.tick(delta,self)
	if room_cleared and room + 1 < Data.ROOMS.size() and mage.position.z < Data.center(room + 1).z + 7.65:
		_enter(room + 1)
	if is_instance_valid(boss) and boss.health > 0:
		var next_stage := arcade_trials[boss].stage
		if next_stage != boss.rescue_stage:
			boss.rescue_stage = next_stage
			wave(boss.global_position, 1.6 + 0.22 * next_stage, boss.tint, 0.46)
			audio.play("prism")
		boss.tick(delta, self)
	_advance(delta)
	if is_instance_valid(fatal_hit):
		_cabinet_fault(fatal_hit)
	elif mage.health <= 0.0:
		_rebirth()
	elif base_active:
		base_level.tick(delta, self)
	elif is_instance_valid(patrol) and patrol.guards.is_empty():
		_clear_patrol()

func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.CINEMA:
		if event.is_action_pressed("pause"):
			_finish_cutscene()
		elif event.is_action_pressed("accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			primary_action()
		return
	if event.is_action_pressed("guide"):
		if mode in [Mode.PLAY, Mode.PAUSE]:
			guide_return = mode
			mode = Mode.GUIDE
		elif mode == Mode.GUIDE:
			mode = guide_return
		return
	if mode == Mode.GUIDE:
		if event.is_action_pressed("pause") or event.is_action_pressed("accept"):
			mode = guide_return
		return
	if event.is_action_pressed("build"):
		if mode == Mode.PLAY:
			mode = Mode.BUILD
		elif mode == Mode.BUILD:
			mode = Mode.PLAY
		return
	if event.is_action_pressed("pause"):
		match mode:
			Mode.PLAY:
				mode = Mode.PAUSE
			Mode.PAUSE, Mode.BUILD: mode = Mode.PLAY
		return
	if event.is_action_pressed("accept"):
		primary_action()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hud.click(event.position)

func primary_action() -> void:
	match mode:
		Mode.TITLE:
			_prepare_base()
			_cutscene(&"interference")
		Mode.CINEMA:
			if story.next():
				film_set.cue_played = false
				film_set.sample(self)
			else:
				_finish_cutscene()
		Mode.PAUSE, Mode.BUILD:
			mode = Mode.PLAY
		Mode.END:
			get_tree().reload_current_scene()

func _cutscene(id: StringName, afterwards := Mode.PLAY) -> void:
	story.fault_guest_slot = fault_guest_slot
	story.begin(id)
	after_cinema = afterwards
	mode = Mode.CINEMA
	film_set.cue_played = false
	film_set.sample(self)
	audio.play("signal")

func _finish_cutscene() -> void:
	film_set.stop()
	mode = after_cinema
	mage.rig.rotation.z = 0.0
	camera.environment = null
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	if mode == Mode.END:
		story.index = story.beats.size() - 1
		story.age = story.duration()
	elif story.id == &"cabinet_repair":
		_restart_room()
		notice("Ямага вернул питание. %s — с начала." % Data.ROOMS[room].name, 4.5)
	elif story.id == &"interference":
		base_level.start(self)
		mage.aim_ring.hide()
	_move_camera(1.0)

func return_to_title() -> void:
	if mode == Mode.PAUSE:
		get_tree().reload_current_scene()

func _interact() -> void:
	if room != 0 or is_instance_valid(fatal_hit) or not arcade_trials.has(boss):
		return
	var trial := arcade_trials[boss]
	if trial.interact(self) and trial.solved:
		_return_arcade_guest(boss)

func _enter(next: int) -> void:
	audio.level_music(next)
	if base_active:
		_clear_base_creatures()
		base_level.hide()
		base_level.queue_free()
		base_level = null
		dungeon.show()
	room = next
	checkpoint = Data.center(room) + FIRST_SPAWN
	dungeon.set_gate(room, false)
	_restart_room()
	message_time = 0.0

func _restart_room() -> void:
	_clear_combat()
	_clear_enemies()
	_clear_patrol()
	fatal_hit = null
	fault_guest_slot = -1
	room_cleared = false
	mage.position = checkpoint
	mage.restore()
	mage.rig.visible = true
	camera_focus = checkpoint
	mode = Mode.PLAY
	if base_active:
		_clear_base_creatures()
		base_level.restart_combat(self)
		return
	dungeon.set_gate(room + 1, false)
	dungeon.enter_stage(room)
	_start_boss()
	patrol = ArcadePatrol.new()
	add_child(patrol)
	patrol.setup(room,patrol_rosters[room])

func _clear_patrol() -> void:
	if is_instance_valid(patrol):
		patrol.hide()
		patrol.queue_free()
		patrol = null

func _start_boss() -> void:
	var layout: Dictionary = Data.ROOMS[room]
	spawn_arcade_enemy(layout.guest, layout.spawn)

func _prepare_base() -> void:
	room = -1
	base_level = BasePrologue.new()
	base_level.position = BASE_CENTER
	add_child(base_level)
	dungeon.hide()
	checkpoint = base_level.to_global(BASE_SPAWN)
	mage.global_position = checkpoint
	mage.restore()
	camera_focus = checkpoint

func spawn_base_creature(kind: int, at: Vector3) -> BaseCreature:
	var creature := BaseCreature.new()
	creature.configure(kind, at)
	add_child(creature)
	base_creatures.append(creature)
	return creature

func _clear_base_creatures() -> void:
	for creature in base_creatures:
		creature.collision_layer = 0
		creature.collision_mask = 0
		creature.hide()
		creature.queue_free()
	base_creatures.clear()

func finish_base() -> void:
	if base_active and base_level.phase == BasePrologue.Phase.OPEN and mode == Mode.PLAY:
		_enter(0)
		hud.entry_fade = 0.32
		_move_camera(1.0)

func spawn_arcade_enemy(slot: int, offset: Vector3) -> void:
	if slot < 0 or slot >= arcade_returned.size() or arcade_returned[slot]:
		return
	for existing in enemies:
		if existing is ArcadeEnemy and existing.guest_slot == slot:
			return
	var guest := ArcadeEnemy.new()
	boss = guest
	guest.configure(slot, Data.center(room), offset)
	add_child(guest)
	enemies.append(guest)
	var trial: ArcadeTrial = TRIALS[slot].new()
	add_child(trial)
	trial.setup(guest, Data.center(room))
	arcade_trials[guest] = trial
	wave(guest.position, 1.13, guest.tint, 0.53)

func hit_trial_relay(start: Vector3, end: Vector3, charged := false) -> bool:
	if room != 0 or is_instance_valid(fatal_hit):
		return false
	for guest: ArcadeEnemy in arcade_trials.keys():
		var trial := arcade_trials[guest]
		if trial.on_bolt(start, end, self, charged):
			if trial.solved:
				_return_arcade_guest(guest)
			return true
	return false

func _return_arcade_guest(guest: ArcadeEnemy) -> void:
	if is_instance_valid(fatal_hit) or not arcade_trials.has(guest) or not arcade_trials[guest].solved:
		return
	_clear_patrol()
	arcade_trials[guest].finish_effect(self)
	arcade_trials[guest].queue_free()
	arcade_trials.erase(guest)
	arcade_returned[guest.guest_slot] = true
	enemies.erase(guest)
	boss = null
	guest.disarm()
	guest.collision_layer = 0
	guest.collision_mask = 0
	var at := guest.position
	wave(at, 1.70, guest.tint, 0.42)
	beam(at + Vector3.UP * 0.30, at + Vector3.UP * 2.55, guest.tint, 0.12, 0.50)
	guest.departure_age = 0.0
	guest.refresh_animation()
	departing_guests.append(guest)
	audio.play("signal")
	notice(ArcadeTrial.HOME_MESSAGES[guest.guest_slot], 3.8)

func _finish_rescue() -> void:
	room_cleared = true
	_clear_combat()
	audio.play("clear")
	if room == Data.ROOMS.size() - 1:
		_cutscene(&"outro", Mode.END)
	else:
		dungeon.set_gate(room + 1, true)

func _rebirth() -> void:
	mode = Mode.REBIRTH
	returns += 1
	revive_time = 1.25
	mage.rig.visible = false
	_clear_combat()
	wave(mage.position, 3.35, STRIKE, 0.75)
	audio.play("rewind")

func _cast() -> void:
	mage.cast_wait = mage.cast_recharge()
	mage.strike_time = 0.15
	_fire(mage.muzzle(), mage.facing, mage.bolt_damage(), 19.5, true, STRIKE, 0)
	audio.play("cast")

func _seal() -> void:
	mage.seal_wait = mage.seal_recharge()
	var radius := 3.45
	wave(mage.position, radius, STRIKE, 0.48)
	if base_active:
		for creature: BaseCreature in base_creatures.duplicate():
			if creature.is_hostile() and creature.global_position.distance_to(mage.global_position) <= radius + 0.45:
				hurt_enemy(creature, 29.0, "seal")
	elif is_instance_valid(patrol):
		for actor: Grunt in patrol.guards.duplicate():
			if actor.global_position.distance_to(mage.global_position) <= radius + 0.45:
				hurt_enemy(actor,29.0,"seal")
	if room == 0 and arcade_trials.has(boss) and arcade_trials[boss].on_seal(mage.position, self):
		if arcade_trials[boss].solved:
			_return_arcade_guest(boss)
	elif is_instance_valid(boss) and boss.position.distance_to(mage.position) <= radius + 0.45:
		hurt_enemy(boss, 29.0, "seal")
	audio.play("seal")

func _clip_to_wall(start: Vector3, end: Vector3) -> Vector3:
	if start.distance_squared_to(end) < 0.001:
		return start
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return end if hit.is_empty() else hit.position

func hurt_enemy(target: CharacterBody3D, amount: float, tag: String) -> void:
	if mode != Mode.PLAY or is_instance_valid(fatal_hit):
		return
	if target is Grunt and is_instance_valid(patrol):
		patrol.hit(target,amount,tag,self)
		return
	if base_active and target is BaseCreature and target.is_hostile() and base_creatures.has(target):
		target.hurt(amount, tag, self)
		audio.play("impact")
		if target.health <= 0:
			target.collision_layer = 0
			base_creatures.erase(target)
			target.queue_free()
		return
	if not is_instance_valid(boss) or target != boss or boss.health <= 0:
		return
	var before := boss.health
	boss.hurt(amount, tag, self)
	audio.play("impact")
	if boss.health <= 0:
		fatal_hit = boss
	elif before > boss.max_health * 0.5 and boss.health <= boss.max_health * 0.5:
		notice("По стеклу автомата пошла трещина.", 2.4)

func _cabinet_fault(target: ArcadeEnemy) -> void:
	fault_position = target.global_position
	fault_guest_slot = target.guest_slot
	fatal_hit = target
	for guest: ArcadeEnemy in arcade_trials:
		guest.disarm()
	_clear_combat()
	spark(fault_position + Vector3.UP, Color("#ffc575"), 2.1)
	wave(fault_position, 2.6, Color("#f2be76"), 0.34)
	_cutscene(&"cabinet_repair")

func _clear_enemies() -> void:
	for guest in departing_guests:
		guest.queue_free()
	departing_guests.clear()
	for trial: ArcadeTrial in arcade_trials.values():
		trial.queue_free()
	arcade_trials.clear()
	for enemy in enemies:
		enemy.collision_layer = 0
		enemy.queue_free()
	enemies.clear()
	boss = null

func hurt_mage(amount: float) -> void:
	if mode != Mode.PLAY or is_instance_valid(fatal_hit):
		return
	if mage.take_hit(amount):
		spark(mage.position + Vector3.UP * 0.74, Color("#ff7868"), 0.98)
		hud.damage_flash = 0.36
		audio.play("hit")
		shake = 0.23

func notice(value: String, seconds: float) -> void:
	message = value
	message_time = seconds

func _fire(at: Vector3, direction: Vector3, damage: float, speed: float, friendly: bool, tint: Color, bounces: int) -> void:
	var shot := Spell.new()
	if room == 0 and friendly and arcade_trials.has(boss):
		shot.charged = arcade_trials[boss].charges_bolt(mage.global_position)
	shot.setup(at, direction, damage, speed, friendly, Color("#ffd585") if shot.charged else tint, bounces)
	anchor.add_child(shot)
	bolts.append(shot)

func _advance(delta: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		if not bolts[i].advance(delta, self):
			bolts[i].queue_free()
			bolts.remove_at(i)
	for i in range(fields.size() - 1, -1, -1):
		if not fields[i].advance(delta, self):
			fields[i].queue_free()
			fields.remove_at(i)

func _clear_combat() -> void:
	for projectile in bolts:
		projectile.queue_free()
	for field in fields:
		field.queue_free()
	bolts.clear()
	fields.clear()

func spark(at: Vector3, tint: Color, scale_to: float) -> void:
	var m := Art.material(Color(tint, 0.88), 0, 0, true)
	var p := Art.crystal(anchor, at, 0.25, 0.70, m, 4)
	p.rotation.z = 0.58
	p.scale = Vector3.ONE * scale_to
	var tween := p.create_tween().set_parallel(true)
	tween.tween_property(p, "position:y", at.y + 0.34, 0.23)
	tween.tween_property(p, "scale", Vector3.ONE * 0.02, 0.26)
	tween.tween_property(m, "albedo_color:a", 0.0, 0.26)
	tween.chain().tween_callback(p.queue_free)

func wave(at: Vector3, radius: float, tint: Color, time: float) -> void:
	var m := Art.material(Color(tint, 0.95), 0, 0, true)
	var pulse := Art.ring(anchor, Vector3(at.x, 0.09, at.z), 1.0, 0.115, m)
	pulse.scale = Vector3(0.33, 1, 0.33)
	var tween := pulse.create_tween().set_parallel(true)
	tween.tween_property(pulse, "scale", Vector3(radius, 1, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(m, "albedo_color:a", 0.0, time)
	tween.chain().tween_callback(pulse.queue_free)

func beam(start: Vector3, end: Vector3, tint: Color, width: float, time: float) -> void:
	if start.distance_squared_to(end) < 0.015:
		return
	var m := Art.material(Color(tint, 0.88), 0, 0, true)
	var line := Art.strut(anchor, start, end, width, m)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := line.create_tween().set_parallel(true)
	tween.tween_property(m, "albedo_color:a", 0.0, time)
	tween.tween_property(line, "scale", Vector3(0.14, 0.14, 1.0), time)
	tween.chain().tween_callback(line.queue_free)

func _aim_at_cursor(mouse: Vector2) -> Vector3:
	var start := camera.project_ray_origin(mouse)
	var heading := camera.project_ray_normal(mouse)
	var point: Variant = Plane(Vector3.UP, 0.0).intersects_ray(start, heading)
	if point is Vector3:
		previous_aim = point
	var targets := PackedVector3Array()
	var radius := BaseCreature.AIM_RADIUS
	if base_active:
		for creature in base_creatures:
			if creature.is_hostile():
				targets.append(creature.aim_point())
	elif is_instance_valid(patrol):
		radius = Grunt.AIM_RADIUS
		for actor in patrol.guards:
			targets.append(actor.aim_point())
	if room == 0 and is_instance_valid(boss) and arcade_trials.has(boss):
		targets.append_array(arcade_trials[boss].shot_targets())
		radius = BastionMaze.TARGET_RADIUS
	# A click on a raised sprite and its projection on the floor have different bearings.
	var best_distance_squared := radius * radius
	for target in targets:
		var depth := (target-start).dot(heading)
		if depth <= 0:
			continue
		var distance_squared := target.distance_squared_to(start+heading*depth)
		if distance_squared < best_distance_squared:
			best_distance_squared = distance_squared
			previous_aim = target
	return previous_aim

func _move_camera(delta: float) -> void:
	if mode == Mode.CINEMA or mode == Mode.END:
		film_set.sample(self)
		return
	var focus: Vector3 = mage.position
	focus.x *= 0.45
	focus.z -= 2.1
	var zoom := 16.8
	var drift := 0.0
	if base_active:
		focus = base_level.camera_target(mage.global_position)
	elif is_instance_valid(boss):
		# Keep both sides of a live arena in view when the mage approaches an edge.
		var middle := Data.center(room)
		var offset := mage.position - middle
		focus = middle + Vector3(offset.x * 0.25, 0, offset.z * 0.28 - 0.65)
	if mode == Mode.TITLE:
		focus = Vector3(-2.25, 0, 0.55)
		zoom = 15.9
	camera_focus = camera_focus.lerp(focus, 1.0 - exp(-7.8 * delta))
	camera.size = lerpf(camera.size, zoom, 1.0 - exp(-5.0 * delta))
	var t := Time.get_ticks_msec() * 0.041
	camera.position = camera_focus + Vector3(drift + shake * sin(t) * 0.50, 14.0, 15.8 + shake * cos(t))
	camera.look_at(camera_focus)

func _lighting() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#080d17")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b0c0da")
	environment.ambient_light_energy = 0.63
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56, -31, 0)
	light.light_energy = 1.02
	light.light_color = Color("#d3e4fa")
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 36.0
	add_child(light)

func _bindings() -> void:
	_keys("left", [KEY_A, KEY_LEFT])
	_keys("right", [KEY_D, KEY_RIGHT])
	_keys("up", [KEY_W, KEY_UP])
	_keys("down", [KEY_S, KEY_DOWN])
	_keys("dash", [KEY_SPACE, KEY_SHIFT])
	_keys("seal", [KEY_Q])
	_keys("build", [KEY_TAB])
	_keys("guide",[KEY_F1])
	_keys("interact", [KEY_E])
	_keys("pause", [KEY_ESCAPE])
	_keys("accept", [KEY_ENTER, KEY_KP_ENTER])
	_mouse("cast", MOUSE_BUTTON_LEFT)
	_mouse("seal", MOUSE_BUTTON_RIGHT)

func _keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for code in keys:
		var event := InputEventKey.new()
		event.physical_keycode = code
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
