## Anuncios LAN pequeños; cada datagrama se valida antes de mostrarlo.
extends RefCounted

const PORT := 24566
const GAME := "Cicatrices"
const MAX_PACKET := 1024
const EXPIRES_MS := 3500

var socket: PacketPeerUDP
var rooms := {}


func start() -> bool:
	stop()
	socket = PacketPeerUDP.new()
	if socket.bind(PORT, "0.0.0.0") != OK:
		socket = null
		return false
	socket.set_broadcast_enabled(true)
	return true


func stop() -> void:
	if socket:
		socket.close()
		socket = null
	rooms.clear()


func announce(info: Dictionary) -> void:
	if not socket:
		return
	var payload := JSON.stringify(info).to_utf8_buffer()
	if payload.size() > MAX_PACKET:
		return
	socket.set_dest_address("255.255.255.255", PORT)
	socket.put_packet(payload)


static func _valid(info) -> bool:
	if not (info is Dictionary and info.get("juego") == GAME):
		return false
	if not (info.get("version") is String and info["version"].length() <= 32):
		return false
	if not (info.get("nombre") is String and not info["nombre"].strip_edges().is_empty() and info["nombre"].length() <= 18):
		return false
	if not (info.get("puerto") is int and info["puerto"] >= 1 and info["puerto"] <= 65535):
		return false
	if not (info.get("codigo") is String and info["codigo"].length() == 4 and info["codigo"].is_valid_int()):
		return false
	return info.get("jugadores") is int and info["jugadores"] >= 1 and info["jugadores"] <= 4 \
		and info.get("maximo") is int and info["maximo"] == 4 and info.get("en_partida") is bool


func poll() -> Array:
	if socket:
		while socket.get_available_packet_count() > 0:
			var bytes := socket.get_packet()
			var sender := socket.get_packet_ip()
			if bytes.size() == 0 or bytes.size() > MAX_PACKET:
				continue
			var info = JSON.parse_string(bytes.get_string_from_utf8())
			if not _valid(info):
				continue
			if not sender.contains(".") or sender.begins_with("127."):
				continue
			info["direccion"] = sender
			rooms[sender] = {"info": info, "seen": Time.get_ticks_msec()}
	var now := Time.get_ticks_msec()
	for address in rooms.keys():
		if now - int(rooms[address]["seen"]) > EXPIRES_MS:
			rooms.erase(address)
	var out: Array = []
	for item in rooms.values():
		out.append(item["info"].duplicate(true))
	out.sort_custom(func(a, b): return a["nombre"].nocasecmp_to(b["nombre"]) < 0)
	return out
