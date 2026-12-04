class_name TestCase
extends RefCounted
## Minimal headless test base (assertion names follow GUT so tests can move to
## GUT or GdUnit4 unchanged once a framework is chosen).

var tree: SceneTree
var failures: Array[String] = []
var current := ""


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func _fail(msg: String) -> void:
	# report the test-file line (get_stack() is only filled in debug builds)
	var where := ""
	for fr in get_stack():
		if fr["source"] != get_script().get_base_script().resource_path and fr["source"] != "res://tests/framework/test_case.gd":
			where = " (line %d)" % fr["line"]
			break
	failures.append("%s: %s%s" % [current, msg, where])


func assert_true(v: bool, msg := "") -> void:
	if not v:
		_fail("expected true. " + msg)


func assert_false(v: bool, msg := "") -> void:
	if v:
		_fail("expected false. " + msg)


func assert_eq(a: Variant, b: Variant, msg := "") -> void:
	if not (typeof(a) == typeof(b) and a == b) and not (_num(a) and _num(b) and a == b):
		_fail("expected %s == %s. %s" % [str(a), str(b), msg])


func assert_ne(a: Variant, b: Variant, msg := "") -> void:
	if a == b:
		_fail("expected %s != %s. %s" % [str(a), str(b), msg])


func assert_almost_eq(a: float, b: float, eps: float, msg := "") -> void:
	if absf(a - b) > eps:
		_fail("expected %f ~= %f (±%f). %s" % [a, b, eps, msg])


func assert_gt(a: float, b: float, msg := "") -> void:
	if not a > b:
		_fail("expected %f > %f. %s" % [a, b, msg])


func assert_lt(a: float, b: float, msg := "") -> void:
	if not a < b:
		_fail("expected %f < %f. %s" % [a, b, msg])


static func _num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
