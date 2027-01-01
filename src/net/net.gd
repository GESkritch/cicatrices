## Sala online: el anfitrión simula el asalto y replica sus fotos y eventos.
extends Node

const Hero = preload("res://src/core/hero.gd")
const Profile = preload("res://src/core/profile.gd")
const Updater = preload("res://src/ui/updater.gd")
const Check = preload("res://src/net/check.gd")
const Invite = preload("res://src/net/invite.gd")
const Codec = preload("res://src/net/codec.gd")
const Discovery = preload("res://src/net/discovery.gd")
const Punch = preload("res://src/net/punch.gd")

const MAX_PLAYERS := 4
const PORT := 24565
const DISCOVERY_PORT := 24566
const CONNECT_TIMEOUT := 3.8

signal status(text: String)
signal lobby_changed(players: Array)
signal guest_left(slot: int)
signal host_left(reason: String)
signal world_received(world: Dictionary)
signal invite_ready(text: String)

var role := ""
var code := ""
var port := PORT
var slot := 0
var run
var hero := {}
var profile := {}
var use_upnp := true
var use_discovery := true
var use_punch := DisplayServer.get_name() != "headless"  # redes distintas, sin abrir puertos
var room_key := ""  # el código de sala de 8 letras
var _punch
var _punch_targets: Array = []  # anfitrión: [ip, puerto, envíos que quedan]
var _punch_t := 0.0
var _keep_t := 0.0
var _stun_ip := ""
var _my_public: Array = []
var _my_id := ""
var _knock_t := 0.0
var _knock_left := 0.0
var _local_port := 0
var room_mode := "cooperativo"

var upnp: UPNP
var thread: Thread
var send_t := 0.0
var _id_to_slot := {}
var _slot_to_id := {}
var _guest_data := {}
var _participants := {}
var _roster_cache: Array = []
var _accepted := false
var _in_run := false
var _closing := false
var _search_addresses: Array[String] = []
var _search_index := 0
var _attempt_t := 0.0
var _attempt_active := false
var _public_address := ""
var _discovery
var _discovery_t := 0.0
var _rooms: Array = []
var _ping_t := 0.0
var _ping_value := -1
var _ping_by_slot := {}
var _ping_stamps := {}
var _event_queue: Array = []
var _state_cache := {}
var _state_repeat := {}
var _network_hooks := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_connect_network_signals")


func _connect_network_signals() -> void:
	if _network_hooks:
		return
	_network_hooks = true
	multiplayer.peer_connected.connect(_be_patient)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host() -> bool:
	close()
	# La dirección pública se pregunta antes de que la partida ocupe el puerto.
	var public: Array = Punch.public_endpoint(port) if use_punch else []
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_PLAYERS - 1) != OK:
		status.emit("No se pudo abrir la sala. Revisa si el puerto ya está ocupado.")
		return false
	peer.get_host().compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = "anfitrion"
	room_mode = "cooperativo"
	hero = Hero.clean(hero)
	profile = Profile.clean(profile)
	code = "%04d" % randi_range(0, 9999)
	_guest_data[0] = {"heroe": hero.duplicate(true), "perfil": profile.duplicate(true)}
	_roster_cache = roster()
	_start_discovery()
	if not public.is_empty():
		_my_public = public
		room_key = Punch.new_key()
		_punch = Punch.new()
		_punch.open(room_key, "h")
		_stun_ip = IP.resolve_hostname(Punch.STUN[0][0], IP.TYPE_IPV4)
	invite_ready.emit(invite())
	status.emit("Sala abierta. Comparte la invitación con tus amigos.")
	if use_upnp and DisplayServer.get_name() != "headless":
		thread = Thread.new()
		thread.start(_open_router)
	return true


func _open_router() -> void:
	var router := UPNP.new()
	var address := ""
	if router.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS \
			and router.get_gateway() and router.get_gateway().is_valid_gateway():
		if router.add_port_mapping(port, port, "Cicatrices", "UDP", 7200) == UPNP.UPNP_RESULT_SUCCESS:
			address = router.query_external_address()
	_router_done.call_deferred(router, address)


