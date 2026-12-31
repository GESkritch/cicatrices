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
