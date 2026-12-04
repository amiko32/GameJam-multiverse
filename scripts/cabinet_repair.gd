extends Node3D

const Art = preload("res://scripts/art.gd")
const Cast = preload("res://scripts/cast_member.gd")
const FaultSignal = preload("res://scripts/cabinet_fault_signal.gd")

var operator: Node3D
var panel := Node3D.new()
var door := Node3D.new()
var connector: MeshInstance3D
var indicator: StandardMaterial3D
var scope := SubViewport.new()
var fault_image := FaultSignal.new()
var screen_ghost := Sprite3D.new()
var world_ghost := Sprite3D.new()
var sparks := Node3D.new()
var flecks: Array[Node3D] = []
var spark_light := OmniLight3D.new()
var work_light := OmniLight3D.new()
var boot_line: MeshInstance3D

func install(cab: Node3D) -> void:
	operator = Cast.make(self,Cast.Role.OWNER,2.0)
	operator.name = "HallOwner"
	scope.size = Vector2i(192,108)
	scope.transparent_bg = true
	scope.disable_3d = true
	add_child(scope)
	fault_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scope.add_child(fault_image)
	cab.get_node("Monitor").add_child(screen_ghost)
	screen_ghost.position.z = 0.054
	add_child(world_ghost)
	for image in [screen_ghost,world_ghost]:
		image.texture = scope.get_texture()
		image.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		image.shaded = false
		image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen_ghost.pixel_size = 1.06 / scope.size.x
	world_ghost.pixel_size = 0.027
	world_ghost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var phosphor := Art.material(Color("#b4ecdb"),1.5)
	boot_line = Art.box(cab.get_node("Monitor"),Vector3(0,0,0.057),Vector3(0.98,0.010,0.003),phosphor)
	cab.add_child(panel)
	panel.name = "ServiceHatch"
	panel.position = Vector3(-0.685,0.89,0.559)
	var bakelite := Art.material(Color("#222e31"))
	var brass := Art.material(Color("#c69d68"),0.12,0.35)
	var enamel := Art.material(Color("#465254"),0,0.25)
	Art.box(panel,Vector3(0.212,0,0),Vector3(0.445,0.326,0.023),bakelite)
	Art.box(panel,Vector3(0.212,0,0.018),Vector3(0.382,0.268,0.018),Art.material(Color("#466b5a")))
	for i in 4:
		Art.box(panel,Vector3(0.10+i*0.048,-0.081,0.042),Vector3(0.025,0.060,0.026),brass)
	connector = Art.box(panel,Vector3(0.248,0.025,0.051),Vector3(0.123,0.079,0.048),Art.material(Color("#ddaa6b")))
	Art.strut(panel,Vector3(0.09,0.078,0.053),Vector3(0.194,0.018,0.051),0.026,Art.material(Color("#b45c4e")))
	indicator = Art.material(Color("#e67c51"),0.9)
	Art.box(panel,Vector3(0.341,0.080,0.041),Vector3(0.033,0.024,0.013),indicator)
	panel.add_child(door)
	door.position.z = 0.085
	Art.box(door,Vector3(0.211,0,0),Vector3(0.448,0.333,0.033),enamel)
	for i in 3:
		Art.box(door,Vector3(0.138,0.050-i*0.037,0.021),Vector3(0.152,0.012,0.008),bakelite)
	Art.box(door,Vector3(0.374,0.002,0.029),Vector3(0.044,0.090,0.031),brass)
	panel.add_child(work_light)
	work_light.position = Vector3(0.25,0.18,0.45)
	work_light.light_color = Color("#ffe6bb")
	work_light.omni_range = 0.83
	add_child(sparks)
	var amber := Art.material(Color("#ffbc62"),1.8)
	var white := Art.material(Color("#ffe3a2"),1.9)
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 16:
		var mote := Art.box(sparks,Vector3.ZERO,Vector3(0.015,0.065+(i%4)*0.017,0.015),white if i%3==0 else amber)
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flecks.append(mote)
	spark_light.light_color = Color("#ffc883")
	spark_light.omni_range = 2.3
	sparks.add_child(spark_light)
	stop()

func stop() -> void:
	visible = false
	screen_ghost.visible = false
	boot_line.visible = false
	panel.visible = false
	scope.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _spray(point: Vector3, age: float, strength: float, spread: float) -> void:
	sparks.global_position = point
	sparks.visible = strength > 0.015
	sparks.scale = Vector3.ONE * spread
	spark_light.light_energy = strength * (0.24 if spread<1.0 else 0.80)
	for i in flecks.size():
		var part := flecks[i]
		var cycle := age*1.62 + (i%4)*0.075 + (i/4)*0.23
		var t := fposmod(cycle,1.0)
		part.visible = t < 0.68 and strength > 0.015
		if not part.visible:
			continue
		var turn := i*2.40+floorf(cycle)*0.78
		var velocity := Vector3(cos(turn)*(0.42+0.18*(i%4)),0.8+(i%5)*0.21,0.31+sin(turn)*0.49)
		part.position = velocity*t + Vector3.DOWN*1.74*t*t
		var along := (velocity+Vector3.DOWN*3.48*t).normalized()
		part.quaternion = Quaternion(Vector3.UP,along)
		part.scale = Vector3.ONE * maxf(0.08,(1.0-t/0.70)*strength)

