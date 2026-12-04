extends CharacterBody3D

const Art = preload("res://scripts/art.gd")
const ROSTER = preload("res://assets/arcade_grunts/roster.png")
const AIM_RADIUS := 0.57
enum Species { BATTERY, KEY, BUGGY, FIGHTER, FLYER, SPRING }
enum Action { ROAM, WARN, ATTACK, RECOVER }
const COLORS := [Color("#faa66e"),Color("#d5e780"),Color("#fa9279"),Color("#efb99c"),Color("#9ddfe3"),Color("#ffd37c")]
const HEALTH := [28, 20, 26, 24, 22, 20]
const DAMAGE := [7, 7, 8, 8, 7, 8]
const RANGE := [8.8, 4.7, 6.3, 2.95, 7.1, 4.4]
const WINDUP := [0.85, 0.67, 0.86, 0.71, 1.04, 0.84]
const WALK := [1.28, 2.35, 1.95, 2.65, 1.68, 2.05]
const MOTION := [0.0, 6.4, 9.6, 5.4, 6.15, 5.5]
const SPRITE_SIZE := [0.045, 0.049, 0.052, 0.049, 0.049, 0.048]
const SPRITE_HEIGHT := [0.61, 0.67, 0.62, 0.67, 1.14, 0.64]

var kind := 0
var health := 0.0
var sprite := Sprite3D.new()
var action := Action.ROAM
var clock := 0.0
var remaining := 0.0
var variation := 0.0
var flash := 0.0
var attack_age := 0.0
var heading := Vector3.RIGHT
var path := PackedVector3Array()
var route_length := 0.0
var travelled := 0.0
var leg := 1
var struck := false
var next_bomb := 0
var bombing_points := PackedVector3Array()
var ink: Material
var light: Material
var field: Node3D
var shots: Array[MeshInstance3D] = []
var shot_limits := PackedFloat32Array()

func configure(species: int, world_position: Vector3) -> void:
	kind = species
	health = HEALTH[kind]
	position = world_position
	variation = fposmod(position.x*0.69 + position.z*0.34, 1.0)
	remaining = 0.92 + variation*0.83

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var height := 1.75 if kind == Species.FLYER else 1.28
	Art.collider(self,Vector3.UP*height*0.5,Vector3(0.92,height,0.80))
	sprite.texture = ROSTER
	sprite.hframes = 6
	sprite.vframes = 6
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.pixel_size = SPRITE_SIZE[kind]
	add_child(sprite)
	var shadow := Art.cylinder(self,Vector3.UP*0.035,0.43,0.43,0.025,Art.material(Color(0.07,0.09,0.14,0.44),0,0,true),12)
	shadow.scale.z = 0.58
	ink = Art.material(Color(COLORS[kind],0.82),0,0,true)
	light = Art.material(COLORS[kind],1.0)
	_pose()

func aim_point() -> Vector3:
	return global_position + Vector3.UP * sprite.position.y

func tick(delta: float,game: Node3D) -> void:
	if health<=0.0:
		return
	clock+=delta
	flash=maxf(0,flash-delta)
	remaining-=delta
	match action:
		Action.ROAM:
			_roam(delta,game)
		Action.WARN:
			if remaining<=0:
				action=Action.ATTACK
				attack_age=0.0
		Action.ATTACK:
			attack_age+=delta
			if kind==Species.BATTERY:
				_volley(delta,game)
			else:
				_travel(delta,game)
		Action.RECOVER:
			if remaining<=0:
				action=Action.ROAM
				remaining=0.92+variation*0.48
	_pose()

func _roam(delta: float,game: Node3D) -> void:
	var target: Vector3=game.mage.global_position
	var offset:=target-global_position
	offset.y=0
	var dir:=offset.normalized()
	var distance:=offset.length()
	if absf(dir.x)>0.16:
		sprite.flip_h=dir.x<0
	if remaining<=0 and distance<=RANGE[kind] and _visible(global_position,target):
		_prepare(target)
		return
	if kind==Species.KEY:
		dir=Vector3(signf(offset.x),0,0) if absf(offset.x)>absf(offset.z) else Vector3(0,0,signf(offset.z))
	elif kind in [Species.BATTERY,Species.FLYER] and distance<4.1:
		dir=-dir
	elif kind in [Species.BATTERY,Species.FLYER] and distance<RANGE[kind]*0.72:
		dir=Vector3(-dir.z,0,dir.x)*(1 if variation<0.5 else -1)
	var movement: Vector3=dir*delta*WALK[kind]
	if movement.is_zero_approx(): return
	var hit:=move_and_collide(movement)
	if hit:
		var slide:=hit.get_remainder().slide(hit.get_normal())
		if not slide.is_zero_approx(): move_and_collide(slide)

