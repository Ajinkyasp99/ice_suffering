extends SceneTree
## Turns the output of tools/plane/bake.mjs into items/models/plane*.res, chute*.res and items/plane.png.
## Also makes items/models/balloon*.res from tools/balloon/bake.mjs, which has no picture.
## Usage: see tools/bake_plane.sh and tools/bake_balloon.sh

const SHEET: Vector2i = Vector2i(1024, 2048)


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			_bake(file.get_basename(), JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))) as Dictionary)
	if FileAccess.file_exists(folder.path_join("sheet.raw")):
		var sheet: Image = Image.create_from_data(SHEET.x, SHEET.y, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(folder.path_join("sheet.raw")))
		print("plane.png: error %d" % sheet.save_png("res://items/plane.png"))
	quit()


func _bake(title: String, part: Dictionary) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _triples(part["p"] as Array)
	arrays[Mesh.ARRAY_NORMAL] = _triples(part["n"] as Array)
	if part.has("uv"):
		arrays[Mesh.ARRAY_TEX_UV] = _pairs(part["uv"] as Array)
	if part.has("uv2"):
		arrays[Mesh.ARRAY_TEX_UV2] = _pairs(part["uv2"] as Array)
	if part.has("c"):
		var from: Array = part["c"]
		var colours: PackedColorArray = []
		for i: int in range(0, from.size(), 4):
			colours.append(Color(from[i] as float, from[i + 1] as float, from[i + 2] as float, from[i + 3] as float))
		arrays[Mesh.ARRAY_COLOR] = colours
	var flags: int = 0
	if part.has("m"):
		var more: PackedFloat32Array = PackedFloat32Array(part["m"] as Array)
		arrays[Mesh.ARRAY_CUSTOM0] = more
		var is_three: bool = more.size() == (part["p"] as Array).size()
		flags = (Mesh.ARRAY_CUSTOM_RGB_FLOAT if is_three else Mesh.ARRAY_CUSTOM_RGBA_FLOAT) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(part["index"] as Array)
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	print("%s: %d triangles, %s, error %d" % [title, (part["index"] as Array).size() / 3, made.get_aabb(), ResourceSaver.save(made, "res://items/models/%s.res" % title, ResourceSaver.FLAG_COMPRESS)])


func _triples(from: Array) -> PackedVector3Array:
	var made: PackedVector3Array = []
	for i: int in range(0, from.size(), 3):
		made.append(Vector3(from[i] as float, from[i + 1] as float, from[i + 2] as float))
	return made


func _pairs(from: Array) -> PackedVector2Array:
	var made: PackedVector2Array = []
	for i: int in range(0, from.size(), 2):
		made.append(Vector2(from[i] as float, from[i + 1] as float))
	return made
