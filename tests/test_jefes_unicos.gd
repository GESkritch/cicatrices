## Ningún comandante copia a otro: ni ataques, ni arma, ni cuerpo de pelea.
extends SceneTree

const Forms = preload("res://src/actors/boss_forms.gd")
const Levels = preload("res://src/core/levels.gd")
const Weapons = preload("res://src/core/weapons.gd")

var errors := 0


func _initialize() -> void:
	var attacks := {}
	var weapons := {}
	var stats := {}
	for form in Forms.FORMS:
		for id in form["ataques"]:
			_check(not attacks.has(id), "ataque repetido entre jefes: " + str(id))
			attacks[id] = true
		_check(Weapons.DATA.has(form["arma"]) and not weapons.has(form["arma"]), "arma repetida: " + str(form["arma"]))
		weapons[form["arma"]] = true
		var key := "%s %s %s" % [form["vida"], form["dano"], form["paso"]]
		_check(not stats.has(key), "vida, daño y velocidad repetidos: " + key)
		stats[key] = true
	for level in range(1, 13):
		_check(not Levels.boss_attacks(level, 1).is_empty(), "jefe sin ataques en solitario, nivel %d" % level)
	print("jefes_unicos: %d errores" % errors)
	quit(1 if errors else 0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
