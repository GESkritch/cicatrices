## Peleas entre ellos, el que huye a contarlo, cofres, habilidades, armas y La Forja.
extends SceneTree

const Habits = preload("res://src/core/habits.gd")
const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Boons = preload("res://src/core/boons.gd")
const Profile = preload("res://src/core/profile.gd")

var errors := 0
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_go()


func _go() -> void:
	await _duels()
	await _informer()
	await _things()
	await _saving()
	await _powers()
	_forge()
	DirAccess.remove_absolute("user://prueba_sucesos.json")
	print("sucesos: %d errores" % errors)
	quit(1 if errors else 0)


func _duels() -> void:
	var run = await _start("PELEA")
	_clear(run, false)
	var p = run.player
	var cell: Vector2i = run.map["path"][1]
	p.global_position = Fortress.center(cell) + Vector3(0, 0, 8)
	var one = run._spawn(run._soldier("uno", rng, "soldado"), cell, Vector3(-2, 0, -3))
	var two = run._spawn(run.chronicle.living().filter(func(e): return e["id"] != run.chronicle.data["comandante"])[0], cell, Vector3(2, 0, -3))
	run._set_duel(one, two, Fortress.center(cell) + Vector3(0, 0, -3))
	two.hp = 1.0
	var loser: WeakRef = weakref(two)
	await _until(func(): return loser.get_ref() == null or not loser.get_ref().is_alive(), 1800)
	_check(one.is_alive() and one.data["capitan"], "el soldado que gana la pelea no sube a capitán")
	# Alguien le quita el puesto al comandante.
	var boss = run.boss
	var old: String = run.chronicle.data["comandante"]
	var home: Vector2i = run.map["boss"]
	p.global_position = Fortress.center(home) + Vector3(0, 0, 8)
	one.home = home
	one.heal(one.max_hp)
	run._set_duel(boss, one, Fortress.center(home) + Vector3(0, 0, -3))
	boss.hp = 1.0
	await _until(func(): return run.boss != boss, 1800)
	_check(run.boss != boss and run.chronicle.data["comandante"] != old, "el aspirante no toma el mando")
	await _wait(120)
	run.free()


func _informer() -> void:
	var run = await _start("SOPLON")
	_clear(run, true)
	var p = run.player
	var cell: Vector2i = run.map["start"]
	p.global_position = Fortress.center(cell) + Vector3(0, 0, 6)
	for i in 30:
		run.note(p, "esquiva")
		run.note(p, "arma", "espada")
	var foe = run._spawn(run._soldier("soplon", rng, "soldado"), cell, Vector3(0, 0, -2))
	foe.informer = true
	foe.flee_sure = true
	foe.awake = true
	foe.hp = foe.max_hp * 0.3
	var gone: WeakRef = weakref(foe)
	await _until(func(): return gone.get_ref() == null, 900)
	_check(not is_instance_valid(foe), "el soplón no escapa")
	_check(run.lore.get("esquivador", false) and run.lore.get("arma", "") == "espada", "no aprenden de ti: %s" % run.lore)
	var studied = run._spawn(run._soldier("estudioso", rng, "soldado"), cell, Vector3(0, 0, -3))
	var known_hit: float = studied.incoming_mult(p, "espada")
	var known_lore: Dictionary = run.lore
	run.lore = Habits.blank()
	_check(is_equal_approx(known_hit, studied.incoming_mult(p, "espada")), "lo aprendido no debe quitarte daño")
	run.lore = known_lore
	run.free()


func _things() -> void:
	var run = await _start("BOTIN")
	_clear(run, true)
	var p = run.player
	var kinds := {}
	for id in run.things.list:
		var thing: Dictionary = run.things.list[id]
		kinds[thing["tipo"]] = true
		if thing["tipo"] == "jarron":
			run._break_jar(id)
		else:
			p.global_position = thing["pos"]
			p.state = "libre"
			p.act("usar")
		_check(thing["abierto"], "no se abre " + id)
	_check(kinds.has("jarron") and kinds.has("nota"), "faltan cosas que investigar")
	_clear(run, true)
	await _wait(120)
	run.free()


## Reanudar no se salta un cofre trampa, y cerrar tras ganar no pierde lo ganado.
func _saving() -> void:
	var run = await _start("BOTIN")
	_clear(run, false)
	var chest: String = run.things.list.keys().filter(func(id): return run.things.list[id]["tipo"] == "cofre")[0]
	run._mark_open(chest, false)
	run._spring_trap(chest, SeedUtil.rng(run.seed_text, "cualquiera"))
	run.store()
	var chronicle = run.chronicle
	run.free()
	run = Run.new()
	run.chronicle = chronicle
	run.resume = true
	root.add_child(run)
	await _wait(2)
	var traps: Array = run.fighters.filter(func(f): return f != run.player and str(f.data["id"]).begins_with("trampa_"))
	_check(traps.size() == 2, "al reanudar desaparece el cofre trampa (%d)" % traps.size())
	var profile := Profile.new()
	profile.path = "user://prueba_sucesos_perfil.json"
	run.profile = profile
	run._victory()
	var saved := Profile.new()
	saved.path = profile.path
	saved.load_file()
	_check(saved.level() == run.chronicle.level() and saved.ash() > 0, "al ganar no se guarda el perfil al momento")
	DirAccess.remove_absolute(profile.path)
	run.free()


