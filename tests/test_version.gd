## Comparación de versiones del actualizador.
extends SceneTree

const Updater = preload("res://src/ui/updater.gd")


func _initialize() -> void:
	var cases := [["v1.1", "1.0", true], ["v1.0", "1.0", false], ["v1.10", "1.9", true],
		["v1.0", "1.1", false], ["v2", "1.9.9", true], ["v1.1.1", "1.1", true]]
	var errors := 0
	for c in cases:
		if Updater.is_newer(c[0], c[1]) != c[2]:
			errors += 1
			print("FALLO: ", c)
	var u = Updater.new()
	u.read_release({"tag_name": "v99.0", "body": "- cosas\r\n- más", "assets": [
		{"name": "Cicatrices.exe", "browser_download_url": "https://x", "size": 5}]})
	if u.state != "hay_nueva" or u.notes != "- cosas\n- más" or u.size != 5:
		errors += 1
		print("FALLO: no lee la versión nueva")
	u.read_release({"tag_name": "v0.1", "assets": []})
	if u.state != "al_dia":
		errors += 1
		print("FALLO: una versión vieja no debe ofrecerse")
	u.read_release(null)
	if u.state != "sin_conexion":
		errors += 1
		print("FALLO: respuesta vacía")
	u.free()
	errors += _patching()
	# Un .exe nuevo que no arranca: se recupera el anterior.
	var folder := OS.get_user_data_dir().path_join("prueba_actualizar")
	DirAccess.make_dir_recursive_absolute(folder.path_join(".actualizacion"))
	var up = Updater.new()
	up.exe = folder.path_join("juego.exe")
	FileAccess.open(up.exe, FileAccess.WRITE).store_string("la version vieja")
	var bad := folder.path_join(".actualizacion").path_join("Cicatrices.exe")
	FileAccess.open(bad, FileAccess.WRITE).store_string("MZ roto")
	up.size = 7
	up._downloaded(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	for i in 200:
		if up.child <= 0:
			break
		OS.delay_msec(50)
		up._process(0.0)
	if FileAccess.get_file_as_string(up.exe) != "la version vieja" or up.state != "fallo":
		errors += 1
		print("FALLO: no recupera el ejecutable anterior (", up.state, ")")
	up.free()
	DirAccess.remove_absolute(folder.path_join("juego.exe"))
	DirAccess.remove_absolute(folder)
	print("versiones: %d errores" % errors)
	quit(1 if errors else 0)


## Con el .exe viejo y solo los trozos que cambiaron sale el nuevo, byte por byte.
func _patching() -> int:
	var folder := OS.get_user_data_dir().path_join("prueba_parche")
	DirAccess.make_dir_recursive_absolute(folder)
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	var blocks: Array = []
	for i in 12:
		var bytes := PackedByteArray()
		for n in 100000:
			bytes.append(noise.randi() % 256)
		blocks.append(bytes)
	var old_path := folder.path_join("viejo")
	var new_path := folder.path_join("nuevo")
	var old := _write(old_path, [blocks[0], blocks[1], blocks[2], blocks[3], blocks[4], blocks[5]])
	var target := folder.path_join("meta")
	var fresh := _write(target, [blocks[0], blocks[6], blocks[2], blocks[3], blocks[4], blocks[5], blocks[7], blocks[1]])
	var ranges: Array = Updater.missing(old_path, old, fresh)
	var whole := FileAccess.get_file_as_bytes(target)
	var got: Array = ranges.map(func(r): return whole.slice(r[0], r[0] + r[1]))
	var bytes_asked := 0
	for r in ranges:
		bytes_asked += r[1]
	var ok: bool = Updater.build(old_path, old, fresh, ranges, got, new_path) and FileAccess.get_sha256(new_path) == fresh["sha256"]
	var text := JSON.stringify(fresh).to_utf8_buffer()
	ok = ok and bytes_asked == 200000 and not Updater.read_manifest(text).is_empty() and Updater.read_manifest("[1]".to_utf8_buffer()).is_empty()
	for f in ["viejo", "nuevo", "meta"]:
		DirAccess.remove_absolute(folder.path_join(f))
	DirAccess.remove_absolute(folder)
	if not ok:
		print("FALLO: el parche no reconstruye la versión nueva (pidió %d)" % bytes_asked)
	return 0 if ok else 1


func _write(path: String, blocks: Array) -> Dictionary:
	var parts: Array = []
	var at := 0
	var file := FileAccess.open(path, FileAccess.WRITE)
	for b in blocks:
		file.store_buffer(b)
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(b)
		parts.append([hash.finish().hex_encode(), at, b.size()])
		at += b.size()
	file.close()
	return JSON.parse_string(JSON.stringify({"size": at, "sha256": FileAccess.get_sha256(path), "parts": parts}))
