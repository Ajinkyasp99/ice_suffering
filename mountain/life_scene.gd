class_name LifeScene
extends Node3D
## One group of people, animals and things on the mountains. It is built once by LifeScenes, as seen with its main part
## on the right, and then put at one place after the other. On the other side everything is mirrored.
## x is measured from the middle of the valley, which winds, and d along it from the middle of the scene.

## A shadow can no longer be made out from this far away, and nobody needs snow dust or breath.
const SHADE_TO: float = 110.0
const DUST_TO: float = 75.0
## Room for the shadows of things that stay in their place.
const STILL: int = 80
## Everything is this much larger than it was drawn up, away from the slope, or nobody could see it on a phone. The
## places in LifeScenes are the ones before that.
const LARGER: float = 2.1
## The nearest place in LifeScenes, and how far from the middle of the valley it really is.
const EDGE: float = 34.0
const NEAR: float = 25.4
## Everything on a rock moves with it, and follows the valley only further away than this.
const HOLD: float = 7.0
## Figures nearer to the rider than this move in every picture, those nearer than the second one in every second.
const FULL: float = 42.0
const HALF: float = 80.0
## An animal that runs moves in every picture up to here, because it covers half a metre from one to the next.
const RUNS_TO: float = 140.0
## One in how many pictures an animal moves that is not in the picture. It may run into it, and does so soon when it runs
## near the rider.
const UNSEEN: int = 12
const UNSEEN_RUN: int = 3
## The rider is greeted from here on.
const GREET_FROM: float = 88.0
const SCOUT_FROM: float = 72.0

## A rock that others stand on.
class Rock:
	var node: MeshInstance3D
	var x: float
	var d: float
	var solid: TriangleMesh
	var lift: float
	## The lowest points of its outline.
	var feet: PackedVector3Array = []

	## Height above the middle of the rock at this place of the scene. NAN beside the rock.
	func top(x: float, d: float) -> float:
		var back: Transform3D = Transform3D(node.basis, Vector3(node.position.x, 0.0, node.position.z)).affine_inverse()
		var hit: Dictionary = solid.intersect_ray(back * Vector3(x, 30.0, -d), (back.basis * Vector3.DOWN).normalized())
		return (Transform3D(node.basis, Vector3.ZERO) * (hit["position"] as Vector3)).y - 0.06 if not hit.is_empty() else NAN


## Heights along a line on a rock, asked once for each place.
class Line:
	var rock: Rock
	var from: Vector2
	var to: Vector2
	var heights: PackedFloat32Array = []

	func at(part: float) -> float:
		var q: float = clampf(part, 0.0, 1.0) * (heights.size() - 1)
		var i: int = mini(floori(q), heights.size() - 2)
		return lerpf(heights[i], heights[i + 1], q - i)


class Shade:
	var place: Transform3D
	var strength: float = 0.0


## A thing that only stands there.
class Prop:
	var node: Node3D
	var x: float
	var d: float
	var turn: float
	var size: float
	## Stands at right angles to the snow.
	var tilts: bool
	## Half the width that the ground has to be level for. The thing goes down until no corner is in the air.
	var foot: float
	var rock: Rock
	## The size of its shadow, 0 for none.
	var shade: float
	## Has words on it, which must not be mirrored.
	var words: bool = false


var kind: StringName
var side: float = 1.0
var distance: float = -1000.0
var terrain: SlopeTerrain
var critters: Array[Critter] = []
var people: Array[Spectator] = []
var props: Array[Node3D] = []
var dust: LifeDust
var chimneys: Array[Vector3] = []

var _rocks: Array[Rock] = []
var _lines: Array[Line] = []
var _props: Array[Prop] = []
var _standing: Dictionary[Spectator, Line] = {}
var _spots: Dictionary[Spectator, Vector2] = {}
var _roofs: Array[Prop] = []
var _fire: Prop
var _frame: int = 0
## How many things have been set down at the new place, see place_more().
var _placed: int = 0
## All rocks have the same shape.
static var _solid: TriangleMesh
static var _feet: PackedVector3Array
## The shadows of the animals, and of everything that stays in its place.
var _moving: Array[Shade] = []
var _fixed: Array[Shade] = []
## Draws those that stay. Written once at each place.
var _still: MultiMeshInstance3D = LifeLook.shades(STILL)
var _owed: float = 0.0
var _smoke: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


