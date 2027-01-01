extends TestCase
## The terrace, the scenes on it, and the moment under the northern lights.


func test_banks_leave_the_slope_alone() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var most: float = 0.0
	var low: float = INF
	var high: float = 0.0
	for i: int in 900:
		var d: float = i * 13.7
		var middle: float = terrain.path_x(d)
		for part: float in [-1.0, -0.6, 0.0, 0.5, 1.0]:
			most = maxf(most, absf(terrain.edge(middle + part * Route.width(d), d)))
		if Route.kind_at(d).is_empty() and Route.wall(d) <= 0.0:
			for side: float in [-1.0, 1.0]:
				low = minf(low, terrain.edge(middle + side * (Route.OPEN + 8.0), d))
				high = maxf(high, terrain.edge(middle + side * (Route.OPEN + 8.0), d))
	check(most < 0.001, "nothing rises where the ride goes (%.4f m)" % most)
	check(low > 3.0 and high < 6.5, "the terrace is %.1f to %.1f m up" % [low, high])


func test_shader_has_the_same_shape() -> void:
	var code: String = FileAccess.get_file_as_string("res://vfx/shaders/snow.gdshader") + FileAccess.get_file_as_string("res://vfx/shaders/land.gdshaderinc")
	for part: String in ["vec2(%.1f, 0.0)" % Route.OPEN, "smoothstep(5.8, 8.6, abs(x - path_x(ahead)))", "smoothstep(%.1f, 0.0, abs(ahead - route[i].x) - route[i].y)" % Route.BLEND, "abs(x - path_x(ahead)) - sides.x", "outside - 2.0", "4.3 + 0.7 * wave(2, ahead)", "smoothstep(0.0, 4.5, up)", "0.12 * max(0.0, up - 4.0)", "smoothstep(16.0, 38.0, up)", "2.4 * smoothstep(0.0, 6.0, up) + 34.0 * smoothstep(17.0, 31.0, up) + 0.5 * max(0.0, up - 22.0)"]:
		check(code.contains(part), "snow.gdshader has %s" % part)


## The numbers for the shader give the same valley as the rules.
func test_shader_numbers_match_the_route() -> void:
	for i: int in 500:
		var from: float = i * 17.3
		var found: PackedVector4Array = Route.near(from)
		check_equal(found.size(), 4, "four stretches")
		for ahead: float in [-100.0, 0.0, 120.0, 380.0]:
			var width: float = Route.OPEN
			var wall: float = 0.0
			for part: Vector4 in found:
				var there: float = smoothstep(Route.BLEND, 0.0, absf(ahead - part.x) - part.y)
				width -= part.z * there
				wall += part.w * there
			if absf(width - Route.width(from + ahead)) > 0.001 or absf(wall - Route.wall(from + ahead)) > 0.001:
				check(false, "at %.0f m: %.2f, wanted %.2f" % [from + ahead, width, Route.width(from + ahead)])
				return
	check(true, "the same everywhere")


func test_all_stretches_come_and_stay_wide_enough() -> void:
	var seen: Array[StringName] = []
	for i: int in 4000:
		var d: float = i * 1.0
		var kind: StringName = Route.kind_at(d)
		if not kind.is_empty() and not kind in seen:
			seen.append(kind)
		check(Route.width(d) >= Route.NARROW - 0.001, "never narrower than a ramp needs")
	check_equal(seen.size(), 4, "a race, a gorge, a forest and lanterns within 4 km")
	check(Route.NARROW > SlopeTerrain.KICKER_HALF_WIDTH + 2.0, "a ramp fits into the gorge")


func test_scenes_come_at_even_intervals() -> void:
	for seed_value: int in [7, 1, 99]:
		var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
		var line: LifeLine = LifeLine.new(terrain)
		var again: LifeLine = LifeLine.new(terrain)
		var before: float = 0.0
		for n: int in 70:
			var spot: LifeLine.Spot = line.spot(n)
			check_equal(spot.distance, again.spot(n).distance, "the same slope has the same scenes")
			if n > 0:
				var gap: float = spot.distance - before
				check(gap >= 118.0 and gap <= 600.0, "%.0f m between scenes" % gap)
			else:
				check(spot.distance > 220.0 and spot.distance < 320.0, "the first one at %.0f m" % spot.distance)
			check(absf(spot.side) == 1.0, "left or right")
			for arch: int in 16:
				check(absf(Scenery.arch_at(terrain, arch) - spot.distance) > 32.0, "clear of an arch")
			before = spot.distance
		for from: int in 20:
			var kinds: Array[StringName] = []
			for n: int in LifeLine.KINDS.size():
				if not line.spot(from + n).kind in kinds:
					kinds.append(line.spot(from + n).kind)
			check_equal(kinds.size(), LifeLine.KINDS.size(), "all kinds take turns")