func _router_done(router: UPNP, address: String) -> void:
	if thread:
		thread.wait_to_finish()
		thread = null
	if role != "anfitrion":
		if address != "":
			router.delete_port_mapping(port, "UDP")
		return
	upnp = router if address != "" else null
	_public_address = address
	invite_ready.emit(invite())
	if address != "":
		status.emit("Paso a internet listo. Copia la invitación actualizada.")
	else:
		status.emit("El router no abrió el paso automático. Prueba una red virtual o una invitación por LAN.")


static func local_addresses() -> Array:
	var virtual: Array = []
	var lan: Array = []
	var other: Array = []
	for address in IP.get_local_addresses():
		if not address.contains(".") or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		var parts := address.split(".")
		if parts.size() != 4:
			continue
		var first := int(parts[0])
		var second := int(parts[1])
		if first == 26 or (first == 100 and second >= 64 and second <= 127):
			virtual.append(address)
		elif first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168):
			lan.append(address)
		elif first > 0 and first < 224:
			other.append(address)
	var out: Array = []
	for address in virtual + lan + other:
		if not address in out:
			out.append(address)
	return out


func invite() -> String:
	if role == "anfitrion" and room_key != "":
		return Punch.pretty(room_key)
	var addresses: Array = []
	if not _public_address.is_empty():
		addresses.append(_public_address)
	addresses.append_array(local_addresses())
	return Invite.encode(addresses, code, port)


func join(addresses: Array, room_code: String) -> bool:
	close()
	if not (room_code is String and room_code.length() == 4 and room_code.is_valid_int()):
		status.emit("El código debe tener cuatro cifras.")
		return false
	for address in addresses:
		if address is String and not address.strip_edges().is_empty() and address.strip_edges() not in _search_addresses:
			_search_addresses.append(address.strip_edges())
	if _search_addresses.is_empty():
		status.emit("La invitación no trae ninguna dirección válida.")
		return false
	code = room_code
	role = "invitado"
	hero = Hero.clean(hero)
	profile = Profile.clean(profile)
	_search_index = 0
	if not _try_next_address():
		close()
		return false
	_start_discovery()
	return true


func _try_next_address() -> bool:
	_attempt_active = false
	if _search_index >= _search_addresses.size():
		_fail("No se pudo conectar con ninguna dirección de la invitación." if room_key == "" else
			"Se encontró la sala, pero las redes no dejan conectar directo. Prueben que la sala la cree el otro, o instalen los dos Radmin VPN.")
		return false
	var address: String = _search_addresses[_search_index]
	_search_index += 1
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()  # suelta el puerto antes de reintentar
	var peer := ENetMultiplayerPeer.new()
	var target := address.split(":")
	var result := peer.create_client(target[0], int(target[1]) if target.size() == 2 else port,
		0, 0, 0, _local_port if target.size() == 2 else 0)
	if result != OK:
		return _try_next_address()
	peer.get_host().compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	_attempt_active = true
	_attempt_t = CONNECT_TIMEOUT
	status.emit("Conectando con la sala...")
	return true


func close() -> void:
	_closing = true
	if thread:
		thread.wait_to_finish()
		thread = null
	if upnp:
		upnp.delete_port_mapping(port, "UDP")
		upnp = null
	_public_address = ""
	if _punch:
		_punch.close()
		_punch = null
	room_key = ""
	_punch_targets.clear()
	_my_public = []
	_knock_left = 0.0
	_local_port = 0
	_stun_ip = ""
	_keep_t = 0.0
	if _discovery:
		_discovery.stop()
		_discovery = null
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = ""
	room_mode = "cooperativo"
	code = ""
	slot = 0
	run = null
	_id_to_slot.clear()
	_slot_to_id.clear()
	_guest_data.clear()
	_participants.clear()
	_roster_cache.clear()
	_rooms.clear()
	_search_addresses.clear()
	_search_index = 0
	_attempt_active = false
	_accepted = false
	_in_run = false
	_ping_value = -1
	_ping_by_slot.clear()
	_ping_stamps.clear()
	_event_queue.clear()
	_state_cache.clear()
	_state_repeat.clear()
	_closing = false


