## Etapas 3 y 4: enemigos deterministas, relaciones, memoria guardada y ascensos.
extends SceneTree

const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Levels = preload("res://src/core/levels.gd")

var errors := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FALLA: ", what)


func _reload(path: String) -> bool:
	var c := Chronicle.new()
	c.path = path
	return c.load_file()


func _init() -> void:
	for i in 500:
		var e := EnemyGen.make("S", "x%d" % i, true)
		check(str(e) == str(EnemyGen.make("S", "x%d" % i, true)), "enemigo no determinista")
		check(EnemyGen.CLASH.get(e["fortaleza"], "") != e["debilidad"], "fortaleza y debilidad se contradicen")

	var c := Chronicle.new()
	c.path = "user://prueba_memoria.json"
	c.new_world("MUNDO")
	var types := {}
	for rel in c.data["relaciones"]:
		types[rel["tipo"]] = true
	check(c.living().size() == 6, "deben ser 6 capitanes")
	check(not c.data["relaciones"].is_empty(), "sin relaciones")

	var soldier := EnemyGen.make("ASALTO", "s1_0")
	var old_name: String = c.commander()["nombre"]
	var old_fort: String = c.data["fortaleza"]["nombre"]
	c.wounded(soldier, "martillo")
	c.player_died(soldier)
	var boss := c.commander()
	check(boss["nombre"].begins_with(soldier["nombre"]), "quien mata debe ascender")
	check(boss["nombre"] != old_name and c.data["fortaleza"]["nombre"] != old_fort, "la fortaleza debe cambiar")
	check(int(boss["nivel"]) >= 2 and int(boss["victorias"]) == 1, "debe hacerse más fuerte")
	check("martillo" in boss["heridas"], "conserva la herida")
	check(c.tactics(boss)["notas"].size() >= 2, "la táctica cambia")
	check(c.greeting(boss) != "", "saluda recordando")

	var runner: Dictionary = c.living()[1]
	c.fled(runner)
	var again := Chronicle.new()
	again.path = c.path
	check(again.load_file(), "no carga")
	check(again.commander()["nombre"] == boss["nombre"], "el comandante no se guardó")
	check(int(again.enemy(runner["id"])["huidas"]) == 1, "la huida no se guardó")
	check(again.tactics(again.commander())["notas"].size() >= 2, "táctica tras cargar")
	again.victory()
	check(again.commander()["id"] != boss["id"] and again.living().size() == Levels.roster(again.level()), "nuevo comandante tras victoria")
	# Guardados incompletos: no deben cargarse ni romper nada.
	var broken: Dictionary = again.data.duplicate(true)
	broken.erase("fortaleza")
	var file := FileAccess.open(c.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(broken))
	file.close()
	check(not Chronicle.new()._valid(broken) and not _reload(c.path), "aceptó un guardado incompleto")
	var half: Dictionary = again.data.duplicate(true)
	half["asalto"] = {"semilla": "X"}
	half["version"] = 1.0
	half = JSON.parse_string(JSON.stringify(half))
	check(Chronicle.new()._valid(half) and half["asalto"] == null, "no descartó el asalto dañado")
	DirAccess.remove_absolute(c.path)
	DirAccess.remove_absolute(c.path + ".dañado")
	print("memoria: ", errors, " errores")
	quit(1 if errors else 0)