func _clip(start: Vector3,end: Vector3) -> Vector3:
	if start.is_equal_approx(end): return start
	var lift:=Vector3.UP*0.68
	var query:=PhysicsRayQueryParameters3D.create(start+lift,end+lift,1)
	var result:=get_world_3d().direct_space_state.intersect_ray(query)
	return end if result.is_empty() else result.position-lift

func _visible(start: Vector3,end: Vector3) -> bool:
	return _clip(start,end).distance_squared_to(end)<0.001

func _step(goal: Vector3) -> void:
	var from:=path[-1]
	var reached:=_clip(from,goal)
	var distance:=from.distance_to(reached)
	if distance>0.02:
		path.append(reached)
		route_length+=distance

func _prepare(target: Vector3) -> void:
	action=Action.WARN
	remaining=WINDUP[kind]
	var offset:=target-global_position
	offset.y=0
	var distance:=offset.length()
	heading=offset.normalized() if distance>0.01 else Vector3.RIGHT
	path=PackedVector3Array([global_position])
	route_length=0
	travelled=0
	leg=1
	struck=false
	next_bomb=0
	bombing_points.clear()
	field=Node3D.new()
	add_child(field)
	field.top_level=true
	field.global_transform=Transform3D.IDENTITY
	match kind:
		Species.KEY:
			var x_first:=absf(offset.x)>absf(offset.z)
			var along:=Vector3(offset.x,0,0) if x_first else Vector3(0,0,offset.z)
			_step(global_position+along.limit_length(3.7))
			_step(path[-1]+(offset-along).limit_length(3.7))
		Species.BATTERY:
			_step(global_position+heading*10.0)
			shot_limits=PackedFloat32Array([route_length,route_length])
			for i in 2:
				var shot:=Art.box(field,global_position+Vector3.UP*0.68,Vector3(0.23,0.18,0.39),light)
				shot.rotation.y=atan2(heading.x,heading.z)
				shot.hide()
				shots.append(shot)
		Species.BUGGY: _step(global_position+heading*minf(distance+2.0,7.85))
		Species.FIGHTER: _step(global_position+heading*clampf(distance-0.98,0,1.48))
		Species.FLYER: _step(global_position+heading*minf(distance+1.9,8.85))
		Species.SPRING: _step(global_position+heading*minf(distance,4.50))
	match kind:
		Species.FIGHTER:
			var hub:=path[-1]
			var rim:=hub+heading.rotated(Vector3.UP,-PI/3)*1.82
			_mark_line(hub,rim,0.042)
			for i in range(1,8):
				var tip:=hub+heading.rotated(Vector3.UP,lerpf(-PI/3,PI/3,i/7.0))*1.82
				_mark_line(rim,tip,0.052)
				rim=tip
			_mark_line(rim,hub,0.042)
		Species.FLYER:
			for t in [0.42,0.72,0.90]:
				var point:=path[0].lerp(path[-1],t)
				bombing_points.append(point)
				Art.ring(field,point+Vector3.UP*0.067,0.94,0.065,ink)
		Species.SPRING: Art.ring(field,path[-1]+Vector3.UP*0.067,1.22,0.083,ink)
		_:
			for i in range(1,path.size()):
				_mark_lane(path[i-1],path[i])

func _mark_line(from: Vector3,to: Vector3,width: float) -> void:
	if from.distance_squared_to(to)>0.0002:
		Art.strut(field,from+Vector3.UP*0.07,to+Vector3.UP*0.07,width,ink)

func _mark_lane(from: Vector3,to: Vector3) -> void:
	var dir:=from.direction_to(to)
	if kind==Species.BUGGY:
		var side:=Vector3(-dir.z,0,dir.x)*0.42
		_mark_line(from+side,to+side,0.073)
		_mark_line(from-side,to-side,0.073)
	else:
		var count:=maxi(1,ceili(from.distance_to(to)/0.82))
		for i in count:
			var point:=from.lerp(to,(i+0.5)/count)
			if kind==Species.KEY:
				Art.box(field,point+Vector3.UP*0.067,Vector3(0.19,0.06,0.19),light)
			else:
				_mark_line(point-dir*0.22,point+dir*0.22,0.075)

