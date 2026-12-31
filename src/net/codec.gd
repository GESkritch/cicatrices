## Códec compacto para fotos de movimiento. Usa cuantización sin dependencias de escena.
extends RefCounted

const Check = preload("res://src/net/check.gd")
const NetTables = preload("res://src/core/net_tables.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")
const MAGIC := [78, 52, 67, 4]
const MAX_PACKET := 32768


static func _string_bytes(value: String, maximum: int) -> PackedByteArray:
	var bytes := value.to_utf8_buffer()
	return bytes if bytes.size() <= maximum and bytes.size() <= 255 else PackedByteArray()


static func _put_string(out: PackedByteArray, value: String, maximum: int) -> bool:
	var bytes := _string_bytes(value, maximum)
	if bytes.is_empty() and not value.is_empty():
		return false
	out.append(bytes.size())
	out.append_array(bytes)
	return true


static func _put_u16(out: PackedByteArray, value: int) -> void:
	out.append(value & 255)
	out.append((value >> 8) & 255)


static func _put_i16(out: PackedByteArray, value: int) -> void:
	_put_u16(out, value & 65535)


static func _put_f32(out: PackedByteArray, value: float) -> void:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_float(0, value)
	out.append_array(bytes)


static func _crc16(bytes: PackedByteArray) -> int:
	var crc := 0xFFFF
	for byte in bytes:
		crc = crc ^ (int(byte) << 8)
		for _bit in 8:
			crc = ((crc << 1) ^ 0x1021) & 0xFFFF if (crc & 0x8000) != 0 else (crc << 1) & 0xFFFF
	return crc


static func _put_point(out: PackedByteArray, point: Vector3) -> bool:
	if not Check.point(point):
		return false
	for component in [point.x, point.y, point.z]:
		_put_i16(out, int(round(component * 50.0)))
	return true


## Cronómetros: en el juego pasan de cero hacia abajo o crecen sin parar; se recortan, no se rechazan.
static func _put_timer(out: PackedByteArray, value: float, scale: float) -> void:
	_put_u16(out, int(round(clampf(value, 0.0, 65535.0 / scale) * scale)))


static func _put_fighter(out: PackedByteArray, a: Array) -> bool:
	var boss := a.size() == 19
	if not Check.fighter(a, boss):
		return false
	out.append(a.size())
	if not _put_point(out, a[0]):
		return false
	var angle := wrapf(float(a[1]) + PI, 0.0, TAU)
	_put_u16(out, int(round(angle / TAU * 65535.0)))
	out.append(NetTables.STATES.find(a[2]))
	_put_timer(out, float(a[3]), 100.0)
	out.append(Weapons.ORDER.find(a[4]))
	out.append(clampi(int(a[5]), 0, 255))
	_put_u16(out, int(a[6]) & 65535)
	out.append(1 if a[7] else 0)
	_put_f32(out, float(a[8]))  # vida y vida máxima: un comandante de cuatro pasa de los 6500
	_put_f32(out, float(a[9]))
	_put_timer(out, float(a[10]), 10.0)
	_put_timer(out, float(a[11]), 100.0)
	if not _put_point(out, a[12]) or not _put_string(out, a[13], 48):
		return false
	_put_timer(out, float(a[14]), 100.0)
	if absf(float(a[15])) > 327.67:
		return false
	_put_i16(out, int(round(float(a[15]) * 100.0)))
	if not _put_string(out, a[16], 24):
		return false
	_put_u16(out, int(a[17]))
	if boss:
		out.append(NetTables.SPECIALS.find(a[18]))
	return true


static func _put_extra(out: PackedByteArray, a: Array) -> bool:
	if not Check.extra(a):
		return false
	for value in [a[0], a[7], a[8]]:
		_put_f32(out, float(value))
	var cooldowns: Dictionary = a[1]
	if cooldowns.size() > 32:
		return false
	out.append(cooldowns.size())
	for id in cooldowns:
		if not _put_string(out, id, 32):
			return false
		_put_f32(out, float(cooldowns[id]))
	out.append(a[2])
	if not _put_string(out, a[3], 24) or not _put_string(out, a[4], 32):
		return false
	var offers: Array = a[5]
	if offers.size() > 32:
		return false
	out.append(offers.size())
	for id in offers:
		if not _put_string(out, id, 32):
			return false
	if a[6] < 0 or a[6] > 1000000000:
		return false
	_put_u16(out, int(a[6]) & 65535)
	out.append((int(a[6]) >> 16) & 255)
	out.append((int(a[6]) >> 24) & 255)
	return true


