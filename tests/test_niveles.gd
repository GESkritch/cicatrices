## Niveles de campaña: cada uno monta su fortaleza, estrena lo suyo y los oficios pelean sin errores.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Foes = preload("res://src/core/foes.gd")
const Levels = preload("res://src/core/levels.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")

var errors := 0


func _initialize() -> void:
	_go()


func _go() -> void:
	var boss_hp := 0.0
	for level in [1, 4, 7, 10]:
		var run = await _start(level, "CAMPAÑA")  # misma semilla: mismo comandante
		var foes: Array = run.fighters.filter(func(f): return f != run.player and f != run.boss)
		for f in foes:
			if str(f.data["id"]).begins_with("caza_"):
				continue  # la bestia legendaria estrena su especie
			_check(Foes.DATA[f.kind()]["nivel"] <= level, "nivel %d: aparece %s antes de tiempo" % [level, f.kind()])
		var newest := Foes.newest(level)
		if newest != "":
			_check(foes.any(func(f): return f.kind() == newest), "nivel %d: no aparece el nuevo %s" % [level, newest])
		_check(run.boss.max_hp > boss_hp, "nivel %d: el comandante no es más duro" % level)
		boss_hp = run.boss.max_hp
		# Recorre todas las salas para despertar a todos.
		for cell in run.map["rooms"]:
			run.player.global_position = Fortress.center(cell) + Vector3(0, 0, 2)
			await _wait(45)
		await _wait(300)
		print("nivel %d: %d salas, %d enemigos, comandante %d de vida" % [level, run.map["rooms"].size(), foes.size(), boss_hp])
		run.free()
	await _jobs()
	DirAccess.remove_absolute("user://prueba_niveles.json")
	print("niveles: %d errores" % errors)
	quit(1 if errors else 0)


## Cada oficio y cada rareza, solo contra el jugador quieto.
func _jobs() -> void:
	var run = await _start(10, "OFICIOS")
	_clear(run)
	var r := SeedUtil.rng("OFICIOS", "prueba")
	# El sello es una pieza de la sala del comandante, no un enemigo que ataque.
	var cases: Array = Foes.DATA.keys().filter(func(id): return id != "sello").map(func(id): return [id, []])
	for affix in Foes.AFFIXES:
		cases.append(["soldado", [affix]])
	var p = run.player
	for i in cases.size():
		var job: String = cases[i][0]
		var data: Dictionary = run._soldier("prueba%d" % i, r, job)
		data["afijos"] = cases[i][1]
		p.global_position = Fortress.center(run.map["start"]) + Vector3(0, 0, 3)
		p.hp = p.max_hp
		p.slow_t = 0.0
		var foe = run._spawn(data, run.map["start"], Vector3(0, 0, -3))
		foe.awake = true
		var frames := 0
		while frames < 900 and p.hp >= p.max_hp and foe.is_alive():
			await _wait(10)
			frames += 10
		_check(p.hp < p.max_hp, "%s %s no llega a herir en 15 s" % [job, cases[i][1]])
		if foe.is_alive():
			foe.hp = 0.0
			foe.die(p)
		await _wait(80)  # explosiones y marcas pendientes
		_clear(run)
	run.free()


func _clear(run) -> void:
	for f in run.fighters.duplicate():
		if f != run.player:
			run.fighters.erase(f)
			f.queue_free()
	run.boss = null


func _start(level: int, seed_text: String):
	var chronicle := Chronicle.new()
	chronicle.path = "user://prueba_niveles.json"
	chronicle.new_world(seed_text)
	chronicle.data["nivel"] = level
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = seed_text
	root.add_child(run)
	await _wait(2)
	run.player.brain = func(_p): pass
	run.player.max_hp = 1000000.0
	run.player.hp = 1000000.0
	return run


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
