## Partida en sala: abre otras dos copias del juego que se unen por la red local.
extends SceneTree

const PORT := 24599

var set_up := false
var main
var frames := 0
var started := 0
var armed := 0  # cuando los dos invitados ya montaron su asalto
var errors := 0
var foe
var pids: Array = []


func _initialize() -> void:
	Engine.max_fps = 60
	for i in [1, 2]:
		DirAccess.remove_absolute("user://prueba_coop_%d.json" % i)
		DirAccess.remove_absolute("user://prueba_coop_listo_%d" % i)
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_coop_anfitrion.json"
	DirAccess.remove_absolute(main.chronicle.path)
	main.hero_path = "user://prueba_coop_heroe.json"
	main.profile.path = ""
	root.add_child(main)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _finish() -> void:
	DirAccess.remove_absolute(main.chronicle.path)
	for i in [1, 2]:
		DirAccess.remove_absolute("user://prueba_coop_%d.json" % i)
		DirAccess.remove_absolute("user://prueba_coop_listo_%d" % i)
	for pid in pids:
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)
	print("en sala: %d errores" % errors)
	quit(1 if errors else 0)


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	OS.delay_msec(12)  # sin ventana los pasos van a toda velocidad; la red necesita tiempo real
	if frames == 3:
		main.net.port = PORT
		main.net.use_upnp = false
		main.net.use_discovery = false
		main.show_lobby()
		main.lobby._create_room()
		for i in [1, 2]:
			pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path",
				ProjectSettings.globalize_path("res://"), "-s", "res://tests/coop_invitado.gd", "--", main.net.code, str(i)]))
	if Time.get_ticks_msec() > 60000:
		_check(false, "se agotó el tiempo (pantalla %s, t %d)" % [main.screen, frames - started])
		_finish()
	if not main.run and started == 0 and main.net.guests().size() == 2:
		var names: Array = main.net.guests().map(func(g): return g["hero"]["nombre"])
		names.sort()
		_check(names == ["Invitada1", "Invitada2"], "no llegan los personajes: %s" % [names])
		main.lobby._request_start(false)
		started = frames
	if started == 0:
		return false
	var run = main.run
	if not run or not run.ready_done:
		return false
	if not set_up:
		set_up = true
		_check(run.players.size() == 3, "no hay tres jugadores")
		for p in run.players:
			p.max_hp = 100000.0
			p.hp = 100000.0
		# Un solo soldado quieto delante de un invitado; el resto fuera, salvo el comandante.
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
	# Cargar el asalto les cuesta más con la máquina ocupada: se empieza a contar cuando están.
	if armed == 0:
		if not (FileAccess.file_exists("user://prueba_coop_listo_1") and FileAccess.file_exists("user://prueba_coop_listo_2")):
			return false
		armed = frames
	var t := frames - armed
	var friend = run._by_slot(1)
	if t == 130:
		foe.global_position = friend.global_position + Vector3(0, 0, -1.8)
	if t == 420:
		_check(foe.hp < 5000.0, "los ataques del invitado no dañan")
		_check(friend.abilities.fury > 0.0, "el invitado no gana Furia")
		var down = run.player
		friend.global_position = down.global_position + Vector3(1.2, 0, 0)
		down.hp = 0.0
		down.die(foe)
		_check(not run.over, "con compañeros en pie no debe acabar")
	if t == 660:
		_check(run.player.is_alive(), "el compañero no lo levanta")
		run.boss.hp = 1.0
		run.boss.take_hit(friend, 500.0, {"sin_bloqueo": true})
		_check(run.won and not run.over, "al caer el comandante no debe sacarlos")
	if t == 700:
		_check(run.portal != null, "no se abre el portal")
		for p in run.players:
			p.global_position = run.portal.position + Vector3(0, 0, 1.2)
		run.use(run.players[0])
		_check(run.over, "cruzar el portal no termina la partida")
	return false


func _process(_delta: float) -> bool:
	if main and main.screen == "final" and FileAccess.file_exists("user://prueba_coop_1.json") \
			and FileAccess.file_exists("user://prueba_coop_2.json"):
		for i in [1, 2]:
			var seen = JSON.parse_string(FileAccess.get_file_as_string("user://prueba_coop_%d.json" % i))
			if not seen is Dictionary:
				return false
			var who := "invitado %d: " % i
			_check(not seen.has("agotado"), who + "se quedó esperando")
			_check(seen.get("jugadores") == 3.0, who + "no ve tres jugadores")
			_check(seen.get("enemigos", 0.0) >= 2.0, who + "no recibe los enemigos: %s" % seen.get("enemigos"))
			_check(seen.get("nombre") == "Invitada%d" % i, who + "no tiene su nombre")
			_check(seen.get("avanzo", 0.0) > 0.4, who + "no se mueve: %s" % seen.get("avanzo"))
			_check(seen.get("vio_dano", false), who + "no ve el daño")
			_check(seen.get("vio_levantarse", false), who + "no ve caer y levantarse")
			_check(seen.get("final", false), who + "no ve el final")
		_finish()
	return false