## {} señala valores inválidos o campos que no caben en el formato.
static func encode(state: Dictionary) -> PackedByteArray:
	if not (state.get("t") is int or state.get("t") is float) or not is_finite(float(state["t"])):
		return PackedByteArray()
	var fighters = state.get("f")
	var extras = state.get("j")
	if not (fighters is Dictionary and fighters.size() <= 200 and extras is Dictionary and extras.size() <= 4):
		return PackedByteArray()
	var out := PackedByteArray(MAGIC)
	_put_f32(out, float(state["t"]))
	out.append(fighters.size())
	for id in fighters:
		if not (id is String and not id.is_empty() and _put_string(out, id, 32)):
			return PackedByteArray()
		if not _put_fighter(out, fighters[id]):
			return PackedByteArray()
	out.append(extras.size())
	for id in extras:
		if not (id is String and not id.is_empty() and _put_string(out, id, 8)):
			return PackedByteArray()
		if not _put_extra(out, extras[id]):
			return PackedByteArray()
	if out.size() > MAX_PACKET:
		return PackedByteArray()
	var compressed := out.compress(FileAccess.COMPRESSION_DEFLATE)
	if compressed.is_empty() or compressed.size() + 6 > MAX_PACKET:
		return PackedByteArray()
	var packet := PackedByteArray(MAGIC)
	_put_u16(packet, out.size())
	packet.append_array(compressed)
	_put_u16(packet, _crc16(compressed))
	return packet


static func _has(cursor: Dictionary, count: int) -> bool:
	if cursor["bad"] or int(cursor["i"]) + count > cursor["b"].size():
		cursor["bad"] = true
		return false
	return true


static func _get_u8(cursor: Dictionary) -> int:
	if not _has(cursor, 1):
		return 0
	var value: int = cursor["b"][cursor["i"]]
	cursor["i"] += 1
	return value


static func _get_u16(cursor: Dictionary) -> int:
	var low := _get_u8(cursor)
	var high := _get_u8(cursor)
	return low | (high << 8)


static func _get_i16(cursor: Dictionary) -> int:
	var value := _get_u16(cursor)
	return value - 65536 if value >= 32768 else value


static func _get_f32(cursor: Dictionary) -> float:
	if not _has(cursor, 4):
		return 0.0
	var value: float = cursor["b"].decode_float(cursor["i"])
	cursor["i"] += 4
	if not is_finite(value):
		cursor["bad"] = true
	return value


static func _get_string(cursor: Dictionary, maximum: int) -> String:
	var length := _get_u8(cursor)
	if length > maximum or not _has(cursor, length):
		cursor["bad"] = true
		return ""
	var bytes: PackedByteArray = cursor["b"].slice(cursor["i"], cursor["i"] + length)
	cursor["i"] += length
	return bytes.get_string_from_utf8()


static func _get_point(cursor: Dictionary) -> Vector3:
	return Vector3(float(_get_i16(cursor)) / 50.0, float(_get_i16(cursor)) / 50.0, float(_get_i16(cursor)) / 50.0)


static func _get_small_float(cursor: Dictionary, scale := 100.0) -> float:
	return float(_get_u16(cursor)) / scale


