## Juntar a dos equipos de redes distintas sin tocar el router: cada uno averigua su dirección
## (STUN), se la pasan por dos servicios públicos de mensajes (MQTT) y abren el camino a la vez.
## La partida va siempre directa; por los servicios solo pasan las direcciones, cifradas.
extends RefCounted

const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478], ["stun1.l.google.com", 19302]]
const BROKERS := ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt"]

var _topic := ""
var _key := PackedByteArray()
var _mine := ""  # el tema que se escucha
var _links: Array = []  # {ws, ready, sent, buffer, ping}
var _inbox: Array = []
var _seen := {}
var _outbox: Array = []  # [tema, texto] pendientes de que conecte algún servicio


static func new_key() -> String:
	var random := Crypto.new().generate_random_bytes(7)
	var key := ""
	for byte in random:
		key += ALPHABET[int(byte) % ALPHABET.length()]
	return key + _check_char(key)


static func _check_char(key: String) -> String:
	var sum := 0
	for i in key.length():
		sum += ALPHABET.find(key[i]) * (i + 1)
	return ALPHABET[sum % ALPHABET.length()]


static func valid_key(key: String) -> bool:
	if key.length() != 8:
		return false
	for character in key:
		if ALPHABET.find(character) < 0:
			return false
	return key[7] == _check_char(key.left(7))


static func pretty(key: String) -> String:
	return "%s-%s" % [key.left(4), key.substr(4)]


static func valid_endpoint(value) -> bool:
	if not (value is Array and value.size() == 2 and value[0] is String and (value[1] is float or value[1] is int)):
		return false
	var parts: PackedStringArray = value[0].split(".")
	if parts.size() != 4 or not value[0].is_valid_ip_address():
		return false
	return int(parts[0]) > 0 and int(parts[0]) < 224 and int(value[1]) > 0 and int(value[1]) <= 65535


## Dirección pública vista desde el puerto dado; [] si no hay respuesta. Tarda como mucho ~1 s.
static func public_endpoint(local_port: int) -> Array:
	var udp := PacketPeerUDP.new()
	if udp.bind(local_port, "0.0.0.0") != OK:
		return []
	var id := Crypto.new().generate_random_bytes(12)
	for server in STUN:
		var ip := IP.resolve_hostname(server[0], IP.TYPE_IPV4)
		if ip.is_empty():
			continue
		udp.set_dest_address(ip, server[1])
		udp.put_packet(stun_request(id))
	var limit := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < limit:
		while udp.get_available_packet_count() > 0:
			var found := _read_stun(udp.get_packet(), id)
			if not found.is_empty():
				udp.close()
				return found
		OS.delay_msec(10)
	udp.close()
	return []


