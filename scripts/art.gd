extends RefCounted

const AURA = preload("res://shaders/aura.gdshader")
const PAINTED_SURFACE = preload("res://shaders/stone.gdshader")
const FORGED_METAL = preload("res://assets/textures/forged-metal.png")

static func material(color: Color, glow := 0.0, metal := 0.0, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.79 if metal < 0.1 else 0.43
	if glow > 0.0:
		m.albedo_color = color.darkened(0.16)
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow * 0.47
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func textured(texture: Texture2D, tint := Color.WHITE, roughness := 0.82, metallic := 0.0) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = PAINTED_SURFACE
	surface.set_shader_parameter("color_map", texture)
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("roughness", roughness)
	surface.set_shader_parameter("metallic", metallic)
	return surface

static func forged(tint: Color, metallic := 0.44) -> ShaderMaterial:
	var surface := textured(FORGED_METAL, tint, 0.59, metallic)
	surface.set_shader_parameter("gain", 1.6)
	surface.set_shader_parameter("texture_mix", 0.78)
	return surface

static func mesh(parent: Node3D, shape: Mesh, at: Vector3, surface: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = surface
	mi.position = at
	parent.add_child(mi)
	return mi

static func box(parent: Node3D, at: Vector3, size: Vector3, surface: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, at, surface)

static func orb(parent: Node3D, at: Vector3, radius: float, surface: Material, cuts := 12) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = cuts
	shape.rings = maxi(3, cuts / 2)
	return mesh(parent, shape, at, surface)

static func cylinder(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, surface: Material, sides := 12) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return mesh(parent, shape, at, surface)

static func crystal(parent: Node3D, at: Vector3, radius: float, height: float, surface: Material, sides := 5) -> Node3D:
	var piece := Node3D.new()
	piece.position = at
	parent.add_child(piece)
	cylinder(piece, Vector3.UP * height * 0.28, 0.0, radius, height * 0.56, surface, sides)
	cylinder(piece, Vector3.DOWN * height * 0.22, radius, 0.0, height * 0.44, surface, sides)
	return piece

static func ring(parent: Node3D, at: Vector3, radius: float, width: float, surface: Material) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = radius - width * 0.5
	shape.outer_radius = radius + width * 0.5
	shape.rings = 40
	shape.ring_segments = 8
	return mesh(parent, shape, at, surface)

static func strut(parent: Node3D, start: Vector3, end: Vector3, width: float, surface: Material) -> MeshInstance3D:
	var part := box(parent, (start + end) * 0.5, Vector3(width, width, start.distance_to(end)), surface)
	part.basis = Basis.looking_at(end - start, Vector3.FORWARD if absf((end - start).normalized().y) > 0.96 else Vector3.UP)
	return part

static func collider(body: CollisionObject3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)

static func light(parent: Node3D, at: Vector3, color: Color, power: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = reach
	parent.add_child(lamp)

static func aura(parent: Node3D, at: Vector3, size: float, tint: Color, power: float) -> void:
	var surface := ShaderMaterial.new()
	surface.shader = AURA
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("power", power)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	mesh(parent, quad, at, surface).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
