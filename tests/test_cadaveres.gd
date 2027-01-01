## Al morir un enemigo no le quedan encima ni la barra de vida ni el nombre ni los anillos.
extends SceneTree

const Settings = preload("res://src/core/settings.gd")
var main
var frames := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_cadaveres.json"
	main.chronicle.new_world("CADAVER")
	main.profile.path = ""
	root.add_child(main)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5:
		Settings.values["tutorial_visto"] = true
		main.start("CADAVER", false)
	var run = main.run
	if run == null or not run.ready_done:
		return false
	if frames < 40:
		return false
	var errors := 0
	var seen := 0
	for f in run.fighters.duplicate():
		if f in run.players or not f.is_alive():
			continue
		if f.health:
			f.health.visible = true
		f.die(null)
		seen += 1
		if (f.health and f.health.visible) or f.tags.any(func(t): return is_instance_valid(t) and t.visible):
			errors += 1
	print("cadáveres: ", seen, "  errores: ", errors)
	DirAccess.remove_absolute("user://prueba_cadaveres.json")
	quit(0 if errors == 0 and seen > 0 else 1)
	return false
