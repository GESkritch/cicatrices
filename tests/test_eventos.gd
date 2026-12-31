## Sucesos del asalto: mímicos, mercader, sala de desafío y cacería.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Events = preload("res://src/world/events.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Shop = preload("res://src/core/shop.gd")
const Levels = preload("res://src/core/levels.gd")

var errors := 0
var linked := false  # run.gd ya trae los sucesos conectados


func _initialize() -> void:
	_go()


func _go() -> void:
	await _layout()
	await _merchant()
	await _challenge()
	await _mimic_and_hunt()
	DirAccess.remove_absolute("user://prueba_eventos.json")
	print("eventos: %d errores (%s)" % [errors, "conectado en run.gd" if linked else "sin conectar"])
	quit(1 if errors else 0)


## Misma semilla, mismo sitio; y cada cosa en su sala.
func _layout() -> void:
	for seed_text in ["ALFA", "BETA", "GAMMA", "DELTA", "OMEGA"]:
		var a = await _start(seed_text, 10)
		var ev = a[1]
		var first: Array = [ev.shop_cell, ev.shop_at, ev.totem_cell, ev.lair, ev.mimics.keys()]
		var rooms: Dictionary = a[0].map["rooms"]
		_check(ev.shop_cell != null and ev.totem_cell != null and ev.lair != null and ev.lair_cell() == ev.lair,
			"%s: falta el puesto, el tótem o la guarida" % seed_text)
		var taken := [ev.shop_cell, ev.totem_cell, ev.lair]
		_check(taken[0] != taken[1] and taken[0] != taken[2] and taken[1] != taken[2], "%s: se pisan las salas %s" % [seed_text, taken])
		for cell in taken:
			_check(not rooms[cell]["type"] in ["entrada", "trono", "fuente", "armeria"], "%s: sala no permitida" % seed_text)
		for id in a[0].things.list:
			var thing: Dictionary = a[0].things.list[id]
			_check(thing["tipo"] == "jarron" or thing["pos"].distance_to(ev.shop_at) > 2.4, "%s: el puesto pisa %s" % [seed_text, id])
		_end(a[0])
		var b = await _start(seed_text, 10)
		var ev2 = b[1]
		_check(first == [ev2.shop_cell, ev2.shop_at, ev2.totem_cell, ev2.lair, ev2.mimics.keys()], "%s: no es determinista" % seed_text)
		_end(b[0])
	var low = await _start("ALFA", 1)
	_check(low[1].shop_cell == null and low[1].totem_cell == null and low[1].lair == null and low[1].mimics.is_empty(),
		"en el nivel 1 no debe haber sucesos")
	_end(low[0])


