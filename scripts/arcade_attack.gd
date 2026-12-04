extends Node3D

const Art = preload("res://scripts/art.gd")
const HIT_DAMAGE := 16.0
const MAGE_RADIUS := 0.28
const TEMPO := [1.0, 1.07, 1.12]
enum Piece { TRACER, BITE, CAR, PALM, PLANE, BOMB, BOOT, STOMP, BOUNCE }

# All the pieces of one activation share one hit and one lifetime.
class Track:
	var kind: int
	var points := PackedVector2Array()
	var times := PackedFloat32Array()
	var start: float
	var finish: float
	var harmful_from: float
	var radius: float
	var model := Node3D.new()
	var ink := Node3D.new()
	var burst: Node3D
	var pellets: Array[Node3D] = []
	var eaten_at := PackedFloat32Array()

var tracks: Array[Track] = []
var source: Node3D
var arena: Node3D
var elapsed := 0.0
var duration := 0.0
var spent := false
var live := true
var previous_player := Vector2.ZERO
var room_center := Vector2.ZERO
var trim: Material
var light: Material
var dark: Material
var enamel: Material
var guide: Material
var palms: Array[Node3D] = []
var power_pellet: Node3D
var power_time := 0.0
var travel: Track
var travel_started := false
var travel_query: PhysicsShapeQueryParameters3D
var pressure := false
var final_phase := false
var tempo := 1.0
var lock_time := 0.19
var locked := false
var sight := Node3D.new()

func configure(guest: Node3D, game: Node3D, start_delay := 0.0) -> void:
	source = guest
	arena = game
	global_position = Vector3(guest.global_position.x, 0.058, guest.global_position.z)
	var phase: int = guest.pressure_phase()
	pressure = phase >= 2
	final_phase = phase == 3
	tempo = TEMPO[phase-1]
	lock_time = 0.27 if pressure else 0.19
	elapsed = -start_delay * tempo
	room_center = _flat(guest.home - global_position)
	travel_query = PhysicsShapeQueryParameters3D.new()
	var clearance := BoxShape3D.new()
	clearance.size = Vector3(guest.travel_width(), 1.58, guest.travel_width() * 0.76)
	travel_query.shape = clearance
	travel_query.collision_mask = 1
	travel_query.exclude = [guest.get_rid()]
	travel_query.margin = 0.014
	previous_player = _flat(game.mage.global_position - global_position)
	var color: Color = guest.tint
	trim = Art.material(color, 0.85)
	light = Art.material(Color("#fff0cb"), 0.75)
	dark = Art.material(Color("#282936"))
	enamel = Art.material(Color("#ba574d"))
	guide = Art.material(Color(color, 0.74), 0, 0, true)
	add_child(sight)
	Art.ring(sight, Vector3.UP * 0.026, 0.60, 0.046, trim)
	for i in 4:
		var direction := Vector2.RIGHT.rotated(i * PI * 0.5)
		Art.strut(sight, _up(direction * 0.47, 0.035), _up(direction * 0.76, 0.035), 0.058, light)
	sight.position = _up(_aim_point(previous_player), 0)
	_render()

func _aim_point(player: Vector2) -> Vector2:
	if is_instance_valid(source.maze_lure):
		return _bound(_flat(source.maze_lure.global_position-global_position))
	var lead := _flat(arena.mage.velocity) * (0.18 if pressure else 0.07)
	return _bound(player + lead.limit_length(0.90 if pressure else 0.35))

