## Partida con un amigo. El anfitrión simula todo; el invitado manda sus teclas y dibuja lo que recibe.
extends Node

const Hero = preload("res://src/core/hero.gd")
const Updater = preload("res://src/ui/updater.gd")
const PORT := 24565

signal status(text: String)
signal guest_joined(hero: Dictionary)
signal guest_left
signal host_left(reason: String)
signal world_received(world: Dictionary)

var role := ""  # "", "anfitrion", "invitado"
var code := ""
var port := PORT
var run  # asalto en curso
var hero := {}  # el personaje de este PC
var guest_hero := {}
var guest_id := 0
var use_upnp := true
var upnp: UPNP
var thread: Thread
var send_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("No se pudo conectar. Revisa la dirección y que tu amigo tenga la sala abierta."))
	multiplayer.server_disconnected.connect(func(): _fail("Se cortó la conexión con el anfitrión."))


func host() -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, 1) != OK:
		status.emit("No se pudo abrir la sala (¿ya hay otra abierta en este PC?).")
		return false
	multiplayer.multiplayer_peer = peer
	role = "anfitrion"
	code = "%04d" % (randi() % 10000)
	if use_upnp and DisplayServer.get_name() != "headless":
		thread = Thread.new()
		thread.start(_open_router)
	return true


## Pide al router que deje entrar al amigo desde internet (si el router lo permite).
func _open_router() -> void:
	var u := UPNP.new()
	var address := ""
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(port, port, "Cicatrices", "UDP", 7200) == UPNP.UPNP_RESULT_SUCCESS:
			address = u.query_external_address()
	_router_done.call_deferred(u, address)


func _router_done(u: UPNP, address: String) -> void:
	if thread:
		thread.wait_to_finish()
		thread = null
	if role != "anfitrion":
		if address != "":
			u.delete_port_mapping(port, "UDP")
		return
	upnp = u if address != "" else null
	if address != "":
		status.emit("Desde internet: [b]%s[/b]" % address)
	else:
		status.emit("Tu router no abrió el paso automático. Desde otra casa, usen una red virtual (Tailscale o Radmin VPN).")


static func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func join(address: String, room_code: String) -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if address.strip_edges() == "" or peer.create_client(address.strip_edges(), port) != OK:
		status.emit("Esa dirección no es válida.")
		return false
	multiplayer.multiplayer_peer = peer
	role = "invitado"
	code = room_code.strip_edges()
	status.emit("Conectando...")
	return true


func close() -> void:
	if thread:
		thread.wait_to_finish()
		thread = null
	if upnp:
		upnp.delete_port_mapping(port, "UDP")
		upnp = null
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = ""
	guest_id = 0
	guest_hero = {}


func _exit_tree() -> void:
	close()


func connected() -> bool:
	return guest_id != 0 if role == "anfitrion" else role == "invitado"


func _fail(reason: String) -> void:
	if role == "":
		return
	close.call_deferred()
	host_left.emit(reason)


func _on_connected() -> void:
	_hello.rpc_id(1, Updater.current(), code, hero)
	status.emit("Conectado. Esperando a que el anfitrión empiece el asalto...")


func _on_peer_left(id: int) -> void:
	if role == "anfitrion" and id == guest_id:
		guest_id = 0
		guest_hero = {}
		guest_left.emit()


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: String, room_code: String, look: Dictionary) -> void:
	if role != "anfitrion":
		return
	var id := multiplayer.get_remote_sender_id()
	var reason := ""
	if version != Updater.current():
		reason = "Versiones distintas: tú tienes la %s y el anfitrión la %s. Actualicen los dos." % [version, Updater.current()]
	elif room_code != code:
		reason = "El código de la sala no es correcto."
	elif guest_id != 0:
		reason = "La sala está llena."
	if reason != "":
		_rejected.rpc_id(id, reason)
		return
	guest_id = id
	guest_hero = Hero.clean(look)
	guest_joined.emit(guest_hero)


@rpc("authority", "call_remote", "reliable")
func _rejected(reason: String) -> void:
	_fail(reason)


# --- anfitrión → invitado ---

func send_world(world: Dictionary) -> void:
	if guest_id:
		_world.rpc_id(guest_id, world)


func send_event(name: String, args: Array) -> void:
	if guest_id:
		_event.rpc_id(guest_id, name, args)


@rpc("authority", "call_remote", "reliable")
func _world(world: Dictionary) -> void:
	world_received.emit(world)


@rpc("authority", "call_remote", "reliable")
func _event(name: String, args: Array) -> void:
	if run:
		run.on_event(name, args)


@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(state: Dictionary) -> void:
	if run:
		run.apply_snapshot(state)


# --- invitado → anfitrión ---

func send_action(action: String, arg = null) -> void:
	_action.rpc_id(1, action, arg)


@rpc("any_peer", "call_remote", "reliable")
func _action(action: String, arg) -> void:
	if run and role == "anfitrion" and multiplayer.get_remote_sender_id() == guest_id:
		run.guest_action(action, arg)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _input_state(move: Vector3, sprint: bool, block: bool, yaw: float) -> void:
	if run and role == "anfitrion" and multiplayer.get_remote_sender_id() == guest_id:
		run.guest_input(move, sprint, block, yaw)


func _physics_process(delta: float) -> void:
	if not run or not is_instance_valid(run) or not connected():
		return
	send_t -= delta
	if send_t > 0.0:
		return
	send_t = 1.0 / 30.0
	if role == "anfitrion":
		_snapshot.rpc_id(guest_id, run.snapshot())
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		var i: Dictionary = run.player.read_keyboard()
		_input_state.rpc_id(1, i["move"], i["sprint"], i["block"], i["yaw"])