func _arm_to(index: int, target: Vector3, axis: Vector3, twist: float) -> void:
	var arm: Node3D = operator.arms[index]
	var direction: Vector3 = (operator.torso.to_local(target) - arm.position).normalized()
	arm.quaternion = Quaternion(axis.normalized(),direction) * Quaternion(axis.normalized(),twist)

func sample(game: Node3D, film: Node3D, t: float, u: float, beat: int) -> void:
	visible = true
	operator.visible = beat != 0
	panel.visible = beat != 0
	world_ghost.visible = beat == 0
	screen_ghost.visible = beat == 1 or beat == 2
	boot_line.visible = false
	var slot: int = game.fault_guest_slot
	fault_image.show_frame(slot,t)
	scope.render_target_update_mode = SubViewport.UPDATE_ALWAYS if beat < 3 else SubViewport.UPDATE_DISABLED
	if beat == 0:
		# The frozen signal and fragments tear out of the spot where the guest fell.
		var impact: Vector3 = game.fault_position
		var flicker := smoothstep(0,0.24,t) * (0.65+0.35*sin(14*t)*sin(14*t))
		world_ghost.global_position = impact + Vector3(0,1.26+0.045*sin(t*7),0)
		world_ghost.modulate.a = minf(0.91, smoothstep(0,0.3,t)+0.03)
		_spray(impact+Vector3.UP*0.96,t,flicker,2.2)
		return
	var cab: Node3D = film.cabinets[film.PLAY_SLOT]
	var progress := smoothstep(0.03,0.89,u) if beat == 1 else 1.0
	var origin := Vector3(-2.90,0,0.36)
	var bench := Vector3(-0.92,0,-0.35)
	operator.position = origin.lerp(bench,progress)
	operator.rotation.y = lerpf(-1.22,-0.64,progress)
	operator.pose(t, sin(progress*PI)*0.93 if beat==1 else 0.0,0,0,-0.05)
	var bend := 0.18*smoothstep(0.62,1.0,u) if beat==1 else (0.18 if beat==2 else 0.18*(1.0-smoothstep(0,0.6,u)))
	operator.torso.rotation.x -= bend
	var opening := smoothstep(0.05,0.35,u) if beat==2 else (1.0-smoothstep(0.04,0.32,u) if beat==3 else 0.0)
	door.rotation.y = -1.83*opening
	work_light.light_energy = 0.24*opening
	connector.position.z = 0.08-0.029*(smoothstep(0.54,0.74,u) if beat==2 else (1.0 if beat==3 else 0.0))
	var contact := connector.to_global(Vector3(0,0,0.025))
	var hand_target := contact + Vector3(0,0,0.13*(1.0-opening))
	var tool_axis := Vector3(0,-0.78,-0.118)
	# Shift the operator's stance so the steel tip meets the moving socket.
	# Aiming the shoulder alone leaves the tip buried in the cabinet.
	var shoulder_gap: Vector3 = operator.arms[1].global_position-hand_target
	var horizontal := Vector3(shoulder_gap.x,0,shoulder_gap.z)
	var reach := operator.scale.x * tool_axis.length()
	var stance_width := sqrt(maxf(0.0,reach*reach-shoulder_gap.y*shoulder_gap.y))
	operator.global_position += horizontal.normalized()*(stance_width-horizontal.length())*progress
	if beat==2 or (beat==3 and u<0.35):
		_arm_to(1,hand_target,tool_axis,sin(t*15)*0.48*opening)
		_arm_to(0,door.to_global(Vector3(0.34,0.035,0.025)),Vector3(0,-0.455,-0.115),0)
	var sparks_now := 0.70 if beat==1 else (0.9*(1.0-smoothstep(0.45,0.63,u)) if beat==2 else 0.0)
	_spray(contact + Vector3(0.03,0.06,0.07),t,sparks_now,0.74)
	var restore := smoothstep(0.34,0.68,u) if beat == 3 else 0.0
	film.screens[film.PLAY_SLOT].albedo_color = Color("#0d1419").lerp(Color.WHITE,restore)
	screen_ghost.modulate.a = 0.86 if beat==1 else 0.60*(1-smoothstep(0.2,0.70,u))
	boot_line.visible = beat==3 and u>0.14 and u<0.59
	boot_line.scale.x = maxf(0.03,smoothstep(0.12,0.28,u))
	boot_line.scale.y = 1.0 + smoothstep(0.31,0.53,u)*8.0
	indicator.emission = Color("#91dba8") if beat==3 or (beat==2 and u>0.66) else Color("#e67c51")
	indicator.albedo_color = indicator.emission.darkened(0.15)
	match beat:
		1:
			film.shot(game.camera,film.global_position+Vector3(-2.02,2.16,4.18),film.global_position+Vector3(-0.38,1.45,-0.84),52)
		2:
			var eye := Vector3(0.92,1.55,1.18).lerp(Vector3(0.46,1.16,0.63),smoothstep(0.03,0.69,u))
			film.shot(game.camera,film.global_position+eye,contact+Vector3(-0.13,0.09,0.11),42)
		3:
			film.shot(game.camera,film.global_position+Vector3(-1.62,1.78,2.73),cab.global_position+Vector3(0.14,1.63,0.26),48)
	if not film.cue_played and t>(1.28 if beat==3 else (2.43 if beat==2 else 0.43)):
		game.audio.play("clear" if beat==3 else ("hit" if beat==2 else "impact"))
		film.cue_played = true