func test_trees_keep_clear_of_scenes() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var line: LifeLine = LifeLine.new(terrain)
	var spot: LifeLine.Spot = line.spot(8)
	var middle: float = terrain.path_x(spot.distance)
	check(line.blocks(middle + LifeLine.MIDDLE, spot.distance) and line.blocks(terrain.path_x(spot.distance + 20.0) - LifeLine.MIDDLE, spot.distance + 20.0), "nothing grows in a scene")
	check(not line.blocks(middle + 10.0, spot.distance), "the slope itself keeps its trees")
	check(not line.blocks(middle + LifeLine.OUTER + 6.0, spot.distance), "and so does the forest above")


## Metres from the middle of the valley, for something in a scene.
func _off(terrain: SlopeTerrain, scene: LifeScene, at: Vector3) -> float:
	return absf(scene.position.x + scene.side * at.x - terrain.path_x(scene.distance - at.z))


## Rides past every scene at different speeds.
func test_everybody_stays_on_the_mountain() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var line: LifeLine = LifeLine.new(terrain)
	for k: int in LifeLine.KINDS.size() * 2:
		var spot: LifeLine.Spot = line.spot(k)
		var scene: LifeScene = LifeScenes.make(spot.kind)
		scene.place(terrain, spot.distance, spot.side)
		var speed: float = [20.0, 45.0, 31.0][k % 3]
		var nearest: float = INF
		var sunk: float = 0.0
		var walls: float = 0.0
		var sane: bool = true
		var clock: float = 50.0 + k
		for prop: Node3D in scene.props:
			nearest = minf(nearest, _off(terrain, scene, prop.position))
		var eye: Vector3 = Vector3.ZERO
		var at: float = spot.distance - 160.0
		while at < spot.distance + 60.0:
			at += speed / 20.0
			clock += 0.05
			eye = Vector3(terrain.path_x(at), terrain.height(terrain.path_x(at), at) + 2.0, spot.distance - at)
			scene.step(0.05, clock, at, speed, eye)
			for one: Critter in scene.critters:
				nearest = minf(nearest, _off(terrain, scene, one.position))
				walls = maxf(walls, Route.wall(spot.distance - one.position.z))
				sunk = maxf(sunk, terrain.height(scene.position.x + spot.side * one.position.x, spot.distance - one.position.z) - one.position.y)
				sane = sane and one.transform.is_finite()
				for bone: StringName in one.bones:
					sane = sane and one.bones[bone].transform.is_finite()
		for one: Critter in scene.critters:
			check(one.seen > 1.05, "%s: everybody noticed the rider" % spot.kind)
		check(walls <= 0.0, "%s: nobody runs into a gorge" % spot.kind)
		check(nearest >= Route.OPEN + 4.5, "%s: nearest to the middle %.1f m" % [spot.kind, nearest])
		check(sunk < 0.7, "%s: nobody sinks into the snow (%.2f m)" % [spot.kind, sunk])
		check(sane, "%s: all joints are sound" % spot.kind)
		scene.free()


