extends TestCase


func test_shapes_are_made_once() -> void:
	check(ShapeKit.ball(0.31) == ShapeKit.ball(0.31), "the same ball is shared")
	check(ShapeKit.ball(0.31) != ShapeKit.ball(0.32), "another size is another ball")
	check(ShapeKit.cone(0.2, 0.5) != ShapeKit.cone(0.2, 0.5, 0.1), "every measure counts")


func test_joined_shapes_keep_place_and_colour() -> void:
	var root: Node3D = Node3D.new()
	ShapeKit.add(root, ShapeKit.box(Vector3.ONE), Color.RED, Vector3(5, 0, 0))
	var arm: Node3D = ShapeKit.group(root, Vector3(0, 3, 0))
	ShapeKit.add(arm, ShapeKit.box(Vector3.ONE), Color.BLUE, Vector3(0, 1, 0), Vector3.ZERO, Vector3(2, 1, 1))
	ShapeKit.merge(root)
	check_equal(root.get_child_count(), 1, "one mesh is left")
	var arrays: Array = (root.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var low: Dictionary[Color, Vector3] = {}
	var high: Dictionary[Color, Vector3] = {}
	for i: int in points.size():
		low[colours[i]] = points[i].min(low.get(colours[i], Vector3.INF) as Vector3)
		high[colours[i]] = points[i].max(high.get(colours[i], -Vector3.INF) as Vector3)
	check(low[Color.RED].is_equal_approx(Vector3(4.5, -0.5, -0.5)) and high[Color.RED].is_equal_approx(Vector3(5.5, 0.5, 0.5)), "the red box is in place")
	check(low[Color.BLUE].is_equal_approx(Vector3(-1, 3.5, -0.5)) and high[Color.BLUE].is_equal_approx(Vector3(1, 4.5, 0.5)), "the blue box is in place")
	check_equal((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 72, "both boxes have all their triangles")
	root.free()


func test_every_character_has_a_whole_model() -> void:
	for character: CharacterDef in Profile.shared().catalog.characters:
		var model: CharacterMesh = load("res://player/models/%s.res" % character.id) as CharacterMesh
		check(model != null, "%s has a model, see tools/bake_characters.sh" % character.id)
		if model == null:
			continue
		for name: String in ["body", "head", "eyes", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r", "leg_l", "shin_l", "foot_l", "leg_r", "shin_r", "foot_r", "scarf_0", "eye_l", "eye_r"]:
			check(model.bones.has(StringName(name)), "%s has the bone %s" % [character.id, name])
		var arrays: Array = model.mesh.surface_get_arrays(0)
		var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		check(faces.size() / 3 < 18000, "%s has %d triangles" % [character.id, faces.size() / 3])
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var loose: int = 0
		for i: int in range(0, weights.size(), 4):
			if absf(weights[i] + weights[i + 1] + weights[i + 2] + weights[i + 3] - 1.0) > 0.01:
				loose += 1
		check_equal(loose, 0, "%s: points that no bone holds" % character.id)
