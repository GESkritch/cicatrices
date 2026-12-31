## Etapa 5: recorre menús y pausa sin errores. No toca tu crónica.
extends SceneTree

var main
var frames := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_menus.json"
	main.hero_path = "user://prueba_menus_heroe.json"
	main.profile.path = ""
	root.add_child(main)


func _physics_process(_delta: float) -> bool:
	frames += 1
	match frames:
		3:
			main.show_enemies(main.show_main)
		5:
			main.show_history(main.show_main)
		7:
			main.confirm_wipe()
		9:
			main.show_main()
			main.show_creator()
		10:
			main.net.use_upnp = false
			main.net.use_discovery = false
			main.show_lobby()
			main.show_forge(main.show_main)
			main.show_main()
			main.show_controls(main.show_main)
			assert(main.screen == "controles")
			main.show_achievements(main.show_main)
			assert(main.screen == "logros")
			main.chronicle.data["nivel"] = 3
			main.show_pacts(main.show_main)
			assert(main.screen == "pactos")
			main.show_main()
		11:
			main.start("menu", false)
		20:
			main.pause()
		21:
			main.show_combos(main.pause)
			assert(main.screen == "combos")
			main.show_boons(main.pause)
			assert(main.screen == "mis_mejoras")
		25:
			main.unpause()
		30:
			main.pause()
		32:
			main.show_main()
		34:
			var ok: bool = main.run == null and main.chronicle.data["asalto"]["semilla"] == "MENU"
			main.start("", true)
		40:
			main._on_run_ended(false, "prueba")
		45:
			DirAccess.remove_absolute(main.chronicle.path)
			print("menús: recorridos")
			quit(0)
	return false
