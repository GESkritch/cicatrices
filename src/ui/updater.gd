## Busca versiones nuevas en el repositorio (privado) y reemplaza el .exe.
## Usa el programa "gh" con la sesión de GitHub del PC: el juego no guarda ninguna clave.
extends Node

const REPO := "GESkritch/cicatrices"
const PAGE := "https://github.com/GESkritch/cicatrices/releases/latest"
const ASSET := "Cicatrices.exe"

signal changed

var state := "buscando"  # buscando, al_dia, hay_nueva, sin_acceso, descargando, fallo
var latest := ""
var exe := OS.get_executable_path()
## Desde el editor no hay .exe que reemplazar. Las pruebas cambian estas tres.
var can_replace := OS.has_feature("template")
var restart := true

var pid := 0
var pipe: FileAccess
var deadline := 0
var then: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		state = "al_dia"
		return
	if can_replace:
		# Si estamos aquí, la versión nueva arrancó bien: ya sobra la anterior.
		DirAccess.remove_absolute(exe + ".anterior")
	check()


static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


## "1.10" es más nueva que "1.9".
static func is_newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in maxi(x.size(), y.size()):
		var m := int(x[i]) if i < x.size() else 0
		var n := int(y[i]) if i < y.size() else 0
		if m != n:
			return m > n
	return false


func check() -> void:
	_run("buscando", ["release", "view", "--repo", REPO, "--json", "tagName", "--jq", ".tagName"], 20, _finish_check)


func download() -> void:
	if not can_replace:
		OS.shell_open(PAGE)
		return
	DirAccess.make_dir_recursive_absolute(_folder())
	_run("descargando", ["release", "download", latest, "--repo", REPO, "--pattern", ASSET,
		"--dir", _folder(), "--clobber"], 600, _finish_download)


func text() -> String:
	var v := "Versión %s" % current()
	match state:
		"buscando":
			return v + " · buscando actualizaciones..."
		"al_dia":
			return v + " · al día"
		"hay_nueva":
			return v + " · hay una nueva: " + latest
		"descargando":
			return v + " · descargando %s, espera..." % latest
		"fallo":
			return v + " · no se pudo actualizar"
	return v + " · no se pudo comprobar"


func _folder() -> String:
	return exe.get_base_dir().path_join(".actualizacion")


## Lanza "gh" sin bloquear el juego y avisa a `callback` cuando termina (o se pasa de tiempo).
func _run(new_state: String, args: Array, seconds: int, callback: Callable) -> void:
	if pid > 0:
		return
	state = new_state
	var process := OS.execute_with_pipe("gh", PackedStringArray(args), false)
	if process.is_empty():
		callback.call(-1)
		return
	pid = process["pid"]
	pipe = process["stdio"]
	then = callback
	deadline = Time.get_ticks_msec() + seconds * 1000
	changed.emit()


func _process(_delta: float) -> void:
	if pid <= 0:
		return
	var code := -1
	if OS.is_process_running(pid):
		if Time.get_ticks_msec() < deadline:
			return
		OS.kill(pid)
	else:
		code = OS.get_process_exit_code(pid)
	pid = 0
	then.call(code)


func _finish_check(code: int) -> void:
	var tag := pipe.get_line().strip_edges() if code == 0 else ""
	if not tag.begins_with("v"):
		state = "sin_acceso"
	else:
		latest = tag
		state = "hay_nueva" if is_newer(tag, current()) else "al_dia"
	changed.emit()


## Cambia de nombre el .exe actual (Windows lo permite aunque esté abierto) y pone el nuevo.
## La copia anterior se conserva hasta que la versión nueva arranque.
func _finish_download(code: int) -> void:
	var fresh := _folder().path_join(ASSET)
	var old := exe + ".anterior"
	var ok := code == 0 and _looks_like_program(fresh) and DirAccess.rename_absolute(exe, old) == OK
	if ok:
		ok = DirAccess.rename_absolute(fresh, exe) == OK
		if ok and restart:
			ok = OS.create_process(exe, []) > 0
			if ok:
				get_tree().quit()
		if not ok:  # dejar como estaba
			DirAccess.remove_absolute(exe)
			DirAccess.rename_absolute(old, exe)
	DirAccess.remove_absolute(fresh)
	DirAccess.remove_absolute(_folder())
	state = "al_dia" if ok else "fallo"
	changed.emit()


func _looks_like_program(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() > 10_000_000 and file.get_buffer(2).get_string_from_ascii() == "MZ"


func _exit_tree() -> void:
	if pid > 0:
		OS.kill(pid)