func _exit_tree() -> void:
	close()


func connected() -> bool:
	return not _slot_to_id.is_empty() if role == "anfitrion" else role == "invitado" and _accepted


## Actualiza el aspecto y el perfil después de cambiar equipo.
func send_loadout() -> void:
	hero = Hero.clean(hero)
	profile = Profile.clean(profile)
	if role == "invitado" and _accepted:
		_loadout.rpc_id(1, hero, profile)
	elif role == "anfitrion":
		_guest_data[0] = {"heroe": hero.duplicate(true), "perfil": profile.duplicate(true)}
		_broadcast_roster()


func roster() -> Array:
	if role != "anfitrion":
		return _roster_cache.duplicate(true)
	var out: Array = [{"slot": 0, "nombre": str(hero.get("nombre", "Viajero"))}]
	for player_slot in _slot_to_id.keys():
		var details: Dictionary = _guest_data[player_slot]
		out.append({"slot": player_slot, "nombre": str(details["heroe"].get("nombre", "Invitado"))})
	out.sort_custom(func(a, b): return a["slot"] < b["slot"])
	return out


func guests() -> Array:
	var out: Array = []
	if role != "anfitrion":
		return out
	for player_slot in _slot_to_id.keys():
		var details: Dictionary = _guest_data[player_slot]
		out.append({"slot": player_slot, "hero": details["heroe"].duplicate(true), "perfil": details["perfil"].duplicate(true)})
	out.sort_custom(func(a, b): return a["slot"] < b["slot"])
	return out


func kick(player_slot: int) -> void:
	if role != "anfitrion" or not _slot_to_id.has(player_slot):
		return
	var id: int = _slot_to_id[player_slot]
	if _peer_present(id):
		_kicked.rpc_id(id, "El anfitrión te sacó de la sala.")
	_drop_guest(id)


func set_room_mode(value: String) -> bool:
	if role != "anfitrion" or _in_run or value not in ["cooperativo", "pvp"]:
		return false
	room_mode = value
	_broadcast_roster()
	if _discovery:
		_discovery_announcement()
	return true


func begin_run() -> Array:
	if role != "anfitrion":
		return []
	_participants.clear()
	for player_slot in _slot_to_id:
		_participants[player_slot] = true
	_in_run = true
	_event_queue.clear()
	_state_cache.clear()
	_state_repeat.clear()
	for id in _slot_to_id.values():
		if _peer_present(id):
			_run_state.rpc_id(id, true)
	return guests()


func end_run() -> void:
	if role != "anfitrion":
		return
	_flush_events()  # el aviso del final sale antes de cerrar el asalto
	_in_run = false
	_participants.clear()
	_state_cache.clear()
	_state_repeat.clear()
	for id in _slot_to_id.values():
		if _peer_present(id):
			_run_state.rpc_id(id, false)


func in_run() -> bool:
	return role == "invitado" and _in_run


func send_world(world: Dictionary) -> void:
	if role != "anfitrion" or not _in_run:
		return
	for player_slot in _participants.keys():
		var id: int = _slot_to_id.get(player_slot, 0)
		if id == 0 or not _peer_present(id):
			continue
		var copy := world.duplicate(true)
		copy["yo"] = player_slot
		_world.rpc_id(id, copy)


func send_event(name: String, args: Array) -> void:
	if role == "anfitrion" and _in_run and Check.event(name, args) and _event_queue.size() < 256:
		_event_queue.append([name, args.duplicate(true)])


func send_action(action: String, arg = null) -> void:
	if role != "invitado" or not _accepted or not _in_run or not _valid_action(action, arg):
		return
	_action.rpc_id(1, action, arg)


func _valid_action(action, arg) -> bool:
	if not (action is String and not action.is_empty() and action.length() <= 48):
		return false
	if arg == null:
		return true
	if arg is int:
		return true
	if arg is Vector3:
		return Check.point(arg)
	return arg is String and arg.length() <= 128


