extends Node3D

const Art = preload("res://scripts/art.gd")
const Cast = preload("res://scripts/cast_member.gd")
const Cabinet = preload("res://scripts/cabinet.gd")
const Motion = preload("res://scripts/arcade_motion.gd")
const Data = preload("res://scripts/codex_data.gd")
const PLAY_SLOT := Data.MAGE_CABINET
const Loss = preload("res://shaders/signal_loss.gdshader")
const CabinetRepair = preload("res://scripts/cabinet_repair.gd")
const Street = preload("res://scripts/arcade_street.gd")
const AT_CONTROLS := Vector3(0.10, 0, -0.34)
const NEAR_EYE := Vector3(-2.70, 1.90, 2.55)
const NEAR_FOCUS := Vector3(0.10, 1.40, -0.85)
const STREET_EYE := Vector3(6.2, 4.45, 27.8)
const STREET_FOCUS := Vector3(0, 3.35, 3.2)
const GLASS_EYE := Vector3(-0.72, 1.96, 0.53)
const GLASS_FOCUS := Vector3(-0.01, 1.69, -1.00)
const STRIKE_EYE := Vector3(-2.46, 1.77, 0.33)
const STRIKE_FOCUS := Vector3(-0.06, 1.35, -0.62)
const CONTACT := 0.68
const FIRST_STALL := 1.54

var arcade := Node3D.new()
var ilya: Node3D
var cabinets: Array[Node3D] = []
var screens: Array[StandardMaterial3D] = []
var hall_air := Environment.new()
var ember := Art.material(Color("#ffac69"),1.1)
var cue_played := false
var tube_view := SubViewport.new()
var tube_camera := Camera3D.new()
var distortion := CanvasLayer.new()
var noise_filter := ShaderMaterial.new()
var gameplay_view := Transform3D.IDENTITY
var gameplay_size := 16.8
var have_gameplay_view := false
var homes: Array[Sprite3D] = []
var home_surfaces: Array[Texture2D] = []
var transfer_shards: Array[Node3D] = []
var exit_frame := Node3D.new()
var faded: Dictionary = {}
var transfer_shader := Shader.new()
var mage_actor: CharacterBody3D
var mage_rig_pose := Transform3D.IDENTITY
var mage_hand_pose := Transform3D.IDENTITY
var mage_start := Vector3.ZERO
var mage_body_was_visible := true
var mage_was_visible := true
var mage_leg_angles: Array[float] = []
var repair := CabinetRepair.new()
var street := Street.new()
var contact_flash := OmniLight3D.new()
var impact_sparks := Node3D.new()
var contact_glow := Node3D.new()
var glow_material: ShaderMaterial
var streaks: Array[MeshInstance3D] = []
var cabinet_glass: MeshInstance3D
var stick: Node3D
var rolling_picture := ShaderMaterial.new()

func _ready() -> void:
	position.x = 80
	hall_air.background_mode = Environment.BG_COLOR
	hall_air.background_color = Color("#111b20")
	hall_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	hall_air.ambient_light_color = Color("#aec3be")
	hall_air.ambient_light_energy = 0.34
	add_child(arcade)
	_build_arcade()
	add_child(street)
	contact_flash.light_color = Color("#ffd49a")
	contact_flash.omni_range = 3.8
	arcade.add_child(impact_sparks)
	impact_sparks.add_child(contact_flash)
	impact_sparks.add_child(contact_glow)
	Art.aura(contact_glow, Vector3.ZERO, 0.72, Color("#ffcf87"), 1.9)
	glow_material = contact_glow.get_child(0).material_override
	var hot := Art.material(Color("#fff3bd"))
	var gold := Art.material(Color("#ffac49"))
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 23:
		var streak := Art.box(impact_sparks, Vector3.ZERO, Vector3(0.012, 0.063 + 0.017 * (i % 6), 0.012), hot if i % 3 == 0 else gold)
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streaks.append(streak)
	ilya = Cast.make(arcade,Cast.Role.ILYA,2.23)
	ilya.name = "Ilya"
	_build_transfer()
	tube_view.size = Vector2i(240,148)
	tube_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tube_view.world_3d = get_world_3d()
	add_child(tube_view)
	cabinet_glass = cabinets[PLAY_SLOT].get_node("Monitor/Glass")
	stick = cabinets[PLAY_SLOT].get_node("Stick")
	rolling_picture.shader = Shader.new()
	rolling_picture.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D picture : source_color, filter_nearest, repeat_disable;
