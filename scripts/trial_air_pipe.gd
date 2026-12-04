extends "res://scripts/arcade_trial.gd"

const Attack = preload("res://scripts/arcade_attack.gd")
const HONEY := Color("#f8ce71")
const SKY := Color("#8bd7ee")
const MINT := Color("#91e3b6")
const CART_RAIL := [Vector3(5.45,0,-5.75),Vector3(2.25,0,-5.75),Vector3(2.25,0,0.7),Vector3(6.15,0,0.7),Vector3(6.15,0,4.85),Vector3(-3.85,0,4.85)]
const FLIGHT_GATES := [Vector3(-5.1,0,2.40),Vector3(-2.45,0,-1.0),Vector3(-5.30,0,-4.7),Vector3(-3.85,0,-7.35)]
const BOUNCES := [Vector3(-5.1,0,4.9),Vector3(5.15,0,4.1),Vector3(-3.2,0,-5.8)]
const CATAPULTS := [Vector3(-6.15,0,-4.85),Vector3(-5.8,0,6.6)]
const PIPE_MOUTHS := [Vector3(-5.75,0,6.65),Vector3(5.75,0,6.65)]
const FLIGHT_RADIUS := 3.6
const TETHER_GRACE := 2.0
const BOMBING_PASSES := 2
const RETURN_SPEED := 6.2
enum Flight { AVAILABLE, TOWED, BOMBING, RETURNING }

var phases: Array[Node3D] = []
var opening: Array[Node3D] = []
var cracked := [false,false]
var brass: Material
var ice: Material
var dark: Material
var orange: Material
var mint: Material
var clock := 0.0
var cart: Node3D
var cart_handle: Node3D
var cart_segment := 0
var cart_stroke := 0.0
var track_glow: MeshInstance3D
var gates: Array[Node3D] = []
var gate_index := 0
var plane: Sprite3D
var plane_pos := Vector3.ZERO
var approach_from := Vector3.ZERO
var flight_state := Flight.AVAILABLE
var time_unlinked := 0.0
var stop_after_pass := 0
var flight_layer := 0
var flight_mask := 0
var air_link: MeshInstance3D
var aircraft_shadow: MeshInstance3D
var windsock: Node3D
var gate_missed := false
var wind_ribbons: Array[MeshInstance3D] = []
var coin: Node3D
var coin_art: Node3D
var coin_stamp: Sprite3D
var coin_shadow: MeshInstance3D
var stamps: Array[ImageTexture] = []
var stamp := 0
var springs: Array[Node3D] = []
var catapults: Array[Node3D] = []
var carried_to_spring := false
var bounce_index := 0
var launch_origin := Vector3.ZERO
var bounce_time := 0.0
var bounce_duration := 1.0
var missed_coins := 0
var pipes: Array[Node3D] = []
var steam: Array[Node3D] = []
var dropped := false
var drop_site := Vector3.ZERO
var installed := false
var wheel: Node3D
var drain_time := 0.0
var locked_outlet := -1

func _group(parent: Node3D, at: Vector3) -> Node3D:
	var result := Node3D.new()
	parent.add_child(result)
	result.position = at
	return result

func _build_arena() -> void:
	brass = Art.material(HONEY,0.48,0.16)
	ice = Art.material(SKY,0.60)
	mint = Art.material(MINT,0.66)
	dark = Art.material(Color("#34474e"),0.03,0.38)
	orange = Art.material(Color("#f39666"),0.57)
	for i in 3:
		phases.append(_group(self,Vector3.ZERO))
		phases[i].visible = i==0
	var air := guest_slot==Guest.Guest.BLAZE_KEATON
	if not air:
		stamps.append(_stamp_texture(0))
		stamps.append(_stamp_texture(1))
	for i in 2:
		var site: Vector3
		if air:
			site = [Vector3(-3.85,0,4.25),Vector3(-3.85,0,-5.05)][i]
		else:
			site = [Vector3(-3.65,0,2.95),Vector3(4.80,0,-3.95)][i]
		var prop := _group(phases[0],site)
		opening.append(prop)
		if air:
			_make_crates(prop)
		else:
			_make_block(prop,i)
	if air:
		_build_airport()
	else:
		_build_plumbing()