func ping_ms() -> int:
	if role == "invitado":
		return _ping_value if _accepted else -1
	if role != "anfitrion" or _ping_by_slot.is_empty():
		return -1
	var worst := 0
	var measured := 0
	for player_slot in _slot_to_id.keys():
		if _ping_by_slot.has(player_slot):
			measured += 1
			worst = maxi(worst, int(_ping_by_slot[player_slot]))
	return worst if measured > 0 else -1


func discovered_rooms() -> Array:
	return _rooms.duplicate(true)


func start_discovery() -> void:
	if not _discovery:
		_start_discovery()


func stop_discovery() -> void:
	if _discovery:
		_discovery.stop()
		_discovery = null
	_rooms.clear()


func refresh_discovery() -> void:
	if _discovery:
		_rooms = _discovery.poll()


func _start_discovery() -> void:
	if not use_discovery:
		return
	_discovery = Discovery.new()
	if not _discovery.start():
		_discovery = null
		status.emit("No se pudo escuchar la búsqueda de salas en esta red.")
		return
	_discovery_t = 0.0
	_rooms.clear()


func _discovery_announcement() -> void:
	if not _discovery or role != "anfitrion":
		return
	_discovery.announce({"juego": "Cicatrices", "version": Updater.current(), "nombre": str(hero.get("nombre", "Viajero")),
		"puerto": port, "codigo": code, "jugadores": roster().size(), "maximo": MAX_PLAYERS, "en_partida": _in_run,
		"modo": room_mode})


func _process(delta: float) -> void:
	if _punch:
		_poll_punch(delta)
	if role == "anfitrion" and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		var active_peers := multiplayer.get_peers()
		for id in _id_to_slot.keys():
			if not id in active_peers:
				_drop_guest(id)
	if role == "invitado" and not _accepted and _attempt_active:
		_attempt_t -= delta
		if _attempt_t <= 0.0:
			_try_next_address()
	_discovery_t -= delta
	if _discovery and _discovery_t <= 0.0:
		_discovery_t = 1.0
		if role == "anfitrion":
			_discovery_announcement()
		_rooms = _discovery.poll()
	_ping_t -= delta
	if _ping_t <= 0.0:
		_ping_t = 1.0
		if role == "invitado" and _accepted and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_ping_request.rpc_id(1, Time.get_ticks_msec())
		elif role == "anfitrion":
			for id in _slot_to_id.values():
				if _peer_present(id):
					_ping_probe.rpc_id(id, Time.get_ticks_msec())


func _physics_process(delta: float) -> void:
	if role == "anfitrion" and _in_run:
		_flush_events()
	if not _has_live_run() or not connected() or not _in_run:
		return
	send_t -= delta
	if send_t > 0.0:
		return
	send_t = 1.0 / 30.0
	if role == "anfitrion":
		_send_snapshot()
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		var input_state = run.player.read_keyboard()
		_input_state.rpc_id(1, input_state.get("move", Vector3.ZERO), input_state.get("sprint", false),
			input_state.get("block", false), input_state.get("yaw", 0.0), input_state.get("hold", false))


func _has_live_run() -> bool:
	return run is Object and is_instance_valid(run)


func _peer_present(id: int) -> bool:
	return id > 0 and multiplayer.multiplayer_peer is ENetMultiplayerPeer and id in multiplayer.get_peers()


func _flush_events() -> void:
	if _event_queue.is_empty():
		return
	var batch: Array = _event_queue
	_event_queue = []
	for player_slot in _participants.keys():
		var id: int = _slot_to_id.get(player_slot, 0)
		if id and _peer_present(id):
			_events.rpc_id(id, batch)


## Lo que hace falta mirar para saber si alguien cambió: sin los cronómetros, que corren solos
## en los dos PC (si no, un enemigo quieto parecería cambiar en cada foto).
static func _change_key(state) -> Variant:
	if not (state is Array and state.size() >= 16):
		return state
	var key: Array = state.duplicate()
	key[0] = state[0].snapped(Vector3.ONE * 0.02)
	key[1] = snappedf(state[1], 0.02)
	if state[2] == "libre" or state[2] == "muerto":
		key[3] = 0.0
	key[11] = state[11] > 0.0
	key[14] = state[14] > 0.0
	return key


