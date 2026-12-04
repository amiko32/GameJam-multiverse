extends "res://scripts/arcade_trial.gd"

const Attack = preload("res://scripts/arcade_attack.gd")
const DOCKS := [Vector2(1.0, 3.45), Vector2(-4.1, -0.4), Vector2(3.8, -2.5)]
const FUSES := [Vector2(-5.85, 4.85), Vector2(5.85, -5.1)]
const TARGET_RADIUS := 0.82
const TRACK := [Vector2(3.9, -2.7), Vector2(3.9, 4.4), Vector2(-3.6, 4.4), Vector2(-3.6, -5.2), Vector2(0, -5.2), Vector2(0, -7.55)]
# The inner rails stay within the collision walls of the switchyard.
const DOT_ROUTE := [Vector2(1.2, 6.0), Vector2(4.30, 6.0), Vector2(4.30, 1.2), Vector2(-4.30, 1.2), Vector2(-4.30, -6.1), Vector2(4.30, -6.1), Vector2(4.30, -1.6), Vector2(-1.85, -1.6), Vector2(-1.85, -4.0), Vector2(2.35, -4.0)]
const FRUIT_TRACK := [Vector2(-4.25, -5.95), Vector2(-4.25, 4.65), Vector2(-0.75, 4.65), Vector2(-0.75, -5.95), Vector2(-4.25, -5.95)]
const GRATES := [Vector2(3.95, -5.9), Vector2(-4.05, 5.85), Vector2(0, -6.8)]
const INK := Color("#233247")
const COPPER := Color("#c08450")
const FOAM := Color("#9ef2e2")
const APRICOT := Color("#ffd485")
const CHERRY := Color("#f27682")

var iron := Art.material(INK, 0.10, 0.40)
var copper := Art.material(COPPER, 0.17, 0.30)
var pale := Art.material(FOAM, 0.80)
var gold := Art.material(APRICOT, 0.90)
var crimson := Art.material(CHERRY, 0.78)
var elapsed := 0.0
var branch := -1

var shield: Node3D
var shield_rail: Node3D
var shield_face: Node3D
var shadow: Node3D
var dock := 0
var at_dock := true
var last_volley := -1
var shield_lamps: Array[MeshInstance3D] = []
var cores: Array[Node3D] = []
var hoods: Array[Node3D] = []
var target_rims: Array[Node3D] = []
var target_pilots: Array[MeshInstance3D] = []
var cart: Node3D
var trolley_rail: Node3D
var cart_lamp: MeshInstance3D
var cover: Node3D
var safe_mark: Node3D
var cart_leg := 1
var cart_contact := false
var last_cover_spark := -1.0

var dots: Array[Node3D] = []
var eaten := 0
var fruit: Array[Node3D] = []
var fruit_rails: Array[Node3D] = []
var picked := [false, false]
var grates: Array[Node3D] = []
var fillings: Array[Node3D] = []
var grating: Array[Node3D] = []
var socket := 0
var fruit_carried: Node3D
var bait_laid := false
var guest_before := Vector3.ZERO
var broke_through := false

func _build_arena() -> void:
	if guest_slot == Guest.Guest.BILL_RAINER:
		_build_bastion()
	else:
		_build_maze()

