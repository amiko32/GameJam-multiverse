extends "res://scripts/arcade_trial.gd"

const Attack = preload("res://scripts/arcade_attack.gd")
const MINT := Color("#8ff0bf")
const GOLD := Color("#f9cb78")
const SCARLET := Color("#d55d4d")
const WHEEL_PATH := [Vector3(-4.8,0,5.0), Vector3(-6.5,0,0.6), Vector3(-4.2,0,-4.8), Vector3(0.6,0,-5.8), Vector3(5.4,0,-3.8)]
const BARRIERS := [Vector3(-5.4,0,-2.3), Vector3(4.55,0,5.65)]
const SLALOM := [Vector3(-4.8,0,3.4),Vector3(4.8,0,0.0),Vector3(-4.9,0,-3.8),Vector3(4.9,0,3.8),Vector3(0,0,-6.8)]
const FORKS := [1,3]
const SCREENS := [Vector3(-4.4,0,3.6),Vector3(4.9,0,-3.8)]
const DUMMIES := [Vector3(-4.4,0,-3.8), Vector3(4.5,0,3.8)]
const CLEATS := [Vector3(5.9,0,-4.0),Vector3(-5.9,0,4.1)]
const FAIRLEADS := [Vector3(-4.8,0,5.7),Vector3(5.0,0,-5.7)]
const GONG := Vector3(-0.8,0,0.1)
const GONG_RADIUS := 3.65

var phases: Array[Node3D] = []
var elapsed := 0.0
var paint: Material
var hazard: Material
var timber: Material
var cream: Material
var wheel: Node3D
var rim: Node3D
var wheel_section := 1
var bypass := PackedVector3Array()
var bypass_cursor := -1
var misses := 0
var deflected := false
var hoops: Dictionary[int,Node3D] = {}
var targets: Array[Node3D] = []
var broken := [false,false]
var previous_drift := -1
var gates: Array[Node3D] = []
var gate_index := 0
var lamps: Array[MeshInstance3D] = []
var trainers: Array[Node3D] = []
var ribbons: Array[Node3D] = []
var captured := [false,false]
var held_ribbon := -1
var silk: MeshInstance3D
var pins: Array[Node3D] = []
var fairleads: Array[Node3D] = []
var threaded := false
var dyes: Array[Material] = []
var bruise_wait := 0.0
var capstan: Node3D
var handle: Node3D
var teeth: Array[MeshInstance3D] = []
var winding := 0.0
var winding_sign := 0.0
var unwound := 0.0
var handle_angle := PI*0.5
var gripped := false
var mallet: Node3D
var release_age := -1.0
var shields: Array[Node3D] = []

