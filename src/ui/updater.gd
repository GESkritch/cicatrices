## Busca versiones nuevas en GitHub y, solo si la persona lo pide, reemplaza el .exe.
extends Node

const API := "https://api.github.com/repos/GESkritch/cicatrices/releases/latest"
const PAGE := "https://github.com/GESkritch/cicatrices/releases/latest"
const ASSET := "Cicatrices.exe"
const MANIFEST := "manifest.json"  # huellas de los trozos del .exe (tools/manifiesto.py)
const OLD_MANIFEST := "https://github.com/GESkritch/cicatrices/releases/download/v%s/manifest.json"
const GAP := 196608  # huecos menores se bajan junto con lo que falta: menos peticiones
const AT_ONCE := 4

signal changed

var state := "sin_comprobar"  # sin_comprobar, buscando, al_dia, hay_nueva, sin_conexion, descargando, fallo
var latest := ""
var notes := ""
var url := ""
var size := 0
var manifest_url := ""
var old_manifest := OLD_MANIFEST  # la prueba de punta a punta la cambia
var patch_total := 0  # bytes a bajar cuando solo se baja lo que cambió
var patch_done := 0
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
	manifest_url = ""
	for asset in data.get("assets", []):
		if asset.get("name", "") == MANIFEST:
			manifest_url = str(asset.get("browser_download_url", ""))
		if asset.get("name", "") == ASSET:
			url = str(asset.get("browser_download_url", ""))
			size = int(asset.get("size", 0))
	state = "hay_nueva" if url != "" and is_newer(latest, current()) else "al_dia"


func download() -> void:
	if not can_replace:
		OS.shell_open(PAGE)
		return
	DirAccess.make_dir_recursive_absolute(_folder())
	if manifest_url != "":
		state = "descargando"
		changed.emit()
		_patch()
	else:
		_full()


func _full() -> void:
	patch_total = 0
	if _start(_folder().path_join(ASSET), 0.0, url, _downloaded):
		state = "descargando"
		changed.emit()


## Arma la versión nueva con los trozos del .exe actual y baja solo los que cambiaron.
## Si algo no cuadra, se baja entera.
func _patch() -> void:
	patch_total = 0
	patch_done = 0
	var fresh: Dictionary = read_manifest(await _fetch(manifest_url))
	var old: Dictionary = read_manifest(await _fetch(old_manifest % current()))
	var fresh_path := _folder().path_join(ASSET)
	if not fresh.is_empty() and not old.is_empty() and int(fresh["size"]) == size:
		var ranges := missing(exe, old, fresh)
		for r in ranges:
			patch_total += r[1]
		var got := await _fetch_ranges(ranges)
		if got.size() == ranges.size() and build(exe, old, fresh, ranges, got, fresh_path):
			_downloaded(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
			return
	_full()
	if not request:
		state = "fallo"
		changed.emit()


func _fetch(address: String, extra := PackedStringArray()) -> PackedByteArray:
	var http := HTTPRequest.new()
	http.timeout = 30.0
	add_child(http)
	var out := PackedByteArray()
	if http.request(address, PackedStringArray(["User-Agent: Cicatrices"]) + extra) == OK:
		var answer: Array = await http.request_completed
		if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == (200 if extra.is_empty() else 206):
			out = answer[3]
	http.queue_free()
	return out


## Los tramos [inicio, largo] pedidos de a varios. Devuelve menos si alguno falla.
func _fetch_ranges(ranges: Array) -> Array:
	var got := {}
	var next := [0, 0]  # siguiente por pedir y cuántos pedidos hay en marcha
	var one := func(i: int) -> void:
		next[1] += 1
		var r: Array = ranges[i]
		var bytes := await _fetch(url, PackedStringArray(["Range: bytes=%d-%d" % [r[0], r[0] + r[1] - 1]]))
		if bytes.size() == r[1]:
			got[i] = bytes
			patch_done += r[1]
		next[1] -= 1
	while next[0] < ranges.size() or next[1] > 0:
		while next[0] < ranges.size() and next[1] < AT_ONCE:
			one.call(next[0])
			next[0] += 1
		await get_tree().process_frame
	var out: Array = []
	for i in ranges.size():
		if got.has(i):
			out.append(got[i])
	return out


static func read_manifest(bytes: PackedByteArray) -> Dictionary:
	var data = JSON.parse_string(bytes.get_string_from_utf8()) if not bytes.is_empty() else null
	if not (data is Dictionary and data.get("parts") is Array and data.get("sha256") is String and data.has("size")):
		return {}
	for p in data["parts"]:
		if not (p is Array and p.size() == 3 and p[0] is String and p[1] is float and p[2] is float and p[1] >= 0 and p[2] >= 0):
			return {}
	return data


## Dónde está en el .exe actual cada trozo que ya se tiene: huella -> inicio.
static func _owned(old: Dictionary) -> Dictionary:
	var out := {}
	for p in old["parts"]:
		out[p[0]] = int(p[1])
	return out


## Los tramos de la versión nueva que hay que bajar, juntando los que quedan cerca.
static func missing(old_path: String, old: Dictionary, fresh: Dictionary) -> Array:
	var file := FileAccess.open(old_path, FileAccess.READ)
	var have := _owned(old) if file else {}
	var out: Array = []
	for p in fresh["parts"]:
		if have.has(p[0]) and have[p[0]] + int(p[2]) <= file.get_length():
			continue
		var from := int(p[1])
		var to := from + int(p[2])
		if not out.is_empty() and from - (out[-1][0] + out[-1][1]) <= GAP:
			out[-1][1] = to - out[-1][0]
		else:
			out.append([from, to - from])
	return out


## Escribe la versión nueva y comprueba que salió exacta.
static func build(old_path: String, old: Dictionary, fresh: Dictionary, ranges: Array, got: Array, out_path: String) -> bool:
	var source := FileAccess.open(old_path, FileAccess.READ)
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	if not source or not out:
		return false
	var have := _owned(old)
	var r := 0
	var at := 0
	for p in fresh["parts"]:
		var from := int(p[1])
		var length := int(p[2])
		if from + length <= at:
			continue  # ya vino dentro de un tramo bajado
		if r < ranges.size() and from >= ranges[r][0]:
			out.store_buffer(got[r])
			at = ranges[r][0] + ranges[r][1]
			r += 1
		else:
			if not have.has(p[0]):
				return false
			source.seek(have[p[0]])
			out.store_buffer(source.get_buffer(length))
			at = from + length
	out.close()
	return FileAccess.get_sha256(out_path) == fresh["sha256"]


## Fracción descargada, de 0 a 1.
func progress() -> float:
	if patch_total > 0:
		return clampf(float(patch_done) / patch_total, 0.0, 1.0)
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