uniform float roll;
uniform float fault;
void fragment() {
	float y = fract(UV.y - roll);
	float band = step(y, 0.115) - 0.72 * step(0.51, y) * step(y, 0.57);
	vec2 p = vec2(fract(UV.x + band * 0.115 * fault), UV.y);
	vec3 color = texture(picture, p).rgb;
	color.r = texture(picture, vec2(fract(p.x + band * 0.023 * fault), p.y)).r;
	float seam = step(y, 0.014) * fault;
	ALBEDO = color * (1.0 - 0.52 * seam) + vec3(0.19, 0.36, 0.36) * seam;
}
"""
	rolling_picture.set_shader_parameter("picture", tube_view.get_texture())
	tube_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	tube_camera.environment = null
	tube_camera.size = 2.82
	tube_camera.far = 15.0
	tube_view.add_child(tube_camera)
	tube_camera.make_current()
	_build_exit_frame()
	
	distortion.layer = -1
	add_child(distortion)
	var glass := ColorRect.new()
	noise_filter.shader = Loss
	glass.material = noise_filter
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	distortion.add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(repair)
	repair.install(cabinets[PLAY_SLOT])
	stop()

func stop() -> void:
	visible = false
	cabinet_glass.material_override = screens[PLAY_SLOT]
	stick.rotation = Vector3.ZERO
	distortion.visible = false
	tube_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tube_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	tube_camera.size = 2.82
	exit_frame.hide()
	have_gameplay_view = false
	cabinets[PLAY_SLOT].rotation.z = 0.0
	street.hide()
	contact_flash.hide()
	impact_sparks.hide()
	repair.stop()
	ilya.hide()
	for shard in transfer_shards:
		shard.hide()
	for body in faded:
		for original: Array in faded[body]:
			original[0].material_override = original[1]
	faded.clear()
	if is_instance_valid(mage_actor):
		mage_actor.global_position = mage_start
		mage_actor.visible = mage_body_was_visible
		mage_actor.rig.transform = mage_rig_pose
		mage_actor.hand.transform = mage_hand_pose
		mage_actor.rig.visible = mage_was_visible
		for i in mage_leg_angles.size():
			mage_actor.legs[i].rotation.x = mage_leg_angles[i]
		mage_leg_angles.clear()
		mage_actor = null
	for i in screens.size():
		screens[i].albedo_color = Color.WHITE
		screens[i].albedo_texture = home_surfaces[i]
	for sprite in homes:
		sprite.hide()

func _build_arcade() -> void:
	var tiles := Art.material(Color("#28363b"),0,0.17)
	var enamel := Art.material(Color("#243e42"))
	var mullion := Art.material(Color("#203132"),0,0.19)
	var glass := Art.material(Color("#395861"),0.15)
	Art.box(arcade,Vector3(0,-0.12,0),Vector3(19,0.24,13),tiles)
	Art.box(arcade,Vector3(0,2.65,-3.35),Vector3(19,5.3,0.3),enamel)
	Art.box(arcade,Vector3(8.8,2.7,0),Vector3(0.24,5.4,11),enamel)
	# High windows and a timber sill echo the hall on the title card.
	Art.box(arcade,Vector3(0,3.85,-3.17),Vector3(14.2,1.95,0.045),glass)
	for x in [-6.9,-5.45,-4.00,-2.55,-1.10,0.35,1.80,3.25,4.70,6.15,6.90]:
		Art.box(arcade,Vector3(x,3.85,-3.125),Vector3(0.056,1.96,0.050),mullion)
	Art.box(arcade,Vector3(0,4.23,-3.12),Vector3(13.85,0.048,0.055),mullion)
	Art.box(arcade,Vector3(0,2.84,-3.10),Vector3(14.1,0.11,0.18),mullion)
	var colors := [Color("#a99162"),Color("#cfb96b"),Color("#bd745d"),Color("#bc906b"),Color("#6d9aab"),Color("#b78160"),Color("#b49364")]
	for i in Data.CABINETS.size():
		var x := 0.0 if i==PLAY_SLOT else float(i-3 if i<3 else i-2)*2.16
		var cab := Cabinet.make(arcade,x,Data.CABINETS[i],colors[i],i,i==PLAY_SLOT)
		cabinets.append(cab)
		var monitor := cab.get_node("Monitor")
		var surface: StandardMaterial3D = monitor.get_node("Glass").material_override
		screens.append(surface)
		home_surfaces.append(surface.albedo_texture)
		if i==PLAY_SLOT:
			continue
		var actor := Sprite3D.new()
		actor.texture = Motion.body_atlas(i)
		actor.hframes = 8
		actor.vframes = 5
		actor.pixel_size = 0.45 / (actor.texture.get_height() / 5.0)
		actor.position = Vector3(0,-0.007,0.059)
		actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		actor.shaded = false
		actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		monitor.add_child(actor)
		homes.append(actor)
	var lamp_shade := Art.material(Color("#39474a"),0,0.30)
	for x in [-3.45,1.15,5.75]:
		Art.cylinder(arcade,Vector3(x,4.72,-0.55),0.015,0.015,0.98,mullion)
		Art.cylinder(arcade,Vector3(x,4.15,-0.55),0.09,0.34,0.19,lamp_shade,24)
		Art.cylinder(arcade,Vector3(x,4.05,-0.55),0.29,0.29,0.015,ember,24)
	var pool := SpotLight3D.new()
	pool.position = Vector3(0.35,3.85,0.22)
	pool.rotation_degrees.x = -70.0
	pool.light_color = Color("#ffc78b")
	pool.light_energy = 1.25
	pool.spot_range = 7.0
	pool.spot_angle = 49.0
	pool.spot_angle_attenuation = 0.85
	pool.shadow_enabled = true
	arcade.add_child(pool)
	Art.light(arcade,Vector3(-2.2,3.3,-0.40),Color("#73aeb8"),0.92,7)

func shot(cam: Camera3D, eye: Vector3, target: Vector3, lens: float) -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = lens
	cam.global_position = eye
	cam.look_at(target)

func sample(game: Node3D) -> void:
	var film = game.story
	var t: float = film.age
	var u := clampf(t / film.duration(),0,1)
	game.mage.aim_ring.hide()
	visible = true
	distortion.hide()
	ilya.hide()
	street.visible = film.id == &"interference" and film.index < 5
	contact_flash.hide()
	impact_sparks.hide()
	if film.id == &"cabinet_repair":
		screens[PLAY_SLOT].albedo_texture = tube_view.get_texture()
		_machine_fault(game,t,u,film.index)
	elif film.id == &"interference":
		_prologue(game,t,u,film.index)
	elif film.id == &"outro":
		_return_home(game,t,u,film.index)

func _machine_fault(game: Node3D, t: float, u: float, beat: int) -> void:
	visible = true
	game.story.fault_guest_slot = game.fault_guest_slot
	var cam: Camera3D = game.camera
	if beat == 0:
		tube_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if not have_gameplay_view:
			gameplay_view = cam.global_transform
			gameplay_size = cam.size
			have_gameplay_view = true
		var center: Vector3 = game.fault_position + Vector3.UP*1.10 - gameplay_view.origin
		var follow := smoothstep(0.0,0.60,t)
		cam.environment = null
		cam.global_transform = gameplay_view
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = lerpf(gameplay_size,10.6,follow)
		cam.global_position += (gameplay_view.basis.x * center.dot(gameplay_view.basis.x) + gameplay_view.basis.y * center.dot(gameplay_view.basis.y)) * follow
		distortion.visible = true
		noise_filter.set_shader_parameter("strength", 0.45+0.38*absf(sin(t*5)))
		noise_filter.set_shader_parameter("frame_step",floorf(t*12.0))
		if not cue_played and t>0.16:
			game.audio.play("rewind")
			cue_played = true
	else:
		cam.environment = hall_air
		tube_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if beat==3 else SubViewport.UPDATE_DISABLED
		if beat == 3:
			var entrance: Vector3 = game.checkpoint + Vector3.FORWARD * 1.15
			tube_camera.global_position = entrance + Vector3(0.23,4.5,4.0)
			tube_camera.look_at(entrance)
			tube_camera.size = 5.8
	repair.sample(game,self,t,u,beat)

func _build_transfer() -> void:
	transfer_shader.code = """
