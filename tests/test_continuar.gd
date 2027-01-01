## Salir y continuar: los muertos siguen muertos, el cofre abierto y no aparece nadie nuevo.
extends SceneTree

const Settings = preload("res://src/core/settings.gd")
var main
var frames := 0
var before: Array = []
var pouch := 0  # ceniza del asalto antes de salir


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_continuar.json"
	main.chronicle.new_world("CONT")
	main.profile.path = ""
	root.add_child(main)


func _state() -> Array:
	var run = main.run
	var alive: Array = run.fighters.filter(func(f): return not f in run.players and f.is_alive()).map(func(f): return f.data["id"])
	alive.sort()
	return [alive, run._opened()]


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5:
		Settings.values["tutorial_visto"] = true
		main.start("CONT", false)
	elif frames == 60:
		var run = main.run
		var killed := 0
		for f in run.fighters.duplicate():
			if not f in run.players and f != run.boss and killed < 5:
				f.die(run.player)
				killed += 1
		for id in run.things.list:
			if run.things.list[id]["tipo"] == "cofre":
				run.player.global_position = run.things.list[id]["pos"] + Vector3(0.5, 0, 0.5)
				run.use(run.player)
				break
	elif frames == 90:
		before = _state()
		pouch = main.run.player.ash
		main.run.store()
		main.show_main()
	elif frames == 120:
		main.chronicle.load_file()
		main.start("", true)
	elif frames == 180:
		var after := _state()
		var errors := 0 if str(after) == str(before) and not before[1].is_empty() else 1
		# Nada se cobra hasta el final, y continuar no duplica lo que llevas.
		if pouch <= 0 or main.profile.ash() != 0 or main.run.player.ash != pouch:
			print("ceniza mal: llevaba ", pouch, ", lleva ", main.run.player.ash, ", cobrada ", main.profile.ash())
			errors += 1
		var run = main.run
		run._defeat()
		run._finish(false)
		if main.profile.ash() < pouch:
			print("al caer no se cobra: ", main.profile.ash(), " de ", pouch)
			errors += 1
		print("continuar: ", errors, " errores  antes ", before, "  después ", after)
		DirAccess.remove_absolute("user://prueba_continuar.json")
		quit(errors)
	return false
