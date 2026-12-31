## Invitación corta con direcciones IPv4, puerto, código y suma de control.
extends RefCounted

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


static func decode(text: String) -> Dictionary:
	if not text is String or text.length() > 1000:
		return {}
	var upper := text.to_upper()
	var seek := 0
	while true:
		var prefix := upper.find("CZ", seek)
		if prefix < 0:
			return {}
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