static func stun_request(id: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	out.append_array(id)
	return out


static func _read_stun(packet: PackedByteArray, id: PackedByteArray) -> Array:
	if packet.size() < 20 or packet.slice(8, 20) != id:
		return []
	var i := 20
	while i + 4 <= packet.size():
		var type := (packet[i] << 8) | packet[i + 1]
		var length := (packet[i + 2] << 8) | packet[i + 3]
		if type == 0x20 and length >= 8 and i + 12 <= packet.size() and packet[i + 5] == 1:
			var port := ((packet[i + 6] << 8) | packet[i + 7]) ^ 0x2112
			return ["%d.%d.%d.%d" % [packet[i + 8] ^ 0x21, packet[i + 9] ^ 0x12, packet[i + 10] ^ 0xA4, packet[i + 11] ^ 0x42], port]
		i += 4 + length + (4 - length % 4) % 4
	return []


## side: "h" (anfitrión) o el identificador del invitado.
func open(room_key: String, side: String) -> void:
	var digest := ("cicatrices:" + room_key).sha256_buffer()
	for _i in 5000:  # lento a propósito: que cueste adivinar salas
		digest = _sha(digest)
	_key = digest
	_topic = "cicatrices/" + _sha(digest).hex_encode().left(32)
	_mine = _topic + "/" + side
	for url in BROKERS:
		var ws := WebSocketPeer.new()
		ws.supported_protocols = PackedStringArray(["mqtt"])
		if ws.connect_to_url(url) == OK:
			_links.append({"ws": ws, "sent": false, "ready": false, "buffer": PackedByteArray(), "ping": 0.0})


func close() -> void:
	for link in _links:
		link["ws"].close()
	_links.clear()
	_outbox.clear()
	_inbox.clear()


func send(side: String, message: Dictionary) -> void:
	var sealed := _seal(message)
	var topic := _topic + "/" + side
	var sent := false
	for link in _links:
		if link["ready"]:
			_publish(link["ws"], topic, sealed)
			sent = true
	if not sent and _outbox.size() < 16:
		_outbox.append([topic, sealed])


## Mensajes recibidos desde la última vez.
func poll(delta: float) -> Array:
	for link in _links:
		var ws: WebSocketPeer = link["ws"]
		ws.poll()
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			link["ready"] = false
			continue
		if not link["sent"]:
			link["sent"] = true
			var id := "cz" + Crypto.new().generate_random_bytes(9).hex_encode()
			var body := _text("MQTT")
			body.append_array(PackedByteArray([4, 2, 0, 60]))
			body.append_array(_text(id))
			_packet(ws, 0x10, body)
		while ws.get_available_packet_count() > 0:
			link["buffer"].append_array(ws.get_packet())
		_parse(link)
		link["ping"] += delta
		if link["ping"] > 25.0:
			link["ping"] = 0.0
			_packet(ws, 0xC0, PackedByteArray())
	var out := _inbox
	_inbox = []
	return out


func _parse(link: Dictionary) -> void:
	while true:
		var buffer: PackedByteArray = link["buffer"]
		var length := 0
		var i := 1
		var factor := 1
		while true:
			if i >= buffer.size() or i > 4:
				if i > 4:
					link["buffer"] = PackedByteArray()
				return
			length += (buffer[i] & 127) * factor
			factor *= 128
			i += 1
			if not buffer[i - 1] & 128:
				break
		if length > 20000:
			link["ws"].close()
			link["buffer"] = PackedByteArray()
			return
		if buffer.size() < i + length:
			return
		var kind := buffer[0] >> 4
		var body := buffer.slice(i, i + length)
		link["buffer"] = buffer.slice(i + length)
		if kind == 2 and body.size() >= 2 and body[1] == 0:  # conectado: a escuchar
			var subscribe := PackedByteArray([0, 1])
			subscribe.append_array(_text(_mine))
			subscribe.append(0)
			_packet(link["ws"], 0x82, subscribe)
		elif kind == 9:
			link["ready"] = true
			for pending in _outbox:
				_publish(link["ws"], pending[0], pending[1])
			_outbox.clear()
		elif kind == 3 and body.size() > 2:
			var skip := 2 + ((body[0] << 8) | body[1])
			if skip < body.size():
				_receive(body.slice(skip).get_string_from_ascii())


func _receive(sealed: String) -> void:
	if _seen.has(sealed) or _seen.size() > 2000:  # llega repetido, uno por servicio
		return
	_seen[sealed] = true
	var raw := Marshalls.base64_to_raw(sealed)
	if raw.size() < 64 or raw.size() > 4096 or raw.size() % 16 != 0:
		return
	var crypto := Crypto.new()
	var signed := raw.slice(0, raw.size() - 32)  # firma: nadie por el camino puede cambiarlo
	if not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256, _key, signed), raw.slice(raw.size() - 32)):
		return
	raw = signed
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key, raw.slice(0, 16))
	var plain := aes.update(raw.slice(16))
	aes.finish()
	var pad := plain[plain.size() - 1]
	if pad < 1 or pad > 16:
		return
	var json := JSON.new()
	if json.parse(plain.slice(0, plain.size() - pad).get_string_from_utf8()) == OK and json.data is Dictionary:
		_inbox.append(json.data)


func _seal(message: Dictionary) -> String:
	var plain := JSON.stringify(message).to_utf8_buffer()
	var pad := 16 - plain.size() % 16
	for _i in pad:
		plain.append(pad)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key, iv)
	var out := iv.duplicate()
	out.append_array(aes.update(plain))
	aes.finish()
	out.append_array(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key, out))
	return Marshalls.raw_to_base64(out)


static func _sha(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()


static func _text(value: String) -> PackedByteArray:
	var bytes := value.to_utf8_buffer()
	var out := PackedByteArray([bytes.size() >> 8, bytes.size() & 255])
	out.append_array(bytes)
	return out


static func _packet(ws: WebSocketPeer, header: int, body: PackedByteArray) -> void:
	var out := PackedByteArray([header])
	var length := body.size()
	while true:
		var byte := length % 128
		length /= 128
		out.append(byte | 128 if length > 0 else byte)
		if length == 0:
			break
	out.append_array(body)
	ws.send(out)


func _publish(ws: WebSocketPeer, topic: String, sealed: String) -> void:
	var body := _text(topic)
	body.append_array(sealed.to_ascii_buffer())
	_packet(ws, 0x30, body)
