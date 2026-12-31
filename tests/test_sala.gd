extends SceneTree

const Net = preload("res://src/net/net.gd")
const Invite = preload("res://src/net/invite.gd")
const Hero = preload("res://src/core/hero.gd")
const Profile = preload("res://src/core/profile.gd")
const Chronicle = preload("res://src/core/chronicle.gd")


class FakePlayer:
	extends RefCounted
	var input := {"move": Vector3(0.5, 0.0, -0.25), "sprint": true, "block": false, "yaw": 1.2}

	func read_keyboard() -> Dictionary:
		return input


class FakeRun:
	extends RefCounted
	var state: Dictionary = {"t": 0.0, "f": {}, "j": {}}
	var applied: Array = []
	var events: Array = []
	var worlds: Array = []
	var actions: Array = []
	var inputs: Array = []
	var player := FakePlayer.new()

	func snapshot() -> Dictionary:
		return state

	func apply_snapshot(value: Dictionary) -> void:
		applied.append(value)

	func on_event(name: String, args: Array) -> void:
		events.append([name, args])

	func guest_action(player_slot: int, action: String, arg) -> void:
		actions.append([player_slot, action, arg])

	func guest_input(player_slot: int, move: Vector3, sprint: bool, block: bool, yaw: float, _hold := false) -> void:
		inputs.append([player_slot, move, sprint, block, yaw])


var errors := 0
var branch_number := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var host := _new_net("Host")
	var guest1 := _new_net("Guest1")
	var guest2 := _new_net("Guest2")
	var rejected := _new_net("GuestRejected")
	var guest3 := _new_net("Guest3")
	var guest4 := _new_net("Guest4")
	await process_frame
	_check(host.host(), "No se pudo abrir el anfitrión de prueba en 24601")
	if host.role != "anfitrion":
		print("sala: %d errores" % maxi(errors, 1))
		quit(1)
		return
	var invite_text := Invite.encode(["127.0.0.1"], host.code, host.port)
	var invite_data := Invite.decode(invite_text)
	_check(not invite_data.is_empty(), "No se pudo preparar una invitación de sala")
	guest1.port = invite_data.get("puerto", 24601)
	_check(guest1.join(invite_data.get("direcciones", []), invite_data.get("codigo", "")), "No inició el invitado por invitación")
	_check(guest2.join(["127.0.0.1"], host.code), "No inició el segundo invitado")
	_check(await _wait_for(func(): return host.guests().size() == 2 and guest1.connected() and guest2.connected()), "No conectaron los primeros invitados")
	_check(guest1.slot == 1 and guest2.slot == 2, "Los primeros invitados no recibieron slots estables")

	var host_run := FakeRun.new()
	var guest1_run := FakeRun.new()
	var guest2_run := FakeRun.new()
	var late_run := FakeRun.new()
	host.run = host_run
	guest1.run = guest1_run
	guest2.run = guest2_run
	guest3.run = late_run
	guest1.world_received.connect(func(world): guest1_run.worlds.append(world))
	guest2.world_received.connect(func(world): guest2_run.worlds.append(world))
	guest3.world_received.connect(func(world): late_run.worlds.append(world))
	var participants := host.begin_run()
	_check(participants.size() == 2 and host.in_run() == false, "begin_run no capturó a los invitados")
	host_run.state = _snapshot()
	host.send_world(_world([0, 1, 2]))
	_check(await _wait_for(func(): return guest1_run.worlds.size() == 1 and guest2_run.worlds.size() == 1), "No llegó el mundo a quienes empezaron")
	if guest1_run.worlds.size() == 1 and guest2_run.worlds.size() == 1:
		_check(guest1_run.worlds[0]["yo"] == 1 and guest2_run.worlds[0]["yo"] == 2, "El mundo no asignó un yo distinto por invitado")

	_check(guest3.join(["127.0.0.1"], host.code), "No inició el invitado tardío")
	_check(await _wait_for(func(): return guest3.connected() and host.guests().size() == 3), "No entró el invitado tardío a la sala")
	_check(guest3.slot == 3 and guest3.in_run(), "El invitado tardío no quedó esperando el siguiente asalto")
	await _frames(8)
	_check(late_run.worlds.is_empty(), "El invitado tardío recibió el mundo del asalto en curso")

	var rejected_signal := [false]
	rejected.host_left.connect(func(_reason): rejected_signal[0] = true)
	_check(rejected.join(["127.0.0.1"], host.code), "No inició el quinto jugador")
	_check(await _wait_for(func(): return rejected_signal[0]), "La sala aceptó o no rechazó al quinto jugador")
	_check(host.guests().size() == 3, "El quinto jugador cambió el grupo de la sala")

	host.send_event("mensaje", ["primero"])
	host.send_event("mensaje", ["segundo"])
	_check(await _wait_for(func(): return guest1_run.events.size() >= 2 and guest2_run.events.size() >= 2), "No llegaron los eventos de sala")
	if guest1_run.events.size() >= 2:
		_check(guest1_run.events[0][1][0] == "primero" and guest1_run.events[1][1][0] == "segundo", "Los eventos llegaron fuera de orden")
	_check(late_run.events.is_empty(), "El invitado tardío recibió eventos del asalto actual")
	_check(await _wait_for(func(): return not guest1_run.applied.is_empty() and not guest2_run.applied.is_empty()), "No hubo ida y vuelta de fotos")
	_check(late_run.applied.is_empty(), "El invitado tardío recibió fotos del asalto actual")
	guest1.send_action("probar", Vector3(1.0, 0.0, 2.0))
	_check(await _wait_for(func(): return not host_run.actions.is_empty()), "No llegó la acción del invitado")
	if not host_run.actions.is_empty():
		_check(host_run.actions[0][0] == 1, "La acción no incluyó el slot correcto")
	_check(await _wait_for(func(): return not host_run.inputs.is_empty()), "No llegó la entrada de teclado del invitado")
	if not host_run.inputs.is_empty():
		_check(host_run.inputs[0][0] == 1 and host_run.inputs[0][2], "La entrada no incluyó el slot o sprint")

	host.kick(1)
	_check(await _wait_for(func(): return host.guests().size() == 2 and not guest1.connected()), "Expulsar no liberó el primer slot")
	_check(rejected.join(["127.0.0.1"], host.code), "No pudo volver a probar la invitación")
	_check(await _wait_for(func(): return rejected.connected() and rejected.slot == 1), "El slot expulsado no quedó disponible")
	_check(guest2.slot == 2 and guest3.slot == 3, "Se renumeraron slots que seguían ocupados")
	rejected.close()
	_check(await _wait_for(func(): return host.guests().size() == 2), "La desconexión no liberó el slot")
	_check(guest4.join(["127.0.0.1"], host.code), "No inició el nuevo invitado")
	_check(await _wait_for(func(): return guest4.connected() and guest4.slot == 1), "No se reutilizó el slot libre")

	host.end_run()
	_check(await _wait_for(func(): return not guest3.in_run()), "El invitado no recibió el fin del asalto")
	for client in [guest1, guest2, guest3, guest4, rejected]:
		client.close()
	host.close()
	print("sala: %d errores" % errors)
	quit(1 if errors > 0 else 0)