# ---- Building, once ----

func _init() -> void:
	_still.custom_aabb = AABB(Vector3(-110, -150, -130), Vector3(220, 340, 260))
	add_child(_still)


static func out(x: float) -> float:
	return signf(x) * (NEAR + (absf(x) - EDGE) * LARGER)


func add_rock(x: float, d: float, size: float, turn: float, lift: float) -> Rock:
	var rock: Rock = Rock.new()
	rock.node = LifeLook.thing("ledge", LifeLook.stone())
	if _solid == null:
		_solid = rock.node.mesh.generate_triangle_mesh()
		_feet = _find_feet(rock.node.mesh)
	rock.solid = _solid
	rock.lift = lift * LARGER
	rock.feet = _feet
	rock.node.basis = Basis(Vector3.UP, turn).scaled(Vector3.ONE * size * LARGER)
	rock.x = out(x)
	rock.d = d * LARGER
	add_child(rock.node)
	props.append(rock.node)
	_rocks.append(rock)
	return rock


## For each of 16 directions, the lowest corner near the outline of the mesh.
static func _find_feet(mesh: Mesh) -> PackedVector3Array:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var outer: PackedFloat32Array = []
	outer.resize(16)
	for point: Vector3 in points:
		var k: int = posmod(floori(atan2(point.z, point.x) / TAU * 16.0), 16)
		outer[k] = maxf(outer[k], Vector2(point.x, point.z).length())
	var found: PackedVector3Array = []
	found.resize(16)
	found.fill(Vector3(0, INF, 0))
	for point: Vector3 in points:
		var k: int = posmod(floori(atan2(point.z, point.x) / TAU * 16.0), 16)
		if point.y < found[k].y and Vector2(point.x, point.z).length() > outer[k] * 0.8:
			found[k] = point
	return found


func add_line(rock: Rock, x0: float, d0: float, x1: float, d1: float) -> Line:
	var line: Line = Line.new()
	line.rock = rock
	line.from = Vector2(out(x0), d0 * LARGER)
	line.to = Vector2(out(x1), d1 * LARGER)
	line.heights.resize(9)
	_lines.append(line)
	return line


func add_prop(node: Node3D, x: float, d: float, turn: float, size: float, shade: float, foot: float = 0.0, tilts: bool = false, rock: Rock = null) -> Prop:
	var prop: Prop = Prop.new()
	prop.node = node
	prop.x = out(x)
	prop.d = d * LARGER
	prop.turn = turn
	prop.size = size * LARGER
	prop.shade = shade * LARGER
	prop.foot = foot * LARGER
	prop.tilts = tilts
	prop.rock = rock
	add_child(node)
	props.append(node)
	_props.append(prop)
	return prop


## A house. Smoke comes out of its chimney.
func add_house(title: String, x: float, d: float, turn: float) -> void:
	_roofs.append(add_prop(LifeLook.thing(title, LifeLook.lamps()), x, d, turn, 1.18, 4.6, 3.0))


func add_banner(row: int, width: float, tall: float, up: float, x: float, d: float, turn: float, rock: Rock = null) -> void:
	add_prop(LifeLook.banner(row, width, tall, up), x, d, turn, 1.0, 0.0, 0.0, false, rock).words = true


func add_fire(x: float, d: float) -> void:
	_fire = add_prop(LifeLook.thing("fire", LifeLook.plain()), x, d, 0.4, 1.35, 1.6)


func add_person(title: String, act: StringName, number: int, x: float, d: float, turn: float, rock: Rock = null) -> void:
	var person: Spectator = Spectator.new(title, act, number)
	person.home = d * LARGER
	person.size *= LARGER
	person.scale = Vector3.ONE * person.size
	person.base = turn
	add_child(person)
	people.append(person)
	_spots[person] = Vector2(out(x), d * LARGER)
	if rock != null:
		_standing[person] = add_line(rock, x, d, x, d)


