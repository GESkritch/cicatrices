## El segundo PC de test_coop.gd: se une, camina, ataca y anota lo que ve.
extends SceneTree

var main
var frames := 0
var started := 0
var seen := {}
var foe_hp := -1.0


func _initialize() -> void:
	Engine.max_fps = 60
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_coop_invitado.json"
	main.hero_path = "user://prueba_coop_heroe.json"
	root.add_child(main)


func _finish() -> void:
	var file := FileAccess.open("user://prueba_coop.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(seen))
	file.close()
	quit(0)


func _physics_process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	OS.delay_msec(12)
	if frames == 3:
		main.hero = {"nombre": "Invitada", "torso": "mago"}
		main.net.port = 24599
		main.net.hero = main.hero
		main.net.join("127.0.0.1", OS.get_cmdline_user_args()[0])
		main.screen = "unirse"
	if Time.get_ticks_msec() > 40000:
		seen["agotado"] = true
		_finish()
	var run = main.run
	if run and run.ready_done:
		if started == 0:
			started = frames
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
		if not run.players[0].is_alive():
			seen["vio_caido"] = true
		elif seen.has("vio_caido"):
			seen["vio_levantarse"] = true
	if main.screen == "final":
		seen["final"] = true
		_finish()
	return false