func _node(parent: Node3D, point := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = point
	return node

func _xyz(point: Vector2, height := 0.0) -> Vector3:
	return Vector3(point.x, height, point.y)

func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func _beam(parent: Node3D, a: Vector2, b: Vector2, width: float, material: Material, height := 0.061) -> void:
	Art.strut(parent, _xyz(a, height), _xyz(b, height), width, material)

func _build_bastion() -> void:
	shield_rail = _node(self)
	for i in range(1, DOCKS.size()):
		_beam(shield_rail, DOCKS[i - 1], DOCKS[i], 0.13, copper)
	for stop: Vector2 in DOCKS:
		Art.cylinder(shield_rail, _xyz(stop, 0.055), 0.87, 0.91, 0.1, iron, 8)
	shield = _node(self, _xyz(DOCKS[0]))
	shield_face = _node(shield, Vector3.UP * 0.72)
	Art.box(shield_face, Vector3.ZERO, Vector3(1.57, 1.14, 0.32), iron)
	for x: float in [-0.60, 0.60]:
		Art.box(shield_face, Vector3(x, 0, 0.18), Vector3(0.15, 1.04, 0.08), copper)
	var target := Art.ring(shield_face, Vector3(0, 0, 0.23), 0.34, 0.10, gold)
	target.rotation.x = PI / 2
	for i in DOCKS.size():
		shield_lamps.append(Art.orb(shield_face, Vector3((i - 1) * 0.31, 0.72, 0.13), 0.11, gold, 8))
	shadow = _node(shield)
	Art.ring(shadow, Vector3.UP * 0.10, 0.86, 0.12, gold)
	for stop: Vector2 in FUSES:
		_build_target(stop)
	trolley_rail = _node(self)
	for i in range(1, TRACK.size()):
		var a: Vector2 = TRACK[i-1]
		var b: Vector2 = TRACK[i]
		var axis := a.direction_to(b)
		var across := Vector2(-axis.y, axis.x) * 0.45
		for hand: float in [-1, 1]:
			_beam(trolley_rail, a+across*hand, b+across*hand, 0.085, pale)
		var ties := ceili(a.distance_to(b)/0.90)
		for j in ties:
			var middle := a.lerp(b, (j+0.5)/ties)
			_beam(trolley_rail, middle-across*1.25, middle+across*1.25, 0.10, copper, 0.035)
	trolley_rail.hide()
	cart = _node(self, _xyz(TRACK[0]))
	for hand: float in [-1, 1]:
		for z: float in [-0.45, 0.45]:
			var wheel := Art.cylinder(cart, Vector3(hand*0.47, 0.24, z), 0.23, 0.23, 0.125, iron, 10)
			wheel.rotation.z = PI / 2
	Art.box(cart, Vector3.UP*0.43, Vector3(1.02, 0.33, 1.28), copper)
	var spool := Art.cylinder(cart, Vector3.UP*0.79, 0.40, 0.40, 0.72, iron, 12)
	spool.rotation.z = PI/2
	for side: float in [-1,1]:
		var flange := Art.cylinder(cart, Vector3(side*0.38, 0.79, 0), 0.49, 0.49, 0.075, copper, 12)
		flange.rotation.z = PI/2
	cart_lamp = Art.orb(cart, Vector3.UP*0.80 + Vector3.FORWARD*0.48, 0.18, pale)
	cover = _node(self, cart.position)
	Art.box(cover, Vector3.UP*0.82, Vector3(2.08, 1.50, 0.26), iron)
	for hand: float in [-1,1]:
		Art.box(cover, Vector3(hand*0.83, 0.81, 0), Vector3(0.13, 1.60, 0.35), copper)
	Art.box(cover, Vector3(0,1.25,0.14), Vector3(1.43,0.10,0.08), pale)
	safe_mark = _node(cover, Vector3.BACK*1.20)
	Art.ring(safe_mark, Vector3.UP*0.09, 0.83, 0.10, gold)
	cover.hide()
	cart.hide()
	for i in 6:
		Art.box(self, Vector3(0, 0.04, -7.55-i*0.3),Vector3(2.45, 0.08, 0.20), copper if i in [0,5] else iron)

func _build_target(stop: Vector2) -> void:
	var mount := _mark(stop)
	for x: float in [-0.37, 0.37]:
		var inset := Vector2.RIGHT * x
		_beam(self, stop + inset + Vector2.UP * 1.25, stop + inset + Vector2.DOWN * 1.25, 0.09, copper)
	Art.box(mount, Vector3.UP * 0.16, Vector3(1.04, 0.30, 0.78), iron)
	Art.box(mount, Vector3.UP * 0.54, Vector3(0.21, 0.80, 0.20), copper)
	target_pilots.append(Art.box(mount, Vector3(0, 0.21, 0.41), Vector3(0.63, 0.11, 0.07), copper))

	var lid := _node(mount, Vector3(0, 0.28, -0.28))
	Art.box(lid, Vector3(0, 0.44, 0.03), Vector3(1.37, 0.90, 0.18), iron)
	Art.box(lid, Vector3(0, 0.79, 0.13), Vector3(1.28, 0.07, 0.05), copper)
	hoods.append(lid)

	var face := _node(mount, Vector3.UP * 0.87)
	# The painted face is perpendicular to the arcade camera, independent of which
	# side the mage is on. Its centre sits within reach of the horizontal spark.
	face.rotation.x = atan2(15.8, 14.0)
	var vermilion := Art.material(Color("#ee503e"), 0.77)
	var ivory := Art.material(Color("#fff2ca"), 0.84)
	Art.cylinder(face, Vector3.ZERO, TARGET_RADIUS, TARGET_RADIUS, 0.12, iron, 32)
	Art.cylinder(face, Vector3.UP * 0.074, 0.73, 0.73, 0.032, ivory, 32)
	Art.cylinder(face, Vector3.UP * 0.099, 0.58, 0.58, 0.025, vermilion, 32)
	Art.cylinder(face, Vector3.UP * 0.122, 0.39, 0.39, 0.025, ivory, 24)
	Art.cylinder(face, Vector3.UP * 0.142, 0.22, 0.22, 0.023, vermilion, 24)
	var rim := _node(face)
	for i in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2)
		Art.strut(rim, ray * 0.85 + Vector3.UP * 0.09, ray * 1.06 + Vector3.UP * 0.09, 0.065, ivory)
	target_rims.append(rim)
	face.hide()
	cores.append(face)

