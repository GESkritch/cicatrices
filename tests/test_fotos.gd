## Capturas para revisar el aspecto (necesita ventana). Sin "-- foto" no hace nada.
extends SceneTree

const Fortress = preload("res://src/world/fortress.gd")

var main
var frames := 0


func _initialize() -> void:
	if not "foto" in OS.get_cmdline_user_args():
		print("omitido (sin ventana)")
		quit(0)
		return
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_fotos.json"
	DirAccess.remove_absolute(main.chronicle.path)
	root.add_child(main)


func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://capturas")
	root.get_texture().get_image().save_png("res://capturas/%s.png" % name)


func _swing(weapon: String) -> void:
	main.run.player.equip(weapon)
	main.run.player.st = 100.0
	main.run.player.try_attack()


func _go(cell: Vector2i, offset := Vector3(0, 0, 5)) -> void:
	main.run.player.global_position = Fortress.center(cell) + offset


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	match frames:
		40:
			_shot("menu")
			main.start("PRUEBA", false)
			main.run.player.brain = func(_p): pass
		42:
			main.run.player.max_hp = 100000.0
			main.run.player.hp = 100000.0
			for f in main.run.fighters:
				if f != main.run.player and f.data["capitan"] and f != main.run.boss:
					f.data["heridas"] = ["espada", "lanza"]
					f.model._scars(f.data["heridas"])
					_go(f.home, Vector3(0, 0, 3))
					main.run.player.target = f
					break
		90:
			_shot("capitan")
			_go(main.run.map["boss"])
			main.run.player.target = main.run.boss
		150:
			_shot("jefe")
			main.run.boss._begin("salto")
		200:
			_shot("jefe_ataque")
			main.pause()
		210:
			main.show_enemies(main.pause)
		215:
			_shot("capitanes")
			main.unpause()
			_go(main.run.map["start"], Vector3(0, 0, 2))
			main.run.player.target = null
		260:
			_swing("espada")
		276:
			_shot("golpe_espada")
		320:
			_swing("martillo")
		361:
			_shot("golpe_martillo")
		420:
			_swing("lanza")
		439:
			_shot("golpe_lanza")
		500:
			main.run.player.abilities.fury = 100.0
			main.run.player.use_ability("onda")
		529:
			_shot("habilidad_onda")
			main.run.store()
			main.updater.state = "hay_nueva"
			main.updater.latest = "v9.9"
			main.show_main()
		560:
			_shot("menu_completo")
			DirAccess.remove_absolute(main.chronicle.path)
			quit(0)
	return false