## "act" is described at Critter.act.
func add_critter(critter: Critter, d: float, act: Callable, jitter: float = 0.0, rock: Rock = null) -> void:
	critter.home = d * LARGER
	critter.act = act
	critter.hold = rock.d if rock != null else NAN
	critter.jitter = jitter
	critter.size *= LARGER
	critter.scale = Vector3.ONE * critter.size
	add_child(critter)
	critters.append(critter)
	_moving.append(Shade.new())


# ---- Every time it moves on ----

func ground(x: float, d: float) -> float:
	return terrain.height(position.x + side * x, distance + d)


## How far the valley has gone to the side here since the middle of the scene. "hold" is the place of a rock.
func bend(d: float, hold: float = NAN) -> float:
	if not is_nan(hold):
		d = hold + signf(d - hold) * maxf(0.0, absf(d - hold) - HOLD)
	return side * (terrain.path_x(distance + d) - position.x)


## The height of the snow at a place as in LifeScenes, for somebody who comes from a rock.
func ground_at(x: float, d: float, rock: Rock) -> float:
	return ground(out(x) + bend(d * LARGER, rock.d), d * LARGER)


func place(terrain_: SlopeTerrain, distance_: float, side_: float) -> void:
	move_to(terrain_, distance_, side_)
	while not is_placed():
		place_more()


## Begins to move on. Setting everything down takes too long for one picture, so call place_more() in the next ones,
## until is_placed().
func move_to(terrain_: SlopeTerrain, distance_: float, side_: float) -> void:
	terrain = terrain_
	distance = distance_
	side = side_
	position = Vector3(terrain.path_x(distance), 0.0, 0.0)
	scale = Vector3(side, 1.0, 1.0)
	for critter: Critter in critters:
		critter.forget()
	_placed = 0


func is_placed() -> bool:
	return _placed > _rocks.size() + _lines.size() + _props.size() + people.size()


## Sets down the next thing: first the rocks, then what stands on them, and the shadows last.
func place_more() -> void:
	var n: int = _placed
	_placed += 1
	if n < _rocks.size():
		_seat(_rocks[n])
		return
	n -= _rocks.size()
	if n < _lines.size():
		_measure(_lines[n])
		return
	n -= _lines.size()
	if n < _props.size():
		_put(_props[n])
		return
	n -= _props.size()
	if n < people.size():
		_stand(people[n])
		return
	chimneys.clear()
	for roof: Prop in _roofs:
		chimneys.append(roof.node.transform * Vector3(1.25, 4.45, 0.75))
	_find_shades()


func _measure(line: Line) -> void:
	for i: int in line.heights.size():
		var at: Vector2 = line.from.lerp(line.to, i / (line.heights.size() - 1.0))
		line.heights[i] = _on_rock(line.rock, at.x + bend(at.y, line.rock.d), at.y)


func _stand(person: Spectator) -> void:
	var spot: Vector2 = _spots[person]
	var x: float = spot.x + bend(spot.y, (_standing[person] as Line).rock.d if _standing.has(person) else NAN)
	var y: float = (_standing[person] as Line).heights[0] if _standing.has(person) else ground(x, spot.y)
	person.position = Vector3(x, y, -spot.y)
	person.forget()


## As high as wanted, but with its foot in the snow all round.
func _seat(rock: Rock) -> void:
	var at: Vector3 = Vector3(rock.x + bend(rock.d), 0.0, -rock.d)
	var y: float = ground(at.x, -at.z) + rock.lift
	for spot: Vector3 in rock.feet:
		var foot: Vector3 = rock.node.basis * spot
		y = minf(y, ground(at.x + foot.x, -(at.z + foot.z)) - foot.y - 0.15)
	rock.node.position = Vector3(at.x, y, at.z)


func _on_rock(rock: Rock, x: float, d: float) -> float:
	var top: float = rock.top(x, d)
	var snow: float = ground(x, d)
	return snow if is_nan(top) else maxf(rock.node.position.y + top, snow)


