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