func _commit(target: Vector2) -> void:
	locked = true
	sight.position = _up(target, 0)
	var forward := target.normalized()
	if forward == Vector2.ZERO:
		forward = Vector2(0, -1)
	var side := Vector2(-forward.y, forward.x)
	var hand := 1.0 if source.activation_number % 2 == 1 else -1.0
	source.attack_facing = forward.x
	match int(source.guest_slot):
		0:
			for i in 3:
				var dir := forward.rotated((i - 1) * (0.21 if pressure else 0.15) * hand)
				var release := 0.53 + 0.14 * i
				_fire_tracer(dir, release)
				if pressure and i == 2:
					_fire_tracer(forward.rotated(-0.31 * hand), release)
			if final_phase:
				# After the sweep the rifle comes back across the centre.
				_fire_tracer(forward.rotated(0.09 * hand), 1.05)
				_fire_tracer(forward.rotated(-0.09 * hand), 1.20)
		1:
			# Turn at a right angle to collect the power pellet, cross the target,
			# then return along the other two sides of the maze.
			var bend := Vector2.ZERO
			var second := Vector2.ZERO
			var end_corner := Vector2.ZERO
			if absf(target.x) >= absf(target.y):
				bend.y = _turn(room_center.y, hand)
				second = Vector2(target.x, bend.y)
				end_corner = Vector2(0, target.y)
			else:
				bend.x = _turn(room_center.x, hand)
				second = Vector2(bend.x, target.y)
				end_corner = Vector2(target.x, 0)
			# Continue through the corner in the powered maze before turning home.
			if pressure:
				var through := (second.direction_to(target) * 0.95)
				target += through
				end_corner += through
			var chase_path := PackedVector2Array([Vector2.ZERO, _bound(bend), _bound(second), _bound(target), _bound(end_corner)])
			if final_phase:
				# Take a second corner on the way back, through the neighbouring lane.
				var cutback := (_bound(second) - _bound(target)).normalized() * -2.35
				chase_path.append(_bound(end_corner + cutback))
				chase_path.append(_bound(cutback))
			chase_path.append(Vector2.ZERO)
			_add(Piece.BITE, chase_path, 0.68, 2.38 if final_phase else 2.45, 0.72 if pressure else 0.63)
			var chase := tracks[0]
			power_time = chase.times[1] if chase.times.size() > 1 else chase.start
			chase.harmful_from = power_time
			power_pellet = Art.orb(self, _up(chase.points[mini(1, chase.points.size()-1)], 0.22), 0.20, light, 8)
		2:
			# Two painted tyre marks follow the very same polyline as the car.
			var lane := PackedVector2Array()
			var step := target * 0.52
			var swing := side * hand * clampf(target.length() * (0.46 if pressure else 0.32), 1.05, 3.20)
			for i in range(9):
				var t := i / 8.0
				lane.append(_bound(_bezier(Vector2.ZERO, step + swing, target, t)))
			var end := _bound(target + forward * 2.8 - side * hand * (1.15 if pressure else 0.50))
			for i in range(1, 5):
				lane.append(_bound(_bezier(target, target + forward * 1.4 - swing * 0.60, end, i / 4.0)))
			if final_phase:
				var exit_lane := _bound(end + side * hand * 3.05 + forward * 0.48)
				for i in range(1, 5):
					lane.append(_bound(_bezier(end, end + forward * 1.60, exit_lane, i / 4.0)))
			_add(Piece.CAR, lane, 0.77, 2.13 if final_phase else 1.86, 0.91 if pressure else 0.82)
		3:
			var start := forward * 0.35
			var end := _projectile_end(start, _bound(forward * 10.0))
			_add(Piece.PALM, [start, end], 0.72, 1.74, 0.68)
			if pressure:
				# The trailing palm cuts one side; the opposite flank stays open.
				var slant := forward.rotated(0.28 * hand)
				var wing := _projectile_end(start, _bound(slant * 9.25))
				_add(Piece.PALM, [start, wing], 0.80, 1.82, 0.48)
			if final_phase:
				# A delayed backhand crosses the first wave at the marked target.
				var other_hand := _projectile_end(start, _bound(start - side * hand * 1.38))
				var crossing := other_hand.direction_to(target)
				_add(Piece.PALM, [other_hand, _projectile_end(other_hand, _bound(other_hand + crossing * 10.0))], 1.12, 2.12, 0.50)
			for sign_x in [-1, 1]:
				var palm := Art.orb(self, _up(forward * 0.43 + side * sign_x * 0.48, 0.92), 0.17, trim, 8)
				palms.append(palm)
		4:
			var run_end := _bound(target + forward * 2.90)
			_add(Piece.PLANE, [Vector2.ZERO, target, run_end], 0.35, 1.58, 0.0)
			var length := _length_of(travel.points)
			var target_at := minf(length, target.length())
			var bombs := 5 if pressure else 3
			for i in bombs:
				var drop_at := clampf(target_at + (i - (bombs - 1) * 0.5) * 1.38, 0, length)
				var drop_time := lerpf(travel.start, travel.finish, drop_at / maxf(0.001, length))
				var spot := _point_at(travel, drop_time)
				if pressure and i % 2 == 1:
					var offset := side * (0.72 if i == 1 else -0.72) * hand
					spot = _projectile_end(spot, _bound(spot + offset))
				var impact := drop_time + 0.33
				_add(Piece.BOMB, [spot], impact, impact + 0.22, 0.90 if pressure else 0.82)
			if final_phase:
				for sign_ in [-1,1]:
					var late_spot := _projectile_end(target, _bound(target + side * sign_ * 2.25))
					_add(Piece.BOMB, [late_spot], 1.85, 2.12, 0.83)
		5:
			var landing := _bound(target.limit_length(8.5))
			_add(Piece.BOOT, [Vector2.ZERO, landing], 0.39, 1.02, 0.0)
			landing = travel.points[-1]
			_add(Piece.STOMP, [landing], 1.02, 1.18, 1.19 if pressure else 1.03)
			var hop_dir := forward.rotated(0.40 * hand) if pressure else forward
			var hop_end := _projectile_end(landing, _bound(landing + hop_dir * 4.65))
			_add(Piece.BOUNCE, [landing, hop_end], 1.16, 2.19, 0.31)
			if final_phase:
				var second_hop := _projectile_end(landing, _bound(landing + forward.rotated(-0.55 * hand) * 5.15))
				_add(Piece.BOUNCE, [landing, second_hop], 1.38, 2.36, 0.31)