func _send_snapshot() -> void:
	if not run.has_method("snapshot"):
		return
	var state = run.snapshot()
	if not state is Dictionary:
		return
	if not (state.get("f") is Dictionary and (state.get("t") is int or state.get("t") is float)):
		return
	var all_f: Dictionary = state["f"]
	var all_j: Variant = state.get("j", {})
	if all_j is Array:
		var converted := {}
		for index in mini(all_j.size(), 4):
			converted["p%d" % index] = all_j[index]
		all_j = converted
	if not all_j is Dictionary:
		return
	# Lo que no cambia se repasa por turnos (todo cada ~1,5 s), sin mandarlo de golpe.
	var turn := Engine.get_physics_frames() / 2
	var index := 0
	var changed: Dictionary = {}
	for fighter_id in all_f:
		if not fighter_id is String:
			continue
		var fighter_state = all_f[fighter_id]
		var encoded := var_to_bytes(_change_key(fighter_state))
		index += 1
		var full := index % 45 == turn % 45
		if fighter_id.begins_with("p") or full or not _state_cache.has(fighter_id) or _state_cache[fighter_id] != encoded:
			_state_repeat[fighter_id] = 3
			_state_cache[fighter_id] = encoded
		if int(_state_repeat.get(fighter_id, 0)) > 0:
			changed[fighter_id] = fighter_state
			_state_repeat[fighter_id] -= 1
	for fighter_id in _state_cache.keys():
		if not all_f.has(fighter_id):
			_state_cache.erase(fighter_id)
			_state_repeat.erase(fighter_id)
	var wire_fighters := {}
	for fighter_id in changed:
		var fighter_state = changed[fighter_id]
		if fighter_state is Array and fighter_state.size() == 16:
			fighter_state = fighter_state.duplicate()
			fighter_state.append("")
			fighter_state.append(0)
		wire_fighters[fighter_id] = fighter_state
	# En trozos chicos: un paquete grande se parte, y si se pierde un pedazo se pierde entero.
	var ids: Array = wire_fighters.keys()
	for start in range(0, maxi(ids.size(), 1), 16):
		var chunk := {}
		for fighter_id in ids.slice(start, start + 16):
			chunk[fighter_id] = wire_fighters[fighter_id]
		var packet := Codec.encode({"t": float(state["t"]), "f": chunk, "j": all_j if start == 0 else {}})
		if packet.is_empty():
			return
		for player_slot in _participants.keys():
			var id: int = _slot_to_id.get(player_slot, 0)
			if id and _peer_present(id):
				_snapshot.rpc_id(id, packet)


@rpc("any_peer", "call_remote", "reliable")
func _hello(version, room_code, look, profile_data) -> void:
	if role != "anfitrion":
		return
	var id := multiplayer.get_remote_sender_id()
	var reason := ""
	if not (version is String and version.length() <= 32 and room_code is String and room_code.length() <= 4 \
			and look is Dictionary and profile_data is Dictionary):
		reason = "La invitación tenía datos dañados."
	elif version != Updater.current():
		reason = "La versión del juego no coincide. Actualicen ambos equipos para poder jugar juntos."
	elif room_code != code:
		reason = "El código de la sala no coincide."
	elif _id_to_slot.has(id):
		return
	elif _slot_to_id.size() >= MAX_PLAYERS - 1:
		reason = "La sala está llena."
	if reason != "":
		_rejected.rpc_id(id, reason)
		return
	var free_slot := 1
	while _slot_to_id.has(free_slot):
		free_slot += 1
	if free_slot >= MAX_PLAYERS:
		_rejected.rpc_id(id, "La sala está llena.")
		return
	var safe_hero := Hero.clean(look)
	var safe_profile := Profile.clean(profile_data)
	_id_to_slot[id] = free_slot
	_slot_to_id[free_slot] = id
	_guest_data[free_slot] = {"heroe": safe_hero, "perfil": safe_profile}
	_ping_by_slot.erase(free_slot)
	var players := roster()
	_roster_cache = players
	_accept_room.rpc_id(id, free_slot, players, _in_run, room_mode)
	_broadcast_roster()
	status.emit("[b]%s[/b] se unió a la sala." % safe_hero.get("nombre", "Un amigo"))