func _make_crates(prop: Node3D) -> void:
	var timber := Art.material(Color("#a8774a"),0,0.12)
	for i in 3:
		var box := _group(prop,Vector3((i-1)*0.68,0.38+0.12*(i%2),0.18*(i%2)))
		box.rotation.y = (i-1)*0.09
		Art.box(box,Vector3.ZERO,Vector3(0.74,0.75,0.83),timber)
		for x in [-0.24,0.24]:
			Art.box(box,Vector3(x,0,0),Vector3(0.055,0.78,0.86),dark)
		Art.box(box,Vector3(0,0,0.43),Vector3(0.65,0.075,0.035),brass).rotation.z = -0.72
	# The four corners duplicate a bomb footprint. Actual bombs leave the same footprint.
	for i in 4:
		var corner := _group(prop,Vector3.ZERO)
		corner.rotation.y = i*PI*0.5
		Art.box(corner,Vector3(0.81,0.07,1.08),Vector3(0.59,0.05,0.09),orange)
		Art.box(corner,Vector3(1.08,0.07,0.81),Vector3(0.09,0.05,0.59),orange)

func _make_block(prop: Node3D, kind: int) -> void:
	Props.block(prop,brass)
	for label in prop.find_children("*","Label3D",false,false):
		label.free()
	_stamp_at(prop,Vector3(0,1.30,0.47),kind,0.58)
	Art.ring(prop,Vector3.UP*0.07,1.02,0.1,brass)
	for i in 2:
		var sole := Art.box(prop,Vector3((i-0.5)*0.43,0.09,0.55),Vector3(0.26,0.035,0.50),brass)
		sole.rotation.y=(i-0.5)*0.42
	# A broken zigzag on each lid shows where another stomp will split the housing.
	Art.strut(prop,Vector3(-0.40,1.68,0.1),Vector3(-0.05,1.68,0.17),0.05,dark)
	Art.strut(prop,Vector3(-0.05,1.68,0.17),Vector3(0.22,1.68,-0.1),0.05,dark)

func on_attack_sweep(attack: Node3D, before: float, after: float, game: Node3D) -> void:
	var flight := attack as Attack
	if stage!=0 or solved or not is_instance_valid(flight) or flight.source!=enemy or not flight.locked:
		return
	var air := guest_slot==Guest.Guest.BLAZE_KEATON
	var kind := Attack.Piece.BOMB if air else Attack.Piece.STOMP
	for track: Attack.Track in flight.tracks:
		if track.kind!=kind or after<track.harmful_from or before>=track.harmful_from:
			continue
		var spot := Vector2(track.points[0])
		var landed := to_local(flight.to_global(Vector3(spot.x,0,spot.y)))
		for i in opening.size():
			if cracked[i] or landed.distance_to(opening[i].position)>track.radius+0.65:
				continue
			cracked[i] = true
			var at := opening[i].global_position
			opening[i].hide()
			game.spark(at+Vector3.UP*0.55,HONEY,1.3)
			game.wave(at,1.48,HONEY,0.38)
			game.audio.play("impact")
			if not cracked[1-i]:
				var other := opening[1-i].global_position
				game.beam(at+Vector3.UP*0.12,other+Vector3.UP*0.12,HONEY,0.065,0.42)
				game.wave(other,1.22,HONEY,0.45)
			if cracked[0] and cracked[1]:
				stage = 1
				phases[0].hide()
				phases[1].show()
				if air:
					game.wave(cart.global_position,1.10,HONEY,0.55)
				else:
					stamp = i
					coin_stamp.texture = stamps[stamp]
					launch_origin = opening[i].position
					_launch_coin(game)
				return

func _chevron(parent: Node3D, at: Vector3, direction: Vector3, radius: float, surface: Material) -> void:
	var side := direction.cross(Vector3.UP)
	for sign_x in [-1,1]:
		Art.strut(parent,at-direction*radius+side*radius*sign_x,at,0.065,surface)

