## Anota cuándo se traba el juego y qué estaba pasando, para poder arreglarlo.
extends Node

const PATH := "user://tirones.txt"
const LIMIT := 80  # líneas que se conservan
const SLOW_MS := 90.0

static var _mark := ""
static var _mark_at := 0

var run
var _last := 0
var _wait := 4.0  # al entrar hay tirones de carga que no cuentan


## Algo que puede costar: si justo después se traba, sale en el registro.
static func mark(what: String) -> void:
	_mark = what
	_mark_at = Time.get_ticks_msec()


static func lines() -> PackedStringArray:
	return FileAccess.get_file_as_string(PATH).split("\n", false) if FileAccess.file_exists(PATH) else PackedStringArray()


static func add(line: String, path := PATH) -> void:
	var all := FileAccess.get_file_as_string(path).split("\n", false) if FileAccess.file_exists(path) else PackedStringArray()
	all.append(line)
	if all.size() > LIMIT:
		all = all.slice(all.size() - LIMIT)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(all) + "\n")


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var gap := (now - _last) / 1000.0
	_last = now
	if get_tree().paused or not get_window().has_focus():
		_wait = maxf(_wait, 1.0)
		return
	if _wait > 0.0:
		_wait -= delta
		return
	if gap < SLOW_MS:
		return
	_wait = 1.0  # escribir el aviso no debe anotarse a sí mismo
	var role := "solo" if not run.net else ("invitado" if run.client else "anfitrión")
	var awake: int = run.fighters.filter(func(f): return not f in run.players and f.is_alive() and f.process_mode != PROCESS_MODE_DISABLED).size()
	var doing: String = _mark if Time.get_ticks_msec() - _mark_at < 600 else "nada especial"
	add("%s · %d ms · nivel %d · %s · %d enemigos activos · %s" % [
		Time.get_datetime_string_from_system(false, true), int(gap), run.level, role, awake, doing])