func _new_net(label: String) -> Net:
	branch_number += 1
	var node := Net.new()
	node.name = label
	node.port = 24601
	node.use_upnp = false
	node.use_discovery = false
	node.hero = Hero.defaults()
	node.hero["nombre"] = label
	node.profile = Profile.new().summary()
	root.add_child(node)
	set_multiplayer(MultiplayerAPI.create_default_interface(), node.get_path())
	return node


func _world(slots: Array) -> Dictionary:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("TESTNET")
	var players: Array = []
	for player_slot in slots:
		var look := Hero.defaults()
		look["nombre"] = "Jugador %d" % player_slot
		players.append({"slot": player_slot, "heroe": look, "perfil": Profile.new().summary()})
	return {"semilla": "TESTNET", "nivel": 1, "cronica": chronicle.data, "enemigos": [], "jugadores": players,
		"abiertos": [], "yo": 1}


func _snapshot() -> Dictionary:
	var fighter := [Vector3(1.0, 0.0, 2.0), 0.2, "libre", 0.0, "espada", 0, 1, false, 100.0, 100.0,
		100.0, 0.0, Vector3.ZERO, "", 0.0, 0.0]
	var extra := [0.0, {}, 2, "", "", [], 0, 0.0, 0.0]
	return {"t": 1.25, "f": {"p0": fighter, "p1": fighter.duplicate(), "p2": fighter.duplicate(),
		"e1": fighter.duplicate()}, "j": {"p0": extra, "p1": extra, "p2": extra}}


func _frames(count: int) -> void:
	for _i in count:
		await process_frame


func _wait_for(condition: Callable, frames := 240) -> bool:
	for _i in frames:
		if condition.call():
			return true
		await process_frame
	return condition.call()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		push_error(message)
