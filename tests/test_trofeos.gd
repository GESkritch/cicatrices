## Los jefes sueltan cosméticos: no se compran, se guardan y se ven puestos.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Luxury = preload("res://src/core/luxury.gd")
const Costumes = preload("res://src/actors/boss_costumes.gd")
const Model = preload("res://src/actors/model.gd")
const Check = preload("res://src/net/check.gd")

var errors := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _run() -> void:
	var profile := Profile.new()
	profile.path = "user://prueba_trofeos.json"
	DirAccess.remove_absolute(profile.path)
	profile.data["ceniza"] = 99999
	_check(Luxury.trophies().size() == 195, "faltan trofeos: %d" % Luxury.trophies().size())
	_check(not profile.wear("jefe_0"), "un trofeo se compra con ceniza")
	profile.claim_past(4)
	_check(profile.data["lujos"] == ["jefe_0", "jefe_1", "jefe_2"], "no cuentan los jefes ya vencidos")
	_check(Check.event("trofeo", ["jefe_3"]), "el aviso no viaja")

	# Todas las piezas se pueden poner sobre un personaje.
	var model = Model.new()
	root.add_child(model)
	model.setup({"heroe": {}})
	for id in Luxury.trophies():
		var slot: String = Luxury.ITEMS[id][0]
		if slot in ["cabeza_t", "espalda_t", "adorno_t"]:
			var before: int = model.head.get_child_count() + model.spine.get_child_count()
			Costumes.wear_trophies(model, {slot: id})
			_check(model.head.get_child_count() + model.spine.get_child_count() > before, "no se ve " + id)
	model.free()

	# Vencer al lugarteniente y al comandante del nivel 6.
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("TROFEOS")
	chronicle.data["nivel"] = 6
	var run = Run.new()
	run.chronicle = chronicle
	run.profile = profile
	run.seed_text = "TROFEOS"
	root.add_child(run)
	for i in 30:
		await physics_frame
	# Un enemigo común suelta un normal; un capitán, un épico.
	run.loot_luck = 100.0
	var common = run.fighters.filter(func(f): return not f in run.players and not f.data["capitan"] and not f.is_elite() and f.kind() != "sello")[0]
	common.don_used = true
	common.hp = 0.0
	common.die(run.player)
	_check(Luxury.drops(common.kind(), "n")[0] in profile.data["lujos"], "el enemigo común no suelta nada")
	var captain = run.fighters.filter(func(f): return not f in run.players and f != run.boss and f.data["capitan"] and not f.data.get("subjefe", false) and f.is_alive())[0]
	captain.don_used = true
	captain.hp = 0.0
	captain.die(run.player)
	_check(Luxury.drops(captain.kind(), "e")[0] in profile.data["lujos"], "el capitán no suelta un épico")
	_check(Check.event("botin", ["lobo", "n"]), "el botín no viaja")
	run.loot_luck = 0.0
	var sub = run.lieutenant
	sub.don_used = true
	sub.hp = 0.0
	sub.die(run.player)
	var boss = run.boss
	boss.don_used = true
	boss.hp = 0.0
	boss.die(run.player)
	for i in 10:
		await physics_frame
	_check(Luxury.sub_drop(6) in profile.data["lujos"], "el lugarteniente no suelta nada")
	_check(Luxury.boss_drop(6) in profile.data["lujos"], "el comandante no suelta nada")
	_check(profile.wear(Luxury.boss_drop(6)), "no se puede poner")
	# En partida se lleva puesto (no solo en "Mi personaje").
	run.free()
	var plain := await _pieces(chronicle, profile, {})
	var dressed := await _pieces(chronicle, profile, {"cabeza_t": "jefe_0"})
	_check(dressed > plain, "en partida no se ve lo puesto: %d %d" % [plain, dressed])

	DirAccess.remove_absolute(profile.path)
	print("trofeos: %d errores" % errors)
	quit(1 if errors else 0)


## Cuántas piezas cuelgan de la cabeza del jugador en una partida nueva.
func _pieces(chronicle, profile, worn: Dictionary) -> int:
	profile.data["puesto"] = worn
	var run = Run.new()
	run.chronicle = chronicle
	run.profile = profile
	run.seed_text = "TROFEOS"
	root.add_child(run)
	for i in 10:
		await physics_frame
	var count: int = run.player.model.head.get_child_count()
	run.free()
	return count
