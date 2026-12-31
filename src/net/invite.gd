## Invitación corta con direcciones IPv4, puerto, código y suma de control.
extends RefCounted

const Punch = preload("res://src/net/punch.gd")
const DEFAULT_PORT := 24565
const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"


static func _octets(address: String) -> Array:
	var parts := address.split(".")
	if parts.size() != 4:
		return []
	var out: Array[int] = []
	for part in parts:
		if part.is_empty() or not part.is_valid_int():
			return []
		var value := int(part)
		if value < 0 or value > 255 or str(value) != part:
			return []
		out.append(value)
	return out


static func _crc16(bytes: PackedByteArray) -> int:
	var crc := 0xFFFF
	for byte in bytes:
		crc = crc ^ (int(byte) << 8)
		for _bit in 8:
			crc = ((crc << 1) ^ 0x1021) & 0xFFFF if (crc & 0x8000) != 0 else (crc << 1) & 0xFFFF
	return crc


static func _base32(bytes: PackedByteArray) -> String:
	var out := ""
	var buffer := 0
	var bits := 0
	for byte in bytes:
		buffer = (buffer << 8) | int(byte)
		bits += 8
		while bits >= 5:
			bits -= 5
			out += ALPHABET.substr((buffer >> bits) & 31, 1)
	return out


static func _unbase32(text: String) -> PackedByteArray:
	if text.length() != 32:
		return PackedByteArray()
	var out := PackedByteArray()
	var buffer := 0
	var bits := 0
	for character in text:
		var value := ALPHABET.find(character)
		if value < 0:
			return PackedByteArray()
		buffer = (buffer << 5) | value
		bits += 5
		if bits >= 8:
			bits -= 8
			out.append((buffer >> bits) & 255)
	return out if out.size() == 20 and bits == 0 else PackedByteArray()


## Código corto (XXXX-XXXX-XXX): una sola dirección, la primera de la lista, y el puerto de siempre.
static func _short(octets: Array, code: int) -> String:
	var value := 0
	for octet in octets:
		value = (value << 8) | int(octet)
	value = (value << 14) | code
	var bytes := PackedByteArray()
	for i in 6:
		bytes.append((value >> (40 - i * 8)) & 255)
	var number := (value << 8) | (_crc16(bytes) & 255)
	var out := ""
	for _i in 11:
		out = ALPHABET.substr(number % ALPHABET.length(), 1) + out
		number /= ALPHABET.length()
	return "%s-%s-%s" % [out.substr(0, 4), out.substr(4, 4), out.substr(8, 3)]


static func _decode_short(text: String) -> Dictionary:
	var pattern := RegEx.new()
	var c := "[%s]" % ALPHABET
	pattern.compile("(?<![A-Z0-9])(%s{4})-(%s{4})-(%s{3})(?![A-Z0-9])" % [c, c, c])
	var candidates: Array = pattern.search_all(text).map(func(m): return m.get_string(1) + m.get_string(2) + m.get_string(3))
	candidates.append(text.replace("-", "").replace(" ", "").strip_edges())  # escrito a mano, sin guiones
	for symbols in candidates:
		if symbols.length() != 11:
			continue
		var number := 0
		var bad := false
		for character in symbols:
			var digit := ALPHABET.find(character)
			bad = bad or digit < 0
			number = number * ALPHABET.length() + digit
		if bad or number >= (1 << 54):
			continue
		var value := number >> 8
		var bytes := PackedByteArray()
		for i in 6:
			bytes.append((value >> (40 - i * 8)) & 255)
		var code := value & 0x3FFF
		var first := (value >> 38) & 255
		if (_crc16(bytes) & 255) != (number & 255) or code > 9999 or first == 0 or first >= 224:
			continue
		var address := "%d.%d.%d.%d" % [first, (value >> 30) & 255, (value >> 22) & 255, (value >> 14) & 255]
		return {"direcciones": [address], "codigo": "%04d" % code, "puerto": DEFAULT_PORT}
	return {}


