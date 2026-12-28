class_name ItemIcon
extends Control
## Small drawings of rides and characters for the shop cards.

var _ride: RideDef
var _character: CharacterDef


func _init(item: Resource) -> void:
	_ride = item as RideDef
	_character = item as CharacterDef
	custom_minimum_size = Vector2(150, 130)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var unit: float = minf(size.x / 150.0, size.y / 130.0)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit)
	if _ride != null:
		_draw_ride()
	else:
		_draw_character()


func _pill(from: Vector2, to: Vector2, width: float, colour: Color) -> void:
	draw_line(from, to, colour, width, true)
	draw_circle(from, width * 0.5, colour, true, -1.0, true)
	draw_circle(to, width * 0.5, colour, true, -1.0, true)


func _draw_ride() -> void:
	var main: Color = _ride.main_colour
	var second: Color = _ride.second_colour
	match _ride.kind:
		&"board":
			_pill(Vector2(-46, 26), Vector2(46, -26), 40, main.darkened(0.25))
			_pill(Vector2(-46, 22), Vector2(46, -30), 38, main)
			_pill(Vector2(-44, 21), Vector2(44, -29), 9, second)
		&"skis":
			for shift: float in [-14.0, 16.0]:
				var off: Vector2 = Vector2(shift, shift * 0.9)
				_pill(Vector2(-52, 26) + off, Vector2(46, -30) + off, 17, main.darkened(0.12))
				_pill(Vector2(-50, 23) + off, Vector2(44, -31) + off, 5, second)
				_pill(Vector2(46, -31) + off, Vector2(58, -44) + off, 14, second)
		_:
			for y: float in [-14.0, 0.0, 14.0]:
				_pill(Vector2(-42 + y, -8 + y), Vector2(40 + y, -8 + y), 12, main.lightened(0.12 if y == 0.0 else 0.0))
			_pill(Vector2(-40, 32), Vector2(48, 32), 9, second)
			_pill(Vector2(48, 32), Vector2(66, 8), 9, second)


func _draw_character() -> void:
	var fur: Color = _character.fur
	var belly: Color = _character.belly
	var dark: Color = Color(0.17, 0.13, 0.20)
	_pill(Vector2(-22, 48), Vector2(22, 48), 22, _character.scarf)
	for side: float in [-1.0, 1.0]:
		match _character.species:
			&"fox", &"owl":
				draw_colored_polygon([Vector2(side * 10, -30), Vector2(side * 46, -14), Vector2(side * 38, -58)], fur.darkened(0.1))
			&"bear":
				draw_circle(Vector2(side * 34, -28), 16, fur.darkened(0.1), true, -1.0, true)
				draw_circle(Vector2(side * 34, -28), 9, belly, true, -1.0, true)
			&"bunny":
				_pill(Vector2(side * 16, -28), Vector2(side * 24, -56), 20, fur.darkened(0.06))
				_pill(Vector2(side * 17, -28), Vector2(side * 23, -52), 9, belly)
			&"dragon":
				draw_colored_polygon([Vector2(side * 12, -30), Vector2(side * 32, -24), Vector2(side * 36, -60)], belly)
			&"panda":
				draw_circle(Vector2(side * 34, -30), 17, belly, true, -1.0, true)
			&"reindeer":
				var horn: Color = Color(0.80, 0.64, 0.40)
				_pill(Vector2(side * 14, -28), Vector2(side * 30, -60), 7, horn)
				_pill(Vector2(side * 21, -42), Vector2(side * 38, -46), 6, horn)
				_pill(Vector2(side * 42, -12), Vector2(side * 58, -20), 14, fur.darkened(0.1))
			&"yeti":
				draw_colored_polygon([Vector2(side * 26, -34), Vector2(side * 46, -18), Vector2(side * 56, -52)], Color(0.92, 0.84, 0.66))
			&"robot":
				draw_rect(Rect2(side * 50 - 6, -8, 12, 24), _character.scarf)
	if _character.species == &"robot":
		draw_line(Vector2(0, -30), Vector2(0, -52), dark, 5)
		draw_circle(Vector2(0, -54), 8, _character.scarf, true, -1.0, true)
		draw_style_box(UiKit.box(fur, 16.0 / UiKit.SCALE), Rect2(-46, -34, 92, 74))
		draw_style_box(UiKit.box(dark, 12.0 / UiKit.SCALE), Rect2(-36, -18, 72, 38))
	else:
		draw_set_transform_matrix(_oval())
		draw_circle(Vector2.ZERO, 42, fur, true, -1.0, true)
		match _character.species:
			&"penguin":
				for side: float in [-1.0, 1.0]:
					draw_circle(Vector2(side * 14, -1), 18, belly, true, -1.0, true)
				draw_circle(Vector2(0, 16), 25, belly, true, -1.0, true)
			&"panda":
				for side: float in [-1.0, 1.0]:
					draw_circle(Vector2(side * 17, -3), 13, belly, true, -1.0, true)
			&"yeti":
				draw_circle(Vector2(0, 5), 31, belly, true, -1.0, true)
			&"snowman":
				# Pale on a pale card, so it needs an edge.
				draw_arc(Vector2.ZERO, 42, 0.0, TAU, 48, Color(0.62, 0.76, 0.90), 3.0, true)
			_:
				draw_circle(Vector2(0, 16), 24, belly, true, -1.0, true)
		_reset_transform()
	for side: float in [-1.0, 1.0]:
		if _character.species == &"owl":
			draw_circle(Vector2(side * 18, -2), 17, belly, true, -1.0, true)
		if _character.species == &"yeti":
			draw_circle(Vector2(side * 17, -2), 11, Color.WHITE, true, -1.0, true)
		var bright: bool = _character.species in [&"robot", &"panda"]
		draw_circle(Vector2(side * 18, -2), 5 if _character.species == &"panda" else 7, (belly if _character.species == &"robot" else Color.WHITE) if bright else dark, true, -1.0, true)
	if _character.species in [&"owl", &"penguin"]:
		draw_colored_polygon([Vector2(-9, 7), Vector2(9, 7), Vector2(0, 23)], Color(1.0, 0.62, 0.18))
	elif _character.species == &"snowman":
		draw_colored_polygon([Vector2(-5, 5), Vector2(-3, 16), Vector2(40, 16)], belly)
		draw_rect(Rect2(-24, -66, 48, 34), dark)
		draw_rect(Rect2(-24, -42, 48, 9), _character.scarf)
		_pill(Vector2(-36, -32), Vector2(36, -32), 8, dark)
	elif _character.species == &"reindeer":
		draw_circle(Vector2(0, 12), 10, Color(0.95, 0.16, 0.18), true, -1.0, true)
	elif _character.species != &"robot":
		draw_circle(Vector2(0, 11), 6, dark if _character.species != &"bunny" else belly.darkened(0.15), true, -1.0, true)


func _oval() -> Transform2D:
	var unit: float = minf(size.x / 150.0, size.y / 130.0)
	return Transform2D(0.0, Vector2(1.12, 0.95) * unit, 0.0, size * 0.5 + Vector2(0, 3) * unit)


func _reset_transform() -> void:
	var unit: float = minf(size.x / 150.0, size.y / 130.0)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit)
