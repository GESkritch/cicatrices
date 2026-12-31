## Los otros PC de test_coop.gd: se unen, caminan, atacan y anotan lo que ven.
extends SceneTree

var main
var frames := 0
var started := 0
var seen := {}
var number := "1"


func _initialize() -> void:
	Engine.max_fps = 60
	number = OS.get_cmdline_user_args()[1]
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_coop_invitado%s.json" % number
	main.hero_path = "user://prueba_coop_heroe%s.json" % number
	main.profile.path = ""
	root.add_child(main)


func _finish() -> void:
	DirAccess.remove_absolute(main.chronicle.path)
	var file := FileAccess.open("user://prueba_coop_%s.json" % number, FileAccess.WRITE)
	file.store_string(JSON.stringify(seen))
	file.close()
	quit(0)


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	OS.delay_msec(12)
	if frames == 3:
		main.hero = {"nombre": "Invitada" + number, "torso": "mago"}
		main.net.port = 24599
		main.net.use_upnp = false
		main.net.use_discovery = false
		main.show_lobby()
		if number == "2":
			OS.delay_msec(700)  # para que el primero entre primero
		main.net.join(["127.0.0.1"], OS.get_cmdline_user_args()[0])
	if Time.get_ticks_msec() > 50000:
		seen["agotado"] = true
		_finish()
	var run = main.run
	if run and run.ready_done:
		if started == 0:
			started = frames
			FileAccess.open("user://prueba_coop_listo_%s" % number, FileAccess.WRITE).close()
			seen["jugadores"] = run.players.size()
			seen["enemigos"] = run.fighters.size() - run.players.size()
			seen["nombre"] = run.player.display_name
			seen["posicion_inicial"] = run.player.global_position.z
		var t := frames - started
		run.player.fake_input = {"move": Vector3(0, 0, -1) if t > 20 and t < 80 else Vector3.ZERO,
			"sprint": false, "block": false, "yaw": 0.0}
		if t > 150 and t % 40 == 0 and t < 400:
			run.player.act("atacar")
		if t == 140:
			seen["avanzo"] = seen["posicion_inicial"] - run.player.global_position.z
		for f in run.fighters:
			if not f in run.players and f.hp < f.max_hp - 1.0:
				seen["vio_dano"] = true
		var host = run.players.filter(func(p): return p.net_id == "p0")
		if not host.is_empty():
			if not host[0].is_alive():
				seen["vio_caido"] = true
			elif seen.has("vio_caido"):
				seen["vio_levantarse"] = true
	if main.screen == "final":
		seen["final"] = true
		_finish()
	return false
