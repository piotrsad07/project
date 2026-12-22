extends SceneTree
## Shared helper for the test_sweep_*.gd scripts (not a test itself).
## A test file overrides `_run()` and calls `test(name, callable)`, `check()` and `expect()`.
## Every test ends up PASSED or FAILED, and the last line printed is the summary. A run with 0 executed tests exits 1. Script errors raised while a test runs are
## caught and fail the test, so a crash can't pass silently.


class ErrorCatcher extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			errors.append("%s:%d in %s: %s %s" % [file.get_file(), line, function, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var catcher := ErrorCatcher.new()
var _executed: int = 0
var _passed: int = 0
var _failed: int = 0
var _test_failed: bool = false


func _initialize() -> void:
	OS.add_logger(catcher)
	# The engine's root window and the godot_ai autoload are already counted before any test.
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_run()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans_before
	print("SWEEP SUMMARY: executed=%d passed=%d failed=%d orphans=%d" % [
			_executed, _passed, _failed, orphans])
	OS.remove_logger(catcher)
	quit(1 if _failed > 0 or _executed == 0 or orphans > 0 else 0)


func _run() -> void:
	pass


func test(test_name: String, body: Callable) -> void:
	_test_failed = false
	catcher.errors.clear()
	body.call()
	if not catcher.errors.is_empty():
		_fail("script error: %s" % catcher.errors[0])
	_executed += 1
	if _test_failed:
		_failed += 1
		print("FAIL ", test_name)
	else:
		_passed += 1
		print("PASS ", test_name)


func check(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


## A check that reports what was expected and what really happened.
func expect(condition: bool, expected: String, actual: String) -> void:
	check(condition, "expected: %s | actual: %s" % [expected, actual])


func _fail(message: String) -> void:
	_test_failed = true
	print("  FAIL: ", message)
