## Ajustes del jugador (sonido, control, dificultad). Se guardan en el PC.
extends RefCounted

const PATH := "user://ajustes.cfg"
const DIFFICULTY := {"fácil": [0.75, 0.65], "normal": [1.0, 1.0], "difícil": [1.25, 1.35]}  # [vida, daño enemigo]

static var values := {
	"musica": true, "vol_musica": 7, "vol_efectos": 8, "sensibilidad": 5,
	"pantalla_completa": false, "temblor": true, "dificultad": "normal", "calidad": "alta", "estilo": "sombrío", "pistas_vistas": "",
}
static var loaded := false


static func load_file() -> void:
	if loaded:
		return
	loaded = true
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for key in values:
		var value = config.get_value("ajustes", key, values[key])
		if typeof(value) == typeof(values[key]):
			values[key] = value
	if not DIFFICULTY.has(values["dificultad"]):
		values["dificultad"] = "normal"


static func put(key: String, value) -> void:
	values[key] = value
	var config := ConfigFile.new()
	for k in values:
		config.set_value("ajustes", k, values[k])
	config.save(PATH)


static func get_value(key: String):
	load_file()
	return values[key]


## Decibelios para un volumen de 0 a 10.
static func db(key: String, base: float) -> float:
	var level: int = get_value(key)
	return -80.0 if level <= 0 else base + linear_to_db(level / 8.0)


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if get_value("pantalla_completa") else DisplayServer.WINDOW_MODE_WINDOWED)