## The rider overtakes the middle of the scene while the herd runs on in front, and it must not go in jerks there.
func test_running_animals_move_in_every_picture() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var world: Node3D = Node3D.new()
	# As in core/slope_run.tscn. Otherwise the camera sees from where it was before this picture.
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var camera: Camera3D = Camera3D.new()
	# As wide as on a wide screen, whatever the shape of the window.
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 100.0
	world.add_child(camera)
	for kind: StringName in [&"reindeer", &"leopards", &"bears"]:
		var spot: LifeLine.Spot = LifeLine.new(terrain).spot(LifeLine.KINDS.find(kind))
		var scene: LifeScene = LifeScenes.make(kind)
		world.add_child(scene)
		scene.place(terrain, spot.distance, spot.side)
		var last: Dictionary[Critter, Vector3] = {}
		var pictures: int = 0
		var passed: int = 0
		var held: int = 0
		var jump: float = 0.0
		var at: float = spot.distance - 130.0
		while at < spot.distance + 70.0:
			at += 27.0 / 60.0
			var x: float = terrain.path_x(at)
			var y: float = terrain.height(x, at)
			scene.position.z = at - spot.distance
			camera.position = Vector3(x, y + 7.4, 13.5)
			camera.look_at_from_position(camera.position, Vector3(x, y + 1.0, -8.0))
			scene.step(1.0 / 60.0, at / 27.0, at, 27.0, Vector3(x, y + 2.2, spot.distance - at), camera)
			for one: Critter in scene.critters:
				# Only animals that gallop. The others stand still for a while.
				if one.fear > 0.6 and one.fear < 4.0 and one.speed > 1.0 and scene._is_shown(one, camera) and last.has(one):
					pictures += 1
					passed += int(at > spot.distance + 12.0)
					held += int(one.position == last[one])
					jump = maxf(jump, one.position.distance_to(last[one]))
				last[one] = one.position
		check(pictures > 50 and passed > 5, "%s: the run is seen (%d, %d after the middle)" % [kind, pictures, passed])
		check_equal(held, 0, "%s: pictures in which a running animal hangs" % kind)
		check(jump < 1.8, "%s: largest jump %.2f m" % [kind, jump])
		scene.free()
	world.free()


## Where the end of a leg is in the world.
func _foot_place(scene: LifeScene, one: Critter, bone: StringName) -> Vector3:
	var at: Transform3D = Transform3D.IDENTITY
	var node: Node3D = one.bones[bone]
	while node != null and node != one:
		at = node.transform * at
		node = node.get_parent() as Node3D
	return (one.transform * at).origin + Vector3(0.0, 0.0, -scene.distance)


## Whoever walks or runs has a foot that stays where it is on the snow, looks where it goes, and stops before its legs do.
func test_feet_do_not_slide() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	# How fast the stillest foot may be, as a share of the speed of the body.
	var most: Dictionary[StringName, float] = {&"reindeer": 0.10, &"bears": 0.27, &"penguins": 0.40}
	for kind: StringName in most:
		var spot: LifeLine.Spot = LifeLine.new(terrain).spot(LifeLine.KINDS.find(kind))
		var scene: LifeScene = LifeScenes.make(kind)
		scene.place(terrain, spot.distance, spot.side)
		var feet: Array[StringName] = [&"foot_l", &"foot_r"]
		if kind != &"penguins":
			feet = [&"f4_l", &"f4_r", &"h4_l", &"h4_r"]
		var last: Dictionary[Critter, PackedVector3Array] = {}
		var shares: PackedFloat32Array = []
		var astray: float = 0.0
		var late: float = 0.0
		var at: float = spot.distance - 140.0
		while at < spot.distance + 170.0:
			at += 0.45
			scene.step(1.0 / 60.0, at / 27.0, at, 27.0, Vector3(0.0, 2.0, spot.distance - at))
			for one: Critter in scene.critters:
				var now: PackedVector3Array = [one.position + Vector3(0.0, 0.0, -scene.distance)]
				for bone: StringName in feet:
					now.append(_foot_place(scene, one, bone))
				if last.has(one) and one.hop <= 0.0 and one.now.lift <= 0.0 and one.now.slide <= 0.0:
					var way: Vector3 = now[0] - last[one][0]
					if way.length() * 60.0 > 1.0:
						var least: float = INF
						for i: int in range(1, now.size()):
							least = minf(least, now[i].distance_to(last[one][i]))
						shares.append(least / way.length())
						# Penguins and cubs may step back from the rider.
						if kind == &"reindeer":
							astray = maxf(astray, absf(Vector2(way.x, way.z).angle_to(Vector2(-sin(one.rotation.y), -cos(one.rotation.y)))) if Vector2(way.x, way.z).length() * 60.0 > 3.0 else 0.0)
						if one.fear > 7.2 and kind != &"penguins":
							late = maxf(late, way.length() * 60.0)
				last[one] = now
		shares.sort()
		check(shares.size() > 200, "%s: they move" % kind)
		check(shares[shares.size() / 2] < most[kind], "%s: a foot slides with %.0f%% of the speed" % [kind, shares[shares.size() / 2] * 100.0])
		check(astray < 0.35, "%s: runs %.0f degrees away from where it looks" % [kind, rad_to_deg(astray)])
		check(late < 1.0, "%s: slides on at %.1f m/s after its run" % [kind, late])
		scene.free()


