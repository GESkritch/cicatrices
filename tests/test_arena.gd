extends SceneTree

const Arena = preload("res://src/world/arena.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Sello = preload("res://src/actors/foes/sello.gd")


class FakeBoss:
	extends Node3D
	var max_hp := 1000.0
	var hp := 1000.0
	var damage_mult := 1.05
	var vulnerable := 1.0
	var shield := 0.0
	var shield_t := 0.0
	var special := ""
	var state := "libre"
	var state_t := 0.0
	var stun_time := 0.0
	var brain_off := false
	var reaction := ""

	func is_alive() -> bool:
		return hp > 0.0

	func end_special(_wait: float) -> void:
		special = ""

	func _react_with(anim: String, _time: float) -> void:
		reaction = anim

	func heal(amount: float) -> void:
		hp = minf(max_hp, hp + amount)


class FakePlayer:
	extends Node3D
	var team := 0
	var hp := 1000.0
	var damage_taken := 0.0
	var knock := Vector3.ZERO
	var move: Dictionary = {}
	var weapon_id := "espada"

	func is_alive() -> bool:
		return hp > 0.0

	func take_hit(_attacker, amount: float, _opts: Dictionary) -> String:
		damage_taken += amount
		hp -= amount
		return "golpe"


class FakeFoe:
	extends RefCounted
	var data: Dictionary
	var alive := true

	func is_alive() -> bool:
		return alive


class FakeRun:
	extends Node
	var map: Dictionary
	var seed_text := "PRUEBA"
	var level := 1
	var players: Array = []
	var lore: Dictionary = {}
	var client := false
	var boss
	var hud
	var line_clear := true
	var events: Array = []
	var spawned: Array = []
	var hit_count := 0
	var beam_count := 0

	func relay(name: String, args: Array) -> void:
		events.append([name, args])

	func clear_line(_from, _to) -> bool:
		return line_clear

	func is_champion(_foe) -> bool:
		return false

	func _on_hit(_attacker, _victim, _result: String, _amount: float) -> void:
		hit_count += 1

	func _soldier(id: String, _rng: RandomNumberGenerator, _job := "") -> Dictionary:
		return {"id": id}

	func _spawn(data: Dictionary, _cell: Vector2i, _offset: Vector3):
		var foe := FakeFoe.new()
		foe.data = data
		spawned.append(foe)
		return foe

	func _entry(foe: FakeFoe) -> Dictionary:
		return {"datos": foe.data}

	func beam(_from, _to, _color: Color) -> void:
		beam_count += 1

	func sparks(_at: Vector3, _color: Color, _count: int, _speed: float) -> void:
		pass


var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_build_and_lessons()
	_test_pillar_and_equilibrium()
	_test_cataclysm()
	_test_seals()
	_test_ash_and_chain()
	_test_seal_enemy()
	await physics_frame
	print("arena: %d errores" % errors)
	quit(1 if errors else 0)


func _test_build_and_lessons() -> void:
	var first := _arena("ARENA-LECCIONES", 12)
	var second := _arena("ARENA-LECCIONES", 12)
	first.build()
	second.build()
	_check(first.pillars.size() == 4, "la sala no tiene cuatro columnas")
	_check(first.pillar_positions == second.pillar_positions, "las columnas no son deterministas")
	for pillar in first.pillars:
		_check(pillar.collision_layer == 1 and pillar.get_node("Colision").shape.height >= 2.8,
			"columna sin colisión sólida y alta")
		var local: Vector3 = pillar.position - Fortress.center(first.run.map["boss"])
		_check(absf(local.x) > 2.5 and absf(local.z) > 2.5, "una columna ocupa una puerta")
	_check(first.lesson_nodes.size() >= 1 and first.lesson_nodes.size() <= 3, "cantidad de lecciones fuera de rango")
	_check(first.lesson_nodes.map(func(item): return [item["room"], item["id"]]) ==
		second.lesson_nodes.map(func(item): return [item["room"], item["id"]]), "las lecciones no son deterministas")
	var lesson: Dictionary = first.lesson_nodes[0]
	var player := _player()
	first.run.players = [player]
	player.global_position = Fortress.center(lesson["room"])
	first.tick(1.0 / 60.0)
	lesson["timer"] = 0.0
	if lesson["id"] in ["cataclismo", "cadena", "sellos"]:
		first.run.line_clear = false
	elif lesson["id"] == "ceniza":
		player.global_position = lesson["safe"][0]
	else:
		player.global_position = Fortress.center(lesson["room"]) + Vector3(7, 0, 0)
	first.tick(1.0 / 60.0)
	_check(lesson["done"] and first.learned.has(lesson["id"]), "completar una lección no registra lo aprendido")
	_check(is_equal_approx(first.warning_multiplier(lesson["id"]), 1.15), "la lección no prolonga su aviso un 15 %")
	player.free()
	first.learn("cadena")
	_check(is_equal_approx(first.warning_multiplier("cadena"), 1.15), "la lección no alarga el aviso")
	_check(first.intel().size() == 1 and "columna" in first.intel()[0], "la inteligencia no explica cómo evitarlo")
	first.break_pillar(0)
	_check(first.pillar_broken[0], "no se marcó la columna rota")
	_check(first.run.events.size() == 1 and first.run.events[0] == ["abrir", ["columna_0"]],
		"no se retransmitió la columna rota")
	_free_arena(first)
	_free_arena(second)


func _test_pillar_and_equilibrium() -> void:
	var arena := _arena("EMBESTIDA", 1)
	arena.build()
	var boss := _boss()
	arena.run.boss = boss
	arena.start()
	var column: Vector3 = arena.pillar_positions[0]
	boss.special = "embestida"
	boss.global_position = column + Vector3(2.0, 0, 0)
	arena._boss_previous = column - Vector3(2.0, 0, 0)
	arena._boss_seen = true
	arena.tick(1.0 / 60.0)
	_check(arena.pillar_broken[0] and boss.state == "aturdido", "la embestida no rompió la columna y derribó al jefe")
	_check(is_equal_approx(boss.vulnerable, 1.4), "la columna no dejó vulnerable al jefe")

	var heavy := FakePlayer.new()
	heavy.move = {"nombre": "cargado"}
	arena.boss_hit(heavy, "golpe", 200.0)
	arena.tick(1.0 / 60.0)
	_check(boss.state == "aturdido" and is_equal_approx(boss.stun_time, 4.0),
		"el equilibrio no derribó al jefe")
	heavy.free()
	boss.free()
	_free_arena(arena)


func _test_cataclysm() -> void:
	var arena := _arena("CATACLISMO", 3)
	arena.build()
	var boss := _boss()
	arena.run.boss = boss
	var player := _player()
	arena.run.players = [player]
	boss.hp = 650.0
	arena.start()
	arena.tick(1.0 / 60.0)
	_check(arena.cataclysm_active and boss.brain_off, "el cataclismo no se canalizó al 70 %")
	arena.cataclysm_t = 0.0
	arena.tick(1.0 / 60.0)
	_check(not boss.brain_off and player.damage_taken > 0.0 and arena.run.hit_count == 1,
		"el cataclismo no dañó al jugador descubierto")
	player.free()
	boss.free()
	_free_arena(arena)


func _test_seals() -> void:
	var arena := _arena("SELLOS", 5)
	arena.build()
	var boss := _boss()
	arena.run.boss = boss
	boss.hp = 490.0
	var player := _player()
	arena.run.players = [player]
	arena.cataclysm_count = 1
	arena.cataclysm_cooldown = 30.0
	arena.start()
	arena.tick(1.0 / 60.0)
	_check(arena.seals.size() == 3 and boss.shield > 0.0, "no aparecieron los tres sellos con escudo")
	for seal in arena.seals:
		seal.alive = false
	arena.tick(1.0 / 60.0)
	_check(not arena.seal_active and boss.state == "aturdido" and boss.shield == 0.0,
		"romper los sellos no quitó el escudo ni derribó al jefe")
	player.free()
	boss.free()
	_free_arena(arena)

	var timeout_arena := _arena("SELLOS-TARDE", 5)
	timeout_arena.build()
	var timeout_boss := _boss()
	timeout_arena.run.boss = timeout_boss
	timeout_boss.hp = 490.0
	var target := _player()
	timeout_arena.run.players = [target]
	timeout_arena.cataclysm_count = 1
	timeout_arena.cataclysm_cooldown = 30.0
	timeout_arena.start()
	timeout_arena.tick(1.0 / 60.0)
	timeout_arena.seal_t = 0.0
	timeout_arena.tick(1.0 / 60.0)
	_check(timeout_boss.hp > 490.0 and target.damage_taken > 0.0,
		"el vencimiento de los sellos no curó al jefe ni hizo estallar")
	target.free()
	timeout_boss.free()
	_free_arena(timeout_arena)


func _test_ash_and_chain() -> void:
	var arena := _arena("CENIZA", 12)
	arena.build()
	var boss := _boss()
	arena.run.boss = boss
	var player := _player()
	player.global_position = Vector3(12, 0, 0)
	arena.run.players = [player]
	arena.ash_t = 0.0
	arena.chain_cooldown = 0.0
	arena.start()
	arena.tick(1.0 / 60.0)
	_check(arena.ash_active and arena.ash_zones.size() == 2, "no aparecieron los círculos seguros")
	_check(arena.run.events.any(func(event): return event[0] == "zona" and event[1][3] == false),
		"no se retransmitieron los círculos seguros")
	_check(arena.chain_t > 0.0 and arena.run.beam_count > 0, "no se encadenó al jugador más lejano")
	arena.run.line_clear = false
	arena.tick(1.0 / 60.0)
	_check(arena.chain_t == 0.0, "la columna no cortó la cadena")
	player.free()
	boss.free()
	_free_arena(arena)


func _test_seal_enemy() -> void:
	var world := FakeRun.new()
	var data := EnemyGen.make("SELLO-TEST", "sello_test")
	data["tipo"] = "sello"
	data["debilidad"] = "lento"
	data["fortaleza"] = "inquebrantable"
	var chronicle := Chronicle.new()
	chronicle.new_world("SELLO-TEST")
	var foe := Sello.new()
	root.add_child(foe)
	foe.world = world
	foe.setup(data, chronicle.tactics(data), 3)
	foe.dress()
	foe.awake = true
	var player := _player()
	_check(is_equal_approx(foe.max_hp, 78.0) and foe.team == 1 and foe.base_speed == 0.0
		and foe.brain_off and foe.model != null and not foe.model.visible and foe.ember != null,
		"el sello no es un brasero inmóvil con su brasa")
	foe.stun(2.0)
	var before := foe.hp
	var result: String = foe.take_hit(player, 10.0, {"arma": "espada"})
	_check(result == "golpe" and foe.hp < before and foe.state == "libre",
		"el sello no recibe golpes o entra en aturdimiento")
	player.free()
	foe.free()
	world.free()


func _arena(seed_text: String, level: int) -> Arena:
	var arena := Arena.new()
	var path := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var rooms := {}
	for cell in path:
		rooms[cell] = {"type": "patio", "doors": [], "main": true}
	var world := FakeRun.new()
	world.seed_text = seed_text
	world.level = level
	world.map = {"boss": Vector2i(3, 0), "start": Vector2i.ZERO, "path": path, "rooms": rooms}
	arena.run = world
	root.add_child(arena)
	return arena


func _boss() -> FakeBoss:
	var boss := FakeBoss.new()
	root.add_child(boss)
	return boss


func _player() -> FakePlayer:
	var player := FakePlayer.new()
	root.add_child(player)
	return player


func _free_arena(arena: Arena) -> void:
	var world = arena.run
	arena.free()
	if is_instance_valid(world):
		world.free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)
