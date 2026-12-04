extends RefCounted

const Art = preload("res://scripts/art.gd")

# Each profile is the width, height and depth of one cross-section of the casing.
static func moulding(parent: Node3D, at: Vector3, sections: Array[Vector3], corner: float, surface: Material, polished := false) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(0 if polished else -1)
	var last := PackedVector3Array()
	for section in sections:
		var x := section.x * 0.5
		var y := section.y * 0.5
		var cut := minf(corner, minf(x, y) * 0.48)
		var ring := PackedVector3Array()
		for p in [Vector2(-x+cut,-y),Vector2(-x,-y+cut),Vector2(-x,y-cut),Vector2(-x+cut,y),
				Vector2(x-cut,y),Vector2(x,y-cut),Vector2(x,-y+cut),Vector2(x-cut,-y)]:
			ring.append(Vector3(p.x, p.y, section.z))
		if not last.is_empty():
			for i in ring.size():
				var j := (i + 1) % ring.size()
				for vertex in [last[i], last[j], ring[j], last[i], ring[j], ring[i]]:
					mesh.add_vertex(vertex)
		else:
			for i in ring.size():
				mesh.add_vertex(Vector3(0, 0, section.z))
				mesh.add_vertex(ring[(i + 1) % ring.size()])
				mesh.add_vertex(ring[i])
		last = ring
	for i in last.size():
		mesh.add_vertex(Vector3(0,0,last[i].z))
		mesh.add_vertex(last[i])
		mesh.add_vertex(last[(i + 1) % last.size()])
	mesh.generate_normals()
	Art.mesh(parent, mesh.commit(), at, surface)

static func cord(parent: Node3D, points: PackedVector3Array, material: Material) -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.065
	for i in points.size():
		var tangent := (points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]) * 0.16
		curve.add_point(points[i], -tangent, tangent)
	var samples := curve.get_baked_points()
	for i in range(1, samples.size()):
		Art.strut(parent, samples[i-1], samples[i], 0.025, material)

static func tv(parent: Node3D, glass: Material) -> void:
	var bakelite := Art.material(Color("#60574f"))
	var lip := Art.material(Color("#908275"))
	var rubber := Art.material(Color("#231f21"))
	var silver := Art.material(Color("#b8ac96"),0.0,0.35)
	var center := Vector3(0,1.75,-1.53)
	for x in [-0.85,0.85]:
		Art.box(parent,Vector3(x,0.849,-1.92),Vector3(0.32,0.094,0.54),rubber)
	moulding(parent,center,[Vector3(1.52,1.18,-1.02),Vector3(2.51,1.69,-0.33),
		Vector3(2.58,1.72,-0.27),Vector3(2.58,1.72,-0.04),Vector3(2.53,1.68,0.0)],0.097,bakelite)
	var face := center + Vector3(-0.15,0.132,0)
	moulding(parent,face,[Vector3(2.05,1.44,0.002),Vector3(2.02,1.42,0.038)],0.11,lip)
	moulding(parent,face,[Vector3(1.98,1.385,0.041),Vector3(1.93,1.35,0.068)],0.112,rubber)
	moulding(parent,face,[Vector3(1.85,1.29,0.069),Vector3(1.61,1.11,0.098),
		Vector3(1.15,0.82,0.119)],0.12,glass,true)
	for y in [1.96,2.26]:
		var dial := Art.cylinder(parent,Vector3(1.04,y,-1.492),0.104,0.117,0.065,rubber,16)
		dial.rotation.x = PI * 0.5
		Art.box(dial,Vector3(0.022,0.037,0.032),Vector3(0.019,0.013,0.048),silver)
	for i in 8:
		Art.box(parent,Vector3(-1.294,1.58+i*0.066,-1.705),Vector3(0.012,0.024,0.167),rubber)
	for i in 16:
		Art.box(parent,Vector3(-1.01 + i*0.063,1.058,-1.52),Vector3(0.024,0.086,0.024),rubber)
	for x in [0.30,0.48,0.66]:
		Art.box(parent,Vector3(x,1.062,-1.51),Vector3(0.112,0.045,0.042),silver)
	Art.box(parent,Vector3(0.98,1.067,-1.50),Vector3(0.083,0.038,0.025),Art.material(Color("#e98e5c"),0.8))

static func console(parent: Node3D) -> MeshInstance3D:
	var ivory := Art.material(Color("#c7c0a6"))
	var graphite := Art.material(Color("#47474d"))
	var ink := Art.material(Color("#26262a"))
	var garnet := Art.material(Color("#a45446"))
	var at := Vector3(1.49,0.925,-1.37)
	Art.box(parent,at-Vector3.UP*0.077,Vector3(0.84,0.077,0.67),graphite)
	moulding(parent,at,[Vector3(0.75,0.165,-0.36),Vector3(0.87,0.19,-0.28),Vector3(0.87,0.19,0.27),
		Vector3(0.79,0.12,0.32)],0.03,ivory)
	Art.box(parent,at+Vector3(0,0.101,-0.10),Vector3(0.57,0.022,0.156),ink)
	var cartridge := Art.box(parent,at+Vector3(0,0.193,-0.10),Vector3(0.48,0.245,0.095),graphite)
	Art.box(cartridge,Vector3(0,0.018,0.050),Vector3(0.32,0.145,0.012),garnet)
	Art.box(cartridge,Vector3(-0.085,0.018,0.062),Vector3(0.025,0.12,0.006),ivory)
	Art.box(parent,at+Vector3(0.21,0.104,0.16),Vector3(0.15,0.035,0.12),garnet)
	Art.box(parent,at+Vector3(-0.17,0.0,0.321),Vector3(0.20,0.06,0.033),ink)
	var pad := Node3D.new()
	pad.position = Vector3(0.86,0.843,-0.88)
	pad.rotation.y = -0.28
	parent.add_child(pad)
	Art.box(pad,Vector3.ZERO,Vector3(0.45,0.075,0.21),ivory)
	Art.box(pad,Vector3(-0.112,0.044,0),Vector3(0.115,0.028,0.043),ink)
	Art.box(pad,Vector3(-0.112,0.047,0),Vector3(0.043,0.028,0.12),ink)
	for i in 2:
		Art.cylinder(pad,Vector3(0.074+i*0.080,0.047,0.026-i*0.041),0.032,0.034,0.020,garnet,10)
	cord(parent,PackedVector3Array([at+Vector3(-0.17,0,0.35),Vector3(1.49,0.815,-0.84),
		Vector3(1.60,0.78,-0.73),Vector3(1.38,0.63,-0.70),Vector3(1.14,0.73,-0.72),
		Vector3(1.07,0.818,-0.83),Vector3(0.90,0.849,-0.96)]),ink)
	return Art.box(parent,at+Vector3(0.325,0.002,0.312),Vector3(0.041,0.032,0.022),Art.material(Color("#ffa673"),1.05))

static func sky(parent: Node3D, center: Vector3, upper: Color, lower: Color) -> void:
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.vertex_color_use_as_albedo = true
	surface.vertex_color_is_srgb = true
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(-1.57,-0.96),Vector2(-1.57,0.96),Vector2(1.57,0.96),Vector2(1.57,-0.96)]
	for i in [0,1,2,0,2,3]:
		var p: Vector2 = corners[i]
		paint.set_color(upper if p.y > 0 else lower)
		paint.add_vertex(Vector3(p.x,p.y,0))
	Art.mesh(parent,paint.commit(),center,surface)
