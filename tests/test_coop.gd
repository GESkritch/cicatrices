## Partida de dos: abre una segunda copia del juego que se une por la red local.
extends SceneTree

const Fortress = preload("res://src/world/fortress.gd")

var main
var frames := 0
var started := 0
var errors := 0
var foe
var pid := 0


func _initialize() -> void:
	Engine.max_fps = 60
	DirAccess.remove_absolute("user://prueba_coop.json")
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_coop_anfitrion.json"
	DirAccess.remove_absolute(main.chronicle.path)
	main.hero_path = "user://prueba_coop_heroe.json"
	root.add_child(main)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _finish() -> void:
	DirAccess.remove_absolute(main.chronicle.path)
	DirAccess.remove_absolute("user://prueba_coop.json")
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	print("con un amigo: %d errores" % errors)
	quit(1 if errors else 0)


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	OS.delay_msec(12)  # sin ventana los pasos van a toda velocidad; la red necesita tiempo real
	if frames == 3:
		main.net.port = 24599
		main.net.use_upnp = false
		main.show_coop()
		main._host_room()
		pid = OS.create_process(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path",
			ProjectSettings.globalize_path("res://"), "-s", "res://tests/coop_invitado.gd", "--", main.net.code])
	if Time.get_ticks_msec() > 50000:
		_check(false, "se agotó el tiempo")
		_finish()
	if not main.run and started == 0 and main.net.connected():
		_check(main.net.guest_hero["nombre"] == "Invitada", "no llega el personaje del amigo")
		main.start("PRUEBA", false, true)
		started = frames
		var run = main.run
		_check(run.players.size() == 2, "no hay dos jugadores")
		for p in run.players:
			p.max_hp = 100000.0
			p.hp = 100000.0
		# Un solo soldado quieto delante del invitado; el resto fuera, salvo el jefe.
		for f in run.fighters.duplicate():
			if not f in run.players and f != run.boss:
				if not foe:
					foe = f
				else:
					run._remove(f)
		foe.brain_off = true
		run.boss.brain_off = true
		foe.max_hp = 5000.0
		foe.hp = 5000.0
		run.players[0].brain = func(_p): pass
	if started == 0:
		return false
	var t := frames - started
	var run = main.run
	if not run:
		return false
	if t == 130:
		var friend = run.players[1]
		foe.global_position = friend.global_position + Vector3(0, 0, -1.8)
	if t == 420:
		_check(foe.hp < 5000.0, "los ataques del invitado no dañan")
		_check(run.players[1].abilities.fury > 0.0, "el invitado no gana Furia")
		var down = run.players[0]
		run.players[1].global_position = down.global_position + Vector3(1.2, 0, 0)
		down.hp = 0.0
		down.die(foe)
		_check(not run.over, "con un compañero en pie no debe acabar")
	if t == 660:
		_check(run.players[0].is_alive(), "el compañero no lo levanta")
		run.boss.hp = 1.0
		run.boss.take_hit(run.players[1], 50.0, {"sin_bloqueo": true})
		_check(run.over, "matar al jefe no termina la partida")
	return false


func _process(_delta: float) -> bool:
	if main and main.screen == "final" and FileAccess.file_exists("user://prueba_coop.json"):
		var seen = JSON.parse_string(FileAccess.get_file_as_string("user://prueba_coop.json"))
		if seen is Dictionary:
			_check(not seen.has("agotado"), "el invitado se quedó esperando")
			_check(seen.get("jugadores") == 2.0, "el invitado no ve dos jugadores")
			_check(seen.get("enemigos", 0.0) >= 2.0, "el invitado no recibe los enemigos: %s" % seen.get("enemigos"))
			_check(seen.get("nombre") == "Invitada", "el invitado no tiene su nombre")
			_check(seen.get("avanzo", 0.0) > 0.4, "el invitado no se mueve: %s" % seen.get("avanzo"))
			_check(seen.get("vio_dano", false), "el invitado no ve el daño")
			_check(seen.get("vio_levantarse", false), "el invitado no ve caer y levantarse")
			_check(seen.get("final", false), "el invitado no ve el final")
			_finish()
	return false
