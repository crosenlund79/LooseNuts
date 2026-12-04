extends SceneTree
## Headless test runner.  Runs every test_*.gd under tests/unit and
## tests/integration (or the files given after --).  Exit code 1 on failure.
##   godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
##   godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- tests/unit/test_round_state.gd


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: Array[String] = []
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		for dir in ["res://tests/unit", "res://tests/integration"]:
			for f in DirAccess.get_files_at(dir):
				if f.begins_with("test_") and f.ends_with(".gd"):
					files.append(dir + "/" + f)
	else:
		for f in args:
			files.append(f if f.begins_with("res://") else "res://" + f)
	var total := 0
	var failed := 0
	var all_failures: Array[String] = []
	for path in files:
		var script: GDScript = load(path)
		for m in script.get_script_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			t.tree = self
			t.current = path.get_file() + "::" + mname
			t.before_each()
			await t.call(mname)
			t.after_each()
			total += 1
			if t.failures.is_empty():
				print("  PASS ", t.current)
			else:
				failed += 1
				print("  FAIL ", t.current)
				for fmsg in t.failures:
					print("       ", fmsg)
				all_failures.append_array(t.failures)
	print("")
	print("%d tests, %d passed, %d failed" % [total, total - failed, failed])
	quit(1 if failed > 0 else 0)