func _build_airport() -> void:
	var yard := phases[1]
	for i in range(CART_RAIL.size()-1):
		var a: Vector3 = CART_RAIL[i]
		var b: Vector3 = CART_RAIL[i+1]
		var direction := a.direction_to(b)
		var side := direction.cross(Vector3.UP)*0.43
		for s in [-1,1]:
			Art.strut(yard,a+side*s+Vector3.UP*0.054,b+side*s+Vector3.UP*0.054,0.07,dark)
		for n in ceili(a.distance_to(b)/1.45):
			var center := a.lerp(b,n/float(ceili(a.distance_to(b)/1.45)))+Vector3.UP*0.065
			_chevron(yard,center,direction,0.20,brass)
	cart = _group(yard,CART_RAIL[0])
	Art.box(cart,Vector3.UP*0.32,Vector3(1.08,0.40,1.22),dark)
	Art.box(cart,Vector3.UP*0.69,Vector3(0.86,0.48,0.83),orange)
	for x in [-0.57,0.57]:
		for z in [-0.40,0.40]:
			Art.cylinder(cart,Vector3(x,0.26,z),0.23,0.23,0.17,dark,10).rotation.z=PI/2
	for y in [0.56,0.67,0.78]:
		Art.box(cart,Vector3(0,y,0.44),Vector3(0.59,0.045,0.035),dark)
	cart_handle = _group(yard,Vector3.ZERO)
	for x in [-0.42,0.42]:
		Art.strut(cart_handle,Vector3(x,0.35,0.54),Vector3(x,0.90,0),0.095,brass)
	Art.strut(cart_handle,Vector3(-0.46,0.90,0),Vector3(0.46,0.90,0),0.13,brass)
	track_glow = Art.ring(cart_handle,Vector3.UP*0.055,0.61,0.08,brass)
	_sync_handle()
	var threshold := _group(yard,CART_RAIL[-1])
	Art.ring(threshold,Vector3.UP*0.06,0.95,0.12,ice)
	for i in 4:
		Art.orb(threshold,Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)*0.88+Vector3.UP*0.14,0.10,ice,8)
	var strip := phases[2]
	var previous: Vector3 = CART_RAIL[-1]
	for i in FLIGHT_GATES.size():
		var pt: Vector3 = FLIGHT_GATES[i]
		var gate := _group(strip,pt)
		gates.append(gate)
		for side in [-1,1]:
			Art.cylinder(gate,Vector3(side*1.33,0.17,0),0.18,0.24,0.32,dark,8)
			Art.orb(gate,Vector3(side*1.33,0.42,0),0.16,ice,8)
		Art.box(gate,Vector3.UP*0.055,Vector3(2.72,0.03,0.10),ice)
		var streamer:=Art.box(gate,Vector3(1.33,0.53,0),Vector3(0.68,0.06,0.14),orange)
		wind_ribbons.append(streamer)
		var direction := previous.direction_to(pt)
		for n in 3:
			_chevron(strip,previous.lerp(pt,(n+0.5)/3.0)+Vector3.UP*0.08,direction,0.22,ice)
		previous=pt
	aircraft_shadow=Art.ring(strip,Vector3.ZERO,0.96,0.12,ice)
	air_link=Art.box(strip,Vector3.ZERO,Vector3(0.08,0.033,1),ice)
	windsock=_group(strip,Vector3(-0.65,0,-0.25))
	Art.cylinder(strip,windsock.position+Vector3.UP*0.82,0.06,0.08,1.64,dark,8)
	for i in 4:
		Art.cylinder(windsock,Vector3(0.18+i*0.24,1.59-i*0.035,0),0.19-0.023*i,0.20-0.023*i,0.25,orange if i%2==0 else lit,8).rotation.z=PI/2

func cart_direction() -> Vector3:
	var a: Vector3 = CART_RAIL[cart_segment]
	return a.direction_to(CART_RAIL[cart_segment+1])

func _sync_handle() -> void:
	var direction := cart_direction()
	cart_handle.position = cart.position-direction*0.98
	cart_handle.rotation.y = atan2(direction.x,direction.z)

func _push_cart(dt: float, game: Node3D, local: Vector3) -> void:
	var direction := cart_direction()
	var from_cart := local-cart.position
	var in_lane := absf(from_cart.dot(direction.cross(Vector3.UP)))<0.85
	var behind := from_cart.dot(direction)
	var pressing: bool = game.mage.velocity.dot(direction)>0.30
	var contact := in_lane and behind>=-1.62 and behind<=0.28 and pressing
	track_glow.material_override = mint if contact else brass
	if not contact:
		return
	var finish: Vector3 = CART_RAIL[cart_segment+1]
	var travel := minf(2.45*dt,cart.position.distance_to(finish))
	cart.position += direction*travel
	cart_stroke += travel
	# A solid handle keeps the player behind a rolling cart; walking away is always free.
	if behind> -0.69:
		game.mage.move_and_collide(-direction*(behind+0.69))
	_sync_handle()
	if cart.position.distance_to(finish)<0.03:
		if cart_segment<CART_RAIL.size()-2:
			cart_segment+=1
			_sync_handle()
			game.wave(cart_handle.global_position,0.66,HONEY,0.30)
		else:
			_begin_approach(game)

