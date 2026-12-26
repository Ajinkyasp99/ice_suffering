class_name Trace
extends RefCounted
## Test log. Active in debug builds, and on web when the address ends in ?trace.

static var _enabled: int = -1


static func write(message: String) -> void:
	if enabled():
		print("TRACE ", message)


static func enabled() -> bool:
	if _enabled == -1:
		var on: bool = OS.is_debug_build()
		if OS.has_feature("web"):
			on = str(JavaScriptBridge.eval("location.search", true)).contains("trace")
		_enabled = 1 if on else 0
	return _enabled == 1