@rpc("authority", "call_remote", "reliable")
func _accept_room(assigned_slot: int, players: Array, running: bool, mode: String) -> void:
	if role != "invitado" or assigned_slot < 1 or assigned_slot >= MAX_PLAYERS or not _valid_roster(players) \
			or mode not in ["cooperativo", "pvp"]:
		_fail("El anfitrión envió datos de sala dañados.")
		return
	slot = assigned_slot
	_accepted = true
	_attempt_active = false
	_roster_cache = players.duplicate(true)
	_in_run = running
	room_mode = mode
	lobby_changed.emit(roster())
	status.emit("Conectado. " + ("El anfitrión ya está en un asalto; entrarás en el siguiente." if running else "Esperando en la sala."))


@rpc("authority", "call_remote", "reliable")
func _rejected(reason) -> void:
	_fail(str(reason).left(240))


@rpc("authority", "call_remote", "reliable")
func _kicked(reason) -> void:
	if role == "invitado":
		_fail(str(reason).left(240))


func _valid_roster(players: Array) -> bool:
	if players.is_empty() or players.size() > MAX_PLAYERS:
		return false
	var found_host := false
	var slots := {}
	for player in players:
		if not (player is Dictionary and player.get("slot") is int and player["slot"] >= 0 and player["slot"] < MAX_PLAYERS \
				and player.get("nombre") is String and player["nombre"].length() <= 18 and not slots.has(player["slot"])):
			return false
		slots[player["slot"]] = true
		found_host = found_host or player["slot"] == 0
	return found_host


func _broadcast_roster() -> void:
	var players := roster()
	_roster_cache = players
	for id in _slot_to_id.values():
		if _peer_present(id):
			_lobby_update.rpc_id(id, players, room_mode)
	lobby_changed.emit(players)


@rpc("authority", "call_remote", "reliable")
func _lobby_update(players: Array, mode: String) -> void:
	if role == "invitado" and _valid_roster(players) and mode in ["cooperativo", "pvp"]:
		_roster_cache = players.duplicate(true)
		room_mode = mode
		lobby_changed.emit(roster())


@rpc("any_peer", "call_remote", "reliable")
func _loadout(look, profile_data) -> void:
	if role != "anfitrion" or not (look is Dictionary and profile_data is Dictionary):
		return
	var id := multiplayer.get_remote_sender_id()
	if not _id_to_slot.has(id):
		return
	var player_slot: int = _id_to_slot[id]
	_guest_data[player_slot] = {"heroe": Hero.clean(look), "perfil": Profile.clean(profile_data)}
	_broadcast_roster()


## Entrar con el código de sala: se avisa al anfitrión y se espera su dirección.
func join_room(key: String) -> bool:
	close()
	if not Punch.valid_key(key):
		status.emit("Ese código de sala no es válido.")
		return false
	_local_port = randi_range(30000, 60000)
	_my_public = Punch.public_endpoint(_local_port)
	role = "invitado"
	hero = Hero.clean(hero)
	profile = Profile.clean(profile)
	room_key = key
	_my_id = Crypto.new().generate_random_bytes(8).hex_encode()
	_punch = Punch.new()
	_punch.open(key, _my_id)
	_knock_left = 15.0
	_knock_t = 0.0
	status.emit("Buscando la sala...")
	return true


func _endpoints(local_port: int) -> Array:
	var out: Array = []
	if not _my_public.is_empty():
		out.append(_my_public)
	for address in local_addresses().slice(0, 3):
		out.append([address, local_port])
	return out


