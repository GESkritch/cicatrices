## El comandante nunca queda al otro lado de las rejas, y herirlo desde la puerta empieza el combate.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")

var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("REJAS")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "REJAS"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _inside(f, half: float) -> bool:
	var away: Vector3 = f.global_position - Fortress.center(run.map["boss"])
	return absf(away.x) <= half and absf(away.z) <= half


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 10:
		run.player.brain = func(_p): pass
		run.boss.brain_off = true
		run.boss.global_position = Fortress.center(run.map["boss"]) + Vector3(14, 0, 0)
	if frames == 14:
		_check(_inside(run.boss, 8.6), "el comandante salió de su sala")
		_check(not run.sealed, "se cerró sin nadie dentro")
		run.player.global_position = Fortress.center(run.map["boss"]) + Vector3(0, 0, 9.5)
		run._on_hit(run.player, run.boss, "golpe", 5.0)
		_check(run.sealed and _inside(run.player, 7.6), "herirlo desde la puerta no empieza el combate")
		print("rejas: %d errores" % errors)
		quit(1 if errors else 0)
		return true
	return false