func _put(prop: Prop) -> void:
	var x: float = prop.x + bend(prop.d, prop.rock.d if prop.rock != null else NAN)
	var y: float = ground(x, prop.d)
	if prop.rock != null:
		y = _on_rock(prop.rock, x, prop.d)
	if prop.foot > 0.0:
		var low: float = y
		for a: float in [-1.0, 0.0, 1.0]:
			for b: float in [-1.0, 0.0, 1.0]:
				low = minf(low, ground(x + a * prop.foot, prop.d + b * prop.foot))
		y = lerpf(low, y, 0.9)
	var turned: Basis = Basis(Vector3.UP, prop.turn)
	if prop.tilts:
		turned = Basis(Quaternion(Vector3.UP, _up(x, prop.d))) * turned
	prop.node.basis = turned.scaled(Vector3.ONE * prop.size) * Basis.from_scale(Vector3(side if prop.words else 1.0, 1.0, 1.0))
	prop.node.position = Vector3(x, y, -prop.d)


## The direction straight out of the snow.
func _up(x: float, d: float) -> Vector3:
	return Vector3(ground(x - 0.8, d) - ground(x + 0.8, d), 1.6, ground(x, d + 0.8) - ground(x, d - 0.8)).normalized()


# ---- Every picture ----

## "rider" is the rider's distance and "eye" the rider's head as seen from the scene. Far figures do not move in each
## picture, which nobody sees, and even fewer of those that "camera" does not show. Without a camera everybody moves.
func step(delta: float, clock: float, rider: float, speed: float, eye: Vector3, camera: Camera3D = null) -> void:
	_frame += 1
	_still.visible = absf(distance - rider - 35.0) < SHADE_TO
	eye.x = (eye.x - position.x) * side
	var near: bool = distance - rider < 260.0
	for i: int in critters.size():
		var critter: Critter = critters[i]
		if near:
			critter.notice(delta, (distance + critter.home - rider) / maxf(speed, 16.0))
		var every: int = 1
		if camera != null:
			# From where the animal is now. A herd runs on for long after the rider has passed the middle of the scene.
			var far: float = distance - critter.position.z - rider
			var runs: bool = critter.is_running()
			var seen: int = pace(far, runs)
			var unseen: int = UNSEEN_RUN if runs and absf(far) < HALF else UNSEEN
			var turn: int = i + _frame
			if turn % seen != 0 and turn % unseen != 0:
				# Not its turn, whether it is in the picture or not.
				continue
			every = seen if _is_shown(critter, camera) else unseen
		if (i + _frame) % every == 0:
			_move(critter, _moving[i], delta * every, clock, eye)
	for i: int in people.size():
		var person: Spectator = people[i]
		var far: float = distance + person.home - rider
		var every: int = pace(far, false) if camera != null else 1
		if (i + _frame) % every == 0 and _is_shown(person, camera):
			var from: float = SCOUT_FROM if person.act == &"scout" else GREET_FROM
			person.watch(delta * every, clock, eye, smoothstep(from, from - 28.0, far) * smoothstep(-58.0, -34.0, far))
	if dust != null and absf(distance - rider) < 130.0:
		_blow(delta, rider)


## One in how many pictures a figure moves that is this far ahead of the rider. Those behind are seen only when looking back.
static func pace(far: float, runs: bool) -> int:
	if runs and absf(far) < RUNS_TO:
		return 1
	if far < -12.0:
		return 5
	return 1 if far < FULL else 2 if far < HALF else 3 if far < 140.0 else 6 if far < 200.0 else 10


func _is_shown(figure: Node3D, camera: Camera3D) -> bool:
	if camera == null:
		return true
	var at: Vector3 = transform * figure.position
	# A little inside of where it stands, so that half a figure at the edge still moves.
	var inside: Vector3 = camera.position - camera.basis.z * at.distance_to(camera.position)
	return camera.is_position_in_frustum(at + (inside - at).limit_length(4.0) + Vector3(0.0, 1.5, 0.0))


## Somebody here is waving at a rider who is close by.
func greets(rider: float) -> bool:
	for person: Spectator in people:
		var far: float = distance + person.home - rider
		if far > -4.0 and far < 62.0:
			return true
	return false