func _volley(delta: float,game: Node3D) -> void:
	for i in shots.size():
		var previous:=clampf((attack_age-delta-i*0.31)*12.5,0,shot_limits[i])
		var current:=clampf((attack_age-i*0.31)*12.5,0,shot_limits[i])
		var from:=path[0]+heading*previous
		var intended:=path[0]+heading*current
		var to:=_clip(from,intended)
		if not to.is_equal_approx(intended):
			shot_limits[i]=path[0].distance_to(to)
		shots[i].visible=current>0 and current<shot_limits[i]
		shots[i].global_position=to+Vector3.UP*0.68
		if current>previous: _touch(from,to,0.49,game)
	if attack_age>=0.31+route_length/12.5:
		_recover()

func _travel(delta: float,game: Node3D) -> void:
	var budget: float=delta*MOTION[kind]
	while leg<path.size() and budget>0.0001:
		var from:=global_position
		var to:=from.move_toward(path[leg],budget)
		var move:=to-from
		var hit: KinematicCollision3D
		if not move.is_zero_approx():
			hit=move_and_collide(move)
		var advance:=global_position.distance_to(from)
		travelled+=advance
		budget-=advance
		if kind in [Species.BUGGY,Species.KEY]:
			_touch(from,global_position,0.74 if kind==Species.BUGGY else 0.60,game)
		if hit or advance<0.0001:
			leg=path.size()
		elif global_position.distance_to(path[leg])<0.008:
			leg+=1
		else:
			break
	if kind==Species.FLYER:
		while next_bomb<bombing_points.size() and travelled+0.01>=path[0].distance_to(bombing_points[next_bomb]):
			var bomb:=bombing_points[next_bomb]
			game.wave(bomb,0.94,COLORS[kind],0.25)
			_touch(bomb,bomb,0.98,game)
			next_bomb+=1
	if leg>=path.size():
		if kind==Species.SPRING:
			game.wave(global_position,1.22,COLORS[kind],0.27)
			_touch(global_position,global_position,1.28,game)
		elif kind==Species.FIGHTER:
			var offset: Vector3=game.mage.global_position-global_position
			if offset.length()<0.30 or offset.normalized().dot(heading)>0.44:
				_touch(global_position,global_position,1.84,game)
			game.beam(aim_point(),aim_point()+heading*1.28,COLORS[kind],0.14,0.16)
		_recover()

func _touch(from: Vector3,to: Vector3,radius: float,game: Node3D) -> void:
	if struck: return
	var target: Vector3=game.mage.global_position
	var at:=from if from.is_equal_approx(to) else Geometry3D.get_closest_point_to_segment(target,from,to)
	if at.distance_to(target)<=radius and _visible(at,target):
		struck=true
		game.hurt_mage(DAMAGE[kind])

func _recover() -> void:
	action=Action.RECOVER
	remaining=1.05
	field.hide()
	field.queue_free()
	field=null
	shots.clear()

func _pose() -> void:
	var pose:=posmod(floori((clock+variation)*6.0),4)
	var height: float=SPRITE_HEIGHT[kind]
	if kind==Species.FLYER: height+=sin(clock*4.1)*0.09
	if action==Action.WARN:
		pose=4
		if kind==Species.SPRING: height-=0.16
	elif action==Action.ATTACK:
		pose=5
		if kind==Species.SPRING:
			height+=sin(PI*clampf(travelled/maxf(route_length,0.01),0,1))*1.19
	sprite.frame=kind*6+pose
	sprite.position.y=height
	sprite.modulate=Color("#ffc1a2") if flash>0 else Color.WHITE

func hurt(amount: float,_tag: String,game: Node3D) -> void:
	if health<=0 or amount<=0: return
	health=maxf(0,health-amount)
	flash=0.18
	game.spark(aim_point(),COLORS[kind],0.54)
	if health<=0:
		collision_layer=0
		if field: field.hide()
		game.wave(global_position,0.68,COLORS[kind],0.26)
		hide()
