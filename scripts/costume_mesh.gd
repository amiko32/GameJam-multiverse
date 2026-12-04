extends RefCounted

## Each ring records half-width, half-depth, elevation and offset towards the back.
## Unequal hem lengths give the outer cloth a cut that reads from above.
static func profile(parent: Node3D, at: Vector3, rings: Array[Vector4], sides: int, material: Material, hem: PackedFloat32Array = []) -> MeshInstance3D:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var first_y := rings[0].z
	var height := maxf(rings[-1].z - first_y, 0.001)
	for level in rings.size():
		var ring := rings[level]
		for i in range(sides + 1):
			var segment := i % sides
			var a := TAU * (segment + 0.5) / sides
			var y := ring.z + (hem[segment] if level == 0 and not hem.is_empty() else 0.0)
			points.append(Vector3(sin(a) * ring.x, y, ring.w - cos(a) * ring.y))
			uvs.append(Vector2(float(i) / sides, 1.0 - (y - first_y) / height))
		if level == 0:
			continue
		for i in sides:
			var lower := (level - 1) * (sides + 1) + i
			var upper := lower + sides + 1
			indices.append_array([lower, lower + 1, upper + 1, lower, upper + 1, upper])
	for end in [0, rings.size() - 1]:
		var center := points.size()
		var cap: Vector4 = rings[end]
		points.append(Vector3(0, cap.z, cap.w))
		uvs.append(Vector2(0.5, 0.5))
		for i in sides:
			var edge: int = end * (sides + 1) + i
			if end == 0:
				indices.append_array([center, edge + 1, edge])
			else:
				indices.append_array([center, edge, edge + 1])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in indices:
		surface.set_uv(uvs[i])
		surface.add_vertex(points[i])
	surface.generate_normals()
	surface.index()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = material
	part.position = at
	parent.add_child(part)
	return part
