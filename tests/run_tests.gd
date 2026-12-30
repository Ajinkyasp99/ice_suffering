extends SceneTree
## Headless test runner. Usage:
##   godot --headless --path . --script res://tests/run_tests.gd -- [file-filter] [test-filter]


func _initialize() -> void:
	# Before the first picture nothing is in the world yet, and a camera cannot tell what it sees.
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var filter: String = args[0] if args.size() > 0 else ""
	var only: String = args[1] if args.size() > 1 else ""
	var total: int = 0
	var failed: int = 0
	for file: String in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		if not filter.is_empty() and not file.contains(filter):
			continue
		var script: GDScript = load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL %s: script does not load" % file)
			total += 1
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_") or (not only.is_empty() and not method_name.contains(only)):
				continue
			var case: TestCase = script.new() as TestCase
			case.call(method_name)
			total += 1
			if case.checks == 0:
				case.failures.append("made no checks (script error?)")
			if case.failures.is_empty():
				print("ok   %s:%s (%d checks)" % [file, method_name, case.checks])
			else:
				failed += 1
				print("FAIL %s:%s\n       %s" % [file, method_name, "\n       ".join(case.failures.slice(0, 5))])
	print("RESULT %d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 or total == 0 else 0)