func _build_maze() -> void:
	for hand: float in [-1,1]:
		var start := _node(self, _xyz(DOT_ROUTE[0] * Vector2(hand,1)))
		Props.pellet(start, true, gold)
		dots.append(start)
	for side in 2:
		var mirror := Vector2(1,1) if side == 0 else Vector2(-1,1)
		var track := _node(self)
		for i in range(1, FRUIT_TRACK.size()):
			var a: Vector2 = FRUIT_TRACK[i-1] * mirror
			var b: Vector2 = FRUIT_TRACK[i] * mirror
			_beam(track, a, b, 0.08, pale)
			if i == 3:
				var rail := b-a
				Art.box(track, _xyz((a+b)/2,0.11), Vector3(0.70,0.21,absf(rail.y)),iron)
				for j in 11:
					Art.box(track, _xyz(a.lerp(b,j/10.0),0.23), Vector3(0.72,0.10,0.10),copper)
		track.hide()
		fruit_rails.append(track)
		var berry := _node(self)
		var body := _node(berry, Vector3.UP*0.40)
		Art.orb(body, Vector3.ZERO, 0.33, crimson, 10)
		Art.orb(body, Vector3(0.06, 0.13, 0.23), 0.10, gold, 8)
		Art.strut(body, Vector3.UP*0.19, Vector3(0.24, 0.65, 0.1), 0.073, pale)
		Art.ring(berry, Vector3.UP*0.07, 0.49, 0.07, crimson)
		berry.hide()
		fruit.append(berry)
	for i in GRATES.size():
		var gate := _node(self, _xyz(GRATES[i]))
		for side: float in [-1,1]:
			Art.box(gate, Vector3(side*1.15, 0.54, 0), Vector3(0.33, 1.08, 0.49), iron)
			Art.box(gate, Vector3(side*1.15, 1.08, 0), Vector3(0.33, 0.11, 0.49), pale)
		var bars := _node(gate)
		for x: float in [-0.75, -0.25, 0.25, 0.75]:
			Art.box(bars, Vector3(x, 0.44, 0), Vector3(0.12, 0.85, 0.15), copper)
		grating.append(bars)
		var bowl := _node(gate, Vector3.BACK*0.45)
		Art.ring(bowl, Vector3.UP*0.10, 0.68, 0.10, crimson)
		Art.orb(bowl, Vector3.UP*0.35, 0.22, crimson, 8)
		bowl.hide()
		fillings.append(bowl)
		grates.append(gate)
		gate.hide()
	fruit_carried = _node(self)
	for hand: float in [-1,1]:
		Art.orb(fruit_carried, Vector3(hand*0.17,0.47,0), 0.24, crimson, 10)
		Art.strut(fruit_carried, Vector3(hand*0.17,0.53,0), Vector3(0,1.01,0), 0.067, pale)
	fruit_carried.hide()