static func encode(addresses: Array, code: String, port := DEFAULT_PORT) -> String:
	if not (code.length() == 4 and code.is_valid_int() and port is int and port >= 1 and port <= 65535):
		return ""
	var valid: Array = []
	for address in addresses:
		if not address is String:
			continue
		var octets := _octets(address)
		if octets.size() != 4 or address in valid or octets[0] == 0 or octets[0] >= 224:
			continue
		valid.append(address)
		if valid.size() == 3:
			break
	if valid.is_empty():
		return ""
	if port == DEFAULT_PORT:
		return _short(_octets(valid[0]), int(code))
	var bytes := PackedByteArray([1, valid.size()])
	for i in 3:
		var octets: Array = _octets(valid[i]) if i < valid.size() else [0, 0, 0, 0]
		for octet in octets:
			bytes.append(octet)
	bytes.append((port >> 8) & 255)
	bytes.append(port & 255)
	var numeric_code := int(code)
	bytes.append((numeric_code >> 8) & 255)
	bytes.append(numeric_code & 255)
	var checksum := _crc16(bytes)
	bytes.append((checksum >> 8) & 255)
	bytes.append(checksum & 255)
	var symbols := _base32(bytes)
	var groups: Array[String] = []
	for start in range(0, 30, 5):
		groups.append(symbols.substr(start, 5))
	groups.append(symbols.substr(30, 2))
	return "CZ-" + "-".join(groups)


static func _decode_room(text: String) -> Dictionary:
	var pattern := RegEx.new()
	var c := "[%s]" % ALPHABET
	pattern.compile("(?<![A-Z0-9-])(%s{4})-(%s{4})(?![A-Z0-9-])" % [c, c])
	var candidates: Array = pattern.search_all(text).map(func(m): return m.get_string(1) + m.get_string(2))
	candidates.append(text.replace("-", "").replace(" ", "").strip_edges())
	for key in candidates:
		if Punch.valid_key(key):
			return {"sala": key, "direcciones": [], "codigo": "", "puerto": DEFAULT_PORT}
	return {}


static func decode(text: String) -> Dictionary:
	if not text is String or text.length() > 1000:
		return {}
	var upper := text.to_upper()
	var room := _decode_room(upper)
	if not room.is_empty():
		return room
	var seek := 0
	while true:
		var prefix := upper.find("CZ", seek)
		if prefix < 0:
			return _decode_short(upper)
		var index := prefix + 2
		while index < upper.length() and (upper[index] == "-" or upper[index] == " " or upper[index] == "\n" or upper[index] == "\t"):
			index += 1
		var symbols := ""
		while index < upper.length() and symbols.length() < 32:
			var character := upper[index]
			if character == "-" or character == " " or character == "\n" or character == "\t":
				index += 1
				continue
			if ALPHABET.find(character) < 0:
				break
			symbols += character
			index += 1
		if symbols.length() == 32:
			var bytes := _unbase32(symbols)
			if bytes.size() == 20 and bytes[0] == 1 and bytes[1] >= 1 and bytes[1] <= 3:
				var received := (int(bytes[18]) << 8) | int(bytes[19])
				if received == _crc16(bytes.slice(0, 18)):
					var addresses: Array[String] = []
					for i in int(bytes[1]):
						var offset := 2 + i * 4
						var address := "%d.%d.%d.%d" % [bytes[offset], bytes[offset + 1], bytes[offset + 2], bytes[offset + 3]]
						if _octets(address).size() != 4:
							return {}
						addresses.append(address)
					var port := (int(bytes[14]) << 8) | int(bytes[15])
					var code := "%04d" % ((int(bytes[16]) << 8) | int(bytes[17]))
					if port > 0 and int(code) <= 9999:
						return {"direcciones": addresses, "codigo": code, "puerto": port}
		seek = prefix + 2
	return {}
