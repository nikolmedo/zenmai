extends SceneTree
## godot --headless --path . --script res://tests/run.gd -- [filter]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var wanted: String = args[0] if not args.is_empty() else ""
	var catalog := ContentLoader.load_catalog()
	var ran := 0
	var checks := 0
	var failed := 0
	for folder in ["unit", "integration"]:
		for file in DirAccess.get_files_at("res://tests/" + folder):
			if not file.ends_with("_test.gd") or (wanted != "" and wanted not in file):
				continue
			var script: GDScript = load("res://tests/%s/%s" % [folder, file])
			if script == null or not script.can_instantiate():
				failed += 1
				print("FALLA  %s no compila" % file)
				continue
			for method in script.get_script_method_list():
				if not method.name.begins_with("test_"):
					continue
				var case: TestCase = script.new()
				case.catalog = catalog
				case.call(method.name)
				ran += 1
				checks += case.checks
				if case.checks == 0:
					case.failures.append("no verificó nada (¿error de script?)")
				for failure in case.failures:
					print("FALLA  %s.%s: %s" % [file, method.name, failure])
				failed += 1 if not case.failures.is_empty() else 0
	print("%s  tests=%d verificaciones=%d fallas=%d" % [wanted if wanted else "todo", ran, checks, failed])
	quit(1 if failed > 0 or ran == 0 else 0)
