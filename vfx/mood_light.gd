class_name MoodLight
extends RefCounted
## Gives the light of the moment to every material on the slope.

static var _materials: Array[WeakRef] = []
static var _tint: Vector3 = Vector3.ONE
static var _sky: Vector2 = Vector2.ZERO


## Call once for each new material that uses look.gdshaderinc.
static func add(material: ShaderMaterial) -> void:
	_materials.append(weakref(material))
	_light(material)


static func show(mood: SkyMood) -> void:
	var tint: Vector3 = Vector3(mood.tint.r, mood.tint.g, mood.tint.b)
	var sky: Vector2 = Vector2(mood.night, mood.storm)
	if tint == _tint and sky == _sky:
		return
	_tint = tint
	_sky = sky
	for i: int in range(_materials.size() - 1, -1, -1):
		var material: ShaderMaterial = _materials[i].get_ref() as ShaderMaterial
		if material == null:
			_materials.remove_at(i)
		else:
			_light(material)


static func _light(material: ShaderMaterial) -> void:
	material.set_shader_parameter("mood_tint", _tint)
	material.set_shader_parameter("mood_sky", _sky)
