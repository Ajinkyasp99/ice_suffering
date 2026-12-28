class_name TrailMap
extends RefCounted
## The carved trail as a small picture for the snow shader: one row per metre, repeating every 256 m.
## A row holds x, strength, half width and ice, exactly at that metre. Pure rules with no nodes.

const ROWS: int = 256

var image: Image = Image.create_empty(ROWS, 1, false, Image.FORMAT_RGBAH)

var _distance: float = 0.0
var _last: Vector4


func _init(start: Vector4) -> void:
	# Empty rows still need a width, because the shader divides by it.
	image.fill(Color(start.x, start.y, start.z, start.w))
	_last = start


## Call on every step. Returns true when there are new rows.
func add(distance: float, now: Vector4) -> bool:
	var first: int = floori(_distance) + 1
	var last: int = floori(distance)
	for row: int in range(first, last + 1):
		# Where the ride was at this very metre, not where it is now. Otherwise the trail gets kinks.
		var spot: Vector4 = _last.lerp(now, (row - _distance) / (distance - _distance))
		image.set_pixel(posmod(row, ROWS), 0, Color(spot.x, spot.y, spot.z, spot.w))
	_distance = distance
	_last = now
	return last >= first


func at(row: int) -> Vector4:
	var found: Color = image.get_pixel(posmod(row, ROWS), 0)
	return Vector4(found.r, found.g, found.b, found.a)
