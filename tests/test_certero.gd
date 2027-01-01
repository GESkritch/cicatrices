## Junto a una herida abierta el golpe fuerte salta sobre ella y la cierra, con cualquier arma.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Moves = preload("res://src/core/moves.gd")
const Weapons = preload("res://src/core/weapons.gd")

var errors := 0
var run
var frames := 0
var order := 0
var step := 0
var foe


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("CERTERO")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "CERTERO"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	var p = run.player
	p.brain = func(_u): pass
	var weapon: String = Weapons.ORDER[order]
	if step == 0:
		foe = run.fighters.filter(func(f): return not f in run.players and f.is_alive() and f.kind() != "sello" and f != run.boss)[0]
		foe.brain_off = true
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.max_hp = 100000.0
		foe.hp = foe.max_hp
		foe.shield = 0.0
		foe.data["afijos"] = []
		foe.data["fortaleza"] = ""
		p.equip(weapon)
		p.state = "libre"
		p.move = {}
		p.st = p.max_st
		p.global_position = run.fortress.center(run.map["start"])
		foe.global_position = p.global_position + Vector3(0, 0, -4)
		p.face(Vector3(0, 0, -1))
	# La física acomoda los cuerpos recién movidos antes de atacar.
	if step == 20:
		p.global_position = run.fortress.center(run.map["start"])
		p.state = "libre"
		foe.global_position = p.global_position + Vector3(0, 0, -4)
		p.face(Vector3(0, 0, -1))
		foe.wound_open = true
		foe.wound_t = 9.0
		_check(p.try_heavy() and p.move.get("id", "") == weapon + "/herida", "no salta a la herida con " + weapon)
		_check(Moves.get_move(weapon + "/herida").has("herida"), "el invitado no puede dibujarlo")
	step += 1
	if step < 110:
		return false
	_check(not foe.wound_open and foe.hp < foe.max_hp, "no acierta con " + weapon)
	_check(absf(p.model.position.y) < 0.05, "se quedó en el aire con " + weapon)
	step = 0
	order += 1
	if order < Weapons.ORDER.size():
		return false
	print("certero: %d errores" % errors)
	quit(1 if errors else 0)
	return true