## Rides along the ice through two nights. Returns the distances at which the lights came.
func _nights(seed_value: int, skips: bool) -> PackedFloat32Array:
	var terrain: SlopeTerrain = SlopeTerrain.new(seed_value)
	var rider: SlopeRider = SlopeRider.new(load("res://data/slope_tuning.tres") as Tuning, terrain)
	var snow: Avalanche = Avalanche.new(terrain)
	var jets: JetLine = JetLine.new(terrain)
	var planes: PlaneLine = PlaneLine.new(terrain)
	var balloons: BalloonLine = BalloonLine.new(terrain)
	var wonder: Wonder = Wonder.new(terrain, jets, planes, balloons)
	var found: PackedFloat32Array = []
	wonder.started.connect(func() -> void: found.append(rider.distance))
	rider.start(1.0)
	var on: float = 0.0
	var off_ice: float = 0.0
	while rider.distance < 11000.0:
		rider.steer = snow.guide(rider)
		rider.step(TICK)
		snow.step(TICK, rider)
		snow.gap = Avalanche.START_GAP
		wonder.step(TICK, rider, snow)
		var jet: float = jets.spot.z
		jets.step(rider)
		if jet != jets.spot.z:
			check(not wonder.is_on(), "slope %d: no jetpack during the lights, %.0f m" % [seed_value, jet])
		var plane: float = planes.spot.z
		planes.step(rider)
		if plane != planes.spot.z:
			check(not wonder.is_on(), "slope %d: no plane during the lights, %.0f m" % [seed_value, plane])
		var balloon: float = balloons.spot.z
		balloons.step(rider)
		if balloon != balloons.spot.z:
			check(not wonder.is_on(), "slope %d: no balloon during the lights, %.0f m" % [seed_value, balloon])
		if wonder.is_on():
			on += TICK
			off_ice = maxf(off_ice, absf(rider.x - terrain.path_x(rider.distance)))
			var ramp: Vector3 = terrain.kicker(floori(rider.distance / SlopeTerrain.KICKER_CELL))
			if ramp.z > 0.0 and rider.distance > ramp.x and rider.distance < ramp.x + SlopeTerrain.KICKER_LENGTH:
				check(false, "slope %d: a ramp at %.0f m" % [seed_value, ramp.x])
			if not wonder.is_safe() or snow.is_on():
				check(false, "slope %d: not safe at %.0f m" % [seed_value, rider.distance])
				return found
			if skips:
				wonder.skip()
	check(off_ice < 6.0, "slope %d: the rider finds the way alone, %.1f m off" % [seed_value, off_ice])
	var most: float = (Wonder.SKIP_AFTER + Wonder.SECONDS * (1.0 - Wonder.BACK) if skips else Wonder.SECONDS) + 0.05
	check(on <= found.size() * most, "slope %d: %.1f s of looking" % [seed_value, on])
	return found


func test_northern_lights_come_once_a_night() -> void:
	for seed_value: int in [1, 7, 23]:
		var found: PackedFloat32Array = _nights(seed_value, seed_value == 7)
		check_equal(found.size(), 2, "slope %d: one look in each night" % seed_value)
		for at: float in found:
			check(SkyMood.at(at).night > 0.99 and SkyMood.at(at + 170.0).night > 0.99, "slope %d: it is dark at %.0f m" % [seed_value, at])


func test_goggles_come_off_for_the_lights() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(1)
	var wonder: Wonder = Wonder.new(terrain, JetLine.new(terrain), PlaneLine.new(terrain), BalloonLine.new(terrain))
	var gaze: Gaze = Gaze.new()
	wonder._ready = true
	for i: int in 90:
		gaze.step(TICK, wonder)
	check_equal(gaze.worn, 1.0, "over the eyes before")
	wonder._time = 0.0
	var most: float = 0.0
	while wonder.is_on() and wonder._time < Wonder.SECONDS * 0.6:
		gaze.step(TICK, wonder)
		wonder._time += TICK
		most = maxf(most, gaze.awe)
		if gaze.awe > 0.5:
			check(gaze.worn == 0.0, "no awe through dark glass")
	check_equal(gaze.worn, 0.0, "pushed up")
	check_near(most, 1.0, 0.01, "wow")
	wonder._time = -1.0
	wonder._ready = false
	gaze.step(TICK, wonder)
	check(gaze.awe == 0.0 and gaze.up == 0.0, "looks ahead again")


