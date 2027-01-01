## Sala de práctica, lugarteniente, ataques grandes del comandante y premio por la herida.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Levels = preload("res://src/core/levels.gd")
const Boss = preload("res://src/actors/boss.gd")
const NetTables = preload("res://src/core/net_tables.gd")
const Check = preload("res://src/net/check.gd")

var errors := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _start(level: int, practice := false):
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("NOVEDADES")
	chronicle.data["nivel"] = level
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "NOVEDADES"
	run.practice = practice
	root.add_child(run)
	await _wait(30)
	run.player.brain = func(_u): pass
	return run


func _run() -> void:
	# Práctica: tres muñecos, sin comandante y sin forma de morir.
	var run = await _start(5, true)
	_check(run.boss == null and run.sparring.dummies.size() == 3, "la práctica no tiene muñecos")
	var p = run.player
	p.take_hit(null, 99999.0, {"sin_bloqueo": true})
	_check(p.is_alive(), "se muere en la práctica")
	var dummy = run.sparring.dummies[0]
	dummy.take_hit(p, 99999.0, {})
	await _wait(5)
	_check(dummy.is_alive() and dummy.hp == dummy.max_hp, "el muñeco no se repone")
	var ash: int = p.ash
	dummy.wound_open = true
	dummy.take_hit(p, 10.0, {"fuerte": true})
	_check(p.ash == ash, "el muñeco da premio")
	run.sparring.toggle_fight()
	await _wait(240)
	_check(p.is_alive() and not run.over, "el muñeco que pega acaba con la práctica")
	run.free()

	# Los invitados entienden lo nuevo.
	for id in Boss.GRAND:
		_check(id in NetTables.SPECIALS, "falta en la red: " + id)
		_check(Check.event("marca", [id, Vector3.ZERO, 0.0, "e1"]), "la marca no pasa: " + id)
	_check(Check.event("sin_marca", ["e1"]), "quitar la marca no pasa")

	# Premio: una sola vez por enemigo.
	run = await _start(1)
	p = run.player
	_check(run.lieutenant == null, "hay lugarteniente en el nivel 1")
	var foe = run.fighters.filter(func(f): return not f in run.players and f != run.boss and f.kind() != "sello")[0]
	foe.max_hp = 10000.0
	foe.hp = foe.max_hp
	foe.shield = 0.0
	foe.data["afijos"] = []
	var before: int = p.ash
	foe.wound_open = true
	foe.take_hit(p, 10.0, {"fuerte": true})
	var after: int = p.ash
	foe.wound_open = true
	foe.take_hit(p, 10.0, {"fuerte": true})
	_check(after > before and p.ash == after, "el premio de la herida falla: %d %d %d" % [before, after, p.ash])
	run.free()

	# Lugarteniente cada tres niveles: pelea con sus dos ataques y no se transforma.
	run = await _start(6)
	p = run.player
	var sub = run.lieutenant
	_check(sub != null and sub.minor and sub.title() == "LUGARTENIENTE" and sub != run.boss, "falta el lugarteniente")
	_check(sub.max_hp < run.boss.max_hp, "el lugarteniente aguanta más que el comandante")
	_check(sub.data["ataques"].size() == 2 and sub._choose() in sub.data["ataques"], "ataques del lugarteniente")
	sub.awake = true
	sub.hp = sub.max_hp * 0.3
	sub.think(0.1)
	_check(sub.phase == 1 and not sub.called_help, "el lugarteniente se transforma o pide ayuda")

	# Caído el lugarteniente, hay una mejora extra.
	var extra := int(p.pending) + int(p.offer.size() > 0)
	sub.don_used = true
	sub.hp = 0.0
	sub.die(p)
	await _wait(5)
	_check(int(p.pending) + int(p.offer.size() > 0) > extra, "sin mejora por el lugarteniente")

	# Los ataques grandes: empiezan, hieren a quien no se mueve y terminan sin dejar marca.
	var boss = run.boss
	for f in run.fighters:
		if not f in run.players:
			f.brain_off = true
	_check(not boss.grand_attacks().is_empty() and Boss.GRAND.has(boss.grand_attacks()[0]), "sin ataque grande")
	var room: Vector3 = run.fortress.center(run.map["boss"])
	for id in Boss.GRAND:
		boss.global_position = room + Vector3(0, 0, -2)
		p.state = "libre"
		p.knock = Vector3.ZERO
		p.global_position = room + Vector3(0, 0, 3)
		p.hp = p.max_hp
		await _wait(30)
		boss._begin(id)
		_check(boss.special == id, "no empieza " + id)
		for i in 600:
			if boss.special == "":
				break
			await physics_frame
		_check(boss.special == "" and boss.mark == null, id + " no termina o deja marca")
		_check(p.hp < p.max_hp, id + " no hiere")
		await _wait(60)
		_check(absf(boss.model.position.y) < 0.05, id + " lo deja flotando")

	# Pegado a él, el cerco no alcanza.
	p.state = "libre"
	p.knock = Vector3.ZERO
	p.global_position = boss.global_position + Vector3(0, 0, 2.0)
	p.hp = p.max_hp
	boss._begin("cerco")
	for i in 400:
		if boss.special == "":
			break
		await physics_frame
	_check(p.hp == p.max_hp, "el cerco hiere a quien está pegado")

	print("novedades: %d errores" % errors)
	quit(1 if errors else 0)
