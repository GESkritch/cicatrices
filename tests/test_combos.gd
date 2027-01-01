## Combinaciones de estados: cada pareja reacciona una vez, gasta los estados y hace daño.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Reactions = preload("res://src/core/reactions.gd")

var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = "user://prueba_combos.json"
	chronicle.new_world("COMBOS")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "COMBOS"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _put(foe, state: String, by) -> void:
	match state:
		"fuego":
			foe.burn(5.0, 3.0, by)
		"veneno":
			foe.poison(3.0, 3.0, by)
		"hielo":
			foe.frost(3.0, by)
		"rayo":
			foe.shock(by)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var p = run.player
	var foes: Array = run.fighters.filter(func(f): return not f in run.players and f.team != 0 and f.kind() != "sello")
	_check(foes.size() >= 2, "faltan enemigos para probar")
	var foe = foes[0]
	var other = foes[1]
	foe.ghost = false
	for reaction in Reactions.LIST:
		for f in [foe, other]:
			f.max_hp = 1000.0
			f.hp = 1000.0
			f.shield = 0.0
			f.burn_t = 0.0
			f.poison_t = 0.0
			f.frost_t = 0.0
			f.shock_t = 0.0
			f.combo_wait = 0.0
		other.global_position = foe.global_position + Vector3(1.5, 0, 0)
		for state in reaction["estados"]:
			_put(foe, state, p)
		Reactions.tick(run, 0.01)
		var name: String = reaction["nombre"]
		_check(foe.hp < 1000.0, "%s no hace daño" % name)
		_check(not reaction["estados"].any(func(s): return Reactions.has(foe, s)), "%s no gasta los estados" % name)
		_check((other.hp < 1000.0) == (reaction["radio"] > 0.0), "%s: alcance equivocado" % name)
		_check(not reaction.has("contagia") or other.poison_t > 0.0, "no contagia")
		var hp: float = foe.hp
		for state in reaction["estados"]:
			_put(foe, state, p)
		Reactions.tick(run, 0.01)
		_check(foe.hp == hp, "%s se repite sin esperar" % name)
	# El comandante no cae antes de transformarse.
	var boss = run.boss
	if boss:
		boss.phase = 1
		boss.shield = 0.0
		boss.ghost = false
		boss.hp = boss.max_hp * 0.47
		boss.burn(5.0, 3.0, p)
		boss.frost(3.0, p)
		Reactions.tick(run, 0.01)
		_check(boss.is_alive() and boss.hp >= boss.max_hp * 0.44, "la reacción saltó la fase del comandante")
	# Los estados que ponen los enemigos no se combinan sobre los jugadores.
	var life: float = p.hp
	p.burn(5.0, 3.0, foe)
	p.frost(3.0, foe)
	Reactions.tick(run, 0.01)
	_check(p.hp == life, "un jugador sufrió una combinación")
	print("combos: %d errores" % errors)
	quit(1 if errors > 0 else 0)
	return true
