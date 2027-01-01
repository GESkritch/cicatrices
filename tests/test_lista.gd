## Al elegir algo en una lista larga, la lista se queda donde estaba.
extends SceneTree

var main


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_lista.json"
	main.profile.path = "user://prueba_lista_perfil.json"
	DirAccess.remove_absolute(main.chronicle.path)
	DirAccess.remove_absolute(main.profile.path)
	root.add_child(main)
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _scroll() -> ScrollContainer:
	return main.ui.find_children("*", "ScrollContainer", true, false)[0]


func _run() -> void:
	var errors := 0
	await _wait(3)
	main.profile.data["ceniza"] = 99999
	main.show_forge(main.show_main)
	await _wait(3)
	var forge = main.ui.get_child(main.ui.get_child_count() - 1)
	forge.show_tab("vitrina")
	await _wait(5)
	_scroll().scroll_vertical = 300
	forge.wear("aura_oro")
	await _wait(6)
	if _scroll().scroll_vertical < 250:
		errors += 1
		push_error("la Forja vuelve arriba: %d" % _scroll().scroll_vertical)
	main.show_options(main.show_main)
	await _wait(5)
	_scroll().scroll_vertical = 150
	main.show_options(main.show_main)
	await _wait(6)
	if _scroll().scroll_vertical < 100:
		errors += 1
		push_error("Opciones vuelve arriba: %d" % _scroll().scroll_vertical)
	DirAccess.remove_absolute(main.profile.path)
	print("lista: %d errores" % errors)
	quit(1 if errors else 0)