func _child(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func _build_arena() -> void:
	paint = Art.material(MINT if guest_slot==Guest.Guest.ALBER else GOLD,0.64)
	hazard = Art.material(SCARLET,0.45)
	timber = Art.material(Color("#593e3a"))
	cream = Art.material(Color("#f6e7c6"),0.25)
	for i in 3:
		var phase := _child(self)
		phases.append(phase)
		phase.visible = i == 0
	if guest_slot == Guest.Guest.ALBER:
		_build_pit()
		for at in BARRIERS: _build_target(phases[1],at,true)
		for i in SLALOM.size(): _build_gate(i)
	else:
		dyes=[Art.material(Color("#ffe7a0"),0.85),Art.material(Color("#a5e9ec"),0.79)]
		for at in SCREENS: _build_target(phases[0],at,false)
		for i in DUMMIES.size():
			_build_trainer(i)
			_build_cleat(i)
		silk = Art.box(phases[1],Vector3.ZERO,Vector3(0.10,0.05,1.0),paint)
		silk.hide()
		_build_gong()

func _build_pit() -> void:
	var pit := phases[0]
	for i in range(1,WHEEL_PATH.size()):
		var a: Vector3 = WHEEL_PATH[i-1]
		var b: Vector3 = WHEEL_PATH[i]
		var forward := a.direction_to(b)
		var flank := Vector3(-forward.z,0,forward.x)
		for sign_: int in [-1,1]:
			var offset := flank * 0.51 * sign_ + Vector3.UP*0.075
			Art.strut(pit,a+offset,b+offset,0.085,standby)
		for j in 2:
			var p := a.lerp(b,0.35+j*0.40) + Vector3.UP*0.09
			Art.strut(pit,p-forward*0.28+flank*0.26,p,0.082,paint)
			Art.strut(pit,p-forward*0.28-flank*0.26,p,0.082,paint)
	wheel = _child(pit,WHEEL_PATH[0])
	rim = _child(wheel,Vector3.UP*0.67)
	var dark := Art.material(Color("#322f3a"))
	var rubber := Art.cylinder(rim,Vector3.ZERO,0.68,0.68,0.38,dark,16)
	rubber.rotation.z = PI/2.0
	for sx: int in [-1,1]:
		var center := Vector3.RIGHT*0.204*sx
		var side := Art.ring(rim,center,0.47,0.078,paint)
		side.rotation.z = PI/2.0
		for n in 4:
			var tip := Vector3(0,cos(n*PI/2.0),sin(n*PI/2.0))*0.40
			Art.strut(rim,center,center+tip,0.09,cream)
	var rack := _child(pit,WHEEL_PATH.back())
	Art.box(rack,Vector3.UP*0.11,Vector3(1.82,0.22,1.54),timber)
	for side: int in [-1,1]:
		Art.box(rack,Vector3(side*0.63,0.48,0),Vector3(0.19,0.90,1.22),cream)
		Art.orb(rack,Vector3(side*0.63,0.98,0),0.17,paint)
	Art.ring(rack,Vector3.UP*0.83,0.68,0.07,paint).rotation.z=PI/2.0
	for index: int in FORKS:
		var junction: Vector3=WHEEL_PATH[index]
		var loop:=_runoff(index)
		var start:=junction
		for end in loop:
			Art.strut(pit,start+Vector3.UP*0.052,end+Vector3.UP*0.052,0.085,standby)
			start=end
		var hoop:=_child(pit,junction)
		hoops[index]=hoop
		hoop.visible=index==FORKS[0]
		Art.ring(hoop,Vector3.UP*0.07,1.32,0.105,paint)
		for sx: int in [-1,1]:
			var cone:=Vector3.RIGHT*sx*1.45
			Art.cylinder(hoop,cone+Vector3.UP*0.23,0.08,0.25,0.45,hazard,8)
			Art.ring(hoop,cone+Vector3.UP*0.27,0.13,0.04,cream)
	_face_wheel(WHEEL_PATH[1])

func _runoff(index: int) -> PackedVector3Array:
	var fork: Vector3=WHEEL_PATH[index]
	var front: Vector3=WHEEL_PATH[index-1].direction_to(fork)
	var outside:=Vector3(front.z,0,-front.x)
	if outside.dot(fork.direction_to(WHEEL_PATH[index+1]))>0: outside=-outside
	var route:=PackedVector3Array()
	for offset: Vector3 in [front*1.8,front*2.3+outside*1.8,outside*1.95,Vector3.ZERO]:
		route.append((fork+offset).clamp(Vector3(-8.6,0,-8.2),Vector3(8.6,0,8.2)))
	return route

func _face_wheel(goal: Vector3) -> void:
	var forward: Vector3 = wheel.position.direction_to(goal)
	wheel.rotation.y = atan2(-forward.x,-forward.z)

func _build_target(parent: Node3D,at: Vector3,road: bool) -> void:
	var form := _child(parent,at)
	targets.append(form)
	if road:
		for sign_: int in [-1,1]:
			Art.box(form,Vector3(sign_*1.04,0.39,0.0),Vector3(0.17,0.78,0.38),timber)
			Art.orb(form,Vector3(sign_*1.04,1.04,0),0.15,hazard)
		Art.box(form,Vector3.UP*0.64,Vector3(2.62,0.52,0.19),cream)
		for i in 5:
			var stripe := Art.box(form,Vector3(-0.99+i*0.49,0.64,0.106),Vector3(0.18,0.45,0.025),hazard)
			stripe.rotation.z = -0.43
	else:
		for sign_: int in [-1,1]:
			Art.box(form,Vector3(sign_*1.12,0.88,0),Vector3(0.13,1.76,0.18),timber)
			Art.box(form,Vector3(sign_*1.12,0.11,0),Vector3(0.27,0.16,0.85),timber)
		Art.box(form,Vector3.UP*1.70,Vector3(2.38,0.14,0.17),timber)
		for i in 5:
			Art.box(form,Vector3(-0.81+i*0.41,0.94,0),Vector3(0.39,1.38,0.052),cream)
		# The ink bullseye stains both sides of the paper screen.
		for sign_: int in [-1,1]:
			var ring := Art.ring(form,Vector3(0,1.02,sign_*0.037),0.51,0.10,hazard)
			ring.rotation.x=PI/2.0
			Art.orb(form,Vector3(0,1.02,sign_*0.042),0.13,hazard)
	Art.ring(form,Vector3.UP*0.055,1.38,0.065,paint)

func _build_gate(index: int) -> void:
	var gate := _child(phases[2],SLALOM[index])
	gates.append(gate)
	gate.scale.x=1.25 if index==0 else (0.88 if index==3 else 1.0)
	for sx: int in [-1,1]:
		Art.box(gate,Vector3(sx*1.48,0.10,0),Vector3(0.39,0.20,0.66),timber)
		Art.strut(gate,Vector3(sx*1.48,0,0),Vector3(sx*1.48,1.79,0),0.11,cream)
	var lamp := Art.box(gate,Vector3.UP*1.62,Vector3(2.98,0.25,0.08),standby)
	lamps.append(lamp)
	for i in 7:
		Art.box(gate,Vector3((i-3)*0.39,0.061,0),Vector3(0.21,0.035,0.17),cream)
	if index==SLALOM.size()-1:
		for i in 8:
			for row in 2:
				if (i+row)%2==0:
					Art.box(gate,Vector3((i-3.5)*0.36,1.55+row*0.13,0.05),Vector3(0.36,0.12,0.015),cream)
	gate.visible = index == 0
	if index==0: lamp.material_override=paint

func _build_trainer(index: int) -> void:
	var post := _child(phases[1],DUMMIES[index])
	Art.cylinder(post,Vector3.UP*0.20,0.45,0.62,0.40,timber,8)
	Art.cylinder(post,Vector3.UP*0.76,0.23,0.31,1.18,timber,8)
	Art.ring(post,Vector3.UP*0.055,2.58,0.058,paint)
	var spindle := _child(post)
	trainers.append(spindle)
	Art.strut(spindle,Vector3(-1.92,0.83,0),Vector3(2.16,0.83,0),0.14,timber)
	Art.orb(spindle,Vector3(-1.85,0.84,0),0.36,hazard,8)
	var ribbon := _child(spindle,Vector3(2.18,0.74,0))
	ribbons.append(ribbon)
	Art.orb(ribbon,Vector3.UP*0.28,0.18,dyes[index])
	for offset: float in [-0.12,0.12]:
		var cloth := Art.box(ribbon,Vector3(offset,0.00,0),Vector3(0.17,0.62,0.058),dyes[index])
		cloth.rotation.z=offset*1.6
	Art.ring(ribbon,Vector3.DOWN*0.69,0.45,0.075,dyes[index])

func _build_cleat(index: int) -> void:
	var guide:=_child(phases[1],FAIRLEADS[index])
	fairleads.append(guide)
	var forward: Vector3=FAIRLEADS[index].direction_to(CLEATS[index])
	guide.rotation.y=atan2(-forward.x,-forward.z)
	Art.cylinder(guide,Vector3.UP*0.12,0.40,0.57,0.24,timber,8)
	Art.cylinder(guide,Vector3.UP*0.58,0.18,0.24,0.90,cream,8)
	Art.cylinder(guide,Vector3.UP*0.78,0.34,0.34,0.26,dyes[index],12)
	Art.cylinder(guide,Vector3.UP*0.96,0.49,0.49,0.09,cream,12)
	for side: int in [-1,1]:
		Art.strut(guide,Vector3(side*0.47,0.48,0.1),Vector3(side*0.76,0.94,0.35),0.10,dyes[index])
	for j in 4:
		var lead: Vector3=FAIRLEADS[index].direction_to(DUMMIES[index])
		var a:=guide.to_local(to_global(FAIRLEADS[index]+lead*(1.05+j*0.68)))
		Art.box(guide,Vector3(a.x,0.07,a.z),Vector3(0.19,0.04,0.29),dyes[index])
	guide.hide()
	var pin:=_child(phases[1],CLEATS[index])
	pins.append(pin)
	Art.box(pin,Vector3.UP*0.11,Vector3(1.14,0.22,0.69),timber)
	for side: int in [-1,1]:
		Art.box(pin,Vector3(side*0.35,0.58,0),Vector3(0.12,0.92,0.16),cream)
	Art.ring(pin,Vector3.UP*0.92,0.42,0.10,dyes[index]).rotation.x=PI/2.0
	Art.ring(pin,Vector3.UP*0.069,0.85,0.085,dyes[index])
	pin.hide()

func _build_gong() -> void:
	var winch := _child(phases[2],GONG)
	for x: float in [-1.04,1.04]:
		Art.box(winch,Vector3(x,1.06,0),Vector3(0.19,2.12,0.22),timber)
		Art.box(winch,Vector3(x,0.095,0),Vector3(0.38,0.19,1.06),timber)
	Art.box(winch,Vector3.UP*2.1,Vector3(2.33,0.18,0.23),timber)
	var disk := Art.cylinder(winch,Vector3.UP*1.14,0.79,0.79,0.14,paint,24)
	disk.rotation.x=PI/2.0
	for x: float in [-0.40,0.40]:
		Art.strut(winch,Vector3(x,2.06,0),Vector3(x*0.8,1.82,0),0.05,cream)
	Art.ring(winch,Vector3(0,1.14,0.09),0.66,0.045,cream).rotation.x=PI/2.0
	mallet=_child(winch,Vector3(0,1.96,0.65))
	Art.box(mallet,Vector3.DOWN*0.46,Vector3(0.08,0.90,0.08),cream)
	Art.cylinder(mallet,Vector3.DOWN*0.89,0.22,0.23,0.58,timber,10).rotation.x=PI/2.0
	Art.ring(winch,Vector3.UP*0.062,GONG_RADIUS,0.085,standby)
	capstan=_child(winch)
	Art.strut(capstan,Vector3(0,0.25,0),Vector3(GONG_RADIUS,0.58,0),0.14,timber)
	handle=_child(capstan,Vector3(GONG_RADIUS,0,0))
	Art.box(handle,Vector3.UP*0.64,Vector3(0.27,0.61,0.93),cream)
	Art.ring(handle,Vector3.UP*0.072,0.60,0.095,paint)
	for i in 20:
		var angle:=i*TAU/20.0
		var mark:=Art.box(winch,Vector3(cos(angle)*GONG_RADIUS,0.076,sin(angle)*GONG_RADIUS),Vector3(0.35,0.055,0.20),standby)
		mark.rotation.y=-angle
		teeth.append(mark)
	# Broad brass guards intercept the same palm projectiles as the central gong.
	for angle: float in [-2.35,-0.28,1.68]:
		var shield:=_child(winch,Vector3(cos(angle),0,sin(angle))*GONG_RADIUS)
		shield.rotation.y=PI/2.0-angle
		shields.append(shield)
		for sx: int in [-1,1]:
			Art.box(shield,Vector3(sx*0.74,0.43,0),Vector3(0.095,0.86,0.19),timber)
		for i in 5:
			var x:=(i-2)*0.40
			Art.box(shield,Vector3(x,0.53+0.06*(2-abs(i-2)),0.0),Vector3(0.36,0.78,0.13),cream)
		Art.ring(shield,Vector3(0,0.57,0.083),0.28,0.066,paint).rotation.x=PI/2.0
	capstan.rotation.y=-handle_angle

func _next(game: Node3D) -> void:
	phases[stage].hide()
	stage+=1
	phases[stage].show()
	game.audio.play("signal")
	if guest_slot == Guest.Guest.ALBER and stage==1:
		previous_drift=enemy.activation_number
	if guest_slot == Guest.Guest.RYUDO and stage==2:
		var local:=to_local(game.mage.global_position)-GONG
		handle_angle=atan2(local.z,local.x)
		capstan.rotation.y=-handle_angle

func _tick_arena(delta: float,game: Node3D,local: Vector3) -> void:
	elapsed+=delta
	if guest_slot == Guest.Guest.ALBER:
		if stage==0: _roll_spare(delta,game,local)
		elif stage==2: _slalom(game,local)
	elif stage==1:
		_cross_dummies(delta,game,local)
	elif stage==2:
		_turn_handle(delta,game,local)

func _roll_spare(delta: float,game: Node3D,local: Vector3) -> void:
	var junction: Vector3=WHEEL_PATH[wheel_section]
	var goal: Vector3=bypass[bypass_cursor] if bypass_cursor>=0 else junction
	var previous:=wheel.position
	var forward:=previous.direction_to(goal)
	var alongside:=local.distance_to(previous)<1.30 and have_last and (local-last_pos).dot(forward)>delta*2.0
	var step:=minf(previous.distance_to(goal),delta*(3.8 if alongside else 2.25))
	wheel.position=wheel.position.move_toward(goal,step)
	rim.rotate_x(-step/0.68)
	var nearing:=bypass_cursor<0 or bypass_cursor==bypass.size()-1
	if wheel_section in FORKS and nearing and not deflected:
		var near_crossing:=wheel.position.distance_to(junction)<1.45
		if near_crossing and local.distance_to(wheel.position)<1.35:
			deflected=true
			game.wave(to_global(junction),1.32,MINT,0.30)
	if wheel.position.distance_squared_to(goal)>0.0001: return
	if bypass_cursor>=0:
		bypass_cursor+=1
		if bypass_cursor<bypass.size():
			_face_wheel(bypass[bypass_cursor])
			return
		bypass_cursor=-1
	if wheel_section in FORKS:
		if not deflected:
			misses+=1
			bypass=_runoff(wheel_section)
			bypass_cursor=0
			game.wave(to_global(junction),1.12,SCARLET,0.28)
			_face_wheel(bypass[0])
			return
		hoops[wheel_section].hide()
		if wheel_section==FORKS[0]:
			hoops[FORKS[1]].show()
			game.wave(hoops[FORKS[1]].global_position,1.42,MINT,0.36)
		deflected=false
	if wheel_section+1==WHEEL_PATH.size():
		game.wave(wheel.global_position,1.8,MINT,0.38)
		_next(game)
	else:
		wheel_section+=1
		_face_wheel(WHEEL_PATH[wheel_section])

func on_attack_sweep(attack: Node3D,before: float,after: float,game: Node3D) -> void:
	var road:=guest_slot==Guest.Guest.ALBER
	if not road and stage==2 and not solved:
		for palm in attack.tracks:
			if palm.kind!=Attack.Piece.PALM or palm.harmful_from==INF: continue
			if _blocks_palm(attack,palm,before,after,to_global(GONG)):
				_absorb(palm,after,game,to_global(GONG))
				continue
			for shield in shields:
				for offset: float in [-0.64,0.0,0.64]:
					var guard:=shield.to_global(Vector3.RIGHT*offset)
					if _blocks_palm(attack,palm,before,after,guard):
						_absorb(palm,after,game,guard)
						break
				if palm.harmful_from==INF: break
		return
	if solved or stage!=(1 if road else 0): return
	if road and enemy.activation_number==previous_drift: return
	for i in targets.size():
		if broken[i]: continue
		for track in attack.tracks:
			if track.kind!=(Attack.Piece.CAR if road else Attack.Piece.PALM): continue
			for dx: float in [-0.82,0.0,0.82]:
				var p: Vector3=attack.to_local(targets[i].to_global(Vector3.RIGHT*dx))
				var planar:=Vector2(p.x,p.z)
				if track.radius>0 and attack._touches(track,before,after,planar,planar):
					_break_target(i,game,road)
					if road:
						previous_drift=enemy.activation_number
						if broken[0] and broken[1]: _next(game)
						return
					# The torn paper absorbs the wave, so the fighter behind it is safe.
					_absorb(track,after,game,targets[i].global_position)
					break
			if broken[i]: break
	if broken[0] and broken[1]: _next(game)

func _blocks_palm(attack: Node3D,palm: RefCounted,before: float,after: float,world: Vector3) -> bool:
	var at:=attack.to_local(world)
	var probe:=Vector2(at.x,at.z)
	return attack._touches(palm,before,after,probe,probe)

func _absorb(palm: RefCounted,after: float,game: Node3D,world: Vector3) -> void:
	palm.harmful_from=INF
	palm.finish=minf(palm.finish,after)
	game.spark(world+Vector3.UP*0.65,GOLD,0.65)

func _break_target(index: int,game: Node3D,road: bool) -> void:
	broken[index]=true
	var target:=targets[index]
	game.spark(target.global_position+Vector3.UP*(0.7 if road else 1.0),SCARLET,0.86)
	for child in target.get_children():
		if child is Node3D and child.position.y>0.25:
			var tween:=child.create_tween().set_parallel(true)
			tween.tween_property(child,"rotation:x",1.35,0.31)
			tween.tween_property(child,"position:y",0.10,0.36)
	game.wave(target.global_position,1.6,GOLD if not road else MINT,0.32)

func _slalom(game: Node3D,local: Vector3) -> void:
	var gate:=gates[gate_index]
	var peak := 1.35 if gate_index<gates.size()-1 else 0.0
	var old_x:=gate.position.x
	gate.position.x=SLALOM[gate_index].x+sin(elapsed*1.30+gate_index)*peak
	if not have_last or absf(last_pos.z-local.z)<0.00001: return
	var u:=(gate.position.z-last_pos.z)/(local.z-last_pos.z)
	if u<=0.0 or u>1.0: return
	if absf(lerpf(last_pos.x,local.x,u)-lerpf(old_x,gate.position.x,u))>1.48*gate.scale.x: return
	game.wave(gate.global_position,1.25,MINT,0.28)
	gate.hide()
	gate_index+=1
	if gate_index==gates.size():
		solved=true
		return
	gates[gate_index].show()
	lamps[gate_index].material_override=paint
	game.beam(gate.global_position+Vector3.UP*0.12,gates[gate_index].global_position+Vector3.UP*0.12,MINT,0.064,0.46)

func _cross_dummies(delta: float,game: Node3D,local: Vector3) -> void:
	bruise_wait=maxf(0.0,bruise_wait-delta)
	if held_ribbon>=0:
		var roller:=fairleads[held_ribbon]
		var origin:=roller.global_position+Vector3.UP*0.78 if threaded else ribbons[held_ribbon].global_position
		var hand: Vector3=game.mage.global_position + Vector3.UP*0.74
		var length:=origin.distance_to(hand)
		silk.global_position=origin.lerp(hand,0.5)
		if length>0.04:
			silk.look_at(hand,Vector3.UP if absf(origin.direction_to(hand).y)<0.95 else Vector3.BACK)
			silk.scale.z=length
		var pin:=pins[held_ribbon]
		if not threaded and length>0.04 and Geometry3D.get_closest_point_to_segment(roller.global_position+Vector3.UP*0.78,origin,hand).distance_to(roller.global_position+Vector3.UP*0.78)<=1.03:
			threaded=true
			Art.strut(phases[1],to_local(origin),roller.position+Vector3.UP*0.78,0.085,dyes[held_ribbon])
			game.wave(roller.global_position,1.03,GOLD,0.29)
			pin.show()
			game.beam(roller.global_position+Vector3.UP*0.78,pin.global_position+Vector3.UP*0.92,dyes[held_ribbon].albedo_color,0.075,0.54)
		if threaded and local.distance_to(pin.position)<=1.05:
			captured[held_ribbon]=true
			game.wave(origin,1.4,GOLD,0.35)
			game.spark(hand,GOLD,0.85)
			Art.strut(phases[1],to_local(origin),pin.position+Vector3.UP*0.92,0.085,dyes[held_ribbon])
			game.beam(pin.global_position+Vector3.UP*0.90,to_global(GONG)+Vector3.UP*0.35,GOLD,0.072,0.45)
			held_ribbon=-1
			threaded=false
			silk.hide()
	for i in trainers.size():
		if captured[i] or i==held_ribbon: continue
		var trainer:=trainers[i]
		trainer.rotation.y=elapsed*(1.38 if i==0 else -1.63)+i
		var ribbon:=ribbons[i]
		ribbon.rotation.z=sin(elapsed*7.2+i)*0.15
		var grip:=to_local(ribbon.global_position)
		if held_ribbon<0 and Vector2(grip.x-local.x,grip.z-local.z).length()<=0.84:
			held_ribbon=i
			ribbon.hide()
			fairleads[i].show()
			silk.show()
			silk.material_override=dyes[i]
			game.beam(game.mage.global_position+Vector3.UP*0.68,fairleads[i].global_position+Vector3.UP*0.78,dyes[i].albedo_color,0.068,0.58)
			game.wave(ribbon.global_position,1.2,GOLD,0.35)
		elif bruise_wait<=0.0:
			var padded:=to_local(trainer.to_global(Vector3(-1.85,0,0)))
			if padded.distance_to(local)<0.74:
				game.hurt_mage(8.0)
				bruise_wait=1.1
	if captured[0] and captured[1]: _next(game)

func _turn_handle(delta: float,game: Node3D,local: Vector3) -> void:
	if release_age>=0.0:
		release_age+=delta
		mallet.rotation.x=lerpf(-1.25,0.74,minf(1.0,pow(release_age/0.38,2)))
		if release_age>=0.38:
			solved=true
			game.spark(to_global(GONG)+Vector3.UP*1.1,GOLD,1.40)
		return
	var offset:=local-GONG
	var radius:=Vector2(offset.x,offset.z).length()
	var angle:=atan2(offset.z,offset.x)
	var arc:=angle_difference(handle_angle,angle)
	if not gripped:
		var grip:=to_local(handle.global_position)
		if local.distance_to(grip)>1.14: return
		gripped=true
	if absf(radius-GONG_RADIUS)>1.18 or absf(arc)>0.49:
		gripped=false
		return
	var prev:=last_pos-GONG
	var motion:=angle_difference(atan2(prev.z,prev.x),angle)
	if not have_last or absf(motion)>0.33: return
	var step:=clampf(arc,-delta*0.82,delta*0.82)
	var surplus:=absf(arc-step)
	if surplus>0.04:
		var corrected_angle:=handle_angle+step+signf(arc)*0.04
		var corrected:=GONG+Vector3(cos(corrected_angle),0,sin(corrected_angle))*radius
		game.mage.move_and_collide(corrected-local)
	handle_angle+=step
	capstan.rotation.y=-handle_angle
	if winding_sign==0.0 and absf(step)>0.002: winding_sign=signf(step)
	unwound+=step*winding_sign
	winding=maxf(winding,absf(unwound))
	mallet.rotation.x=-1.25*minf(1.0,winding/TAU)
	var count:=clampi(floori(teeth.size()*winding/TAU),0,teeth.size())
	for i in count: teeth[i].material_override=paint
	if winding>=TAU:
		release_age=0.0

func finish_effect(game: Node3D) -> void:
	if guest_slot==Guest.Guest.ALBER: game.wave(gates.back().global_position,2.1,MINT,0.43)
	else: game.wave(to_global(GONG),3.8,GOLD,0.65)

