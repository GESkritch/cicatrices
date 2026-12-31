extends RefCounted

const Settings = preload("res://src/core/settings.gd")

const ACTIONS := [
	["adelante", "Avanzar", KEY_W, 0],
	["atras", "Retroceder", KEY_S, 0],
	["izquierda", "Moverse a la izquierda", KEY_A, 0],
	["derecha", "Moverse a la derecha", KEY_D, 0],
	["correr", "Correr", KEY_SHIFT, 0],
	["esquivar", "Esquivar", KEY_SPACE, 0],
	["atacar", "Atacar", -MOUSE_BUTTON_LEFT, KEY_J],
	["fuerte", "Golpe fuerte", KEY_V, KEY_L],
	["bloquear", "Bloquear", -MOUSE_BUTTON_RIGHT, KEY_K],
	["fijar", "Fijar enemigo", KEY_TAB, -MOUSE_BUTTON_MIDDLE],
	["hab1", "Habilidad 1", KEY_Q, -MOUSE_BUTTON_XBUTTON1],
	["hab2", "Habilidad 2", KEY_E, -MOUSE_BUTTON_XBUTTON2],
	["hab3", "Habilidad 3", KEY_R, 0],
	["hab4", "Habilidad 4", KEY_F, 0],
	["frasco", "Frasco de cura", KEY_C, KEY_H],
	["usar", "Usar", KEY_G, 0],
	["arma1", "Arma 1", KEY_1, 0],
	["arma2", "Arma 2", KEY_2, 0],
	["arma3", "Arma 3", KEY_3, 0],
	["mejora1", "Elegir mejora 1", KEY_4, 0],
	["mejora2", "Elegir mejora 2", KEY_5, 0],
	["mejora3", "Elegir mejora 3", KEY_6, 0],
]

static var bindings: Dictionary = {}
static var loaded := false


static func _ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	bindings.clear()
	for action in ACTIONS:
		bindings[action[0]] = [action[2], action[3]]
	var saved_controls: String = str(Settings.get_value("controles"))
	if saved_controls.is_empty():
		return
	var parsed = JSON.parse_string(saved_controls)
	if not parsed is Dictionary:
		return
	for action in ACTIONS:
		var id: String = action[0]
		var saved = parsed.get(id)
		if saved is Array and saved.size() == 2:
			for slot in 2:
				if saved[slot] is int and (int(saved[slot]) > 0 or int(saved[slot]) < 0):
					bindings[id][slot] = int(saved[slot])


static func _save() -> void:
	Settings.put("controles", JSON.stringify(bindings))


static func _code_matches(event: InputEvent, code: int) -> bool:
	if code > 0 and event is InputEventKey:
		return event.physical_keycode == code
	if code < 0 and event is InputEventMouseButton:
		return event.button_index == -code
	return false


static func matches(event: InputEvent, id: String) -> bool:
	_ensure_loaded()
	if not bindings.has(id):
		return false
	if event is InputEventKey and (not event.pressed or event.echo):
		return false
	if event is InputEventMouseButton and not event.pressed:
		return false
	for code in bindings[id]:
		if _code_matches(event, code):
			return true
	return false


static func held(id: String) -> bool:
	_ensure_loaded()
	if not bindings.has(id):
		return false
	for code in bindings[id]:
		if code > 0 and Input.is_physical_key_pressed(code):
			return true
		if code < 0 and Input.is_mouse_button_pressed(-code):
			return true
	return false


static func label(id: String) -> String:
	_ensure_loaded()
	if not bindings.has(id):
		return ""
	return label_code(int(bindings[id][0]))


static func label_code(code: int) -> String:
	if code < 0:
		return {
			MOUSE_BUTTON_LEFT: "Clic izq.",
			MOUSE_BUTTON_RIGHT: "Clic der.",
			MOUSE_BUTTON_MIDDLE: "Clic central",
			MOUSE_BUTTON_XBUTTON1: "Lateral 1",
			MOUSE_BUTTON_XBUTTON2: "Lateral 2",
		}.get(-code, "Ratón")
	match code:
		KEY_SPACE:
			return "Espacio"
		KEY_SHIFT:
			return "Shift"
		KEY_TAB:
			return "Tab"
		KEY_ESCAPE:
			return "Esc"
		_:
			return OS.get_keycode_string(code).to_upper() if code > 0 else "—"


static func set_binding(id: String, code: int) -> void:
	_ensure_loaded()
	if not bindings.has(id) or code == 0:
		return
	var old: int = bindings[id][0]
	for other in bindings:
		if other == id:
			continue
		for slot in 2:
			if bindings[other][slot] == code:
				bindings[other][slot] = old
	bindings[id][0] = code
	_save()


static func reset() -> void:
	bindings.clear()
	for action in ACTIONS:
		bindings[action[0]] = [action[2], action[3]]
	loaded = true
	_save()