func _tick_arena(delta: float, game: Node3D, local: Vector3) -> void:
	elapsed += delta
	if guest_slot == Guest.Guest.BILL_RAINER:
		_tick_bastion(delta, game, local)
	else:
		_tick_maze(delta, game, local)

func _tick_bastion(delta: float, game: Node3D, local: Vector3) -> void:
	if stage == 0:
		shield.position = shield.position.move_toward(_xyz(DOCKS[dock]), delta*3.9)
		at_dock = shield.position.is_equal_approx(_xyz(DOCKS[dock]))
		var away := enemy.global_position.direction_to(shield.global_position)
		shield_face.rotation.y = atan2(away.x, away.z)
		shadow.position = Vector3(away.x, 0, away.z).normalized()*1.16
		shadow.scale = Vector3.ONE * (1.0+0.07*sin(elapsed*5))
	elif stage == 1:
		for side in 2:
			if picked[side]:
				continue
			var bob := sin(elapsed * 1.35 + side * 2.58)
			markers[side].position = _xyz(FUSES[side] + Vector2.DOWN * 0.64 * bob)
			target_rims[side].scale = Vector3.ONE * (1.0 + 0.08 * sin(elapsed * 4.0))
	elif stage == 2:
		var point := _flat(cart.position)
		var goal: Vector2 = TRACK[cart_leg]
		var tangent := point.direction_to(goal)
		var away := _flat(enemy.global_position).direction_to(_flat(cart.global_position))
		cover.rotation.y = atan2(away.x, away.y)
		cover.position = cart.position - _xyz(away*0.30)
		# The plate faces the actual rifle. The safe side therefore changes as
		# the tracks turn around the gunner; the steel body clips real rounds.
		var offset := _flat(local - cover.position)
		cart_contact = offset.dot(away) > 0.28 and offset.dot(away) < 2.40 and absf(offset.cross(away)) < 1.15
		cart_lamp.material_override = gold if cart_contact else pale
		cart.rotation.y = atan2(-tangent.x, -tangent.y)
		if cart_contact:
			var next := point.move_toward(goal, 2.30*delta)
			cart.position = _xyz(next)
			if next.is_equal_approx(goal):
				game.spark(cart.global_position+Vector3.UP*0.46, FOAM, 0.77)
				cart_leg += 1
				if cart_leg == TRACK.size():
					solved = true

func _shield_hit(shot: Node3D, before: float, after: float) -> bool:
	var center := _flat(shield.global_position-shot.global_position)
	for trace in shot.tracks:
		if trace.kind != Attack.Piece.TRACER or trace.points.size() != 2:
			continue
		var start := maxf(before, trace.harmful_from)
		var end := minf(after, trace.finish)
		if end < start:
			continue
		var span: float = maxf(0.001, trace.finish-trace.start)
		var a: Vector2 = trace.points[0].lerp(trace.points[1], (start-trace.start)/span)
		var b: Vector2 = trace.points[0].lerp(trace.points[1], (end-trace.start)/span)
		if _segment_gap(center, a, b) < 0.74 + trace.radius:
			return true
	return false