## The camera always looks at the rider, so the scenes have to be in the picture by themselves.
func test_scenes_are_seen_from_the_ice() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	var line: LifeLine = LifeLine.new(terrain)
	var seen: int = 0
	for n: int in LifeLine.KNOWN:
		var at: LifeLine.Spot = line.spot(n)
		seen += int(line._in_sight(at.distance, at.side, 55.0))
	check(seen >= LifeLine.KNOWN * 0.8, "%d of %d scenes are in sight from the ice" % [seen, LifeLine.KNOWN])


func test_shadows_lie_on_the_snow() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(7)
	for kind: StringName in LifeLine.KINDS:
		var scene: LifeScene = LifeScenes.make(kind)
		scene.place(terrain, 900.0, -1.0)
		scene.step(0.02, 3.0, 850.0, 30.0, Vector3(0, 2, 50))
		var into: MultiMesh = MultiMesh.new()
		into.transform_format = MultiMesh.TRANSFORM_3D
		into.use_colors = true
		into.instance_count = LifeView.SHADES
		var count: int = scene.shades(into, 0, LifeView.SHADES, 850.0)
		check_equal(count, scene.critters.size(), "%s: every animal has a shadow" % kind)
		check(count <= LifeView.SHADES / 2, "%s: %d shadows leave room for the next scene" % [kind, count])
		var still: int = scene._fixed.size()
		check(still >= scene.people.size() and still <= LifeScene.STILL, "%s: room for all %d shadows that stay" % [kind, still])
		check_equal(scene._still.multimesh.visible_instance_count, still, "%s: and all are drawn" % kind)
		check(scene._still.visible, "%s: close by they are seen" % kind)
		check_equal(scene.shades(into, 0, LifeView.SHADES, 400.0), 0, "%s: none from far away" % kind)
		scene.free()


func test_scene_leaves_its_loading_place() -> void:
	var scene: LifeScene = LifeScenes.make(&"home")
	scene.position = Vector3(3, 9, 0)
	scene.scale = Vector3.ONE * 0.001
	var terrain: SlopeTerrain = SlopeTerrain.new(1)
	scene.place(terrain, 500.0, -1.0)
	check_equal(scene.transform, Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3(terrain.path_x(500.0), 0, 0)), "stands where the snow is")
	scene.free()


## A scene moves on a few things at a time, so that no picture has to wait for it.
func test_scene_moves_on_in_small_steps() -> void:
	var terrain: SlopeTerrain = SlopeTerrain.new(1)
	for kind: StringName in LifeLine.KINDS:
		var scene: LifeScene = LifeScenes.make(kind)
		scene.move_to(terrain, 900.0, 1.0)
		check(not scene.is_placed(), "%s: is not there at once" % kind)
		var steps: int = 0
		while not scene.is_placed() and steps < 1000:
			scene.place_more()
			steps += 1
		# It is set down hundreds of metres before the rider gets there.
		check(steps / float(LifeView.AT_ONCE) < 60.0, "%s: is there within a second, %d steps" % [kind, steps])
		var there: Array[Vector3] = []
		for person: Spectator in scene.people:
			there.append(person.position)
		scene.place(terrain, 900.0, 1.0)
		for i: int in there.size():
			check_equal(scene.people[i].position, there[i], "%s: person %d stands in the same place" % [kind, i])
		scene.free()


func test_scenes_are_built_only_once() -> void:
	var line: LifeLine = LifeLine.new(SlopeTerrain.new(5))
	check(LifeLine.new(SlopeTerrain.new(5)).spot(3) == line.spot(3), "the same slope keeps its places")
	var other: LifeLine = LifeLine.new(SlopeTerrain.new(6))
	check(other.spot(3) != line.spot(3), "another slope has its own")
	check(LifeLine.new(SlopeTerrain.new(5)).spot(3).distance == line.spot(3).distance, "and they do not mix")


