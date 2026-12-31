extends SceneTree

const PORT := 36791
const Duel = preload("res://src/world/duel.gd")
const PROFILE_PATH := "user://prueba_pvp_perfil.json"
const CHRONICLE_PATH := "user://prueba_pvp_cronica.json"
const GUEST_CHRONICLE_PATH := "user://prueba_pvp_cronica_invitado.json"
const GUEST_RESULT_PATH := "user://prueba_pvp_invitado.json"

var main
var frames := 0
var started := 0
var errors := 0
var pids: Array[int] = []
var profile_before := ""
var chronicle_before := ""
var guest_mode := false
var guest_seen := {}
var duel
var test_started_ms := 0


func _initialize() -> void:
	Engine.max_fps = 60
	test_started_ms = Time.get_ticks_msec()
	guest_mode = OS.get_cmdline_user_args().size() > 0 and OS.get_cmdline_user_args()[0] == "guest"
	main = load("res://main.tscn").instantiate()
	if guest_mode:
		main.chronicle.path = GUEST_CHRONICLE_PATH
		main.hero_path = "user://prueba_pvp_heroe_invitado.json"
		main.profile.path = ""
		root.add_child(main)
		return
	main.chronicle.path = CHRONICLE_PATH
	main.chronicle.new_world("ARENAPVP")
	main.chronicle.save()
	main.profile.path = PROFILE_PATH
	main.profile.data = main.profile.defaults()
	main.profile.save()
	main.hero_path = "user://prueba_pvp_heroe.json"
	root.add_child(main)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _write_guest_result() -> void:
	var file := FileAccess.open(GUEST_RESULT_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(guest_seen))
		file.close()


func _guest_finish() -> void:
	_write_guest_result()
	quit(0)


func _finish() -> void:
	_check(FileAccess.get_file_as_string(PROFILE_PATH) == profile_before, "PvP modificó el archivo del perfil")
	_check(FileAccess.get_file_as_string(CHRONICLE_PATH) == chronicle_before, "PvP modificó la crónica guardada")
	for pid in pids:
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)
	for path in [PROFILE_PATH, CHRONICLE_PATH, GUEST_CHRONICLE_PATH, GUEST_RESULT_PATH,
		"user://prueba_pvp_heroe.json", "user://prueba_pvp_heroe_invitado.json"]:
		DirAccess.remove_absolute(path)
	print("pvp: %d errores" % errors)
	quit(1 if errors else 0)


func _start_guest() -> void:
	main.net.port = int(OS.get_cmdline_user_args()[2])
	main.net.use_upnp = false
	main.net.use_discovery = false
	main.show_lobby()
	if not main.net.join(["127.0.0.1"], OS.get_cmdline_user_args()[1]):
		guest_seen["error"] = "No inició la conexión a la sala"


func _physics_process(_delta: float) -> bool:
	if guest_mode:
		return _guest_physics()
	return _host_physics()


func _guest_physics() -> bool:
	frames += 1
	OS.delay_msec(12)
	if frames == 3:
		_start_guest()
	if Time.get_ticks_msec() - test_started_ms > 52000:
		guest_seen["error"] = "Se agotó el tiempo del invitado"
		_guest_finish()
		return false
	if main.run and main.run.ready_done and not guest_seen.get("ready", false):
		var run = main.run
		guest_seen["ready"] = run is Duel
		guest_seen["arena"] = run.duel_map != null
		guest_seen["teams"] = run.players.map(func(p): return int(p.team))
		guest_seen["own_slot"] = run.player.net_id
		_write_guest_result()
	if main.screen == "final" and not guest_seen.get("final", false):
		guest_seen["final"] = true
		guest_seen["summary"] = "\n".join(main.final_screen)
		_guest_finish()
	return false