func on_attack_sweep(shot: Node3D, before: float, after: float, game: Node3D) -> void:
	if solved or shot.source != enemy or not shot.locked or after <= before:
		return
	if guest_slot == Guest.Guest.PIK_MAN:
		if stage == 2 and bait_laid and is_instance_valid(shot.travel) and after >= shot.travel.harmful_from and before <= shot.travel.finish:
			var mouth := _flat(fillings[socket].global_position)
			if _segment_gap(mouth, _flat(guest_before), _flat(enemy.global_position)) <= 1.30:
				_break_grate(game)
		return
	if stage == 2:
		_intercept_at_cover(shot, before, after, game)
		return
	if guest_slot != Guest.Guest.BILL_RAINER or stage != 0 or not at_dock:
		return
	if last_volley == enemy.activation_number or not _shield_hit(shot, before, after):
		return
	shot.spent = true
	last_volley = enemy.activation_number
	shield_lamps[dock].material_override = pale
	game.spark(shield.global_position+Vector3.UP*0.8, APRICOT, 1.6)
	game.wave(shield.global_position, 1.46, APRICOT, 0.43)
	if dock < DOCKS.size()-1:
		dock += 1
		at_dock = false
	else:
		stage = 1
		shadow.hide()
		shield.hide()
		shield_rail.hide()
		for i in 2:
			cores[i].show()
			cores[i].scale = Vector3.ONE * 0.25
			var open := create_tween().set_parallel(true)
			open.tween_property(hoods[i], "rotation:x", -1.88, 0.22)
			open.tween_property(cores[i], "scale", Vector3.ONE, 0.33).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			game.beam(shield.global_position+Vector3.UP*0.7, cores[i].global_position, FOAM, 0.10, 0.46)
			game.wave(cores[i].global_position, 1.26, APRICOT, 0.43)

func _intercept_at_cover(shot: Node3D, before: float, after: float, game: Node3D) -> void:
	# The cover can move after the attack commits its aim. Clip each live
	# tracer against the plate again as it crosses, including the wings of a fan.
	for trace in shot.tracks:
		if trace.kind != Attack.Piece.TRACER or trace.radius <= 0 or trace.points.size() != 2:
			continue
		var start := maxf(before, trace.harmful_from)
		var end := minf(after, trace.finish)
		if end < start:
			continue
		var span: float = maxf(0.001, trace.finish-trace.start)
		var p: Vector2 = trace.points[0].lerp(trace.points[1], (start-trace.start)/span)
		var q: Vector2 = trace.points[0].lerp(trace.points[1], (end-trace.start)/span)
		var a := _flat(cover.to_local(shot.global_position+_xyz(p)))
		var b := _flat(cover.to_local(shot.global_position+_xyz(q)))
		var half_width: float = 1.04 + trace.radius
		var depth: float = 0.15 + trace.radius
		var crossing := Rect2(-half_width,-depth,2*half_width,2*depth).has_point(b)
		if not crossing:
			var left := Vector2(-half_width,-depth)
			var right := Vector2(half_width,-depth)
			crossing = Geometry2D.segment_intersects_segment(a,b,left,right) != null
		if not crossing:
			continue
		trace.radius = 0.0
		trace.finish = end
		trace.points[1] = q
		trace.times[1] = end
		if elapsed - last_cover_spark > 0.13:
			last_cover_spark = elapsed
			game.spark(shot.global_position+_xyz(q,0.52), APRICOT, 0.62)

func shot_targets() -> PackedVector3Array:
	var targets := PackedVector3Array()
	if guest_slot == Guest.Guest.BILL_RAINER and stage == 1:
		for side in 2:
			if not picked[side]:
				targets.append(cores[side].global_position)
	return targets

