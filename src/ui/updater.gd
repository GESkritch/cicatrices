## Busca versiones nuevas en GitHub y, solo si la persona lo pide, reemplaza el .exe.
extends Node

const API := "https://api.github.com/repos/GESkritch/cicatrices/releases/latest"
const PAGE := "https://github.com/GESkritch/cicatrices/releases/latest"
const ASSET := "Cicatrices.exe"

signal changed

var state := "sin_comprobar"  # sin_comprobar, buscando, al_dia, hay_nueva, sin_conexion, descargando, fallo
var latest := ""
var notes := ""
var url := ""
var size := 0
var exe := OS.get_executable_path()
## Desde el editor no hay .exe que reemplazar. Las pruebas cambian estas dos.
var can_replace := OS.has_feature("template")
var restart := true

var request: HTTPRequest
## Proceso de la versión nueva mientras se comprueba que arranca.
var child := 0
var deadline := 0
var wait_seconds := 40.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	if can_replace and FileAccess.file_exists(exe + ".anterior"):
		# Aviso a la versión anterior de que esta arrancó bien.
		FileAccess.open(exe + ".arrancado", FileAccess.WRITE)
	if can_replace:
		# Si estamos aquí, la versión nueva arrancó bien: ya sobra la anterior.
		clean_old()
	check()


## La versión anterior puede seguir cerrándose y Windows no deja borrar un .exe abierto:
## se reintenta cada segundo hasta que se deje.
func clean_old(tries := 60) -> void:
	var old := exe + ".anterior"
	if FileAccess.file_exists(old) and DirAccess.remove_absolute(old) != OK and tries > 0:
		get_tree().create_timer(1.0).timeout.connect(clean_old.bind(tries - 1))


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


func _start(file: String, timeout: float, address: String, done: Callable) -> bool:
	if request:
		return false
	request = HTTPRequest.new()
	request.timeout = timeout
	request.download_file = file
	add_child(request)
	request.request_completed.connect(done)
	if request.request(address, ["User-Agent: Cicatrices", "Accept: application/vnd.github+json"]) != OK:
		_drop()
		return false
	return true


func _drop() -> void:
	if request:
		request.queue_free()
		request = null


func check() -> void:
	if _start("", 8.0, API, _checked):
		state = "buscando"
		changed.emit()
	elif not request:
		state = "sin_conexion"
		changed.emit()


func _checked(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop()
	state = "sin_conexion"
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		read_release(JSON.parse_string(body.get_string_from_utf8()))
	changed.emit()


## Separado para poder probarlo sin internet.
func read_release(data) -> void:
	state = "sin_conexion"
	if not data is Dictionary or not str(data.get("tag_name", "")).begins_with("v"):
		return
	latest = data["tag_name"]
	notes = str(data.get("body", "")).replace("\r", "")
	url = ""
	for asset in data.get("assets", []):
		if asset.get("name", "") == ASSET:
			url = str(asset.get("browser_download_url", ""))
			size = int(asset.get("size", 0))
	state = "hay_nueva" if url != "" and is_newer(latest, current()) else "al_dia"


func download() -> void:
	if not can_replace:
		OS.shell_open(PAGE)
		return
	DirAccess.make_dir_recursive_absolute(_folder())
	if _start(_folder().path_join(ASSET), 0.0, url, _downloaded):
		state = "descargando"
		changed.emit()


## Fracción descargada, de 0 a 1.
func progress() -> float:
	if not request or size <= 0:
		return 0.0
	return clampf(float(request.get_downloaded_bytes()) / size, 0.0, 1.0)


func _folder() -> String:
	return exe.get_base_dir().path_join(".actualizacion")


## Cambia de nombre el .exe actual (Windows lo permite aunque esté abierto) y pone el nuevo.
## La copia anterior se conserva hasta que la versión nueva arranque.
func _downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_drop()
	var fresh := _folder().path_join(ASSET)
	var old := exe + ".anterior"
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and _looks_right(fresh) \
		and DirAccess.rename_absolute(exe, old) == OK
	if ok:
		ok = DirAccess.rename_absolute(fresh, exe) == OK
		if ok and restart:
			DirAccess.remove_absolute(exe + ".arrancado")
			child = OS.create_process(exe, [])
			ok = child > 0
			deadline = Time.get_ticks_msec() + int(wait_seconds * 1000)
		if not ok:
			_restore()
	DirAccess.remove_absolute(fresh)
	DirAccess.remove_absolute(_folder())
	if child > 0 and ok:
		return  # se sigue en _process hasta que la nueva confirme
	state = "al_dia" if ok else "fallo"
	changed.emit()


func _process(_delta: float) -> void:
	if child <= 0:
		return
	var confirmed := FileAccess.file_exists(exe + ".arrancado")
	if not confirmed and not OS.is_process_running(child):
		child = 0
		_restore()  # la versión nueva se cerró sin arrancar
		state = "fallo"
		changed.emit()
	elif confirmed or Time.get_ticks_msec() > deadline:
		child = 0
		DirAccess.remove_absolute(exe + ".arrancado")
		get_tree().quit()


func _restore() -> void:
	DirAccess.remove_absolute(exe)
	DirAccess.rename_absolute(exe + ".anterior", exe)


func _looks_right(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() == size and file.get_buffer(2).get_string_from_ascii() == "MZ"