func _begin_approach(game: Node3D) -> void:
	stage=2
	phases[1].hide()
	phases[2].show()
	enemy.disarm()
	# Disarming restores the ordinary body after any interrupted attack motion.
	flight_layer = enemy.collision_layer
	flight_mask = enemy.collision_mask
	enemy.collision_layer=0
	enemy.collision_mask=0
	plane_pos=CART_RAIL[-1]
	flight_state = Flight.RETURNING
	plane=enemy.vehicle_pixels.duplicate() as Sprite3D
	enemy.add_child(plane)
	enemy.rig.hide()
	plane.show()
	plane.scale=Vector3.ONE*1.45
	plane.rotation.x = -atan2(14,15.8)
	plane.position=Vector3.UP*2.1
	aircraft_shadow.position=plane_pos+Vector3.UP*0.10
	game.wave(to_global(plane_pos),1.42,SKY,0.48)
	game.audio.play("signal")

func _break_tether(game: Node3D) -> void:
	flight_state = Flight.BOMBING
	time_unlinked = 0.0
	stop_after_pass = enemy.completed_moves + BOMBING_PASSES
	air_link.hide()
	aircraft_shadow.material_override = brass
	plane.hide()
	enemy.rig.show()
	enemy.collision_layer = flight_layer
	enemy.collision_mask = flight_mask
	enemy.disarmed = false
	enemy.next_activation = enemy.clock
	game.spark(enemy.global_position + Vector3.UP, HONEY, 1.3)
	game.audio.play("chain")

func _recover_aircraft(dt: float, game: Node3D) -> void:
	if flight_state == Flight.BOMBING:
		if enemy.completed_moves < stop_after_pass:
			return
		enemy.disarm()
		enemy.collision_layer = 0
		enemy.collision_mask = 0
		enemy.rig.hide()
		plane.show()
		flight_state = Flight.RETURNING
		game.wave(to_global(plane_pos), 1.24, SKY, 0.42)
	var destination := to_global(plane_pos)
	var direction := enemy.global_position.direction_to(destination)
	enemy.global_position = enemy.global_position.move_toward(destination, RETURN_SPEED * dt)
	plane.position.y = 1.60
	plane.rotation.z = -direction.x * 0.36
	if enemy.global_position.is_equal_approx(destination):
		flight_state = Flight.AVAILABLE
		aircraft_shadow.material_override = ice
		game.wave(destination, FLIGHT_RADIUS, SKY, 0.48)
		game.audio.play("signal")