func on_bolt(start: Vector3, end: Vector3, game: Node3D, _charged := false) -> bool:
	if solved or guest_slot != Guest.Guest.BILL_RAINER or stage != 1:
		return false
	for side in 2:
		if picked[side]:
			continue
		var center := cores[side].global_position
		var closest := Geometry3D.get_closest_point_to_segment(center, start, end) if start != end else start
		if closest.distance_squared_to(center) > TARGET_RADIUS * TARGET_RADIUS:
			continue
		if branch < 0:
			branch = side
		picked[side] = true
		target_rims[side].hide()
		target_pilots[side].material_override = pale
		game.audio.play("impact")
		game.spark(center, APRICOT, 1.35)
		game.wave(center, 1.44, FOAM, 0.30)
		var topple := create_tween().set_parallel(true)
		topple.tween_property(cores[side], "rotation:x", -1.72, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		topple.tween_property(cores[side], "position:y", 0.28, 0.20)
		topple.chain().tween_callback(cores[side].hide)
		if picked[0] and picked[1]:
			stage = 2
			cart.show()
			cover.show()
			var chassis := StaticBody3D.new()
			chassis.collision_layer = 1
			chassis.collision_mask = 0
			cover.add_child(chassis)
			Art.collider(chassis, Vector3.UP*0.82, Vector3(2.08, 1.52, 0.26))
			trolley_rail.show()
			game.wave(cart.global_position, 1.4, APRICOT, 0.5)
		return true
	return false

func _segment_gap(center: Vector2, a: Vector2, b: Vector2) -> float:
	if a.is_equal_approx(b):
		return center.distance_to(a)
	return center.distance_to(Geometry2D.get_closest_point_to_segment(center, a, b))

func _open_route(side: int, game: Node3D) -> void:
	branch = side
	for seed_dot in dots:
		seed_dot.queue_free()
	dots.clear()
	var mirror := Vector2(-1,1) if side == 0 else Vector2(1,1)
	for i in range(1, DOT_ROUTE.size()):
		var a: Vector2 = DOT_ROUTE[i-1] * mirror
		var b: Vector2 = DOT_ROUTE[i] * mirror
		var count := ceili(a.distance_to(b)/1.0)
		for j in range(1, count+1):
			var dot := _node(self, _xyz(a.lerp(b, float(j)/count)))
			Props.pellet(dot, j == count, gold)
			dots.append(dot)
	game.wave(to_global(_xyz(DOT_ROUTE[0] * mirror)), 1.1, APRICOT, 0.37)

func _fruit_point(side: int, distance: float) -> Vector2:
	var loop := 0.0
	for i in range(1, FRUIT_TRACK.size()):
		loop += FRUIT_TRACK[i-1].distance_to(FRUIT_TRACK[i])
	var d := fposmod(distance, loop)
	for i in range(1, FRUIT_TRACK.size()):
		var span: float = FRUIT_TRACK[i-1].distance_to(FRUIT_TRACK[i])
		if d <= span:
			var p: Vector2 = FRUIT_TRACK[i-1].lerp(FRUIT_TRACK[i], d/span)
			return p if side == 0 else Vector2(-p.x,p.y)
		d -= span
	return Vector2.ZERO

func _tick_maze(delta: float, game: Node3D, local: Vector3) -> void:
	var here := _flat(local)
	var previous := _flat(last_pos) if have_last else here
	if stage == 0:
		if branch < 0:
			for side in 2:
				if _segment_gap(_flat(dots[side].position), previous, here) < 0.90:
					_open_route(side, game)
					break
			return
		for dot in dots:
			if not dot.visible or _segment_gap(_flat(dot.position), previous, here) > 0.72:
				continue
			dot.hide()
			eaten += 1
			if eaten%4 == 0:
				game.spark(dot.global_position+Vector3.UP*0.21, APRICOT, 0.45)
		if eaten == dots.size():
			stage = 1
			elapsed = 0.0
			for side in 2:
				fruit_rails[side].show()
				fruit[side].position = _xyz(_fruit_point(side, 6.3+side*10.0))
				fruit[side].show()
				game.wave(fruit[side].global_position, 1.1, CHERRY, 0.4)
	elif stage == 1:
		for side in 2:
			if picked[side]:
				continue
			var old := _flat(fruit[side].position)
			var pos := _fruit_point(side, 6.3+side*10.0 + elapsed*(3.9 if side==0 else -4.05))
			var underground := absf(pos.x) < 1.0
			fruit[side].position = _xyz(pos, -0.56 if underground else 0.10+0.10*sin(elapsed*7.5))
			if underground or _segment_gap(Vector2.ZERO, previous-old, here-pos) > 0.77:
				continue
			picked[side] = true
			fruit[side].hide()
			fruit_rails[side].hide()
			game.wave(fruit[side].global_position, 1.17, CHERRY, 0.42)
			if picked[0] and picked[1]:
				stage = 2
				fruit_carried.show()
				_open_grate(game)
			else:
				# The other half knocks into the opposite tunnel. The hunter
				# emerges where the second chase will cross that rail.
				var other := 1-side
				var tunnel := _xyz(_fruit_point(other, 6.3+other*10.0 + elapsed*(3.9 if other==0 else -4.05)))
				_wrap_enemy(tunnel, game)
	elif stage == 2:
		var bowl := fillings[socket]
		if broke_through:
			broke_through = false
			if is_instance_valid(enemy.active_attack):
				enemy.active_attack.cancel()
			enemy.next_activation = enemy.clock+0.85
		if not bait_laid:
			fruit_carried.position = local + Vector3(0.52, 0.75, 0)
			var opening := _flat(to_local(bowl.global_position))
			if _segment_gap(opening, previous, here) > 1.24:
				return
			bait_laid = true
			fruit_carried.global_position = bowl.global_position
			fruit_carried.scale = Vector3.ONE * 1.35
			enemy.maze_lure = bowl
			guest_before = enemy.global_position
			game.wave(bowl.global_position, 1.60, CHERRY, 0.40)
		guest_before = enemy.global_position
		fruit_carried.rotation.y += delta*2.1

func _break_grate(game: Node3D) -> void:
	var bowl := fillings[socket]
	enemy.maze_lure = null
	bait_laid = false
	grating[socket].hide()
	bowl.hide()
	fruit_carried.scale = Vector3.ONE
	game.spark(bowl.global_position+Vector3.UP*0.50, APRICOT, 1.54)
	game.wave(bowl.global_position, 1.56, FOAM, 0.5)
	socket += 1
	if socket == GRATES.size():
		solved = true
	else:
		broke_through = true
		_open_grate(game)

func _wrap_enemy(to: Vector3, game: Node3D) -> void:
	var from := enemy.global_position
	if is_instance_valid(enemy.active_attack) and enemy.active_attack.is_active():
		enemy.active_attack.cancel()
	enemy.global_position = to_global(to)
	enemy.velocity = Vector3.ZERO
	enemy.next_activation = enemy.clock+0.72
	game.wave(from, 0.95, FOAM, 0.34)
	game.wave(enemy.global_position, 1.32, CHERRY, 0.48)

func _open_grate(game: Node3D) -> void:
	var target: Vector2 = GRATES[socket] * Vector2(-1 if branch == 0 else 1, 1)
	grates[socket].position = _xyz(target)
	grates[socket].show()
	fillings[socket].show()
	fruit_carried.position = to_local(game.mage.global_position) + Vector3(0.52,0.75,0)
	game.beam(fruit_carried.global_position+Vector3.UP*0.50, fillings[socket].global_position+Vector3.UP*0.30, CHERRY, 0.09, 0.63)
	game.wave(fillings[socket].global_position, 1.14, CHERRY, 0.47)

func finish_effect(game: Node3D) -> void:
	var end := to_global(_xyz(TRACK.back() if guest_slot == Guest.Guest.BILL_RAINER else GRATES.back(), 0.42))
	if guest_slot == Guest.Guest.BILL_RAINER:
		for i in 6:
			var plank := end + Vector3.FORWARD*0.30*i
			game.beam(plank+Vector3.LEFT*1.23, plank+Vector3.RIGHT*1.23, APRICOT, 0.11, 0.36+i*0.07)
	game.beam(enemy.global_position+Vector3.UP*0.68, end, FOAM, 0.09, 0.5)
	game.wave(end, 1.55, FOAM, 0.48)