func _fire_tracer(dir: Vector2, release: float) -> void:
	var start := dir * 0.47
	var end := _projectile_end(start, _bound(dir * 12.4))
	var flight := maxf(0.04, start.distance_to(end) / (13.5 if pressure else 11.7))
	_add(Piece.TRACER, [start, end], release, release + flight, 0.19)

func _turn(room_axis: float, hand: float) -> float:
	# Near a boundary the first right-angle move always leads into the arena.
	var sign_ := signf(room_axis) if absf(room_axis) > 5.2 else hand
	return sign_ * (2.72 if pressure else 2.05)

static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func _up(v: Vector2, y: float) -> Vector3:
	return Vector3(v.x, y, v.y)

static func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

func _bound(point: Vector2) -> Vector2:
	return point.clamp(room_center - Vector2(9.0, 8.5), room_center + Vector2(9.0, 8.5))

func _projectile_end(a: Vector2, b: Vector2) -> Vector2:
	var hit: Vector3 = arena._clip_to_wall(global_position + _up(a, 0.49), global_position + _up(b, 0.49))
	return _flat(hit - global_position)

func _reachable(path: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([Vector2.ZERO])
	var space := get_world_3d().direct_space_state
	var edge := Vector2(8.7, 8.0)
	for goal in path:
		var from := result[-1]
		var to := goal.clamp(room_center - edge, room_center + edge)
		var motion := _up(to - from, 0.0)
		if motion.length_squared() < 0.000025:
			continue
		travel_query.transform = Transform3D(Basis.IDENTITY, global_position + _up(from, 0.73))
		travel_query.motion = motion
		var fractions := space.cast_motion(travel_query)
		var safe := fractions[0] if not fractions.is_empty() else 0.0
		if safe < 1.0:
			result.append(from.lerp(to, maxf(0, safe - 0.025 / motion.length())))
			break
		result.append(to)
	return result

static func _length_of(path: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, path.size()):
		sum += path[i].distance_to(path[i - 1])
	return sum

static func _interval(t: Track, at: float) -> int:
	var i := 1
	while i < t.times.size() - 1 and at > t.times[i]:
		i += 1
	return i

static func _point_at(t: Track, at: float) -> Vector2:
	if t.points.size() == 1:
		return t.points[0]
	var i := _interval(t, at)
	var mix := clampf((at - t.times[i - 1]) / maxf(0.001, t.times[i] - t.times[i - 1]), 0, 1)
	return t.points[i - 1].lerp(t.points[i], mix)

func _add(kind: int, path: PackedVector2Array, start: float, finish: float, radius: float) -> void:
	var trace := Track.new()
	if kind in [Piece.BITE, Piece.CAR, Piece.PLANE, Piece.BOOT]:
		travel = trace
		path = _reachable(path)
	trace.kind = kind
	trace.start = start
	trace.finish = finish
	trace.harmful_from = start
	trace.radius = radius
	trace.points.append(path[0])
	trace.times.append(0)
	var total := 0.0
	for point in path:
		var distance := point.distance_to(trace.points[-1])
		if distance > 0.005:
			total += distance
			trace.points.append(point)
			trace.times.append(total)
	for i in trace.times.size():
		trace.times[i] = start + (finish - start) * trace.times[i] / maxf(total, 0.005)
	add_child(trace.ink)
	add_child(trace.model)
	_draw_warning(trace)
	_draw_piece(trace)
	tracks.append(trace)
	duration = maxf(duration, finish)

func _draw_warning(t: Track) -> void:
	if t.radius <= 0:
		return
	if t.points.size() == 1:
		Art.ring(t.ink, _up(t.points[0], 0.02), t.radius, 0.060, guide)
		if t.kind == Piece.BOMB:
			for i in 4:
				var bar := Vector2.RIGHT.rotated(i * PI / 2)
				Art.strut(t.ink, _up(t.points[0] + bar * 0.43, 0.02), _up(t.points[0] + bar * 0.73, 0.02), 0.055, guide)
		return
	for i in range(1, t.points.size()):
		var a := t.points[i - 1]
		var b := t.points[i]
		var direction := a.direction_to(b)
		var edge := Vector2(-direction.y, direction.x)
		if t.kind == Piece.CAR:
			for sign_x in [-1, 1]:
				var offset: Vector2 = edge * sign_x * (t.radius - 0.12)
				Art.strut(t.ink, _up(a + offset, 0.02), _up(b + offset, 0.02), 0.055, guide)
		else:
			var count := maxi(1, ceili(a.distance_to(b) / 0.82))
			for n in count:
				var point := a.lerp(b, (n + 0.55) / count)
				if t.kind == Piece.BITE:
					t.pellets.append(Art.cylinder(t.ink, _up(point, 0.035), 0.085, 0.085, 0.035, light, 6))
					t.eaten_at.append(lerpf(t.times[i-1], t.times[i], (n + 0.55) / count))
				else:
					Art.strut(t.ink, _up(point - direction * 0.12, 0.02), _up(point + direction * 0.12, 0.02), 0.042, guide)

func _draw_piece(t: Track) -> void:
	var n := t.model
	match t.kind:
		Piece.TRACER:
			Art.box(n, Vector3(0, 0.46, 0.18), Vector3(0.105, 0.09, 0.51), trim)
			Art.box(n, Vector3(0, 0.46, -0.13), Vector3(0.17, 0.15, 0.22), light)
		Piece.PALM:
			for i in 3:
				var depth := i * 0.22
				var reach := 0.58 - i * 0.105
				var material := light if i == 0 else trim
				Art.strut(n, Vector3(-reach, 0.36, depth + 0.21), Vector3(0, 0.53, depth - 0.17), 0.117, material)
				Art.strut(n, Vector3(0, 0.53, depth - 0.17), Vector3(reach, 0.36, depth + 0.21), 0.117, material)
		Piece.BOMB:
			Art.orb(n, Vector3.ZERO, 0.155, dark, 8)
			Art.box(n, Vector3.UP * 0.17, Vector3(0.13, 0.15, 0.14), trim)
			t.burst = Node3D.new()
			add_child(t.burst)
			t.burst.position = _up(t.points[0], 0.04)
			Art.ring(t.burst, Vector3.ZERO, t.radius, 0.135, trim)
			Art.orb(t.burst, Vector3.UP * 0.15, 0.31, light, 6)
		Piece.STOMP:
			for x in [-1, 0, 1]:
				Art.box(n, Vector3(x * 0.45, 0.08, 0), Vector3(0.41, 0.16, 0.61), enamel)
				Art.box(n, Vector3(x * 0.45, 0.171, 0), Vector3(0.40, 0.019, 0.61), trim)
			t.burst = Node3D.new()
			add_child(t.burst)
			t.burst.position = _up(t.points[0], 0.06)
			Art.ring(t.burst, Vector3.ZERO, t.radius, 0.10, light)
		Piece.BOUNCE:
			Art.orb(n, Vector3.ZERO, 0.25, enamel, 8)
			Art.orb(n, Vector3(0.045, 0.05, -0.06), 0.204, trim, 8)

func _render() -> void:
	sight.visible = elapsed >= 0 and elapsed < lock_time + 0.11
	sight.scale = Vector3.ONE * lerpf(1.44, 0.73, clampf(elapsed / lock_time, 0.0, 1.0))
	sight.rotation.y = clampf(elapsed / lock_time, 0.0, 1.0) * 0.64
	if power_pellet:
		power_pellet.visible = elapsed < power_time
		power_pellet.scale = Vector3.ONE * (1.0 + 0.12 * sin(elapsed * 9.0))
	if not palms.is_empty():
		var palm_track := tracks[0]
		var forward := palm_track.points[0].normalized()
		var side := Vector2(-forward.y, forward.x)
		var power := clampf((elapsed - 0.21) / 0.51, 0.0, 1.0)
		for i in 2:
			palms[i].visible = elapsed >= 0.21 and elapsed < 0.72
			palms[i].position = _up(forward * 0.43 + side * (2 * i - 1) * lerpf(0.48, 0.07, power), 0.92)
			palms[i].scale = Vector3.ONE * (0.60 + power * 0.75)
	for t in tracks:
		var dt := maxf(0.001, t.finish - t.start)
		var u := clampf((elapsed - t.start) / dt, 0, 1)
		var point := t.points[0]
		t.ink.visible = elapsed < t.finish
		t.model.visible = elapsed >= t.start and elapsed < t.finish
		for i in t.pellets.size():
			t.pellets[i].visible = elapsed < t.eaten_at[i]
		if t.burst:
			t.burst.visible = t.model.visible
			t.burst.scale = Vector3.ONE * (0.55 + 0.45 * sin(u * PI * 0.5))
		if t.points.size() > 1:
			var i := _interval(t, elapsed)
			point = _point_at(t, elapsed)
			var dir := t.points[i] - t.points[i-1]
			t.model.rotation.y = atan2(-dir.x, -dir.y) + (0.21 * sin(u * TAU) if t.kind == Piece.CAR else 0.0)
		var height := 0.0
		match t.kind:
			Piece.BOUNCE: height = 0.20 + absf(sin(u * 3 * PI)) * (0.80 - 0.36 * u)
			Piece.BOMB:
				t.model.visible = elapsed >= t.start - 0.38 and elapsed < t.start
				height = 0.12 + 1.7 * clampf((t.start - elapsed) / 0.38, 0, 1)
			Piece.STOMP:
				t.model.visible = elapsed < t.finish
				height = 0.32 * sin(u * PI)
		t.model.position = _up(point, height)

func is_active() -> bool:
	return live and not is_queued_for_deletion()

func parry_window_open() -> bool:
	return is_active() and not spent and not palms.is_empty() and elapsed >= 0.21 and elapsed <= 0.92

func cancel() -> void:
	live = false
	_end_travel()
	hide()
	# While registered, the game removes the field during its reverse iteration.
	# If the owner is recalled after the field was taken out, release it here.
	if not is_instance_valid(arena) or not arena.fields.has(self):
		queue_free()

func _exit_tree() -> void:
	_end_travel()

func _end_travel() -> void:
	if travel_started and is_instance_valid(source):
		source.end_attack_motion(self)
	travel_started = false

func _advance_body(before: float, after: float) -> bool:
	if not travel or after < travel.start:
		return true
	if not travel_started:
		source.begin_attack_motion(self)
		travel_started = true
	# Visit every crossed corner. A long frame must not cut diagonally through
	# a wall or across a gap in a path whose individual segments are passable.
	for i in range(1, travel.times.size()):
		if travel.times[i] > before and travel.times[i] < after:
			if not source.move_attack_body(global_position + _up(travel.points[i], 0)):
				return false
	var point := _point_at(travel, after)
	if not source.move_attack_body(global_position + _up(point, 0)):
		return false
	var facing := Vector2.ZERO
	if travel.points.size() > 1:
		var interval := _interval(travel, after)
		facing = travel.points[interval - 1].direction_to(travel.points[interval])
	var u := clampf((after - travel.start) / (travel.finish - travel.start), 0, 1)
	var lift := 0.0
	if travel.kind == Piece.BOOT:
		lift = 1.54 * sin(u * PI)
	elif travel.kind == Piece.PLANE:
		lift = 0.96 * sin(u * PI)
	source.pose_attack_motion(facing, lift, u, power_pellet != null and after >= power_time)
	return true

func advance(delta: float, game: Node3D) -> bool:
	if not is_active() or not is_instance_valid(source) or not source.can_attack() or not game.enemies.has(source) or game.mage.health <= 0:
		cancel()
		return false
	var before := elapsed
	elapsed += maxf(delta, 0.0) * tempo
	var player := _flat(game.mage.global_position - global_position)
	if not locked:
		if elapsed < lock_time:
			sight.position = _up(_aim_point(player), 0)
		else:
			# Evaluate exactly at the lock boundary, including at low frame rates.
			var u := clampf((lock_time - before) / maxf(0.000001, elapsed - before), 0, 1)
			_commit(_aim_point(previous_player.lerp(player, u)))
	if not _advance_body(before, elapsed):
		cancel()
		return false
	if locked and elapsed > before:
		source.attack_swept.emit(self, before, elapsed, game)
		if not is_active() or not source.can_attack():
			return false
	if not spent and elapsed > before:
		for t in tracks:
			if t.radius > 0 and _touches(t, before, elapsed, previous_player, player):
				spent = true
				game.hurt_mage(HIT_DAMAGE)
				break
	previous_player = player
	_render()
	if locked and elapsed >= duration:
		if source.guest_slot == 5:
			source.last_impact = source.global_position
		source.completed_moves += 1
		live = false
		_end_travel()
		hide()
	source.refresh_animation()
	return live

## Sweep both the moving piece and the player through the same time interval.
## At a maze corner each leg is checked separately, even on a long frame.
func _touches(t: Track, start: float, end: float, a: Vector2, b: Vector2) -> bool:
	if end < t.harmful_from or start > t.finish:
		return false
	var last := maxi(1, t.points.size() - 1)
	for i in last:
		var j := mini(i + 1, t.points.size() - 1)
		var left := t.times[i]
		var right := t.finish if i == j else t.times[j]
		var t0 := maxf(t.harmful_from, maxf(start, left))
		var t1 := minf(end, right)
		if t1 < t0:
			continue
		var p0 := a.lerp(b, (t0 - start) / (end - start))
		var p1 := a.lerp(b, (t1 - start) / (end - start))
		var span := maxf(0.00001, right - left)
		var r0 := p0 - t.points[i].lerp(t.points[j], (t0 - left) / span)
		var r1 := p1 - t.points[i].lerp(t.points[j], (t1 - left) / span)
		var relative := r1 - r0
		var fraction := clampf(-r0.dot(relative) / maxf(0.000001, relative.length_squared()), 0, 1)
		if (r0 + relative * fraction).length_squared() <= pow(t.radius + MAGE_RADIUS, 2):
			return true
	return false
