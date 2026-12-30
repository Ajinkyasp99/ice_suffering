extends SceneTree
## Turns the shapes from tools/items/models.mjs into items/models/*.res. Usage: see tools/bake_items.sh


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for file: String in DirAccess.get_files_at(folder):
		_bake(file.get_basename(), JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))) as Dictionary)
	quit()


func _bake(title: String, part: Dictionary) -> void:
	var p: PackedFloat32Array = PackedFloat32Array(part["p"] as Array)
	var n: PackedFloat32Array = PackedFloat32Array(part["n"] as Array)
	var c: PackedFloat32Array = PackedFloat32Array(part["c"] as Array)
	var a: PackedFloat32Array = PackedFloat32Array(part["a"] as Array)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: int in p.size() / 3:
		# Godot draws clockwise faces.
		var i: int = corner - corner % 3 + [0, 2, 1][corner % 3]
		tool.set_normal(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]))
		tool.set_color(Color8(int(c[i * 3]), int(c[i * 3 + 1]), int(c[i * 3 + 2])))
		# How much it shines, and how far it blows in the wind. See vfx/shaders/item.gdshader.
		tool.set_uv(Vector2(a[i * 2], a[i * 2 + 1]))
		tool.add_vertex(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]))
	tool.index()
	tool.optimize_indices_for_cache()
	var made: ArrayMesh = tool.commit()
	print("%s: %d triangles, %s, error %d" % [title, p.size() / 9, made.get_aabb(), ResourceSaver.save(made, "res://items/models/%s.res" % title, ResourceSaver.FLAG_COMPRESS)])