shader_type spatial;
uniform vec4 cloth : source_color = vec4(1.0);
uniform float cut_y = -1.0;
varying vec3 world_at;
void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 cell = floor(world_at.xz * 24.0);
	float edge = cut_y + 0.085 * fract(sin(dot(cell,vec2(31.13,17.74))) * 1762.1);
	float diff = world_at.y - edge;
	if (diff < 0.0) discard;
	float rim = 1.0 - smoothstep(0.0,0.12,diff);
	ALBEDO = mix(cloth.rgb,vec3(0.39,0.98,0.87),rim);
	EMISSION = vec3(0.43,0.95,0.86)*rim*1.85;
	ROUGHNESS = 0.83;
}
"""
	var cold := Art.material(Color("#83e2d0"),1.4)
	var warm := Art.material(Color("#e3b889"),1.3)
	for i in 22:
		var shard := Art.box(arcade,Vector3.ZERO,Vector3(0.029*(1+i%3),0.025,0.027),warm if i%5==0 else cold)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		transfer_shards.append(shard)

func _cut_body(body: Node3D, height: float) -> void:
	if not faded.has(body):
		var pieces := []
		for mesh: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
			var original := mesh.material_override
			var tint := Color("#899b9c")
			if original is StandardMaterial3D:
				tint = original.albedo_color
			elif original is ShaderMaterial:
				var shader_tint: Variant = original.get_shader_parameter("tint")
				if shader_tint is Color:
					tint = shader_tint
			var clipped := ShaderMaterial.new()
			clipped.shader = transfer_shader
			clipped.set_shader_parameter("cloth",tint)
			pieces.append([mesh,original,clipped])
		faded[body] = pieces
	for cut: Array in faded[body]:
		cut[2].set_shader_parameter("cut_y",height)
		cut[0].material_override = cut[2]

func _whole_body(body: Node3D) -> void:
	if faded.has(body):
		for cut: Array in faded[body]:
			cut[0].material_override = cut[1]
		faded.erase(body)

func _remember_mage(mage: CharacterBody3D) -> void:
	if not is_instance_valid(mage_actor):
		mage_actor = mage
		mage_start = mage.global_position
		mage_body_was_visible = mage.visible
		mage_rig_pose = mage.rig.transform
		mage_hand_pose = mage.hand.transform
		mage_was_visible = mage.rig.visible
		for leg in mage.legs:
			mage_leg_angles.append(leg.rotation.x)

func _prologue(game: Node3D, t: float, u: float, beat: int) -> void:
	var mage: CharacterBody3D = game.mage
	_remember_mage(mage)
	screens[PLAY_SLOT].albedo_texture = tube_view.get_texture()
	cabinet_glass.material_override = screens[PLAY_SLOT]
	var floor_at: Vector3 = mage.global_position
	if beat < 6:
		game.camera.environment = hall_air
		tube_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tube_camera.environment = null
		tube_camera.global_position = floor_at + Vector3(-0.61,1.61,-3.61)
		tube_camera.look_at(floor_at+Vector3.UP*0.99)
		mage.rig.show()
		mage.rig.rotation.y = -0.18
		ilya.show()
		ilya.position = AT_CONTROLS
		ilya.rotation.y = 0.12
		if beat < 5:
			_before_transfer(game,t,u,beat)
			return
		var after_hit := (1.0 - CONTACT) * float(game.story.beats[4].seconds) + t
		_contact_burst(after_hit)
		screens[PLAY_SLOT].albedo_color = Color.WHITE
		ilya.pose(t,0,0,0.12,0.06)
		ilya.arms[1].rotation = Vector3(lerpf(0.77,1.62,smoothstep(0,0.45,u)),0.08,0.06)
		ilya.arms[0].rotation = Vector3(lerpf(1.02,1.55,u),0.0,-0.10)
		mage.rig.position = mage_rig_pose.origin
		mage.hand.rotation.x = -0.89
		var target := Vector3(0.23,1.14,-0.67)
		var progress := smoothstep(0.0,1.68,after_hit)
		_cut_body(ilya,-0.19+2.57*progress)
		ilya.visible = u<0.77
		_transfer_pixels(0.10 + 0.39 * after_hit, false)
		var pull := smoothstep(0,0.85,u)
		var eye := STRIKE_EYE.lerp(Vector3(-2.28,1.82,2.90),pull)
		shot(game.camera,global_position+eye,global_position+STRIKE_FOCUS.lerp(target,pull),lerpf(46,44,pull))
		if not cue_played:
			game.audio.play("rewind")
			cue_played = true
	else:
		mage.rig.position = mage_rig_pose.origin
		for shard in transfer_shards:
			shard.hide()
		ilya.hide()
		tube_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		game.camera.environment = null
		var emerge := smoothstep(0.01,0.58,u)
		mage.rig.visible = true
		mage.rig.rotation.y = -0.18
		mage.hand.rotation.x = -0.94+smoothstep(0.47,0.98,u)*0.86
		if emerge<1.0:
			_cut_body(mage.rig,floor_at.y+2.46-2.65*emerge)
		else:
			_whole_body(mage.rig)
		var eye := Vector3(-1.24,1.61,-3.06).lerp(Vector3(-2.25,2.04,-4.88),u)
		shot(game.camera,floor_at+eye,floor_at+Vector3.UP*1.03,41)
		if not cue_played and u>0.28:
			game.audio.play("signal")
			cue_played = true

func _before_transfer(game: Node3D, t: float, u: float, beat: int) -> void:
	if beat == 0:
		street.set_time(0.42)
		var travel := smoothstep(0.0, 0.92, u)
		ilya.position = Vector3(5.03, 0, 7.05).lerp(AT_CONTROLS, travel)
		ilya.rotation.y = lerpf(0.62, 0.12, smoothstep(0.65, 0.98, u))
		ilya.pose(t, 0.92 * (1.0 - smoothstep(0.73, 0.92, u)), 0, 0)
		street.entrance.rotation.y = -1.28 * smoothstep(0, 0.20, u) * (1.0 - smoothstep(0.34, 0.68, u))
		var eye := ilya.position + Vector3(-2.01, 1.74, -3.55).lerp(NEAR_EYE - AT_CONTROLS, travel)
		var focus := ilya.position + Vector3.UP * 1.22
		if u < 0.65: game.camera.environment = street.air
		shot(game.camera, global_position + eye, global_position + focus.lerp(NEAR_FOCUS, travel), 47 - 4 * travel)
		return
	street.entrance.rotation.y = 0.0
	var play_time := t
	for i in range(1,beat):
		play_time += float(game.story.beats[i].seconds)
	var picture_time := play_time
	var fault_time := 0.0
	if beat >= 3:
		var returned: float = t if beat == 3 else float(game.story.beats[3].seconds)
		fault_time = maxf(0, returned - FIRST_STALL)
		var sample_time := minf(fault_time, 1.96)
		# Only the game image sticks. Ilya keeps trying the stick between frames.
		picture_time = float(game.story.beats[1].seconds) + float(game.story.beats[2].seconds) + minf(returned, FIRST_STALL)
		picture_time += 0.65 * floorf(sample_time / 0.65) + minf(0.105, fposmod(sample_time, 0.65))
		cabinet_glass.material_override = rolling_picture if fault_time > 0.0 else screens[PLAY_SLOT]
		rolling_picture.set_shader_parameter("fault", smoothstep(0.0,0.17,fault_time))
		rolling_picture.set_shader_parameter("roll", fposmod(floorf(fault_time * 9.0) * 0.147, 1.0))
	_play_controls(game.mage, play_time, picture_time)
	if beat == 4: stick.rotation = Vector3.ZERO
	match beat:
		1:
			street.set_time(0.42)
			_travel_shot(game.camera, smoothstep(0.23, 1.0, u))
		2:
			street.set_time(0.42 + 3.0 * u)
			_travel_shot(game.camera, 1.0)
		3:
			street.set_time(0.42)
			if u < 0.40:
				_travel_shot(game.camera, 1.0 - smoothstep(0.0, 0.40, u))
			else:
				var push := smoothstep(0.40,0.56,u)
				shot(game.camera, global_position + NEAR_EYE.lerp(GLASS_EYE,push), global_position + NEAR_FOCUS.lerp(GLASS_FOCUS,push), lerpf(43,39,push))
		4:
			_strike_cabinet(game, t, u)

func _play_controls(mage: CharacterBody3D, t: float, picture_time: float) -> void:
	stick.rotation = Vector3(0.13 * sin(t * 5.3),0,0.41 * sin(t * 4.3))
	ilya.pose(t, 0, 0, 0)
	ilya.torso.rotation.x = -0.14
	ilya.head.rotation.x = -0.12 + sin(t * 2.4) * 0.025
	ilya.arms[0].rotation = Vector3(1.34 + 0.10 * sin(t * 5.3), 0.31 * sin(t * 4.3), -0.11)
	ilya.arms[1].rotation = Vector3(1.26 + 0.16 * absf(sin(t * 7.3)), -0.08, 0.07)
	# The mage on the actual cabinet glass responds to the player's inputs.
	mage.hand.rotation.x = -0.19 - 0.65 * pow(absf(sin(picture_time * 7.3)), 5)
	mage.rig.rotation.y = -0.18 + 0.43 * sin(picture_time * 4.3)
	mage.rig.position.x = mage_rig_pose.origin.x + 0.44 * sin(picture_time * 3.2)
	for i in mage.legs.size():
		mage.legs[i].rotation.x = mage_leg_angles[i] + 0.25 * sin(picture_time * 8.2 + PI * i)

func _travel_shot(cam: Camera3D, distance: float) -> void:
	# Pass through the middle of the open shopfront pane before rising over the street.
	var eye := NEAR_EYE.bezier_interpolate(Vector3(-2.10, 1.95, 8.20), Vector3(3.6, 3.70, 19.4), STREET_EYE, distance)
	var focus := NEAR_FOCUS.lerp(STREET_FOCUS, smoothstep(0.12, 1.0, distance))
	cam.environment = street.air if eye.z > 6.16 else hall_air
	shot(cam, global_position + eye, global_position + focus, lerpf(43, 47, distance))

func _strike_cabinet(game: Node3D, t: float, u: float) -> void:
	var windup := smoothstep(0.02, 0.53, u)
	var snap := smoothstep(0.53, CONTACT, u)
	var recoil := smoothstep(CONTACT+0.03, 0.97, u)
	var after := maxf(0, t - game.story.duration() * CONTACT)
	ilya.pose(t, 0, 0, recoil * 0.36)
	ilya.torso.rotation.x = -0.12 + 0.22 * windup - 0.38 * snap + 0.22 * recoil
	ilya.head.rotation.y = 0.36 * windup * (1.0 - recoil)
	ilya.arms[1].rotation.x = 1.26 - 0.49 * recoil
	ilya.arms[0].rotation.x = 1.34 - 4.02 * windup + 4.05 * snap - 0.35 * recoil
	ilya.arms[0].rotation.z = -0.10 - 0.60 * windup * (1.0 - snap)
	for i in ilya.brows.size():
		ilya.brows[i].rotation.z = (0.32 if i == 0 else -0.32) * windup * (1.0 - recoil)
	var jolt := sin(after * 42.0) * exp(-after * 6.5)
	cabinets[PLAY_SLOT].rotation.z = 0.066 * jolt
	var step_back := smoothstep(0,0.42,u)
	var eye := GLASS_EYE.lerp(STRIKE_EYE,step_back)
	var focus := GLASS_FOCUS.lerp(STRIKE_FOCUS,step_back)
	shot(game.camera, global_position + eye + Vector3(0.055 * jolt, 0.024 * jolt, 0), global_position + focus, lerpf(39,46,step_back))
	if u < CONTACT: return
	cabinet_glass.material_override = screens[PLAY_SLOT]
	if not cue_played:
		game.audio.play("impact")
		cue_played = true
	_contact_burst(after)
	_cut_body(ilya, -0.19 + 2.57 * smoothstep(0,1.68,after))
	_transfer_pixels(0.10 + 0.39 * after, false)

func _contact_burst(after: float) -> void:
	cabinets[PLAY_SLOT].rotation.z = 0.066 * sin(after * 42.0) * exp(-after * 6.5)
	if after > 0.81: return
	var contact := cabinets[PLAY_SLOT].to_global(Vector3(-0.34, 1.49, 0.53))
	impact_sparks.show()
	impact_sparks.global_position = contact
	contact_glow.visible = after < 0.31
	glow_material.set_shader_parameter("power", 1.9 * (1.0 - smoothstep(0.05,0.31,after)))
	contact_flash.show()
	contact_flash.light_energy = maxf(0, 3.4 - after * 5.2) * (0.56 + 0.44 * cos(after * 22.0))
	screens[PLAY_SLOT].albedo_color = Color.WHITE.lerp(Color("#626656"), maxf(0, 1 - after * 2.0))
	for i in streaks.size():
		var streak := streaks[i]
		var age := after - 0.025 * (i % 5)
		var life := 0.46 + 0.053 * (i % 5)
		streak.visible = age >= 0 and age < life
		if streak.visible:
			var angle := i * 2.3999
			var speed := Vector3(-0.63 - 0.25 * (i % 6), 2.05 + sin(angle) * 2.4, 0.8 + cos(angle) * 2.02)
			streak.position = speed * age + Vector3.DOWN * 2.85 * age * age
			streak.quaternion = Quaternion(Vector3.UP, (speed + Vector3.DOWN * 5.70 * age).normalized())
			streak.scale = Vector3.ONE * (1.0 - smoothstep(life * 0.55, life, age))

func _transfer_pixels(u: float, outward: bool) -> void:
	var monitor: Node3D = cabinets[PLAY_SLOT].get_node("Monitor")
	for i in transfer_shards.size():
		var shard := transfer_shards[i]
		var age := (u - 0.10 - i * 0.019) / 0.23
		shard.visible = age > 0 and age < 1.0
		if shard.visible:
			var body_point := ilya.global_position + Vector3(sin(i*2.7)*0.23, 0.17+i*0.093, cos(i*1.4)*0.17)
			var glass_point := monitor.to_global(Vector3(sin(i)*0.24,cos(i)*0.15,0.06))
			var mix_amount := 1.0 - age if outward else age
			shard.global_position = body_point.lerp(glass_point, mix_amount) + Vector3.UP * sin(age*PI) * 0.10

func _build_exit_frame() -> void:
	add_child(exit_frame)
	exit_frame.name = "GlassExit"
	var rim := Art.material(Color("#84e4d5"), 1.4)
	var corners := PackedVector2Array([Vector2(-1.12,0.10),Vector2(1.12,0.10),Vector2(1.29,0.27),
		Vector2(1.29,1.94),Vector2(1.12,2.11),Vector2(-1.12,2.11),Vector2(-1.29,1.94),Vector2(-1.29,0.27)])
	for i in corners.size():
		var a := corners[i]
		var b := corners[(i+1) % corners.size()]
		Art.strut(exit_frame, Vector3(a.x,a.y,0), Vector3(b.x,b.y,0), 0.058, rim)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = tube_view.get_texture()
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(2.47,1.90)
	Art.mesh(exit_frame, quad, Vector3(0,1.105,-0.014), glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exit_frame.hide()

func _return_home(game: Node3D, t: float, u: float, beat: int) -> void:
	game.camera.environment = hall_air
	screens[PLAY_SLOT].albedo_color = Color.WHITE
	for i in homes.size():
		screens[i].albedo_texture = home_surfaces[i]
		var pair := floori(i/2.0)
		var glow := 1.0 if pair<beat else (smoothstep(0.04+0.23*(i%2),0.24+0.23*(i%2),u) if pair==beat else 0.0)
		screens[i].albedo_color = Color("#101519").lerp(Color.WHITE,glow)
		var sprite := homes[i]
		sprite.visible = glow>0.04
		sprite.modulate.a = glow
		var landed := smoothstep(0.25,0.72,u) if pair==beat else 1.0
		sprite.position.x = lerpf(-0.29,0,landed)
		sprite.frame = (8+posmod(floori(t*9),8)) if landed<0.97 else (32+posmod(floori(t*5+i),4))
	if beat<3:
		tube_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		screens[PLAY_SLOT].albedo_texture = tube_view.get_texture()
		var mage_at: Vector3 = game.mage.global_position
		var in_front: Vector3 = -game.mage.rig.global_basis.z
		tube_camera.global_position = mage_at+in_front*3.2+Vector3(0.5,1.6,0)
		tube_camera.look_at(mage_at+Vector3.UP*0.94)
		tube_camera.size = 2.55
		var first: float = cabinets[beat*2].position.x
		var midpoint: float = (first+cabinets[beat*2+1].position.x)*0.5
		var depth := 4.20 if beat==1 else 2.50
		var focus := Vector3(midpoint,1.96,-1.24)
		var eye := Vector3(midpoint-0.23,2.09,depth).lerp(Vector3(midpoint+0.26,2.01,depth-0.03),u)
		shot(game.camera,global_position+eye,global_position+focus,42)
		if not cue_played and u>0.38:
			game.audio.play("clear")
			cue_played = true
	elif beat == 3:
		_cross_glass(game,t,u)
	else:
		_back_in_hall(game,t,u,beat == 5)

func _cross_glass(game: Node3D, t: float, u: float) -> void:
	var mage: CharacterBody3D = game.mage
	_remember_mage(mage)
	var start := mage_start
	var inward := start.direction_to(Data.center(game.room))
	inward.y = 0
	inward = inward.normalized() if inward.length_squared() > 0.01 else Vector3.FORWARD
	var doorway := start + inward * 1.45
	exit_frame.global_transform = Transform3D(Basis.looking_at(inward,Vector3.UP), doorway)
	exit_frame.scale = Vector3(lerpf(0.025,1.0,smoothstep(0.08,0.34,u)),1,1)
	exit_frame.visible = u > 0.08
	# The pane shows the actual empty hall while the main camera stays inside the game.
	screens[PLAY_SLOT].albedo_texture = home_surfaces[PLAY_SLOT]
	tube_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tube_camera.environment = hall_air
	shot(tube_camera,global_position+Vector3(-2.0,1.90,2.85),global_position+Vector3(0.15,1.45,-0.83),45)
	var walk := smoothstep(0.36,0.95,u)
	mage.global_position = start + inward * (1.64 * walk)
	mage.rig.position = mage_rig_pose.origin + Vector3.UP * absf(sin(walk*TAU)) * 0.06
	mage.rig.rotation.y = lerp_angle(mage_rig_pose.basis.get_euler().y, atan2(-inward.x,-inward.z), smoothstep(0.0,0.24,u))
	mage.hand.rotation.x = -0.92 * smoothstep(0.08,0.28,u)
	for i in mage.legs.size():
		mage.legs[i].rotation.x = sin(walk*TAU) * (0.38 if i == 0 else -0.38)
	var through := smoothstep(0.67,0.96,u)
	mage.visible = through < 1.0
	if through > 0 and through < 1.0:
		_cut_body(mage.rig,start.y - 0.18 + 2.60*through)
	var basis_at_exit := Basis.looking_at(inward,Vector3.UP)
	var eye := doorway + basis_at_exit * Vector3(3.1+0.2*walk,1.80,3.6-0.3*walk)
	game.camera.environment = null
	shot(game.camera,eye,doorway + Vector3.UP*1.08 - inward*0.52,44)
	if not cue_played and t > 0.45:
		game.audio.play("signal")
		cue_played = true

func _back_in_hall(game: Node3D, t: float, u: float, settled: bool) -> void:
	exit_frame.hide()
	_remember_mage(game.mage)
	game.mage.hide()
	tube_camera.environment = null
	tube_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	tube_camera.size = 6.3
	tube_camera.global_position = mage_start + Vector3(0.7,4.7,4.65)
	tube_camera.look_at(mage_start)
	tube_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screens[PLAY_SLOT].albedo_texture = tube_view.get_texture()
	var step_back := smoothstep(0.0,0.68,u) if settled else 0.0
	var emerge := 1.0 if settled else smoothstep(0.12,0.72,u)
	ilya.visible = emerge > 0
	ilya.position = Vector3(0.26,0,-0.48).lerp(Vector3(0.53,0,0.34),emerge) + Vector3(0.30,0,0.58)*step_back
	ilya.rotation.y = lerpf(0.54,1.93,step_back)
	ilya.pose(t, sin(step_back*PI)*0.80, (1.0-step_back)*0.55, sin(emerge*PI)*0.33, -0.18*step_back)
	if emerge > 0 and emerge < 1.0:
		_cut_body(ilya,2.38-2.57*emerge)
	elif emerge >= 1.0:
		_whole_body(ilya)
	_transfer_pixels(1.0 if settled else u, true)
	if settled:
		var eye := Vector3(-2.65,1.93,3.75).lerp(Vector3(-0.65,2.60,9.5),smoothstep(0.14,1.0,u))
		shot(game.camera,global_position+eye,global_position+Vector3(0,1.45,-0.71),52)
	else:
		var eye := Vector3(-2.0,1.90,2.85).lerp(Vector3(-2.65,1.93,3.75),u)
		shot(game.camera,global_position+eye,global_position+Vector3(0.25,1.17,-0.56),44)
		if not cue_played and u>0.48:
			game.audio.play("signal")
			cue_played = true