## Todas las habilidades y armas contra un muñeco.
func _powers() -> void:
	var run = await _start("PODER")
	_clear(run, true)
	var p = run.player
	var cell: Vector2i = run.map["start"]
	for id in Abilities.ORDER:
		var dummy = _dummy(run, "h_" + id, cell, 7.0 if id in ["embate", "saeta", "meteoro", "sombra"] else 2.0)
		if id == "remate":
			dummy.hp = dummy.max_hp * 0.05
		var before: float = dummy.hp
		p.slots = [id, "onda", "remate", "saeta"]
		p.abilities.fury = Abilities.MAX_FURY
		p.abilities.cooldowns = {}
		p.target = dummy
		p.state = "libre"
		p.act("habilidad", id)
		await _wait(150)
		if id == "manto":
			_check(p.shield > 0.0, "el manto no protege")
		elif id == "grito":
			_check(p.buff_t > 0.0, "el grito no enfurece")
		elif Abilities.IMBUES.has(id):
			_check(p.element == Abilities.IMBUES[id], "%s no imbuye las armas" % id)
		elif id == "sed":
			_check(p.abilities.drain_t > 0.0, "la sed no activa el robo de vida")
		else:
			_check(dummy.hp < before or not dummy.is_alive(), "%s no hace daño" % id)
		_clear(run, true)
		p.element = ""
		p.element_t = 0.0
		p.abilities.drain_t = 0.0
	for id in Weapons.ORDER:
		var data := Weapons.get_data(id)
		var dummy = _dummy(run, "a_" + id, cell, maxf(float(data["minimo"]) + 0.3, 1.6))
		var before: float = dummy.hp
		p.weapons = [id, "martillo", "lanza"]
		p.state = "libre"
		p.equip(id)
		p.st = p.max_st
		p.target = dummy
		p.act("atacar")
		await _wait(100)
		_check(dummy.hp < before, "el arma %s no golpea" % id)
		_clear(run, true)
	for id in Boons.DATA:
		Boons.apply(p, id)
	var first = _dummy(run, "c_1", cell, 1.8)
	var second = _dummy(run, "c_2", cell, 3.4)
	first.hp = 1.0
	var full: float = second.hp
	p.state = "libre"
	p.equip("espada")
	p.st = p.max_st
	p.target = first
	p.act("atacar")
	await _wait(100)
	_check(second.hp < full, "Ceniza viva no estalla")
	run.free()


func _forge() -> void:
	var profile := Profile.new()
	profile.path = ""
	profile.earn(100000)
	for id in Profile.UPGRADES:
		while profile.can_buy(id):
			profile.buy(id)
		if id != "temple":  # no tiene fin: se compra mientras alcance la ceniza
			_check(profile.rank(id) == Profile.UPGRADES[id][2], "no se completa " + id)
	profile.equip("armas", 0, "guadana")
	_check(not "guadana" in profile.data["armas"], "se equipa un arma bloqueada")
	profile.reach(10)
	profile.equip("armas", 0, "guadana")
	profile.equip("habilidades", 1, "meteoro")
	_check(profile.data["armas"][0] == "guadana" and profile.data["habilidades"][1] == "meteoro", "no se equipa lo desbloqueado")
	_check(Profile.clean(profile.summary())["forja"] == profile.data["forja"], "el resumen pierde mejoras")


func _dummy(run, id: String, cell: Vector2i, distance: float):
	var p = run.player
	p.global_position = Fortress.center(cell) + Vector3(0, 0, 4)
	var data: Dictionary = run._soldier(id, rng, "soldado")
	data["debilidad"] = "lento"
	data["fortaleza"] = "veloz"
	var foe = run._spawn(data, cell, Vector3(0, 0, 4 - distance))
	foe.brain_off = true
	foe.max_hp = 100000.0
	foe.hp = foe.max_hp
	p.face(foe.global_position - p.global_position)
	p.cam_yaw = 0.0
	return foe


func _clear(run, boss_too: bool) -> void:
	run.player.target = null
	for f in run.fighters.duplicate():
		if f != run.player and (boss_too or f != run.boss):
			run.fighters.erase(f)
			f.queue_free()
	if boss_too:
		run.boss = null


func _start(seed_text: String):
	var chronicle := Chronicle.new()
	chronicle.path = "user://prueba_sucesos.json"
	chronicle.new_world(seed_text)
	chronicle.data["nivel"] = 10
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = seed_text
	root.add_child(run)
	await _wait(2)
	run.player.brain = func(_p): pass
	run.player.max_hp = 1000000.0
	run.player.hp = 1000000.0
	return run


func _until(done: Callable, limit: int) -> void:
	for i in limit:
		if done.call():
			return
		await physics_frame


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
