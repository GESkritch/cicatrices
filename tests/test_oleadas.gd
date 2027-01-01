## Oleadas: salen enemigos, al limpiarlas hay premio y sigue otra; al caer todos, se cuenta la marca.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Hitch = preload("res://src/core/hitch.gd")

var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("OLEADAS")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "OLEADAS"
	run.horde = true
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var waves = run.waves
	var p = run.player
	_check(run.boss == null and run.sealed and waves.alive() == 0, "debería empezar sin nadie y cerrado")
	for round in 5:
		p.hp = p.max_hp
		waves.tick(10.0)
		_check(waves.wave == round + 1 and waves.alive() >= 3, "no llegó la oleada %d" % (round + 1))
		var foes: Array = run.fighters.filter(func(f): return f != p and f.is_alive())
		_check(round < 4 or foes.any(func(f): return run.is_champion(f)), "la quinta no trae campeón")
		for foe in foes:
			foe.shield = 0.0
			foe.direct_damage(1.0e7, p)
		var offers: int = p.pending + (0 if p.offer.is_empty() else 1)
		waves.tick(0.1)
		_check(p.pending + (0 if p.offer.is_empty() else 1) > offers or offers > 0, "sin premio")
	waves.tick(10.0)
	p.hp = 0.0
	p.die(null)
	_check(run.over and run.summary.begins_with("Aguantaron 5"), "resumen: %s" % run.summary)
	# El invitado recibe la marca con lo ganado al terminar.
	run.profile = load("res://src/core/profile.gd").new()
	run.profile.path = ""
	run._record({"oleadas": 5})
	_check(int(run.profile.data.get("oleadas", 0)) == 5, "el invitado no guarda la marca")
	var path := "user://prueba_tirones.txt"
	DirAccess.remove_absolute(path)
	for i in Hitch.LIMIT + 5:
		Hitch.add("linea %d" % i, path)
	var lines := FileAccess.get_file_as_string(path).split("\n", false)
	_check(lines.size() == Hitch.LIMIT and lines[-1] == "linea %d" % (Hitch.LIMIT + 4), "el registro no se recorta")
	print("oleadas: %d errores" % errors)
	quit(1 if errors else 0)
	return true