func _land(dt: float, game: Node3D, local: Vector3) -> void:
	if flight_state == Flight.BOMBING or flight_state == Flight.RETURNING:
		_recover_aircraft(dt, game)
		return
	var goal: Vector3 = FLIGHT_GATES[gate_index]
	var offset := local-plane_pos
	var length := offset.length()
	var wind := sin(clock*1.26+0.38)*1.12
	windsock.rotation.y = 0 if wind>=0 else PI
	windsock.rotation.z = -0.10-0.12*absf(wind)
	var linked := length<FLIGHT_RADIUS
	if linked:
		flight_state = Flight.TOWED
		time_unlinked = 0.0
	elif flight_state == Flight.TOWED:
		time_unlinked += dt
		if time_unlinked + 0.000001 >= TETHER_GRACE:
			_break_tether(game)
			return
	aircraft_shadow.material_override = mint if linked else (orange if flight_state == Flight.TOWED else ice)
	air_link.visible = flight_state == Flight.TOWED and length > 0.30
	if air_link.visible:
		# The line reels back into the aircraft as the two-second window expires.
		var reach := length if linked else FLIGHT_RADIUS * (1.0 - time_unlinked / TETHER_GRACE)
		air_link.position = plane_pos + offset.normalized() * reach * 0.5 + Vector3.UP * 0.11
		air_link.rotation.y=atan2(offset.x,offset.z)
		air_link.scale = Vector3(1.0 if linked else 1.6, 1.0, reach)
		air_link.material_override = ice if linked else orange
	if linked and length>0.26:
		plane_pos += offset.normalized()*minf(length,2.22*dt)
		plane_pos.x += wind*dt
		plane_pos.x=clampf(plane_pos.x,-7.25,-0.40)
		# A missed gate lets the aircraft crab sideways at the threshold.
		plane_pos.z=clampf(plane_pos.z,goal.z,5.60)
		if plane_pos.z<=goal.z+0.10 and absf(plane_pos.x-goal.x)>1.0 and not gate_missed:
			gate_missed=true
			plane_pos.z+=1.08
			game.wave(to_global(plane_pos),0.90,HONEY,0.42)
			game.audio.play("impact")
	aircraft_shadow.position=plane_pos+Vector3.UP*0.10
	enemy.global_position=to_global(plane_pos)
	plane.position.y=lerpf(2.1,0.35,clampf((4.85-plane_pos.z)/12.2,0,1))
	plane.rotation.z = wind*0.16+clampf(offset.x,-1,1)*0.22
	for i in gates.size():
		gates[i].visible=i>=gate_index
		gates[i].scale.y=1.0+0.21*sin(clock*5) if i==gate_index else 0.45
		wind_ribbons[i].visible=i==gate_index
		wind_ribbons[i].position.x=1.33+0.30*tanh(wind*2.8)
		wind_ribbons[i].rotation.y=0.12*sin(clock*7.0)
	if absf(plane_pos.x-goal.x)<0.99 and plane_pos.z<goal.z+0.30:
		game.wave(to_global(goal),1.06,SKY,0.32)
		gate_index+=1
		gate_missed=false
		if gate_index==FLIGHT_GATES.size():
			solved=true


func _stamp_texture(kind: int) -> ImageTexture:
	var image := Image.create_empty(21,21,false,Image.FORMAT_RGBA8)
	var pixels: Array[Vector2i] = []
	for y in 21:
		for x in 21:
			var point := Vector2(x-10,y-10)
			var ink: bool
			if kind==0:
				var axis := mini(absi(x-10),absi(y-10))<=1
				var diagonal := absi(absi(x-10)-absi(y-10))<=1
				ink = point.length()<=4.1 or (point.length()>=6.0 and point.length()<=8.5 and (axis or diagonal))
			else:
				ink = point.length()<=8.0 and point.distance_to(Vector2(3.6,-2.2))>=6.9
			if ink:
				pixels.append(Vector2i(x,y))
	for px in pixels:
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			image.set_pixelv(px+offset,Color("#2a3440"))
	for px in pixels:
		image.set_pixelv(px,HONEY if kind==0 else Color("#d2f6ff"))
	return ImageTexture.create_from_image(image)

func _stamp_at(parent: Node3D, at: Vector3, kind: int, width: float) -> Sprite3D:
	var stamp_sprite := Sprite3D.new()
	stamp_sprite.texture = stamps[kind]
	stamp_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stamp_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stamp_sprite.pixel_size = width/21
	stamp_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stamp_sprite.position = at
	parent.add_child(stamp_sprite)
	return stamp_sprite