func _merchant() -> void:
	var a = await _start("MERCADO", 6)
	var run = a[0]
	var ev = a[1]
	_clear(run)
	var p = run.player
	var profile := Profile.new()
	profile.path = ""
	profile.earn(100000)
	run.profile = profile
	p.global_position = ev.shop_at + (Fortress.center(ev.shop_cell) - ev.shop_at).normalized() * 1.6
	_check("Comerciar" in ev.prompt(p), "sin aviso para comerciar: " + ev.prompt(p))
	p.offer = []
	p.pending = 1
	run._next_offer(p)
	var boons: Array = p.offer.duplicate()
	_check(ev.use(p), "no atiende")
	var stock: Array = Shop.stock(run.seed_text)
	_check(p.offer == stock.map(func(id): return "$" + id) and p.pending == 1, "no enseña la mercancía: %s" % [p.offer])
	p.ash = 0
	ev.buy(p, stock[0])
	_check(not ev.bought.has(p.net_id) and p.offer.size() == 3, "compra sin ceniza")
	p.ash = 10000
	p.global_position += Vector3(8, 0, 0)
	ev.tick(0.1)
	_check(p.offer == boons and p.pending == 0, "al alejarse no vuelve la mejora pendiente: %s" % [p.offer])
	# Cada artículo, una sola vez.
	p.global_position = ev.shop_at
	for id in Shop.DATA.keys():
		if not id in stock:
			var before: int = p.ash
			ev.buy(p, id)
			_check(p.ash == before, "vende algo que no tiene: " + id)
	var foe = run._spawn(run._soldier("oyente", RandomNumberGenerator.new(), "soldado"), run.map["start"], Vector3.ZERO)
	foe.brain_off = true
	for id in Shop.DATA.keys():
		p.offer = []
		ev.bought = {}
		p.hp = p.max_hp * 0.5
		p.abilities.flasks = 0
		p.ash = 10000
		var before := [p.damage_mult, p.max_hp, p.armor, p.rebirth, p.fury_mult, p.hp]
		var cost: int = ev.price(p, id)
		var bank: int = profile.ash()
		# Se fuerza la venta de cualquier artículo para probar su efecto.
		var forced: String = _seed_selling(id)
		var old: String = run.seed_text
		run.seed_text = forced
		ev.buy(p, id)
		ev.buy(p, id)
		run.seed_text = old
		_check(p.ash == 10000 - cost and profile.ash() == bank - cost and ev.bought[p.net_id] == [id], "no cobra bien (una vez): " + id)
		var ok: bool = {"frasco": p.hp > before[5] and p.abilities.flasks == p.abilities.max_flasks,
			"reliquia": p.offer.size() == 3 and not str(p.offer[0]).begins_with("$"),
			"afilador": is_equal_approx(p.damage_mult, before[0] + 0.12), "corazon": is_equal_approx(p.max_hp, before[1] + 30.0),
			"cuero": is_equal_approx(p.armor, before[2] * 0.92), "brasa": p.rebirth == before[3] + 1,
			"aceite": is_equal_approx(p.fury_mult, before[4] * 1.3), "rumores": foe.data["sabe_debilidad"]}[id]
		_check(ok, "no hace efecto: " + id)
	# Lo que el asalto guardado no recuerda se vuelve a aplicar.
	ev.bought = {p.net_id: ["cuero", "aceite"]}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ev.state()))
	var armor: float = p.armor
	var fury: float = p.fury_mult
	ev.bought = {}
	ev.restore(saved)
	_check(ev.bought[p.net_id] == ["cuero", "aceite"] and is_equal_approx(p.armor, armor * 0.92) and is_equal_approx(p.fury_mult, fury * 1.3),
		"no restaura las compras")
	_end(run)


func _seed_selling(id: String) -> String:
	for i in 500:
		if id in Shop.stock("venta %d" % i):
			return "venta %d" % i
	return ""


func _challenge() -> void:
	var a = await _start("ARENA", 8, true)
	var run = a[0]
	var ev = a[1]
	_clear(run)
	var p = run.player
	var friend = run.players[1]
	p.global_position = ev.totem_at + Vector3(0, 0, 1.6)
	friend.global_position = Fortress.center(run.map["start"])
	p.offer = []
	p.pending = 0
	var ash: int = p.ash
	_check("desafío" in ev.prompt(p), "sin aviso en el tótem")
	_check(ev.use(p), "el tótem no responde")
	_check(ev.challenge_used and not run.fortress.bars.is_empty(), "no caen las rejas")
	_check(Fortress.cell_of(friend.global_position) == ev.totem_cell, "el compañero queda fuera")
	var sizes: Array = []
	var rare := 0
	for i in 3:
		await _steps(run, ev, 90)
		var foes: Array = ev.wave_foes.filter(func(f): return f.is_alive())
		sizes.append(foes.size())
		if i == 2:
			rare = foes.filter(func(f): return f.is_elite()).size()
		for f in foes:
			_kill(run, ev, f)
	await _steps(run, ev, 90)
	_check(sizes == [4, 5, 6], "oleadas de tamaño raro: %s" % [sizes])
	_check(rare > 0, "la última oleada no trae rarezas")
	_check(not ev.fighting and run.fortress.bars.is_empty(), "no se abren las rejas al terminar")
	_check(p.ash > ash and (not p.offer.is_empty() or p.pending > 0), "no hay premio por el desafío")
	p.global_position = ev.totem_at + Vector3(0, 0, 1.6)
	_check(not ev.use(p), "el desafío se repite")
	_end(run)