## Trees near the rider have all their branches, those far away are a light copy, and none is drawn twice.
func test_near_trees_are_full_and_far_ones_light() -> void:
	var full: int = NatureKit.spruce(5, 7.8, 2.7, 8, 6).surface_get_array_index_len(0)
	var light: int = NatureKit.spruce(5, 7.8, 2.7, 6, 5, true).surface_get_array_index_len(0)
	check(light * 3 < full, "the light tree is much lighter (%d and %d corners)" % [light, full])
	var run: SlopeRun = SlopeRun.new()
	run.terrain = SlopeTerrain.new(5)
	run.life = LifeLine.new(run.terrain)
	run.planes = PlaneLine.new(run.terrain)
	run.balloons = BalloonLine.new(run.terrain)
	var scenery: Scenery = Scenery.new()
	scenery.run = run
	var kind: Scenery.Kind = scenery._add(NatureKit.spruce(5, 7.8, 2.7, 6, 5, true), 60, ObstacleLayout.solids()[0])
	scenery._add_fine(kind, NatureKit.spruce(5, 7.8, 2.7, 8, 6))
	for slot: int in kind.count:
		scenery._place(kind, slot)
	# In small steps, and once with a jump over the whole line.
	for rider: float in [0.0, 6.0, 40.0, 75.0, 111.0, 190.0, 2600.0, 2609.0]:
		while kind.place[kind.oldest].z < rider - Scenery.BEHIND:
			scenery._place(kind, kind.oldest)
			kind.oldest = (kind.oldest + 1) % kind.count
		scenery._refine(kind, rider)
		var wrong: int = 0
		var used: Dictionary[int, bool] = {}
		for slot: int in kind.count:
			var near: bool = kind.place[slot].z < rider + Scenery.FINE
			wrong += int(near != (kind.index[slot] < kind.fine_until))
			if near:
				var place: int = kind.index[slot] % kind.fine.multimesh.instance_count
				wrong += int(used.has(place))
				used[place] = true
		check_equal(wrong, 0, "at %.0f m the near trees are full, each in a place of its own" % rider)
	scenery.free()
	run.free()


## The mountain is steep where the large rocks are. All around, the outside of a rock goes down into the snow.
func test_large_rocks_do_not_hang_in_the_air() -> void:
	for slope: int in [5, 6, 7]:
		var run: SlopeRun = SlopeRun.new()
		run.terrain = SlopeTerrain.new(slope)
		run.life = LifeLine.new(run.terrain)
		run.planes = PlaneLine.new(run.terrain)
		run.balloons = BalloonLine.new(run.terrain)
		var scenery: Scenery = Scenery.new()
		scenery.run = run
		var seen: Dictionary[int, bool] = {}
		var hangs: float = 0.0
		for kind: Scenery.Kind in scenery._add_crags():
			var points: PackedVector3Array = kind.meshes.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i: int in 30:
				var slot: int = i % kind.count
				scenery._place(kind, slot)
				check(not seen.has(kind.index[slot]), "every place has one rock")
				seen[kind.index[slot]] = true
				hangs = maxf(hangs, _hangs(run.terrain, scenery._stand(kind, slot), points))
		check(hangs <= 0.0, "slope %d: a rock hangs %.1f m above the snow" % [slope, hangs])
		scenery.free()
		run.free()


## How far the outside of a rock ends above the snow, at its worst side.
func _hangs(terrain: SlopeTerrain, there: Transform3D, points: PackedVector3Array) -> float:
	const SIDES: int = 16
	var reach: PackedFloat32Array = []
	var gap: PackedFloat32Array = []
	reach.resize(SIDES)
	gap.resize(SIDES)
	gap.fill(INF)
	for round_: int in 2:
		for point: Vector3 in points:
			var at: Vector3 = there.basis * point
			var side: int = posmod(roundi(atan2(at.z, at.x) / TAU * SIDES), SIDES)
			var out: float = Vector2(at.x, at.z).length()
			if round_ == 0:
				reach[side] = maxf(reach[side], out)
			elif out > reach[side] * 0.75:
				at += there.origin
				gap[side] = minf(gap[side], at.y - terrain.height(at.x, -at.z))
	var worst: float = -INF
	for side: int in SIDES:
		if reach[side] > 0.0:
			worst = maxf(worst, gap[side])
	return worst
