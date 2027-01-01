## Los combos sencillos: cada arma los tiene y salen al correr, tras esquivar y tras bloquear.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Moves = preload("res://src/core/moves.gd")
const Weapons = preload("res://src/core/weapons.gd")

var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("RAPIDOS")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "RAPIDOS"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var p = run.player
	p.brain = func(_u): pass
	for weapon in Weapons.ORDER:
		p.equip(weapon)
		for pair in [["run_t", "carrera"], ["dodged_t", "esquiva"], ["counter_t", "contra"]]:
			p.state = "libre"
			p.st = p.max_st
			p.combo_window = 0.0
			p.end_move()
			p.set(pair[0], 0.3)
			_check(p.try_attack() and p.move.get("id", "") == "%s/%s" % [weapon, pair[1]], "no sale %s de %s" % [pair[1], weapon])
			_check(Moves.get_move(p.move.get("id", "")) == p.move, "el invitado no podría dibujar " + weapon)
			p._release()
		_check(Moves.describe(weapon).size() >= 6, "faltan en la lista de " + weapon)
	p.state = "libre"
	p.st = p.max_st
	p.end_move()
	_check(p.try_attack() and p.move.is_empty(), "sin nada especial debe salir el golpe normal")
	print("rapidos: %d errores" % errors)
	quit(1 if errors else 0)
	return true