func _move(critter: Critter, shade: Shade, delta: float, clock: float, eye: Vector3) -> void:
	var now: Critter.Moment = critter.now
	now.clear()
	critter.act.call(now, clock + 40.0 - maxf(0.0, critter.seen), maxf(0.0, critter.seen), critter.fear, critter.hop)
	now.d *= LARGER
	var shift: float = bend(now.d, critter.hold)
	now.x = out(now.x) + shift
	now.turn -= bend(now.d + 1.0, critter.hold) - shift
	now.lift *= LARGER
	var snow: float = ground(now.x, now.d)
	var on_rock: bool = not is_nan(now.y)
	var y: float = (now.y if on_rock else snow) + now.lift
	critter.position = Vector3(now.x, y, -now.d)
	critter.tread(Vector3(now.x, critter.position.y if on_rock and now.lift == 0.0 else snow, -now.d), now.turn, clock)
	critter.rotation = Vector3(0.0, now.turn, 0.0)
	var up: Vector3 = Vector3.UP
	if not on_rock:
		var across: float = (ground(now.x + 0.8, now.d) - snow) / 0.8
		var along: float = (ground(now.x, now.d + 0.8) - snow) / 0.8
		up = Vector3(-across, 1.0, along).normalized()
		var c: float = cos(now.turn)
		var s: float = sin(now.turn)
		var penguin: bool = critter is Penguin
		var share: float = lerpf(0.3, 0.92, now.slide) if penguin else 0.92
		critter.rotation.x = atan(c * along - s * across) * share
		critter.rotation.z = atan(c * across + s * along) * share * (1.0 if penguin else 0.6)
	_lay(shade, Vector3(now.x, now.y if on_rock else snow, -now.d), up, now.turn, Vector2(0.42, 0.55) if critter is Penguin else Vector2(0.55, 1.25), critter.size, 0.5 / (1.0 + now.lift))
	var to: Vector3 = eye - critter.position
	var look: float = wrapf(atan2(-to.x, -to.z) - now.turn, -PI, PI)
	critter.animate(delta, clock, look, atan2(to.y - critter.size, Vector2(to.x, to.z).length()))
	critter.show_pose()


# ---- Shadows and dust ----

## Puts the shadows of the animals into "into" from the place "next" on, as long as there is room. Returns the next free place.
func shades(into: MultiMesh, next: int, room: int, rider: float) -> int:
	if absf(distance - rider - 35.0) > SHADE_TO:
		return next
	for shade: Shade in _moving:
		if next >= room:
			return next
		into.set_instance_transform(next, transform * shade.place)
		into.set_instance_color(next, Color(1.0, 1.0, 1.0, shade.strength))
		next += 1
	return next


## Finds the shadows of everything that stays where it is.
func _find_shades() -> void:
	_fixed.clear()
	for person: Spectator in people:
		_fixed.append(_shade(Shade.new(), person.position, person.base, Vector2(0.55, 0.50), person.size, _standing.has(person), 0.5))
	for rock: Rock in _rocks:
		# Along the foot, because one large shadow would cut into the round snow.
		for i: int in range(0, 16, 2):
			var foot: Vector3 = rock.node.basis * rock.feet[i]
			_fixed.append(_shade(Shade.new(), rock.node.position + Vector3(foot.x, 0.0, foot.z) * 1.06, 0.0, Vector2(2.7, 2.7), 1.0, false, 0.62))
	for prop: Prop in _props:
		if prop.shade > 0.0:
			_fixed.append(_shade(Shade.new(), prop.node.position, prop.turn, Vector2.ONE * prop.shade, 1.0, prop.rock != null, 0.55))
	var into: MultiMesh = _still.multimesh
	into.visible_instance_count = mini(_fixed.size(), STILL)
	for i: int in into.visible_instance_count:
		into.set_instance_transform(i, _fixed[i].place)
		into.set_instance_color(i, Color(1.0, 1.0, 1.0, _fixed[i].strength))


func _shade(shade: Shade, at: Vector3, turn: float, half: Vector2, size: float, flat: bool, strength: float) -> Shade:
	return _lay(shade, at if flat else Vector3(at.x, ground(at.x, -at.z), at.z), Vector3.UP if flat else _up(at.x, -at.z), turn, half, size, strength)