func _mimic_and_hunt() -> void:
	var a = await _start("BOTIN", 5)
	var run = a[0]
	var ev = a[1]
	_clear(run, false)
	var p = run.player
	var profile := Profile.new()
	profile.path = ""
	run.profile = profile
	_check(ev.hunt_kind == "oso" and ev.lair_cell() != null, "en el nivel 5 no hay cacería del oso")
	var beast = ev._beast()
	_check(beast != null and beast.data["nombre"] == Levels.HUNT_NAMES["oso"] and beast.data["afijos"].size() == 2
		and "gigante" in beast.data["afijos"] and beast.data["capitan"], "la bestia no es legendaria")
	if beast == null:
		return
	print("  bestia: %d de vida; comandante: %d" % [beast.max_hp, run.boss.max_hp])
	var chest: String = run.things.list.keys().filter(func(id): return run.things.list[id]["tipo"] == "cofre")[0]
	ev.mimics[chest] = true
	run.things.open(chest, false)
	_check(ev.chest(p, chest), "el mímico no aparece")
	var mimic = run.fighters.filter(func(f): return f.team != 0 and f.data["id"] == "mimico_" + chest)
	_check(mimic.size() == 1 and mimic[0].awake and run.things.list[chest].get("oculto", false), "no sale el bicho o sigue el cofre")
	_check(not ev.chest(p, "cofre_nada"), "un cofre normal no debe cambiar")
	# Continuar: los dos siguen, con sus heridas.
	mimic[0].hp = 7.0
	beast.hp = 123.0
	var alive: Dictionary = run._alive_state()
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"e": ev.state(), "v": alive}))
	run.store()
	var chronicle = run.chronicle
	run.free()
	var b = await _start("BOTIN", 5, false, chronicle)
	run = b[0]
	ev = b[1]
	p = run.player
	run.profile = profile
	if not linked:
		for f in run.fighters.duplicate():  # sin run.gd conectado, se quita lo que se creó al arrancar
			if f.team != 0 and str(f.data["id"]).begins_with("caza_"):
				run.fighters.erase(f)
				f.free()
		ev.mimics[chest] = true
		run.things.open(chest, false)
		ev.restore(saved["e"])
		ev.spawn(saved["v"])
	beast = ev._beast()
	mimic = run.fighters.filter(func(f): return f.team != 0 and f.data["id"] == "mimico_" + chest)
	_check(beast != null and mimic.size() == 1, "al continuar faltan la bestia o el mímico")
	if beast == null or mimic.size() != 1:
		return
	_check(absf(beast.hp - 123.0) < 1.0 and absf(mimic[0].hp - 7.0) < 1.0, "al continuar se curan: %s %s" % [beast.hp, mimic[0].hp])
	for foe in [mimic[0], beast]:
		p.offer = []
		p.pending = 0
		var ash: int = p.ash
		_kill(run, ev, foe)
		_check(p.ash > ash and (not p.offer.is_empty() or p.pending > 0), "sin premio al matar " + str(foe.data["nombre"]))
	_check(profile.data["trofeos"] == ["oso"], "no se apunta el trofeo")
	_check(ev.lair_cell() == null, "la guarida sigue marcada")
	_end(run)


func _kill(run, ev, foe) -> void:
	foe.hp = 0.0
	foe.die(run.player)
	if not linked:
		ev.enemy_died(foe, run.player)


func _clear(run, boss_too := true) -> void:
	run.player.target = null
	for f in run.fighters.duplicate():
		if f.team != 0 and (boss_too or (f != run.boss and not str(f.data["id"]).begins_with("caza_"))):
			run.fighters.erase(f)
			f.queue_free()
	if boss_too:
		run.boss = null


## Devuelve [asalto, sucesos].
func _start(seed_text: String, level: int, friend := false, chronicle = null):
	var resume := chronicle != null
	if not chronicle:
		chronicle = Chronicle.new()
		chronicle.path = "user://prueba_eventos.json"
		chronicle.new_world(seed_text)
		chronicle.data["nivel"] = level
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = seed_text
	if friend:
		run.guests = [{"slot": 1, "hero": {}, "perfil": {}}]
	linked = "events" in run
	run.resume = resume and linked
	root.add_child(run)
	await physics_frame
	await physics_frame
	var ev
	if linked:
		ev = run.events
	else:
		ev = Events.new()
		ev.run = run
		run.add_child(ev)
		ev.build()
		if not resume:
			ev.spawn({})
	for p in run.players:
		p.brain = func(_p): pass
		p.max_hp = 1000000.0
		p.hp = 1000000.0
	return [run, ev]


func _end(run) -> void:
	run.free()


func _steps(run, ev, frames: int) -> void:
	for i in frames:
		await physics_frame
		if not linked:
			ev.tick(1.0 / 60.0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)
