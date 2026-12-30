extends SceneTree
## Turns the sculpted parts from tools/sculpt/bake.mjs into mountain/models/*.res, with lighter copies for far away.
## Usage: see tools/bake_mountain.sh


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for file: String in DirAccess.get_files_at(folder):
		_bake(file.get_basename(), JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))) as Dictionary)
	quit()


func _bake(title: String, part: Dictionary) -> void:
	var count: int = part["count"]
	var model: CharacterMesh = CharacterMesh.new()
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colours: PackedColorArray = []
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	var rest: PackedFloat32Array = []
	var p: PackedByteArray = Marshalls.base64_to_raw(part["p"] as String)
	var n: PackedByteArray = Marshalls.base64_to_raw(part["n"] as String)
	var c: PackedByteArray = Marshalls.base64_to_raw(part["c"] as String)
	var b: PackedByteArray = Marshalls.base64_to_raw(part["b"] as String)
	var w: PackedByteArray = Marshalls.base64_to_raw(part["w"] as String)
	var i: PackedByteArray = Marshalls.base64_to_raw(part["i"] as String)
	var size: float = (part["scale"] as float) / 32767.0
	for k: int in count:
		points.append(Vector3(p.decode_s16(k * 6), p.decode_s16(k * 6 + 2), p.decode_s16(k * 6 + 4)) * size)
		normals.append(Vector3(n.decode_s8(k * 3), n.decode_s8(k * 3 + 1), n.decode_s8(k * 3 + 2)).normalized())
		colours.append(Color8(c[k * 4], c[k * 4 + 1], c[k * 4 + 2], c[k * 4 + 3]))
		var sum: float = maxf(1.0, w[k * 4] + w[k * 4 + 1] + w[k * 4 + 2] + w[k * 4 + 3])
		for j: int in 4:
			bones.append(b[k * 4 + j])
			weights.append(w[k * 4 + j] / sum)
		rest.append_array([points[k].x, points[k].y, points[k].z, 0.0])
	var faces: PackedInt32Array = []
	var wide: bool = count > 65535
	for k: int in i.size() / (12 if wide else 6):
		for j: int in [0, 2, 1]: # Godot draws clockwise faces.
			faces.append(i.decode_u32((k * 3 + j) * 4) if wide else i.decode_u16((k * 3 + j) * 2))
	var joints: Array = part["bones"]
	for joint: Dictionary in joints:
		var at: Array = joint["at"]
		model.bones.append(StringName(joint["name"] as String))
		model.parents.append(joint["parent"] as int)
		model.places.append(Vector3(at[0] as float, at[1] as float, at[2] as float))
		model.ends.append(Vector3.ZERO)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = faces
	var flags: int = 0
	if joints.size() > 1:
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		if title == "leopard":
			# The shader paints the spots by the place on the body at rest.
			arrays[Mesh.ARRAY_CUSTOM0] = rest
			flags = Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			arrays[Mesh.ARRAY_CUSTOM0] = _halves(rest)
	else:
		# Things without joints take two thirds of the room this way.
		flags = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	var maker: ImporterMesh = ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
	maker.generate_lods(60.0, 25.0, [])
	model.mesh = maker.get_mesh()
	var steps: PackedInt32Array = [faces.size() / 3]
	for level: int in maker.get_surface_lod_count(0):
		steps.append(maker.get_surface_lod_indices(0, level).size() / 3)
	var failed: Error = ResourceSaver.save(model, "res://mountain/models/%s.res" % title, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d points, triangles %s%s" % [title, count, steps, "" if failed == OK else ", NOT SAVED"])


static func _halves(from: PackedFloat32Array) -> PackedByteArray:
	var made: PackedByteArray = []
	made.resize(from.size() * 2)
	for k: int in from.size():
		made.encode_half(k * 2, from[k])
	return made