func _host_physics() -> bool:
	frames += 1
	OS.delay_msec(12)
	if frames == 3:
		main.net.port = PORT
		main.net.use_upnp = false
		main.net.use_discovery = false
		main.show_lobby()
		main.lobby._create_room()
		if main.net.role != "anfitrion":
			_check(false, "No pudo abrir la sala de prueba")
			_finish()
			return false
		main.lobby._set_mode(1)
		profile_before = FileAccess.get_file_as_string(PROFILE_PATH)
		chronicle_before = FileAccess.get_file_as_string(CHRONICLE_PATH)
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path",
			ProjectSettings.globalize_path("res://"), "-s", "res://tests/test_pvp.gd", "--", "guest", main.net.code, str(PORT)]))
	if Time.get_ticks_msec() - test_started_ms > 52000:
		_check(false, "Se agotó el tiempo de la prueba PvP")
		_finish()
		return false
	if started == 0 and main.net.guests().size() == 1:
		_check(main.net.room_mode == "pvp", "El anfitrión no conserva el modo PvP")
		main.lobby._request_start(false)
		started = frames
	if started == 0:
		return false
	if main.screen == "final":
		var guest_text := FileAccess.get_file_as_string(GUEST_RESULT_PATH)
		if guest_text.is_empty():
			return false
		var client = JSON.parse_string(guest_text)
		if not (client is Dictionary and client.get("final", false)):
			return false
		_check(client is Dictionary and client.get("ready", false), "El invitado no creó su arena")
		_check(client is Dictionary and client.get("arena", false), "No llegó el mapa PvP al invitado")
		var guest_teams: Array = client.get("teams", [])
		guest_teams.sort()
		_check(guest_teams.size() == 2 and int(guest_teams[0]) == 10 and int(guest_teams[1]) == 11,
			"Los equipos del invitado no son únicos: %s" % [guest_teams])
		_check(client is Dictionary and client.get("final", false), "El invitado no recibió la pantalla final")
		_check("gana" in str(client.get("summary", "")), "El invitado no recibió el resultado de la partida")
		_finish()
		return false
	duel = main.run
	if not duel or not duel.ready_done or not duel is Duel:
		return false
	var t := frames - started
	if t == 2:
		_check(duel.duel_map != null and duel.fighters.size() == 2, "El anfitrión no creó una arena PvP limpia")
		_check(duel.players[0].team == 10 and duel.players[1].team == 11, "Los jugadores no tienen equipos distintos")
		_check(duel.players.all(func(p): return is_equal_approx(p.damage_mult, Duel.PLAYER_DAMAGE_SCALE)),
			"Las mejoras de estadísticas se filtraron al PvP")
		duel.phase = "playing"
		duel.phase_t = duel.ROUND_LIMIT
		duel._set_players_frozen(false)
	if t == 3:
		var striker = duel._by_slot(0)
		var target = duel._by_slot(1)
		striker.fake_input = {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": 0.0, "hold": false}
		striker.global_position = Vector3(0, 0, 8)
		striker.rotation.y = 0.0
		target.global_position = Vector3(0, 0, 6.65)
		target.rotation.y = PI
		striker.try_attack()
		striker.state_t = striker.windup_time()
		striker._strike()
	if t == 105:
		_check(duel._by_slot(1).hp < duel._by_slot(1).max_hp, "Un golpe cuerpo a cuerpo no dañó al rival")
		var striker = duel._by_slot(0)
		var target = duel._by_slot(1)
		striker.global_position = Vector3(0, 0, 8)
		striker.rotation.y = 0.0
		target.global_position = Vector3(0, 0, 3.0)
		target.hp = target.max_hp
		target.state = "libre"
		target.state_t = 0.0
		duel._bolt(striker, 28.0, Vector3(0, 1.2, 8.4), Vector3(0, 0, -1), true, "saeta")
	if t == 145:
		_check(duel._by_slot(1).hp < duel._by_slot(1).max_hp, "Un proyectil no dañó al rival")
		duel._by_slot(1).die(duel._by_slot(0))
		_check(duel.scores[0] == 1 and duel.phase == "round_end", "La muerte no cerró la ronda y sumó un punto")
	if t == 150:
		_advance_round(duel)
		duel._by_slot(1).die(duel._by_slot(0))
		_check(duel.scores[0] == 2, "La segunda victoria no subió el marcador")
	if t == 155:
		_advance_round(duel)
		duel._by_slot(1).die(duel._by_slot(0))
		_check(duel.scores[0] == 3 and duel.phase == "finished", "Tres victorias no terminaron la partida")
	return false


func _advance_round(run) -> void:
	run.phase_t = 0.0
	run._physics_process(0.02)
	run.phase_t = 0.0
	run._physics_process(0.02)

