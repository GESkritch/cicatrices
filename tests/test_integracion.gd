extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Main = preload("res://src/main.gd")
const Fortress = preload("res://src/world/fortress.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Bolt = preload("res://src/world/bolt.gd")
const Zone = preload("res://src/world/zone.gd")
const Patch = preload("res://src/world/patch.gd")
const Shop = preload("res://src/core/shop.gd")

const CHRONICLE_PATH := "user://prueba_integracion.json"
const PROFILE_PATH := "user://prueba_integracion_perfil.json"
const HERO_PATH := "user://prueba_integracion_heroe.json"

var errors := 0
var startup_failed := false


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var app = Main.new()
	app.hero_path = HERO_PATH
	app.free()
	await _level_six()
	if startup_failed:
		_cleanup()
		print("integracion: %d errores" % errors)
		quit(1)
		return
	await _level_twelve()
	_cleanup()
	print("integracion: %d errores" % errors)
	quit(1 if errors else 0)


func _level_six() -> void:
	var profile := _profile(PROFILE_PATH, ["furia", "hierro", "sequia"])
	var run = await _start("INTEGRACION-6", 6, profile)
	if run == null:
		return
	var p = run.player
	_check(run.level == 6 and run.pacts.size() >= 3, "el asalto 6 no arranca con pactos")

	var chest_ids: Array = run.things.list.keys().filter(func(id): return run.things.list[id]["tipo"] == "cofre")
	_check(not chest_ids.is_empty(), "el mapa de nivel 6 no tiene cofres")
	if not chest_ids.is_empty():
		var mimic_chest: String = chest_ids[0]
		run.events.mimics[mimic_chest] = true
		p.global_position = run.things.list[mimic_chest]["pos"]
		run.use(p)
		_check(run.things.list[mimic_chest].get("oculto", false)
			and run.fighters.any(func(f): return f not in run.players and str(f.data.get("id", "")) == "mimico_" + mimic_chest),
			"abrir el cofre mímico no genera al enemigo")
		for i in range(1, chest_ids.size()):
			var id: String = chest_ids[i]
			p.global_position = run.things.list[id]["pos"]
			run.use(p)
			_check(run.things.list[id]["abierto"], "no se abre el cofre %s" % id)

	var notes: Array = run.things.list.keys().filter(func(id): return run.things.list[id]["tipo"] == "nota")
	_check(not notes.is_empty(), "no hay pergaminos en la fortaleza")
	if not notes.is_empty():
		var note: String = notes[0]
		p.global_position = run.things.list[note]["pos"]
		run.use(p)
		_check(run.things.list[note]["abierto"], "no se lee el pergamino")

	_test_merchant(run)
	await _test_challenge(run)
	_test_brazier(run)
	_test_world_apis(run)

	p.stats["certeros"] = int(p.stats.get("certeros", 0)) + 2
	p.stats["integracion"] = 17
	var saved_element: String = p.base_element
	run.store()
	var chronicle = run.chronicle
	run.free()
	run = await _start("INTEGRACION-6", 6, profile, chronicle)
	p = run.player
	_check(run.pacts == ["furia", "hierro", "sequia"], "al continuar no restaura los pactos")
	_check(p.base_element == saved_element and p.element == saved_element, "al continuar no restaura el elemento")
	_check(p.stats.get("integracion", 0) == 17 and p.stats.get("certeros", 0) >= 2,
		"al continuar no restaura las estadísticas")
	_check(run.events.challenge_used, "al continuar no restaura el estado del desafío")
	_check(run.events.bought.has(p.net_id), "al continuar no restaura las compras del mercader")
	run.free()


func _test_merchant(run) -> void:
	var p = run.player
	var ev = run.events
	p.offer = []
	p.pending = 1
	run._next_offer(p)
	var original_offer: Array = p.offer.duplicate()
	p.global_position = ev.shop_at
	_check(ev.shop_cell != null and ev.use(p), "el mercader no abre el puesto")
	var stock: Array = Shop.stock(run.seed_text)
	_check(p.offer == stock.map(func(id): return "$" + id), "el mercader no muestra existencias")
	p.ash = 10000
	var id: String = stock[0]
	var cost: int = ev.price(p, id)
	ev.buy(p, id)
	_check(ev.bought.get(p.net_id, []).has(id) and p.ash == 10000 - cost, "no se registra ni cobra la compra")
	p.global_position += Vector3(8, 0, 0)
	ev.tick(0.1)
	_check(p.offer == original_offer and p.pending == 0, "al salir no se recupera la mejora pendiente")


func _test_challenge(run) -> void:
	var ev = run.events
	var p = run.player
	_check(ev.totem_cell != null, "el mapa no tiene tótem de desafío")
	if ev.totem_cell == null:
		return
	p.global_position = ev.totem_at
	p.offer = []
	p.pending = 0
	_check(ev.use(p) and ev.fighting, "no comienza el desafío")
	for wave_index in 3:
		await _wait(90)
		var foes: Array = ev.wave_foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
		_check(not foes.is_empty(), "no aparece la oleada %d" % (wave_index + 1))
		for foe in foes:
			_kill(run, foe)
	await _wait(100)
	_check(not ev.fighting and ev.wave == 3, "no se completan las tres oleadas")


func _test_brazier(run) -> void:
	var p = run.player
	_check(not run.braziers.list.is_empty(), "no se construyen braseros")
	if run.braziers.list.is_empty():
		return
	var brazier: Dictionary = run.braziers.list[0]
	p.global_position = brazier["pos"]
	run.use(p)
	_check(p.base_element == brazier["element"], "el brasero no imbuye las armas")


func _test_world_apis(run) -> void:
	var p = run.player
	var cell: Vector2i = run.map["start"]
	var data: Dictionary = run._soldier("integracion_muneco", RandomNumberGenerator.new(), "soldado")
	var foe = run._spawn(data, cell, Vector3(0, 0, -4))
	_check(foe != null, "no se puede generar el objetivo de integración")
	if foe == null:
		return
	foe.brain_off = true
	var ash_before: int = p.ash
	p.ash = 90
	var stolen: int = run.steal_ash(p, 30)
	_check(stolen == 30 and p.ash == 60, "el robo no quita la ceniza indicada")
	run.refund_ash(stolen)
	_check(p.ash == 90, "la devolución no repone la ceniza")

	var extra_before: int = run.fighters.size()
	run.reinforce(foe, 1)
	_check(run.fighters.size() > extra_before, "no aparecen refuerzos")
	var kills_before: int = run.kills
	var vanished_id: String = str(foe.data["id"])
	run.vanish(foe, "Se esfuma")
	_check(run.dead.has(vanished_id) and run.kills == kills_before and not run.fighters.has(foe),
		"desvanecer cuenta como baja o deja al enemigo")

	var sure_target = run._spawn(run._soldier("integracion_herida", RandomNumberGenerator.new(), "soldado"), cell, Vector3(2, 0, -4))
	run.on_sure_hit(p, sure_target)
	_check(p.stats.get("certeros", 0) > 0, "el golpe certero no suma estadísticas")

	var far = run._spawn(run._soldier("integracion_lejos", RandomNumberGenerator.new(), "soldado"), cell, Vector3(100, 0, 0))
	far.awake = false
	run._cull(1.0)
	_check(far.process_mode == Node.PROCESS_MODE_DISABLED and not far.visible, "el recorte no oculta enemigos lejanos")
	far.awake = true
	run._cull(1.0)
	_check(far.process_mode == Node.PROCESS_MODE_INHERIT and far.visible, "el recorte no reactiva enemigos despiertos")

	var at: Vector3 = p.global_position + Vector3(0, 0, 3)
	var child_count: int = run.get_child_count()
	run.zone(at, 2.0, 0.1, 5.0, false, "integracion", "fuego")
	run.patch(at, 2.0, 1.0, 3.0, "veneno", 0)
	run.beam(p.global_position, at, Color.RED)
	_check(run.get_children().any(func(node): return node is Zone and node.effect == "fuego"),
		"no se crea una zona con efecto")
	_check(run.get_children().any(func(node): return node is Patch and node.effect == "veneno"),
		"no se crea un charco con efecto")
	_check(run.get_child_count() >= child_count + 3, "no se crea el rayo visible")

	run.shoot(p, 5.0, 0.0, "flecha")
	var bolts: Array = run.get_children().filter(func(node): return node is Bolt)
	_check(bolts.any(func(bolt): return bolt.kind == "flecha"), "no se crea el disparo tipado flecha")


func _level_twelve() -> void:
	var profile := _profile(PROFILE_PATH, ["furia", "hierro", "caza"])
	var run = await _start("INTEGRACION-12", 20, profile)
	if run == null:
		return
	var p = run.player
	var boss = run.boss
	_check(run.level == 20 and run.pacts.size() >= 3, "el asalto 20 no arranca con pactos")
	p.max_hp = 1000000.0
	p.hp = p.max_hp
	p.global_position = Fortress.center(run.map["boss"])
	run._seal_boss_room()
	_check(run.sealed and run.arena.started, "no comienza el combate del comandante")

	var pillar_pos: Vector3 = run.arena.pillar_positions[0]
	boss.special = "embestida"
	boss.global_position = pillar_pos + Vector3(2.0, 0, 0)
	run.arena._boss_previous = pillar_pos - Vector3(2.0, 0, 0)
	run.arena._boss_seen = true
	run.arena.tick(1.0 / 60.0)
	_check(run.arena.pillar_broken[0], "la embestida del comandante no rompe una columna")

	boss.hp = boss.max_hp * 0.69
	run.arena.cataclysm_count = 0
	run.arena.tick(1.0 / 60.0)
	_check(run.arena.cataclysm_active and boss.brain_off, "no se canaliza el cataclismo")
	run.arena.cataclysm_t = 0.0
	run.arena.tick(1.0 / 60.0)
	_check(not run.arena.cataclysm_active and not boss.brain_off, "no se resuelve el cataclismo")

	boss.hp = boss.max_hp * 0.49
	run.arena.cataclysm_count = 1
	run.arena.cataclysm_cooldown = 30.0
	run.arena.tick(1.0 / 60.0)
	_check(run.arena.seal_active and run.arena.seals.size() == 3, "no aparecen los sellos del comandante")
	for seal in run.arena.seals:
		_kill(run, seal)
	run.arena.tick(1.0 / 60.0)
	_check(not run.arena.seal_active and boss.shield == 0.0, "romper los sellos no expone al comandante")

	run.arena.ash_t = 0.0
	run.arena.chain_cooldown = 0.0
	run.arena.tick(1.0 / 60.0)
	_check(run.arena.ash_active and run.arena.ash_zones.size() >= 2, "no aparecen las zonas seguras de ceniza")
	_check(run.arena.chain_t > 0.0, "el comandante no inicia la cadena")
	if not run.arena.ash_zones.is_empty():
		p.global_position = run.arena.ash_zones[0]
		run.arena.ash_timer = 0.0
		run.arena.tick(1.0 / 60.0)
		_check(not run.arena.ash_active, "no se resuelve el suelo de ceniza")
	run.arena.chain_t = 0.0
	run.arena.chain_cooldown = 0.0
	run.arena.tick(1.0 / 60.0)
	_check(run.arena.chain_t > 0.0, "no se reanuda la cadena del comandante")

	p.stats["arma_espada"] = 15
	run._count_kill(boss, p)
	run._victory()
	await _wait(5)
	_check(not run.over and run.portal != null, "al ganar debe abrirse un portal sin sacarte")
	run.player.global_position = run.portal.position + Vector3(0, 0, 1.0)
	run.use(run.player)
	await _wait(210)
	var recorded := Profile.new()
	recorded.path = PROFILE_PATH
	recorded.load_file()
	_check(run.won and recorded.mastery_rank("espada") >= 1, "la victoria no registra maestría")
	_check(recorded.data["logros"].has("corona") and recorded.data["logros"].has("pactado"),
		"la victoria no suma los logros de comandante y pactos")
	run.free()


func _profile(path: String, pacts: Array) -> Profile:
	var profile := Profile.new()
	profile.path = path
	profile.data["pactos"] = pacts.duplicate()
	profile.earn(10000)
	return profile


func _start(seed_text: String, level: int, profile: Profile, chronicle = null):
	var resume := chronicle != null
	if chronicle == null:
		chronicle = Chronicle.new()
		chronicle.path = CHRONICLE_PATH
		chronicle.new_world(seed_text)
		chronicle.data["nivel"] = level
	var run = Run.new()
	if not is_instance_valid(run):
		startup_failed = true
		_check(false, "Run no se pudo cargar por errores en sus dependencias")
		return null
	run.chronicle = chronicle
	run.profile = profile
	run.seed_text = seed_text
	run.resume = resume
	root.add_child(run)
	await _wait(2)
	if not run.ready_done:
		startup_failed = true
		_check(false, "Run no termina _ready; revisa los SCRIPT ERROR del juego")
		run.free()
		return null
	for player in run.players:
		player.brain = func(_p): pass
		player.max_hp = 1000000.0
		player.hp = player.max_hp
	return run


func _kill(run, foe) -> void:
	foe.hp = 0.0
	foe.die(run.player)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", message)


func _cleanup() -> void:
	for path in [CHRONICLE_PATH, CHRONICLE_PATH + ".tmp", PROFILE_PATH, PROFILE_PATH + ".tmp", HERO_PATH]:
		DirAccess.remove_absolute(path)
