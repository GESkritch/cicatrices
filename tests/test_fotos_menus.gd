## Capturas de las pantallas nuevas (necesita ventana). Sin "-- foto" no hace nada.
extends SceneTree

var main
var frames := 0


func _initialize() -> void:
	if not "foto" in OS.get_cmdline_user_args():
		print("omitido (sin ventana)")
		quit(0)
		return
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_fotos2.json"
	main.hero_path = "user://prueba_fotos_heroe.json"
	DirAccess.remove_absolute(main.hero_path)
	root.add_child(main)


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("res://capturas/%s.png" % name)


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	match frames:
		20:
			main.show_creator()
		25:
			main.hero = {"nombre": "Brisa", "cabeza": "picaro", "torso": "mago", "brazos": "barbaro", "piernas": "caballero",
				"pelo": "melena", "color_pelo": "pelirrojo", "barba": "sin barba", "casco": "ninguno", "capa": "barbaro",
				"color_armadura": "verde", "color_capa": "rojo", "color_botas": "negro", "escudo": "de pinchos", "talla": "normal"}
			main._dress_statue()
			main.statue.rotation.y = PI + 0.4
		40:
			_shot("personaje")
			main.hero.merge({"cabeza": "caballero", "pelo": "cresta", "color_pelo": "azul", "barba": "larga", "talla": "robusta",
				"torso": "caballero", "escudo": "insignia"}, true)
			main._dress_statue()
			main.statue.rotation.y = PI - 0.3
		55:
			_shot("personaje2")
			main.show_main()
			main.updater.read_release({"tag_name": "v9.0", "body": "- Música nueva\n- Más habilidades", "assets": [
				{"name": "Cicatrices.exe", "browser_download_url": "x", "size": 1}]})
			main.screen = "actualizar"
			main._update_screen()
		70:
			_shot("actualizar")
			main.show_coop()
			main.net.use_upnp = false
			main.net.port = 24598
			main._host_room()
		85:
			_shot("sala")
			main.show_main()
			main.show_options(main.show_main)
		100:
			_shot("opciones")
			main.hero_path = "user://prueba_fotos_heroe.json"
			main.start("PRUEBA", false)
		130:
			_shot("heroe_juego")
			DirAccess.remove_absolute(main.chronicle.path)
			quit(0)
	return false
