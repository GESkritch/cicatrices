## Volver a un nivel anterior: se juega ese nivel y la campaña no se mueve.
extends SceneTree

var main
var frames := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_repetir.json"
	main.hero_path = "user://prueba_repetir_heroe.json"
	main.profile.path = ""
	root.add_child(main)


func _process(_delta: float) -> bool:
	frames += 1
	var errors := 0
	if frames == 5:
		main.chronicle.new_world("REPETIR")
		main.chronicle.data["nivel"] = 25
		main.show_main()
		main.show_replay(20)
		main.replay_level = 20
		main.start("", false)
	elif frames == 30:
		var run = main.run
		if not run.replay or run.level != 20 or run.boss == null:
			errors += 1
			push_error("no se montó el nivel 20")
		run._victory()
		if main.chronicle.level() != 25 or main.chronicle.data["asalto"] != null or "Subes al nivel" in run.summary:
			errors += 1
			push_error("la repetición tocó la campaña")
		main.show_main()
		if main.replay_level != 0:
			errors += 1
			push_error("el menú no olvidó la repetición")
		DirAccess.remove_absolute(main.chronicle.path)
		print("repetir: %d errores" % errors)
		quit(1 if errors else 0)
	return false