func _build_plumbing() -> void:
	for pt in BOUNCES:
		var spring := _group(phases[1],pt)
		springs.append(spring)
		Art.cylinder(spring,Vector3.UP*0.13,0.77,0.87,0.23,dark,8)
		for i in 3:
			Art.ring(spring,Vector3.UP*(0.19+i*0.14),0.54-i*0.05,0.09,brass)
		Art.cylinder(spring,Vector3.UP*0.62,0.66,0.57,0.14,orange,8)
		Art.ring(spring,Vector3.UP*0.72,0.42,0.10,brass)
	for pt in CATAPULTS:
		var launcher := _group(phases[1],pt)
		catapults.append(launcher)
		for j in 4:
			Art.ring(launcher,Vector3.UP*(0.20+j*0.14),0.51,0.09,brass)
		Art.cylinder(launcher,Vector3.UP*0.78,0.81,0.63,0.18,orange,8)
		Art.ring(launcher,Vector3.UP*0.90,0.42,0.12,lit)
		launcher.hide()
	coin=_group(self,Vector3.ZERO)
	coin_art=_group(coin,Vector3.ZERO)
	Props.coin(coin_art)
	coin_stamp=_stamp_at(coin,Vector3(0,0.74,0.10),0,0.56)
	coin.hide()
	coin_shadow=Art.ring(phases[1],Vector3.ZERO,0.65,0.10,brass)
	for i in PIPE_MOUTHS.size():
		var mouth := _group(phases[2],PIPE_MOUTHS[i])
		pipes.append(mouth)
		Props.pipe(mouth)
		mouth.scale=Vector3.ONE*1.28
		_stamp_at(mouth,Vector3(0,0.78,0.57),i,0.80)
		Art.ring(mouth,Vector3.UP*0.86,0.68,0.10,brass if i==0 else ice)
		for j in 4:
			var bar := Art.box(mouth,Vector3(0,0.85,0),Vector3(0.85,0.055,0.073),dark)
			bar.rotation.y=j*PI/4
	for z in [-2.80,0.65,3.75]:
		var row := _group(phases[2],Vector3(0,0,z))
		var jets := _group(row,Vector3.ZERO)
		steam.append(jets)
		for i in 21:
			var x := i-10.0
			var socket:=_group(row,Vector3(x,0,0))
			Art.cylinder(socket,Vector3.UP*0.08,0.21,0.27,0.12,dark,8)
			Art.ring(socket,Vector3.UP*0.15,0.18,0.052,ice)
			var jet:=_group(jets,Vector3(x,0,0))
			Art.cylinder(jet,Vector3.UP*0.39,0.09,0.15,0.69,ice,6)
			Art.orb(jet,Vector3(0.04,0.78,0),0.135,mint,8)
	wheel=_group(phases[2],Vector3.ZERO)
	Art.ring(wheel,Vector3.UP*0.94,0.82,0.13,brass)
	for i in 8:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		Art.strut(wheel,dir*0.18+Vector3.UP*0.94,dir*0.82+Vector3.UP*0.94,0.08,brass)
	wheel.hide()

func _launch_coin(game: Node3D) -> void:
	bounce_time=0
	var next: Vector3=BOUNCES[bounce_index]
	# A coin which was missed rebounds vertically in the same cup.
	bounce_duration=maxf(1.12,launch_origin.distance_to(next)/3.35+0.30)
	coin.position=launch_origin
	coin.show()
	game.wave(to_global(next),1.00,HONEY,0.50)
	game.audio.play("signal")
	for i in springs.size():
		springs[i].visible=i>=bounce_index
		springs[i].scale.y=1 if i==bounce_index else 0.40

func _juggle(dt: float, game: Node3D, local: Vector3) -> void:
	if carried_to_spring:
		var launcher:=catapults[bounce_index-1]
		launcher.scale.y=0.85+0.23*sin(clock*6)
		coin.position=local+Vector3(0.44,0.63,0)
		if local.distance_to(launcher.position)<0.98:
			carried_to_spring=false
			launch_origin=launcher.position
			launcher.hide()
			coin_shadow.show()
			_launch_coin(game)
		return
	bounce_time+=dt
	var next: Vector3=BOUNCES[bounce_index]
	var u:=clampf(bounce_time/bounce_duration,0,1)
	coin.position=launch_origin.lerp(next,u)
	coin.position.y=sin(u*PI)*(2.2 if launch_origin.distance_to(next)>1 else 1.3)
	coin_art.rotation.y=sin(clock*6)*0.68
	coin_shadow.position=Vector3(coin.position.x,0.085,coin.position.z)
	coin_shadow.scale=Vector3.ONE*(1-0.22*sin(PI*u))
	springs[bounce_index].scale.y=0.78+0.24*sin(clock*7)
	if u>=0.68 and coin.position.y<0.98 and Vector2(local.x-coin.position.x,local.z-coin.position.z).length()<1.07:
		game.spark(coin.global_position+Vector3.UP*0.64,HONEY,0.78)
		game.audio.play("clear")
		launch_origin=Vector3(coin.position.x,0,coin.position.z)
		bounce_index+=1
		if bounce_index<BOUNCES.size():
			carried_to_spring=true
			var launcher:=catapults[bounce_index-1]
			launcher.show()
			for spring in springs: spring.hide()
			coin_shadow.hide()
			game.beam(coin.global_position+Vector3.UP*0.24,launcher.global_position+Vector3.UP*0.48,HONEY,0.06,0.35)
			game.wave(launcher.global_position,0.92,HONEY,0.45)
		else:
			stage=2
			phases[1].hide()
			phases[2].show()
			coin.scale=Vector3.ONE*0.90
			for mouth in pipes:
				game.wave(mouth.global_position,0.88,MINT,0.36)
	elif u>=1:
		missed_coins+=1
		launch_origin=next
		_launch_coin(game)