func _poll_punch(delta: float) -> void:
	for message in _punch.poll(delta):
		var eps = message.get("eps")
		if not (eps is Array and eps.size() <= 4 and eps.all(Punch.valid_endpoint)):
			continue
		var id = message.get("id")
		if role == "anfitrion" and message.get("k") == "hola" and id is String and id.length() == 16 and id.is_valid_hex_number():
			_punch.send(id, {"k": "si", "eps": _endpoints(port), "c": code, "n": Time.get_ticks_usec()})
			if _punch_targets.size() < 24:
				for ep in eps:
					_punch_targets.append([ep[0], int(ep[1]), 30])
		elif role == "invitado" and _knock_left > 0.0 and message.get("k") == "si":
			var room_code = message.get("c")
			if room_code is String and room_code.length() == 4 and room_code.is_valid_int():
				_knock_left = 0.0
				_enter(eps, room_code)
				return
	if role == "invitado" and _knock_left > 0.0:
		_knock_left -= delta
		_knock_t -= delta
		if _knock_left <= 0.0:
			_fail("No hay ninguna sala abierta con ese código. Revisa que tu amigo siga en su sala.")
		elif _knock_t <= 0.0:
			_knock_t = 1.5
			_punch.send("h", {"k": "hola", "id": _my_id, "eps": _endpoints(_local_port), "n": Time.get_ticks_usec()})
	if role != "anfitrion" or not (multiplayer.multiplayer_peer is ENetMultiplayerPeer):
		return
	var host_socket: ENetConnection = multiplayer.multiplayer_peer.get_host()
	_punch_t -= delta
	if _punch_t <= 0.0:
		_punch_t = 0.25
		for target in _punch_targets:
			target[2] -= 1
			host_socket.socket_send(target[0], target[1], PackedByteArray([0]))
		_punch_targets = _punch_targets.filter(func(t): return t[2] > 0)
	_keep_t -= delta
	if _keep_t <= 0.0 and _stun_ip != "":  # que el router no olvide el camino
		_keep_t = 15.0
		host_socket.socket_send(_stun_ip, Punch.STUN[0][1], Punch.stun_request(Crypto.new().generate_random_bytes(12)))


## El invitado ya sabe dónde está la sala: prueba sus direcciones, primero la que toca.
func _enter(eps: Array, room_code: String) -> void:
	var same_house: bool = not _my_public.is_empty() and not eps.is_empty() and eps[0][0] == _my_public[0]
	var ordered: Array = eps.slice(1) + eps.slice(0, 1) if same_house else eps
	code = room_code
	_search_addresses.clear()
	for ep in ordered:
		_search_addresses.append("%s:%d" % [ep[0], int(ep[1])])
	_search_index = 0
	_punch.close()
	_punch = null
	_try_next_address()


