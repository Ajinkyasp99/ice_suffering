class_name SaveStore
extends RefCounted
## Writes the save safely: a new file first, then a swap, keeping the previous save as a backup.
## Each file carries a checksum, so a damaged save is noticed and the backup is used.

const VERSION: int = 1

var _path: String


func _init(path: String = "user://save.json") -> void:
	_path = path


## A second file next to this one, for things that must not slow down or damage the first.
func beside(ending: String) -> SaveStore:
	return SaveStore.new(_path.get_basename() + ending + ".json")


func write(data: Dictionary) -> bool:
	var body: String = JSON.stringify(data)
	var file: FileAccess = FileAccess.open(_path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "check": body.sha256_text(), "body": body}))
	file.close()
	if _read_file(_path + ".new").is_empty():
		return false
	if not _read_file(_path).is_empty():
		DirAccess.copy_absolute(_path, _path + ".backup")
	return DirAccess.rename_absolute(_path + ".new", _path) == OK


## Returns an empty dictionary when there is no usable save.
func read() -> Dictionary:
	for path: String in [_path, _path + ".new", _path + ".backup"]:
		var data: Dictionary = _read_file(path)
		if not data.is_empty():
			return data
	return {}


func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var outer: Dictionary = json.data
	var body: Variant = outer.get("body")
	if not body is String or int(outer.get("version", 0)) > VERSION or (body as String).sha256_text() != str(outer.get("check")):
		return {}
	if json.parse(body as String) != OK or not json.data is Dictionary:
		return {}
	return json.data
