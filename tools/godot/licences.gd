extends SceneTree
## Writes the licence texts that must travel with the game. Usage:
##   godot --headless --path . --script res://tools/godot/licences.gd -- <file>


func _initialize() -> void:
	var text: String = "ICE SUFFERING\nCopyright (c) 2026 Ajinkya (github.com/Ajinkyasp99). All rights reserved.\n"
	text += "The game uses the work of others below, each under its own licence.\n"
	text += _title("Fredoka, the font") + FileAccess.get_file_as_string("res://ui/fonts/Fredoka-OFL.txt")
	text += _title("Godot Engine") + Engine.get_license_text()
	text += _title("Parts inside Godot Engine")
	for part: Dictionary in Engine.get_copyright_info():
		text += "\n%s\n" % part["name"]
		for piece: Dictionary in part["parts"]:
			for owner_: String in piece["copyright"]:
				text += "  (c) %s\n" % owner_
			text += "  Licence: %s\n" % piece["license"]
	var licences: Dictionary = Engine.get_license_info()
	for title: String in licences:
		text += _title(title) + str(licences[title])
	var file: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(text + "\n")
	file.close()
	quit()


func _title(title: String) -> String:
	return "\n\n%s\n%s\n\n" % ["=".repeat(80), title]
