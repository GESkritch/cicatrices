## Prueba de conexión entre dos PC de verdad (con el código de sala), sin ventana.
##   PC 1: godot --headless --path . -s res://tools/dos_pc.gd -- anfitrion
##   PC 2: godot --headless --path . -s res://tools/dos_pc.gd -- invitado XXXX-XXXX
## El invitado anota cada cuánto le llega el mundo (los huecos grandes son tirones) y el ping.
extends SceneTree

const LIMIT := 900  # segundos que el anfitrión espera como mucho
const PLAY := 60  # segundos de partida que se miden

var main
var mode := ""
var frames := 0
var started := 0.0
var last_stamp := 0.0
var last_at := 0
var gaps: Array = []
var pings: Array = []


func _initialize() -> void:
	Engine.max_fps = 60
	var args := OS.get_cmdline_user_args()
	mode = args[0] if not args.is_empty() else "anfitrion"
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_dos_%s.json" % mode
	main.hero_path = "user://prueba_dos_heroe_%s.json" % mode
	main.profile.path = ""
	root.add_child(main)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> bool:
	if not main:
		return false
	frames += 1
	if frames == 3:
		main.net.use_punch = true
		main.net.use_upnp = false
		main.hero = {"nombre": mode.capitalize(), "torso": "mago"}
		main.show_lobby()
		if mode == "anfitrion":
			main.lobby._create_room()
			print("CODIGO ", main.net.invite())
		else:
			print("uniendo: ", main.net.join_room(OS.get_cmdline_user_args()[1].replace("-", "").to_upper()))
	if _now() > LIMIT or (mode != "anfitrion" and started == 0.0 and _now() > 90):
		print("RESULTADO sin conexion: pantalla %s" % main.screen)
		quit(1)
	var run = main.run
	if mode == "anfitrion" and not run and main.net.guests().size() == 1:
		print("llego el invitado; empieza")
		main.lobby._request_start(false)
	if not run or not run.ready_done:
		return false
	if started == 0.0:
		started = _now()
		print("en partida")
	for p in run.players:
		p.max_hp = 100000.0
		p.hp = 100000.0
	var t := _now() - started
	if mode == "anfitrion":
		if t > PLAY + 10:
			print("RESULTADO anfitrion: %d jugadores" % run.players.size())
			quit(0)
		return false
	run.player.fake_input = {"move": Vector3(sin(t), 0, cos(t)).normalized(), "sprint": false, "block": false, "yaw": 0.0}
	if run.net_stamp != last_stamp:
		var at := Time.get_ticks_msec()
		if last_at > 0 and t > 5.0:
			gaps.append(at - last_at)
		last_at = at
		last_stamp = run.net_stamp
	if frames % 60 == 0 and main.net.ping_ms() >= 0:
		pings.append(main.net.ping_ms())
	if t > PLAY and not gaps.is_empty():
		gaps.sort()
		pings.sort()
		print("RESULTADO invitado: %d paquetes, hueco tipico %d ms, 99%% bajo %d ms, peor %d ms, %d huecos de mas de 150 ms, ping tipico %s ms" % [
			gaps.size(), gaps[gaps.size() / 2], gaps[gaps.size() * 99 / 100], gaps[-1],
			gaps.filter(func(g): return g > 150).size(), pings[pings.size() / 2] if not pings.is_empty() else "?"])
		quit(0)
	return false
