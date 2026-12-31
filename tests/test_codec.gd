extends SceneTree

const Codec = preload("res://src/net/codec.gd")
const Invite = preload("res://src/net/invite.gd")
const Check = preload("res://src/net/check.gd")
const Net = preload("res://src/net/net.gd")
const Lobby = preload("res://src/ui/lobby.gd")

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_round_trip()
	_test_random_bytes()
	_test_event_shapes()
	_test_invite()
	await _test_lobby()
	print("codec: %d errores" % errors)
	quit(1 if errors > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		push_error(message)


func _fighter(pos: Vector3, state := "libre", boss := false) -> Array:
	var out := [pos, 1.2345, state, 0.347, "espada", 2, 424, true, 83.26, 120.0, 76.34, 0.19,
		Vector3(0.63, 0.0, -0.46), "Hit_React", 0.283, 1.23, "espada/1", 513]
	if boss:
		out.append("embestida")
	return out


func _extra() -> Array:
	return [72.5, {"onda": 3.24, "manto": 8.5}, 2, "onda", "e17", ["filo", "corazon", "$frasco"], 120045, 11.75, 4.25]


func _test_round_trip() -> void:
	var original := {"t": 42.12345, "f": {"p0": _fighter(Vector3(499.998, -12.345, 0.675)),
		"e1": _fighter(Vector3(-124.5, 0.0, 18.81), "especial", true)}, "j": {"p0": _extra()}}
	var bytes := Codec.encode(original)
	var decoded := Codec.decode(bytes)
	_check(not bytes.is_empty(), "El códec rechazó una foto válida")
	_check(bytes.slice(0, 4) == PackedByteArray([78, 52, 67, 4]), "El códec no usa la versión de formato actual")
	_check(not decoded.is_empty(), "No se pudo decodificar una foto válida")
	if decoded.is_empty():
		return
	_check(absf(decoded["t"] - original["t"]) < 0.0001, "La hora perdió demasiada precisión")
	var fighter: Array = decoded["f"]["p0"]
	_check(fighter[0].distance_to(original["f"]["p0"][0]) <= 0.02, "La posición perdió más de 2 cm")
	_check(absf(fighter[1] - original["f"]["p0"][1]) < 0.001, "La rotación perdió demasiada precisión")
	_check(fighter[2] == "libre" and fighter[4] == "espada" and fighter[7], "El estado del jugador cambió")
	_check(absf(fighter[8] - 83.26) <= 0.051 and fighter[6] == 424, "La vida o el golpe cambió")
	_check(decoded["f"]["e1"].size() == 19 and decoded["f"]["e1"][18] == "embestida", "No conservó el movimiento del jefe")
	_check(fighter[16] == "espada/1" and fighter[17] == 513, "No conservó el movimiento ni las banderas")
	_check(decoded["j"]["p0"][3] == "onda" and decoded["j"]["p0"][6] == 120045, "No conservó los datos extra del jugador")
	_check(Check.fighter(fighter, false), "La foto decodificada no pasa la validación")
	_check(Check.extra(decoded["j"]["p0"]), "La oferta del mercader no pasa la validación")
	var invalid_move := _fighter(Vector3.ZERO)
	invalid_move[16] = "no-es-un-movimiento"
	_check(not Check.fighter(invalid_move, false), "Aceptó un movimiento inexistente")
	_check(Codec.decode(bytes.slice(0, bytes.size() - 1)).is_empty(), "Aceptó una foto truncada")

	var many := {"t": 8.0, "f": {}, "j": {}}
	for index in 20:
		var id := "p%d" % index if index < 4 else "e%02d" % index
		many["f"][id] = _fighter(Vector3(index * 2.4, 0.0, -index * 1.7), "ataque" if index % 2 else "libre", index == 19)
	for index in 4:
		many["j"]["p%d" % index] = _extra()
	var packed := Codec.encode(many)
	_check(not packed.is_empty() and packed.size() * 3 <= var_to_bytes(many).size(),
		"La foto típica no ocupa tres veces menos que var_to_bytes (%d frente a %d)" % [packed.size(), var_to_bytes(many).size()])


func _test_random_bytes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 815920
	for _i in 80:
		var bytes := PackedByteArray()
		var count := rng.randi_range(0, 160)
		for _j in count:
			bytes.append(rng.randi_range(0, 255))
		_check(Codec.decode(bytes).is_empty(), "El códec aceptó bytes aleatorios")
	_check(Codec.decode(PackedByteArray([78, 52, 67, 1, 255, 255, 255, 255, 255, 255])).is_empty(), "Aceptó una foto dañada")


func _test_event_shapes() -> void:
	var valid := [
		["saeta", [Vector3.ZERO, Vector3.FORWARD, true, "flecha"]],
		["rayo", [Vector3.ZERO, Vector3.FORWARD, Color.RED]],
		["charco", [Vector3.ZERO, 2.0, 4.0, "veneno", 1]],
		["rejas_reto", [Vector2i(3, 4), true]],
		["fin", [true, "fin", {"p0": 12}, {"p0": {"bajas": 3}}]]
	]
	for event in valid:
		_check(Check.event(event[0], event[1]), "Rechazó el aviso válido " + event[0])
	_check(not Check.event("saeta", [Vector3.ZERO, Vector3.FORWARD, true, "otro"]), "Aceptó un proyectil desconocido")
	_check(not Check.event("charco", [Vector3.ZERO, 2.0, 4.0, "veneno", 2]), "Aceptó un equipo inválido en charco")
	_check(not Check.event("fin", [true, "fin", {}, {"p0": {"contador": INF}}]), "Aceptó estadísticas no finitas")


func _test_invite() -> void:
	var encoded := Invite.encode(["10.1.2.3", "100.64.8.9", "26.4.5.6"], "0429", 24601)
	var decoded := Invite.decode(encoded)
	_check(not encoded.is_empty(), "No se pudo crear la invitación")
	_check(decoded.get("direcciones", []) == ["10.1.2.3", "100.64.8.9", "26.4.5.6"] and decoded.get("codigo") == "0429" \
			and decoded.get("puerto") == 24601, "La invitación no volvió con los mismos datos")
	_check(Invite.decode("Únete: " + encoded.to_lower().replace("-", " - ")).get("codigo") == "0429", "No toleró minúsculas, texto y espacios")
	if encoded.length() > 8:
		var changed := encoded
		var at := changed.find("-") + 1
		var replacement := "3" if changed[at] != "3" else "4"
		changed = changed.substr(0, at) + replacement + changed.substr(at + 1)
		_check(Invite.decode(changed).is_empty(), "No detectó una invitación mal escrita")
	_check(Invite.decode("CZ-AAAA").is_empty(), "Aceptó una invitación incompleta")
	var short := Invite.encode(["181.43.200.7", "192.168.1.5"], "9871")
	_check(short.length() == 13, "El código corto no mide 13: %s" % short)
	for text in [short, short.to_lower(), short.replace("-", ""), "entra: " + short + " dale"]:
		var got := Invite.decode(text)
		_check(got.get("direcciones") == ["181.43.200.7"] and got.get("codigo") == "9871", "No leyó el código corto: " + text)
	var wrong := ("3" if short[0] == "2" else "2") + short.substr(1)
	_check(Invite.decode(wrong).get("direcciones") != ["181.43.200.7"], "No notó un código corto mal escrito")
	_check(Invite.decode("hola, te mando el juego").is_empty(), "Tomó un texto cualquiera por código")
	var Punch = load("res://src/net/punch.gd")
	var key: String = Punch.new_key()
	for text in [Punch.pretty(key), Punch.pretty(key).to_lower(), key, "entra " + Punch.pretty(key) + " ya"]:
		_check(Invite.decode(text).get("sala") == key, "No leyó el código de sala: " + text)
	var bad := key.left(7) + ("3" if key[7] == "2" else "2")
	_check(not Invite.decode(bad).has("sala"), "Aceptó un código de sala mal escrito")


func _test_lobby() -> void:
	var net := Net.new()
	root.add_child(net)
	var lobby := Lobby.new()
	lobby.net = net
	lobby.can_resume = true
	root.add_child(lobby)
	await process_frame
	_check(lobby.page == "inicio", "La pantalla inicial del lobby no se armó")
	lobby.show_join()
	_check(lobby.page == "unirme", "La pantalla de búsqueda no se armó")
	lobby.net.role = "anfitrion"
	lobby.net.hero = {"nombre": "Viajero"}
	lobby.net.code = "1234"
	lobby.show_host()
	_check(lobby.page == "anfitrion", "La pantalla de anfitrión no se armó")
	lobby.net.role = "invitado"
	lobby.show_wait()
	_check(lobby.page == "espera", "La espera del invitado no se armó")
	net.close()
	lobby.queue_free()
	net.queue_free()
	await process_frame
