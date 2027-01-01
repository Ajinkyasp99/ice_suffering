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


func test_items_are_baked_and_light_enough() -> void:
	# About 130 coins and seven signs can be out at once, the others alone or in small numbers.
	var limits: Dictionary[String, int] = {"coin": 200, "flag": 600, "sign_jump": 2200, "sign_left": 2200, "sign_right": 2200, "sign_drop": 2200, "gate_start": 1800, "gate_best": 1800,
		"jet": 1500, "flame": 100, "magnet": 1500, "shield": 1500, "ring_jet": 1200, "ring_magnet": 1200, "ring_shield": 1200,
		"plane": 17000, "plane_blades": 700, "plane_disc": 100, "plane_glass": 10, "chute": 4000, "chute_lines": 900, "chute_pack": 1500,
		"balloon_bag": 10000, "balloon_gear": 7000, "balloon_ladder": 6000, "balloon_flame": 10, "balloon_cord": 20, "balloon_rope": 20, "balloon_peg": 300}
	for title: String in limits:
		var mesh: ArrayMesh = load("res://items/models/%s.res" % title) as ArrayMesh
		check(mesh != null, "%s has a model, see tools/bake_items.sh, tools/bake_plane.sh and tools/bake_balloon.sh" % title)
		if mesh == null:
			continue
		var arrays: Array = mesh.surface_get_arrays(0)
		var triangles: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(triangles > 0 and triangles <= limits[title], "%s has %d triangles" % [title, triangles])
		# The propeller at full speed and the windscreen have only a shape.
		if title == "plane_disc" or title == "plane_glass" or title == "balloon_flame":
			continue
		check((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), "%s knows where it shines and blows" % title)
		if title.begins_with("sign") or title.begins_with("gate") or title == "flag":
			check(mesh.get_aabb().position.y <= -1.0, "%s goes deep enough into steep snow" % title)