## The two sides lie on the snow and hold the size.
func _lay(shade: Shade, at: Vector3, up: Vector3, turn: float, half: Vector2, size: float, strength: float) -> Shade:
	# Away from the sun, which stands on the left behind the camera.
	var spot: Vector3 = at + Vector3(0.18 * side, 0.0, -0.24) * size * minf(half.x, 1.5) + up * (0.06 + 0.02 * size * half.x)
	var right: Vector3 = Vector3(cos(turn), 0.0, -sin(turn)).slide(up).normalized()
	shade.place = Transform3D(Basis(right * half.x * size * 2.0, up, right.cross(up) * half.y * size * 2.0), spot)
	shade.strength = strength
	return shade


func _blow(delta: float, rider: float) -> void:
	for critter: Critter in critters:
		var at: Vector3 = critter.position
		var far: float = distance - at.z - rider
		if far > DUST_TO or far < -8.0:
			continue
		var penguin: bool = critter is Penguin
		var runs: bool = critter.fear > 0.0 and critter.fear < 4.0 and (critter.speed > 1.2 or critter.now.slide > 0.5)
		if runs and _rng.randf() < delta * (5.0 if penguin else 13.0):
			_puff(at + Vector3(_rng.randf_range(-0.5, 0.5), 0.12, 0.0), Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf_range(1.0, 2.4), 0.0 if penguin else -3.0), 0.65, 0.42 if penguin else 0.65, Color(0.96, 0.99, 1.0, 0.62), 1.6, 3.0)
		if critter.hop > 0.2 and _rng.randf() < delta * 12.0:
			_puff(at + Vector3(_rng.randf_range(-0.4, 0.4), 0.05, 0.0), Vector3(_rng.randf_range(-1.0, 1.0), 0.8, _rng.randf_range(-1.0, 1.0)), 0.5, 0.3, Color(0.96, 0.99, 1.0, 0.6), 1.2, 3.0)
	for person: Spectator in people:
		var far: float = distance + person.home - rider
		if far < 45.0 and far > -8.0 and _rng.randf() < delta * 0.8:
			var ahead: Vector3 = Vector3(-sin(person.rotation.y), 0.0, -cos(person.rotation.y))
			_puff(person.position + Vector3(0.0, 1.60 * person.size, 0.0) + ahead * 0.4, ahead * 0.5 + Vector3(0.0, 0.25, 0.0), 1.1, 0.2, Color(1.0, 1.0, 1.0, 0.3), 0.8, 0.0)
	_smoke += delta * 2.6
	while _smoke > 1.0:
		_smoke -= 1.0
		for chimney: Vector3 in chimneys:
			_puff(chimney + Vector3(_rng.randf_range(-0.1, 0.1), 0.0, 0.0), Vector3(-0.35, _rng.randf_range(1.0, 1.4), -0.15), 3.4, 1.0, Color(0.84, 0.87, 0.93, 0.28), 1.5, 0.0)
	if _fire == null:
		return
	_owed += delta * 30.0
	while _owed > 1.0:
		_owed -= 1.0
		var turn: float = _rng.randf() * TAU
		var out: float = _rng.randf() * 0.27
		var tall: float = 1.0 - out / 0.27
		var base: Vector3 = _fire.node.position
		_puff(base + Vector3(cos(turn) * out, 0.22, sin(turn) * out), Vector3(-cos(turn) * out * 0.9, 1.0 + tall, -sin(turn) * out * 0.9), 0.35 + tall * 0.42, 0.85,
			Color(1.06, 0.80, 0.30, 0.6) if _rng.randf() < 0.45 else Color(1.04, 0.44, 0.10, 0.66), -0.7, 0.0)
		if _rng.randf() < 0.10:
			_puff(base + Vector3(0.0, 1.7, 0.0), Vector3(-0.2, 1.2, -0.1), 3.0, 0.9, Color(0.80, 0.83, 0.90, 0.2), 1.4, 0.0)


func _puff(at: Vector3, speed: Vector3, seconds: float, size: float, colour: Color, grow: float, pull: float) -> void:
	dust.add(Vector3(position.x + side * at.x, at.y, distance - at.z), Vector3(side * speed.x, speed.y, -speed.z), seconds, size, colour, grow, pull)