func gap_x(row: int) -> float:
	return (-4.15 if row%2==0 else 4.15)+sin(clock*0.9+0.8+row*2.65)*1.85

func _steam_contact(local: Vector3) -> bool:
	for j in steam.size():
		var gap:=gap_x(j)
		var row_z:=steam[j].get_parent_node_3d().position.z
		if absf(local.z-row_z)<0.49:
			var nozzle:=roundf(local.x)
			if absf(nozzle-gap)>1.40 and absf(nozzle-local.x)<0.59:
				return true
	return false

func _deliver(dt: float, game: Node3D, local: Vector3) -> void:
	for j in steam.size():
		var gap:=gap_x(j)
		var jets:=steam[j]
		for i in jets.get_child_count():
			var jet:=jets.get_child(i) as Node3D
			var clearance:=absf(jet.position.x-gap)
			jet.visible=clearance>1.05 and not installed
			if jet.visible:
				jet.scale.y=(0.19 if clearance<=1.4 else 0.89)*(1+0.17*sin(clock*8.5+i*0.77))
	if installed:
		drain_time+=dt
		var u:=minf(drain_time/0.72,1.0)
		var mouth:=pipes[stamp].position
		coin.position=mouth+Vector3(0.5*cos(u*TAU),1.4*(1-u),0.5*sin(u*TAU))*(1-u)
		coin.scale=Vector3.ONE*(1-u)
		wheel.rotation.y=u*TAU
		wheel.scale=Vector3.ONE*(1-u)
		enemy.global_position=to_global(approach_from.lerp(mouth,smoothstep(0,1,u)))
		enemy.rig.position.y=sin(PI*u)*1.4
		enemy.rig.scale=enemy.rig_pose.basis.get_scale().lerp(Vector3.ONE*0.25,u)
		solved=u>=1
		return
	if dropped:
		coin.position=drop_site+Vector3.UP*(0.05+0.14*absf(sin(clock*5)))
		if local.distance_to(drop_site)<0.85:
			dropped=false
			game.wave(coin.global_position,0.64,HONEY,0.25)
		return
	if _steam_contact(local):
		var approach_side:=1.0 if have_last and last_pos.z>local.z else -1.0
		drop_site=local+Vector3.BACK*approach_side*1.72
		dropped=true
		game.spark(to_global(local+Vector3.UP*0.54),SKY,0.80)
		game.audio.play("impact")
		return
	coin.position=local+Vector3(0.47,0.64,0)
	coin_art.rotation.y=sin(clock*4)*0.30
	for i in pipes.size():
		if local.distance_to(pipes[i].position)>1.14:
			if locked_outlet==i: locked_outlet=-1
			continue
		if i!=stamp:
			if locked_outlet!=i:
				locked_outlet=i
				game.wave(pipes[i].global_position,0.88,SKY,0.30)
				game.audio.play("impact")
			return
		installed=true
		enemy.disarm()
		enemy.collision_layer=0
		enemy.collision_mask=0
		approach_from=to_local(enemy.global_position)
		wheel.position=pipes[i].position
		wheel.show()
		game.wave(wheel.global_position,1.38,HONEY,0.38)
		game.audio.play("signal")
		return
 
func _tick_arena(delta: float, game: Node3D, local: Vector3) -> void:
	clock+=delta
	if stage==0:
		return
	if guest_slot==Guest.Guest.BLAZE_KEATON:
		if stage==1:
			_push_cart(delta,game,local)
		else:
			_land(delta,game,local)
	elif stage==1:
		_juggle(delta,game,local)
	else:
		_deliver(delta,game,local)

func finish_effect(game: Node3D) -> void:
	if guest_slot==Guest.Guest.BLAZE_KEATON:
		game.beam(enemy.global_position+Vector3.UP*0.16,enemy.global_position+Vector3.BACK*2.1,SKY,0.10,0.38)
	else:
		var mouth:=pipes[stamp].global_position+Vector3.UP*1.0
		game.beam(coin.global_position+Vector3.UP*0.65,mouth,HONEY,0.12,0.38)
		game.wave(mouth,1.35,MINT,0.45)