static func _get_fighter(cursor: Dictionary, boss: bool) -> Array:
	var pos := _get_point(cursor)
	var yaw := float(_get_u16(cursor)) * TAU / 65535.0 - PI
	var state_index := _get_u8(cursor)
	var state_t := _get_small_float(cursor)
	var weapon_index := _get_u8(cursor)
	var combo := _get_u8(cursor)
	var swing_id := _get_u16(cursor)
	var blocking := _get_u8(cursor)
	var hp := _get_f32(cursor)
	var hp_max := _get_f32(cursor)
	var stamina := _get_small_float(cursor, 10.0)
	var flash_t := _get_small_float(cursor)
	var dodge := _get_point(cursor)
	var react_anim := _get_string(cursor, 48)
	var react_t := _get_small_float(cursor)
	var model_y := float(_get_i16(cursor)) / 100.0
	var move_id := _get_string(cursor, 24)
	var flags := _get_u16(cursor)
	if state_index >= NetTables.STATES.size() or weapon_index >= Weapons.ORDER.size() or blocking > 1:
		cursor["bad"] = true
		return []
	var out := [pos, yaw, NetTables.STATES[state_index], state_t, Weapons.ORDER[weapon_index], combo,
		swing_id, blocking == 1, hp, hp_max, stamina, flash_t, dodge, react_anim, react_t, model_y, move_id, flags]
	if boss:
		var special_index := _get_u8(cursor)
		if special_index >= NetTables.SPECIALS.size():
			cursor["bad"] = true
			return []
		out.append(NetTables.SPECIALS[special_index])
	return out


static func _get_extra(cursor: Dictionary) -> Array:
	var fury := _get_f32(cursor)
	var shield := _get_f32(cursor)
	var furor := _get_f32(cursor)
	var count := _get_u8(cursor)
	if count > 32:
		cursor["bad"] = true
		return []
	var cooldowns := {}
	for _i in count:
		var id := _get_string(cursor, 32)
		var value := _get_f32(cursor)
		if id.is_empty() or cooldowns.has(id):
			cursor["bad"] = true
		cooldowns[id] = value
	var flasks := _get_u8(cursor)
	var ability := _get_string(cursor, 24)
	var target := _get_string(cursor, 32)
	var offer_count := _get_u8(cursor)
	if offer_count > 32:
		cursor["bad"] = true
		return []
	var offers: Array[String] = []
	for _i in offer_count:
		offers.append(_get_string(cursor, 32))
	var ash := _get_u16(cursor) | (_get_u8(cursor) << 16) | (_get_u8(cursor) << 24)
	var out := [fury, cooldowns, flasks, ability, target, offers, ash, shield, furor]
	if not Check.extra(out):
		cursor["bad"] = true
	return out


## Devuelve {} incluso ante paquetes truncados, aleatorios o con campos imposibles.
static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 14 or bytes.size() > MAX_PACKET or bytes.slice(0, 4) != PackedByteArray(MAGIC):
		return {}
	var raw_size := int(bytes[4]) | (int(bytes[5]) << 8)
	if raw_size < 10 or raw_size > MAX_PACKET:
		return {}
	var compressed := bytes.slice(6, bytes.size() - 2)
	var checksum := int(bytes[bytes.size() - 2]) | (int(bytes[bytes.size() - 1]) << 8)
	if checksum != _crc16(compressed):
		return {}
	var raw := compressed.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_size or raw.slice(0, 4) != PackedByteArray(MAGIC):
		return {}
	var cursor := {"b": raw, "i": 4, "bad": false}
	var time := _get_f32(cursor)
	var fighter_count := _get_u8(cursor)
	if fighter_count > 200:
		return {}
	var fighters := {}
	for _i in fighter_count:
		var id := _get_string(cursor, 32)
		if id.is_empty() or fighters.has(id):
			return {}
		var length := _get_u8(cursor)
		if length != 18 and length != 19:
			return {}
		var fighter := _get_fighter(cursor, length == 19)
		if cursor["bad"] or not Check.fighter(fighter, length == 19):
			return {}
		fighters[id] = fighter
	var extra_count := _get_u8(cursor)
	if extra_count > 4:
		return {}
	var extras := {}
	for _i in extra_count:
		var id := _get_string(cursor, 8)
		if id.is_empty() or extras.has(id):
			return {}
		var extra := _get_extra(cursor)
		if cursor["bad"]:
			return {}
		extras[id] = extra
	if cursor["bad"] or cursor["i"] != raw.size() or not is_finite(time):
		return {}
	return {"t": time, "f": fighters, "j": extras}
