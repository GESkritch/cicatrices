## Treinta comandantes: nombre y ataque propio que nadie repite, y los de planta son más duros.
extends SceneTree

const Costumes = preload("res://src/actors/boss_costumes.gd")
const Forms = preload("res://src/actors/boss_forms.gd")
const Levels = preload("res://src/core/levels.gd")
const Weapons = preload("res://src/core/weapons.gd")

var errors := 0


func _initialize() -> void:
	_check_looks()
	var names := {}
	var moves := {}
	var bodies := {}
	var code := FileAccess.get_file_as_string("res://src/actors/boss_forms.gd")
	_check(Forms.FORMS.size() >= 50, "faltan jefes")
	for i in Forms.FORMS.size():
		var form: Dictionary = Forms.FORMS[i]
		_check(not names.has(form["titulo"]), "nombre repetido: " + str(form["titulo"]))
		names[form["titulo"]] = true
		_check(not moves.has(form["firma"]), "ataque propio repetido: " + str(form["firma"]))
		moves[form["firma"]] = true
		_check(code.contains('\n\t\t"%s":' % form["firma"]), "ataque propio sin escribir: " + str(form["firma"]))
		var body := "%s %s %s" % [form["ataques"], form["arma"], form["manas"]]
		_check(not bodies.has(body), "dos jefes pelean igual: " + body)
		bodies[body] = true
		_check(Weapons.DATA.has(form["arma"]), "arma desconocida: " + str(form["arma"]))
		_check(form["planta"] == ((i + 1) % Forms.PLANTA == 0), "jefe de planta mal puesto en el nivel %d" % (i + 1))
		for id in form["mapa"]:
			_check(id in ["sellos", "cataclismo", "ceniza", "cadena"], "mecánica de mapa desconocida: " + str(id))
		if form["planta"]:
			_check(form["mapa"].size() >= 2, "un jefe de planta usa poco el mapa, nivel %d" % (i + 1))
		if "brasero" in form["manas"]:
			_check(Levels.theme(i + 1)["teme"] != "", "pide un brasero donde no hace falta, nivel %d" % (i + 1))
		if "peligro" in form["manas"]:
			_check(Levels.theme(i + 1)["peligro"] != "", "aviva un peligro que no hay, nivel %d" % (i + 1))
		for id in form["ataques"]:
			_check(Levels.BOSS_ATTACKS.has(id) or id == "marca", "ataque desconocido: " + str(id))
		_check(not Levels.boss_attacks(i + 1, 1).is_empty(), "jefe sin ataques en solitario, nivel %d" % (i + 1))
	print("jefes_unicos: %d errores (%d jefes)" % [errors, names.size()])
	quit(1 if errors else 0)


func _check_looks() -> void:
	var seen := {}
	_check(Costumes.LOOKS.size() >= Forms.FORMS.size(), "faltan trajes")
	for i in mini(Costumes.LOOKS.size(), Forms.FORMS.size()):
		var look: String = str(Costumes.LOOKS[i][0]) + str(Costumes.LOOKS[i][2])
		_check(not seen.has(look), "dos jefes con el mismo traje, nivel %d" % (i + 1))
		seen[look] = true
		var code := FileAccess.get_file_as_string("res://src/actors/boss_costumes.gd")
		for piece in Costumes.LOOKS[i][2]:
			_check(code.contains('"%s"' % str(piece).split(":")[0] + ":") or code.contains('"%s", ' % str(piece).split(":")[0]),
				"pieza sin dibujar: " + str(piece))


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