## Montar una fortaleza grande puede dejar un PC varios segundos sin contestar; de fábrica,
## la red lo da por caído a los 5 s y los amigos se desconectaban al empezar el asalto.
func _be_patient(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not enet or (role == "invitado" and id != 1):  # el invitado solo está unido al anfitrión
		return
	var other := enet.get_peer(id)
	if other:
		other.set_timeout(32, 30000, 60000)
		other.throttle_configure(5000, 32, 0)  # no tirar paquetes porque el ping oscile


func _on_peer_left(id: int) -> void:
	if _closing or role != "anfitrion" or not _id_to_slot.has(id):
		return
	_drop_guest(id)


func _drop_guest(id: int) -> void:
	if not _id_to_slot.has(id):
		return
	var player_slot: int = _id_to_slot[id]
	_id_to_slot.erase(id)
	_slot_to_id.erase(player_slot)
	_guest_data.erase(player_slot)
	_participants.erase(player_slot)
	_ping_by_slot.erase(player_slot)
	guest_left.emit(player_slot)
	_broadcast_roster()
	status.emit("Un jugador salió de la sala.")


func _on_connected() -> void:
	if role != "invitado":
		return
	_attempt_active = false
	_hello.rpc_id(1, Updater.current(), code, hero, profile)


func _on_connection_failed() -> void:
	if role == "invitado" and not _accepted:
		_try_next_address()


func _on_server_disconnected() -> void:
	if role == "invitado":
		_fail("Se cortó la conexión con el anfitrión.")


func _fail(reason: String) -> void:
	if role == "":
		return
	var was_guest := role == "invitado"
	close()
	status.emit(reason)
	if was_guest:
		host_left.emit(reason)


@rpc("authority", "call_remote", "reliable")
func _run_state(running: bool) -> void:
	if role == "invitado":
		_in_run = running
		status.emit("El anfitrión empezó un asalto. Entrarás en el siguiente." if running else "El asalto terminó. Esperando en la sala.")


@rpc("authority", "call_remote", "reliable")
func _world(world) -> void:
	if role != "invitado" or not (world is Dictionary):
		return
	var safe := Check.world(world)
	if safe.is_empty() or safe["yo"] != slot:
		_fail("El anfitrión envió datos del mundo que no se entienden.")
		return
	world_received.emit(safe)


@rpc("authority", "call_remote", "reliable")
func _events(batch: Array) -> void:
	if role != "invitado" or batch.size() > 256:
		return
	for event in batch:
		if not (event is Array and event.size() == 2 and event[0] is String and event[1] is Array and Check.event(event[0], event[1])):
			continue
		if _has_live_run() and run.has_method("on_event"):
			run.on_event(event[0], event[1])


@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(bytes) -> void:
	if role != "invitado" or not _in_run or not (bytes is PackedByteArray):
		return
	var state := Codec.decode(bytes)
	if state.is_empty():
		return
	if _has_live_run() and run.has_method("apply_snapshot"):
		run.apply_snapshot(state)


@rpc("any_peer", "call_remote", "reliable")
func _action(action, arg) -> void:
	if role != "anfitrion" or not _in_run or not _valid_action(action, arg):
		return
	var id := multiplayer.get_remote_sender_id()
	if not _id_to_slot.has(id):
		return
	var player_slot: int = _id_to_slot[id]
	if not _participants.has(player_slot) or not _has_live_run() or not run.has_method("guest_action"):
		return
	run.guest_action(player_slot, action, arg)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _input_state(move, sprint, block, yaw, hold) -> void:
	if role != "anfitrion" or not _in_run or not (move is Vector3 and move.is_finite() and sprint is bool \
			and block is bool and (yaw is int or yaw is float) and is_finite(float(yaw)) and absf(float(yaw)) < 10000.0 \
			and hold is bool):
		return
	var id := multiplayer.get_remote_sender_id()
	if not _id_to_slot.has(id):
		return
	var player_slot: int = _id_to_slot[id]
	if _participants.has(player_slot) and _has_live_run() and run.has_method("guest_input"):
		run.guest_input(player_slot, Vector3(move.x, 0.0, move.z).limit_length(1.0), sprint, block, float(yaw), hold)


@rpc("any_peer", "call_remote", "reliable")
func _ping_request(stamp) -> void:
	# La marca es del reloj del invitado: aquí solo se devuelve, no se compara con el nuestro.
	if role != "anfitrion" or not (stamp is int and stamp >= 0):
		return
	var id := multiplayer.get_remote_sender_id()
	if _id_to_slot.has(id):
		_ping_answer.rpc_id(id, stamp)


@rpc("authority", "call_remote", "reliable")
func _ping_answer(stamp: int) -> void:
	if role == "invitado" and stamp >= 0 and absf(float(Time.get_ticks_msec() - stamp)) < 10000.0:
		_ping_value = maxi(0, Time.get_ticks_msec() - stamp)


@rpc("authority", "call_remote", "reliable")
func _ping_probe(stamp: int) -> void:
	if role == "invitado" and stamp >= 0:
		_ping_probe_answer.rpc_id(1, stamp)


@rpc("any_peer", "call_remote", "reliable")
func _ping_probe_answer(stamp) -> void:
	if role != "anfitrion" or not (stamp is int and stamp >= 0):
		return
	var id := multiplayer.get_remote_sender_id()
	if _id_to_slot.has(id):
		var player_slot: int = _id_to_slot[id]
		_ping_by_slot[player_slot] = maxi(0, Time.get_ticks_msec() - stamp)
