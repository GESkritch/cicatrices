## Un asalto a la fortaleza: mapa, jugador, enemigos, memoria y reglas.
extends Node

const Player = preload("res://src/actors/player.gd")
const Enemy = preload("res://src/actors/enemy.gd")
const Boss = preload("res://src/actors/boss.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Hud = preload("res://src/ui/hud.gd")
const Sfx = preload("res://src/ui/sfx.gd")
const Body = preload("res://src/actors/body.gd")
const SwingFx = preload("res://src/world/swing_fx.gd")
const Bolt = preload("res://src/world/bolt.gd")
const MapGen = preload("res://src/core/map_gen.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Settings = preload("res://src/core/settings.gd")
const Check = preload("res://src/net/check.gd")
const Boons = preload("res://src/core/boons.gd")
const Abilities = preload("res://src/actors/abilities.gd")

signal ended(won: bool, summary: String)
signal boss_fight

var seed_text := "PRUEBA"
var chronicle  # Chronicle
var resume := false  # continuar el asalto guardado
var fighters: Array = []
var player  # el de este PC
var players: Array = []  # uno, o dos en partida con un amigo
var net  # Net, solo en partida de dos
var client := false  # PC del invitado: solo dibuja lo que manda el anfitrión
var world_data: Dictionary = {}  # lo que mandó el anfitrión
var hero: Dictionary = {}
var guest_hero: Dictionary = {}
var damage_factor := 1.0
var hp_factor := 1.0
var revive_t := 0.0
var last_killer: Dictionary = {}
var cleared := {}  # salas ya limpiadas
var kills := 0
var ready_done := false
var boss
var fortress
var hud
var sfx
var map: Dictionary
var room := Vector2i(999, 999)
var visited := {}
var used := {}  # fuentes y armerías ya usadas
var dead := {}  # enemigos que ya no están en este asalto
var summary := ""
var time := 0.0
var spike_hit_t := 0.0
var end_t := -1.0
var won := false
var over := false
var sealed := false
var altar_cell := Vector2i(999, 999)
var altar: Node3D
var ember: Node3D  # la brasa que quedó donde caíste la última vez
var ash: CPUParticles3D
var freeze_until := 0  # pausa brevísima al conectar un golpe fuerte (milisegundos reales)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if client:
		_ready_client()
		return
	if not chronicle:
		chronicle = Chronicle.new()
		chronicle.path = "user://prueba_asalto.json"
		chronicle.new_world(seed_text)
	var saved = chronicle.data["asalto"] if resume else null
	if saved:
		seed_text = saved["semilla"]
	var factors: Array = Settings.DIFFICULTY[Settings.get_value("dificultad")]
	hp_factor = factors[0] * (1.5 if net else 1.0)  # dos jugadores: enemigos más duros
	damage_factor = factors[1]
	_build()
	player = _add_player(hero, "p0", true)
	if net:
		var friend = _add_player(guest_hero, "p1", false)
		friend.remote = true
		friend.global_position += Vector3(2.0, 0, 0)
	if saved:
		_restore(saved)
	_spawn_enemies()
	if saved:
		_restore_enemies(saved)
	ready_done = true
	if net:
		net.send_world(_world())
		sfx.relay = relay
		hud.relay = relay
	_welcome()


func _ready_client() -> void:
	seed_text = world_data["semilla"]
	chronicle = Chronicle.new()
	chronicle.path = ""  # el invitado no guarda nada
	chronicle.data = world_data["cronica"]
	_build()
	_add_player(world_data["heroes"][0], "p0", false).puppet = true
	player = _add_player(world_data["heroes"][1], "p1", true)
	player.puppet = true
	player.send = net.send_action
	for p in players:
		p.net_pos = p.global_position
	for entry in world_data["enemigos"]:
		_spawn_puppet(entry)
	ready_done = true
	_welcome()


func _build() -> void:
	_environment()
	map = MapGen.generate(seed_text)
	fortress = Fortress.new()
	add_child(fortress)
	fortress.banner = {"carmesí": "banner_red", "esmeralda": "banner_green", "turquesa": "banner_blue", "violeta": "banner_blue",
		"ocre": "banner_yellow", "óxido": "banner_brown", "hueso": "banner_white", "ceniza": "banner_white"}[chronicle.data["fortaleza"]["color"]]
	fortress.build(map, seed_text, chronicle.data["fortaleza"]["rasgos"])
	_build_altar()
	_build_ember()
	hud = Hud.new()
	add_child(hud)
	hud.minimap.map = map
	sfx = Sfx.new()
	add_child(sfx)


func _welcome() -> void:
	var traits: Array = chronicle.data["fortaleza"]["rasgos"]
	hud.message_local("%s — nivel %d. Manda %s." % [chronicle.data["fortaleza"]["nombre"], chronicle.data["fortaleza"]["nivel"], chronicle.commander()["nombre"]])
	if not traits.is_empty():
		hud.message_local("Bajo su mando la fortaleza tiene: %s." % ", ".join(traits))


func _add_player(look: Dictionary, id: String, is_local: bool):
	var p = Player.new()
	p.hero = look
	p.local = is_local
	p.net_id = id
	_add(p, Fortress.center(map["start"]) + Vector3(0, 0, 4))
	p.hit_landed.connect(_on_hit)
	p.died.connect(_on_player_died)
	players.append(p)
	return p


## Todo lo que el invitado necesita para montar la misma fortaleza.
func _world() -> Dictionary:
	var list: Array = []
	for f in fighters:
		if not f in players:
			list.append(_entry(f))
	return {"semilla": seed_text, "cronica": chronicle.data.duplicate(true), "enemigos": list,
		"heroes": [hero, guest_hero]}


func _entry(f) -> Dictionary:
	return {"datos": f.data.duplicate(true), "tacticas": f.tactics.duplicate(true), "jefe": f == boss,
		"pos": f.global_position, "vida": f.hp, "vida_max": f.max_hp}


func _spawn_puppet(entry: Dictionary) -> void:
	var foe = Boss.new() if entry["jefe"] else Enemy.new()
	foe.setup(entry["datos"], entry["tacticas"])
	foe.puppet = true
	_add(foe, entry["pos"])
	foe.net_pos = entry["pos"]
	foe.max_hp = entry["vida_max"]
	foe.hp = entry["vida"]
	foe.dress()
	if entry["jefe"]:
		boss = foe


func _restore(saved: Dictionary) -> void:
	# Primero las mejoras; después, las cifras guardadas mandan.
	for id in saved.get("mejoras", []):
		if Boons.DATA.has(id):
			Boons.apply(player, id)
	player.rebirth = int(saved.get("brasa", player.rebirth))
	player.offer = saved.get("oferta", []).filter(func(id): return Boons.DATA.has(id))
	player.pending = int(saved.get("en_cola", 0))
	kills = int(saved.get("bajas", 0))
	time = float(saved.get("duracion", 0.0))
	for key in saved.get("limpias", []):
		cleared[str_to_var(key)] = true
	player.max_hp = saved["vida_max"]
	player.hp = saved["vida"]
	player.damage_mult = saved["dano"]
	player.equip(saved["arma"])
	player.abilities.flasks = int(saved.get("frascos", 2))
	for id in saved["muertos"]:
		dead[id] = true
	for key in saved["usados"]:
		used[str_to_var(key)] = true
	for key in saved["visitadas"]:
		visited[str_to_var(key)] = true
	var cell: Vector2i = str_to_var(saved["sala"])
	if cell == map["boss"]:
		cell = map["path"][-2]
	player.global_position = Fortress.center(cell) + Vector3(0, 0, 3)


func store() -> void:
	if client or over or not player.is_alive():
		return
	chronicle.data["asalto"] = {"semilla": seed_text, "vida": player.hp, "vida_max": player.max_hp,
		"dano": player.damage_mult, "brasa": player.rebirth, "frascos": player.abilities.flasks, "mejoras": player.boons.duplicate(),
		"oferta": player.offer.duplicate(), "en_cola": player.pending, "bajas": kills, "duracion": time,
		"limpias": cleared.keys().map(func(c): return var_to_str(c)), "arma": player.weapon_id, "muertos": dead.keys(),
		"usados": used.keys().map(func(c): return var_to_str(c)),
		"visitadas": visited.keys().map(func(c): return var_to_str(c)),
		"sala": var_to_str(room if map["rooms"].has(room) else map["start"]),
		"vivos": _snapshot()}
	chronicle.save()


## Vida y posición de los enemigos que siguen en pie, para que continuar no los cure.
func _snapshot() -> Dictionary:
	var out := {}
	for f in fighters:
		if not f in players and f.is_alive():
			var pos: Vector3 = f.global_position
			out[f.data["id"]] = [f.hp, pos.x, pos.z, f.wound_recorded]
	return out


func _restore_enemies(saved: Dictionary) -> void:
	var alive: Dictionary = saved.get("vivos", {})
	if boss and (alive.has("ayuda_0") or alive.has("ayuda_1") or dead.has("ayuda_0") or dead.has("ayuda_1")):
		boss.called_help = true
		for i in 2:
			if alive.has("ayuda_%d" % i):
				_spawn_helper(i)
	for f in fighters:
		if f in players or not alive.has(f.data["id"]):
			continue
		var state: Array = alive[f.data["id"]]
		f.hp = clampf(float(state[0]), 1.0, f.max_hp)
		f.global_position = Vector3(float(state[1]), 0, float(state[2]))
		f.wound_recorded = bool(state[3])


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var grim: bool = Settings.get_value("estilo") == "sombrío"
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.018, 0.016, 0.018) if grim else Color(0.03, 0.035, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.47, 0.5) if grim else Color(0.48, 0.52, 0.72)
	e.ambient_light_energy = 0.32 if grim else 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if grim:  # apagado y contrastado; los avisos rojos siguen destacando
		e.tonemap_exposure = 0.68
		e.adjustment_enabled = true
		e.adjustment_saturation = 0.68
		e.adjustment_contrast = 1.12
	var high: bool = Settings.get_value("calidad") == "alta"
	if is_inside_tree():
		get_viewport().msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	e.glow_enabled = high
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.1, 0.085, 0.075) if grim else Color(0.07, 0.08, 0.15)
	e.fog_density = 0.016 if grim else 0.008
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color = Color(0.82, 0.8, 0.82) if grim else Color(0.75, 0.82, 1.0)
	moon.light_energy = 0.25 if grim else 0.45
	moon.shadow_enabled = high
	add_child(moon)
	if grim:
		_build_ash(90 if high else 35)


func _add(f, pos: Vector3) -> void:
	f.world = self
	add_child(f)
	f.global_position = pos
	fighters.append(f)


func _spawn(data: Dictionary, cell: Vector2i, offset: Vector3, as_boss := false):
	if dead.has(data["id"]):
		return null
	var foe = Boss.new() if as_boss else Enemy.new()
	var enemy_data := data
	if as_boss:
		data["es_comandante"] = true
	else:
		data.erase("es_comandante")
	foe.setup(enemy_data, chronicle.tactics(enemy_data))
	foe.max_hp *= hp_factor
	foe.hp = foe.max_hp
	foe.damage_mult *= damage_factor
	foe.home = cell
	foe.sight = 14.0 if as_boss else 11.0
	_add(foe, Fortress.center(cell) + offset)
	foe.dress()
	foe.died.connect(_on_enemy_died)
	foe.escaped.connect(_on_enemy_escaped)
	foe.hit_landed.connect(_on_hit)
	return foe


func _spawn_enemies() -> void:
	var r := SeedUtil.rng(seed_text, "capitanes")
	var candidates: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono", "fuente"])
	var free: Array = candidates.duplicate()
	var captains: Array = chronicle.living().filter(func(e): return e["id"] != chronicle.data["comandante"])
	captains.sort_custom(func(a, b): return a["id"] < b["id"])
	var placed := {}  # id -> celda
	for i in mini(4, captains.size()):
		var e: Dictionary = captains.pop_at(r.randi_range(0, captains.size() - 1))
		var cell = null
		for friend in Relations.of(chronicle.data["relaciones"], e["id"], "aliado"):
			if placed.has(friend) and r.randf() < 0.6:
				cell = placed[friend]
		if cell == null:
			if free.is_empty():
				break
			cell = free.pop_at(r.randi_range(0, free.size() - 1))
		placed[e["id"]] = cell
		_spawn(e, cell, Vector3(2.5 if placed.values().count(cell) > 1 else 0.0, 0, -3))

	var level: int = chronicle.data["fortaleza"]["nivel"]
	for cell in candidates:
		var info: Dictionary = map["rooms"][cell]
		var rr := SeedUtil.rng(seed_text, "guardia %d" % info["index"])
		var amount := rr.randi_range(2, 3)
		if "guardias" in chronicle.data["fortaleza"]["rasgos"]:
			amount += 1
		if cell in placed.values():
			amount -= 1
		for i in amount:
			var soldier := EnemyGen.make(seed_text, "s%d_%d" % [info["index"], i], false, level / 2)
			_spawn(soldier, cell, Vector3(-3.0 + 3.0 * i, 0, -1.5 - (i % 2) * 2.0))
	boss = _spawn(chronicle.commander(), map["boss"], Vector3(0, 0, -4), true)


func summon_help(leader) -> void:
	hud.say(leader.display_name, "¡A mí, mis guardias!")
	sfx.play("aviso")
	for i in 2:
		_spawn_helper(i)
	store()


func _spawn_helper(i: int) -> void:
	var soldier := EnemyGen.make(seed_text, "ayuda_%d" % i, false, int(chronicle.data["fortaleza"]["nivel"]) / 2)
	var foe = _spawn(soldier, map["boss"], Vector3(-6.0 + 12.0 * i, 0, 4))
	if foe:
		foe.awake = true
		if ready_done:
			relay("aparece", [_entry(foe)])


## Para no abrumar: como mucho dos enemigos atacando a la vez.
func may_attack(who) -> bool:
	var busy := 0
	for f in fighters:
		if f != who and f.team != 0 and f.state == "ataque":
			busy += 1
	return busy < players.size() + 1


func escape_point(who, from: Vector3) -> Vector3:
	var cell := Fortress.cell_of(who.global_position)
	var c := Fortress.center(cell)
	var best: Vector3 = c + (who.global_position - from).normalized() * 8.0
	var score := -999.0
	if not map["rooms"].has(cell) or sealed:
		return best
	for d in map["rooms"][cell]["doors"]:
		var door := c + Vector3(d.x, 0, d.y) * 9.5
		var value := door.distance_to(from) - door.distance_to(who.global_position)
		if value > score:
			score = value
			best = door if who.global_position.distance_to(door) > 1.2 else c + Vector3(d.x, 0, d.y) * Fortress.SIZE
	return best


func _name_of(id: String) -> String:
	return chronicle.enemy(id).get("nombre", "?")


func on_enemy_awake(foe) -> void:
	var line: String = chronicle.greeting(foe.data)
	if line != "":
		hud.say(foe.display_name, line)
	if not foe.data["capitan"]:
		return
	for other in fighters:
		if other.team == 0 or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 18.0:
			continue
		var rel: String = foe.related(other)
		if rel == "aliado":
			hud.message("%s y %s son aliados." % [foe.display_name, other.display_name])
			other.awake = true
		elif rel == "rival":
			hud.message("%s y %s son rivales: sus golpes pueden herirse entre sí." % [foe.display_name, other.display_name])


func on_enemy_flees(foe) -> void:
	hud.say(foe.display_name, "¡Esto no acaba aquí!")


func _on_enemy_escaped(foe) -> void:
	if not foe.is_alive():
		return
	dead[foe.data["id"]] = true
	var kept: Dictionary = chronicle.fled(foe.data)
	dead[kept["id"]] = true
	hud.message("%s escapó y recordará lo ocurrido." % kept["nombre"])
	var home: Vector2i = foe.home
	_remove(foe)
	_check_cleared(home)
	store()


func _remove(foe) -> void:
	for p in players:
		if p.target == foe:
			p.target = null
	relay("fuera", [foe.net_id])
	fighters.erase(foe)
	foe.queue_free()


func discover(foe, key: String, text: String) -> void:
	float_text(foe.global_position + Vector3(0, 2.6, 0), text, Color(1.0, 0.85, 0.2) if key == "sabe_debilidad" else Color(0.7, 0.75, 0.85))
	foe.data[key] = true
	relay("sabe", [foe.net_id, key])


# --- mejoras ---

## La primera, tercera, quinta... sala limpiada da a cada jugador una mejora a elegir.
func _check_cleared(cell: Vector2i) -> void:
	if cell == map["boss"] or cleared.has(cell):
		return
	if fighters.any(func(f): return f.team != 0 and f.is_alive() and f.home == cell):
		return
	cleared[cell] = true
	if cleared.size() % 2 == 1:
		for p in players:
			p.pending += 1
			_next_offer(p)


func _next_offer(p) -> void:
	if not p.offer.is_empty() or p.pending <= 0:
		return
	p.pending -= 1
	p.offer = Boons.offer(seed_text, p.boons.size(), p.net_id, p.boons)


func choose_boon(p, index: int) -> void:
	if index < 0 or index >= p.offer.size() or not p.is_alive():
		return
	var id: String = p.offer[index]
	p.offer = []
	Boons.apply(p, id)
	tell(p, "Mejora: %s. %s." % Boons.DATA[id])
	sfx.play("desvio")
	_next_offer(p)
	store()


# --- altar: vida máxima a cambio de una mejora ---

const ALTAR_PRICE := 25.0


func _build_altar() -> void:
	var rooms: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono", "fuente", "armeria"])
	if rooms.is_empty():
		return
	var r := SeedUtil.rng(seed_text, "altar")
	altar_cell = rooms[r.randi_range(0, rooms.size() - 1)]
	altar = Node3D.new()
	altar.position = Fortress.center(altar_cell) + Vector3(-4.5, 0, 4.5)
	add_child(altar)
	Body.box(altar, Vector3(1.4, 0.5, 1.4), Vector3(0, 0.25, 0), Body.material(Color(0.22, 0.2, 0.25)))
	Body.box(altar, Vector3(0.8, 0.5, 0.8), Vector3(0, 0.75, 0), Body.material(Color(0.3, 0.27, 0.32)))
	var glow := Node3D.new()
	glow.name = "brillo"
	altar.add_child(glow)
	Body.box(glow, Vector3(0.45, 0.45, 0.45), Vector3(0, 1.55, 0), Body.material(Color(1.0, 0.2, 0.35), 2.5), Vector3(45, 0, 45))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.25, 0.35)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position.y = 1.8
	glow.add_child(light)


func near_altar(p) -> bool:
	return altar != null and not used.has(altar_cell) and p.global_position.distance_to(altar.position) < 2.6


func use_altar(p) -> void:
	if client or over or not p.is_alive() or not near_altar(p):
		return
	if p.max_hp - ALTAR_PRICE < 60.0:
		tell(p, "No te queda vida que entregar.")
		return
	used[altar_cell] = true
	p.max_hp -= ALTAR_PRICE
	p.hp = minf(p.hp, p.max_hp)
	p.pending += 1
	_next_offer(p)
	relay("altar", [])
	hud.message("El altar de ceniza cobra su precio a %s: menos vida, más poder." % p.display_name)
	sfx.play("golpazo")
	store()


# --- ceniza y brasa ---

## Ceniza que cae siempre alrededor del jugador.
func _build_ash(amount: int) -> void:
	ash = CPUParticles3D.new()
	ash.amount = amount
	ash.lifetime = 7.0
	ash.preprocess = 7.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(13, 1, 13)
	ash.direction = Vector3(0.3, -1, 0.1)
	ash.spread = 25.0
	ash.gravity = Vector3(0, -0.05, 0)
	ash.initial_velocity_min = 0.5
	ash.initial_velocity_max = 1.1
	var flake := BoxMesh.new()
	flake.size = Vector3(0.07, 0.016, 0.07)
	flake.material = Body.material(Color(0.72, 0.62, 0.55), 0.5)
	ash.mesh = flake
	ash.position.y = 6.0
	add_child(ash)


## Si caíste en el asalto anterior, tu brasa sigue a la misma altura del camino.
func _build_ember() -> void:
	var step: int = int(chronicle.data.get("brasa_caida", -1))
	if step < 0 or map["path"].size() < 3:
		return
	ember = Node3D.new()
	ember.position = Fortress.center(map["path"][clampi(step, 1, map["path"].size() - 2)]) + Vector3(3.5, 0, 3.5)
	add_child(ember)
	for i in 3:
		Body.box(ember, Vector3(0.22, 0.22, 0.22), Vector3(sin(i * 2.1) * 0.25, 0.15 + i * 0.3, cos(i * 2.1) * 0.25),
			Body.material(Color(1.0, 0.55, 0.12), 3.0), Vector3(45, i * 40, 45))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.position.y = 1.2
	ember.add_child(light)


func _take_ember(p) -> void:
	chronicle.data.erase("brasa_caida")
	_drop_ember()
	relay("brasa", [])
	p.heal(p.max_hp * 0.25)
	p.pending += 1
	_next_offer(p)
	hud.message("%s recupera la brasa perdida: elige una mejora." % p.display_name)
	sfx.play("desvio")
	store()
	chronicle.save()


func _drop_ember() -> void:
	if ember:
		ember.queue_free()
		ember = null


## Hasta dónde llegó el asalto por el camino al comandante.
func _depth() -> int:
	var depth := 1
	for i in map["path"].size():
		if visited.has(map["path"][i]):
			depth = maxi(depth, i)
	return depth


# --- golpes de las mejoras ---

## Un golpe extra (no rellena Furia ni vuelve a disparar otras mejoras).
func strike_one(user, foe, amount: float, push: float) -> void:
	var result: String = foe.take_hit(user, amount, {"arma": "habilidad", "sin_bloqueo": true, "empuje": push})
	var before: bool = user.no_fury
	user.no_fury = true
	_on_hit(user, foe, result, amount)
	user.no_fury = before


func burst(user, at: Vector3, radius: float, amount: float, push: float, except) -> void:
	shockwave(at, radius)
	for f in fighters.duplicate():
		if f != except and f.team != user.team and f.is_alive() and at.distance_to(f.global_position) <= radius:
			strike_one(user, f, amount, push)


func on_rebirth(p) -> void:
	shockwave(p.global_position, 3.5)
	float_text(p.global_position + Vector3(0, 3.0, 0), "¡Última brasa!", Color(1.0, 0.6, 0.2))
	tell(p, "La última brasa te sostiene. No habrá otra en este asalto.")
	for f in fighters:
		if f.team != 0 and f.is_alive() and f != boss and p.global_position.distance_to(f.global_position) < 3.5:
			f.stun(1.5)


# --- dos jugadores ---

func nearest_player(from: Vector3):
	var best = players[0]
	var dist := INF
	for p in players:
		if p.is_alive() and from.distance_to(p.global_position) < dist:
			dist = from.distance_to(p.global_position)
			best = p
	return best


func player_in(cell: Vector2i) -> bool:
	return players.any(func(p): return p.is_alive() and Fortress.cell_of(p.global_position) == cell)


## Mensaje solo para un jugador.
func tell(who, text: String) -> void:
	if who == player:
		hud.message_local(text)
	elif net:
		net.send_event("mensaje", [text])


func relay(name: String, args: Array) -> void:
	if net and not client and ready_done:
		net.send_event(name, args)


func guest_action(action: String, arg) -> void:
	if arg is Vector3 and not arg.is_finite():
		return
	if players.size() > 1 and players[1].is_alive() and not over:
		players[1].act(action, arg)


func guest_input(move: Vector3, sprint: bool, block: bool, yaw: float) -> void:
	if players.size() > 1 and move.is_finite() and is_finite(yaw):
		players[1].remote_input = {"move": Vector3(move.x, 0, move.z).limit_length(1.0), "sprint": sprint, "block": block, "yaw": yaw}


func remove_guest() -> void:
	if players.size() < 2:
		return
	var friend = players.pop_back()
	fighters.erase(friend)
	friend.queue_free()
	hud.message_local("Tu amigo salió de la partida.")
	if not over and not player.is_alive():
		_defeat()


func snapshot() -> Dictionary:
	var states := {}
	for f in fighters:
		states[f.net_id] = f.net_state()
	var extra: Array = []
	for p in players:
		var a = p.abilities
		var target_id := ""
		if p.target and is_instance_valid(p.target):
			target_id = p.target.net_id
		extra.append([a.fury, a.cooldowns, a.flasks, a.current, target_id, p.offer])
	return {"f": states, "j": extra, "t": time}


func apply_snapshot(state: Dictionary) -> void:
	if not (state.get("f") is Dictionary and state.get("j") is Array and Check.number(state.get("t"))):
		return
	var by_id := {}
	for f in fighters:
		by_id[f.net_id] = f
		if state["f"].has(f.net_id) and Check.fighter(state["f"][f.net_id], f == boss):
			f.net_apply(state["f"][f.net_id])
	for i in mini(players.size(), state["j"].size()):
		var a = players[i].abilities
		if not Check.extra(state["j"][i]):
			continue
		var extra: Array = state["j"][i]
		a.fury = extra[0]
		a.cooldowns = extra[1]
		a.flasks = extra[2]
		a.current = extra[3]
		players[i].target = by_id.get(extra[4])
		players[i].offer = extra[5]
	time = state["t"]


## Lo que pasó en el PC del anfitrión y hay que ver u oír aquí.
func on_event(name: String, args: Array) -> void:
	if not Check.event(name, args):
		return
	var by_id := {}
	for f in fighters:
		by_id[f.net_id] = f
	match name:
		"sonido":
			sfx.play_local(args[0])
		"mensaje":
			hud.message_local(args[0])
		"habla":
			hud.say_local(args[0], args[1])
		"texto":
			float_text(args[0], args[1], args[2])
		"chispas":
			sparks(args[0], args[1], args[2], args[3])
		"onda":
			shockwave(args[0], args[1])
		"saeta":
			_bolt(null, 0.0, args[0], args[1], args[2])
		"altar":
			used[altar_cell] = true
		"brasa":
			_drop_ember()
		"letrero":
			hud.banner(args[0], args[1])
		"rejas":
			if not map["rooms"].has(args[0]):
				return
			fortress.seal(args[0], true)
			sealed = true
			boss_fight.emit()
		"marca":
			if boss:
				boss.make_mark(args[0], args[1], args[2])
		"sin_marca":
			if boss:
				boss.clear_mark()
		"aparece":
			_spawn_puppet(args[0])
		"fuera":
			if by_id.has(args[0]) and not by_id[args[0]] in players:
				_remove(by_id[args[0]])
		"sabe":
			if by_id.has(args[0]) and not by_id[args[0]] in players:
				by_id[args[0]].data[args[1]] = true
		"cicatriz":
			if by_id.has(args[0]) and not by_id[args[0]] in players:
				by_id[args[0]].model._scars([args[1]])
		"fin":
			over = true
			ended.emit(args[0], args[1])


func on_finisher(foe) -> void:
	hitstop(170)
	player.shake = 0.35
	float_text(foe.global_position + Vector3(0, 3.0, 0), "¡REMATE!", Color(1.0, 0.5, 0.2))
	sparks(foe.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.3), 45, 9.0)
	sfx.play("golpazo")


func shoot(from_fighter, damage: float) -> void:
	var at: Vector3 = from_fighter.global_position + Vector3(0, 1.2, 0) + from_fighter.forward() * 0.4
	var hostile: bool = from_fighter.team != 0
	_bolt(from_fighter, damage, at, from_fighter.forward(), hostile)
	relay("saeta", [at, from_fighter.forward(), hostile])
	sfx.play("tajo" if hostile else "desvio")


func _bolt(from_fighter, damage: float, at: Vector3, direction: Vector3, hostile: bool) -> void:
	var bolt = Bolt.new()
	bolt.owner_fighter = from_fighter
	bolt.damage = damage
	bolt.direction = direction
	bolt.hostile = hostile
	bolt.position = at
	add_child(bolt)


## Como mucho un ballestero apuntando por cada jugador.
func may_shoot(who) -> bool:
	var aiming := 0
	for f in fighters:
		if f != who and f != boss and f.team != 0 and f.state == "especial":
			aiming += 1
	return aiming < players.size()


func clear_line(from, to) -> bool:
	var up := Vector3(0, 1.2, 0)
	var query := PhysicsRayQueryParameters3D.create(from.global_position + up, to.global_position + up, 1)
	return from.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func hitstop(msec: int) -> void:
	if net or DisplayServer.get_name() == "headless":
		return  # con dos jugadores el tiempo no se detiene
	freeze_until = maxi(freeze_until, Time.get_ticks_msec() + msec)
	Engine.time_scale = 0.05


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## La Furia sube al golpear, al aguantar y sobre todo al desviar.
func _gain_fury(attacker, victim, result: String) -> void:
	if attacker in players and result in ["golpe", "roto"]:
		attacker.heal(attacker.lifesteal)  # también con las habilidades
	if attacker in players and not attacker.no_fury and result in ["golpe", "roto"]:
		attacker.abilities.gain(9.0 * attacker.fury_mult)
	elif victim in players and result == "desvio":
		victim.abilities.gain(25.0 * victim.fury_mult)
	elif victim in players and result in ["golpe", "roto", "bloqueado"]:
		victim.abilities.gain(4.0 * victim.fury_mult)


func _on_hit(attacker, victim, result: String, amount: float) -> void:
	_gain_fury(attacker, victim, result)
	if victim in players and result == "desvio" and victim.boons.has("trueno"):
		# Al que fue desviado no se le toca: así no se le acorta el aturdimiento.
		burst(victim, victim.global_position, 3.5, 18.0 * victim.damage_mult, 9.0, attacker)
	if attacker in players and result in ["golpe", "roto"] and not attacker.no_fury and attacker.state == "ataque" \
			and attacker.boons.has("estallido") and attacker.burst_swing != attacker.swing_id \
			and attacker.combo_step == int(attacker.weapon["combo"]) - 1:
		attacker.burst_swing = attacker.swing_id
		burst(attacker, victim.global_position, 2.8, amount * 0.45, 5.0, victim)
	if attacker == player and result in ["golpe", "roto"]:
		var last: bool = player.combo_step == int(player.weapon["combo"]) - 1
		hitstop(90 if player.weapon_id == "martillo" else (75 if last else 40))
	elif result == "desvio":
		hitstop(90)
	var at: Vector3 = victim.global_position + Vector3(0, 1.3, 0)
	match result:
		"golpe", "roto":
			sfx.play("golpe")
			sparks(at, Color(1.0, 0.25, 0.15))
			float_text(at + Vector3(0, 0.7, 0), str(roundi(amount)), Color(1, 0.4, 0.3) if victim in players else Color.WHITE)
		"bloqueado":
			sfx.play("bloqueo")
			sparks(at, Color(0.8, 0.85, 1.0))
		"desvio":
			sfx.play("desvio")
			sparks(at, Color(1.0, 0.9, 0.4))
			float_text(at + Vector3(0, 0.7, 0), "¡Desvío!", Color(1.0, 0.9, 0.3))
		"esquivado":
			sfx.play("tajo")
	if attacker in players and result in ["golpe", "roto"] and victim.is_alive() and not victim.wound_recorded and victim.hp < victim.max_hp * 0.6:
		victim.wound_recorded = true
		chronicle.wounded(victim.data, attacker.weapon_id)
		victim.model._scars([attacker.weapon_id])
		relay("cicatriz", [victim.net_id, attacker.weapon_id])
		hud.message("%s queda marcado: lo recordará." % victim.display_name)
		if victim.data["capitan"]:
			chronicle.save()


func _on_enemy_died(foe, killer) -> void:
	sfx.play("muerte")
	dead[foe.data["id"]] = true
	kills += 1
	_check_cleared(foe.home)
	chronicle.killed(foe.data)
	if foe.data["capitan"] and foe != boss:
		for p in players:
			p.max_hp += 10.0
			p.heal(25.0)
		hud.message("Cae el capitán %s. Te fortaleces (+10 de vida máxima)." % foe.display_name)
	else:
		for p in players:
			p.heal(6.0)
	if foe.data["capitan"]:
		for other in fighters:
			if other.team == 0 or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 25.0:
				continue
			match Relations.between(chronicle.data["relaciones"], foe.data["id"], other.data["id"]):
				"aliado":
					other.tactics["agresion"] *= 1.5
					other.damage_mult *= 1.25
					hud.say(other.display_name, "¡%s! Pagarás por esto." % foe.display_name)
				"rival":
					hud.say(other.display_name, "Por fin %s deja de estorbar. Gracias... ahora muere." % foe.display_name)
	if foe == boss and killer:
		won = true
		end_t = 3.2
		for p in players:
			if not p.is_alive():
				p.revive(1.0)
			p.max_hp = 100000.0
			p.hp = 100000.0
		chronicle.data.erase("brasa_caida")
		summary = chronicle.victory()
		hud.banner("COMANDANTE CAÍDO", Color(0.95, 0.76, 0.32))
		over = true
	else:
		store()


func _on_player_died(fallen, killer) -> void:
	if over or client:
		return
	sfx.play("muerte")
	last_killer = {}
	if killer and not killer in players:
		last_killer = killer.data
		hud.say(killer.display_name, "Recordaré tu cara.")
	if players.any(func(p): return p.is_alive()):
		revive_t = 0.0
		hud.message("%s ha caído. Quédate a su lado para levantarlo." % fallen.display_name)
		return
	_defeat()


func _defeat() -> void:
	over = true
	last_killer.erase("es_comandante")
	chronicle.data["brasa_caida"] = _depth()
	hud.banner("HAS CAÍDO", Color(0.72, 0.1, 0.08))
	summary = chronicle.player_died(last_killer)
	end_t = 3.2


## Quien sigue en pie levanta al caído quedándose a su lado.
func _revive(delta: float) -> void:
	for down in players:
		if down.is_alive():
			continue
		var helped: bool = players.any(func(p): return p.is_alive() and p.global_position.distance_to(down.global_position) < 2.6)
		revive_t = revive_t + delta if helped else 0.0
		if revive_t >= 3.0:
			revive_t = 0.0
			down.revive(down.max_hp * 0.4)
			hud.message("%s vuelve a levantarse." % down.display_name)


func on_boss_attack(_who, name: String) -> void:
	sfx.play("aviso")
	hud.message("¡%s! Sal de la marca roja o esquiva." % name)


func _physics_process(delta: float) -> void:
	if end_t > 0.0:
		end_t -= delta
		if end_t <= 0.0:
			summary += "\n\nDuración %d:%02d · Enemigos vencidos: %d · Salas limpiadas: %d" % [int(time) / 60, int(time) % 60, kills, cleared.size()]
			for p in players:
				if not p.boons.is_empty():
					var owner_name: String = "Tus mejoras" if players.size() == 1 else "Mejoras de " + p.display_name
					summary += "\n%s: %s" % [owner_name, ", ".join(p.boons.map(func(id): return Boons.DATA[id][0]))]
			relay("fin", [won, summary])
			ended.emit(won, summary)
		return
	time += delta
	var cell := Fortress.cell_of(player.global_position)
	if cell != room and map["rooms"].has(cell):
		_enter(cell)
	var spikes: bool = fortress.set_spikes(time)
	if client or over:
		return
	_revive(delta)
	_seal_boss_room()
	for p in players:
		if p.is_alive():
			_use_room(p)
			if ember and p.global_position.distance_to(ember.position) < 2.0:
				_take_ember(p)
	spike_hit_t -= delta
	if spikes and spike_hit_t <= 0.0:
		for p in players:
			if p.is_alive() and fortress.on_spikes(p.global_position):
				spike_hit_t = 0.8
				p.hp -= 12.0
				p.flash_t = 0.12
				sfx.play("golpe")
				tell(p, "¡Los pinchos!")
				if p.hp <= 0.0 and not p._survive():
					p.hp = 0.0
					p.die(null)


## Las rejas se cierran cuando alguien ya está dentro de la sala del comandante.
func _seal_boss_room() -> void:
	if sealed or not boss or not boss.is_alive():
		return
	var center := Fortress.center(map["boss"])
	for p in players:
		var local: Vector3 = p.global_position - center
		if p.is_alive() and absf(local.x) < 8.0 and absf(local.z) < 8.0:
			sealed = true
			# El compañero entra también: nadie se queda fuera.
			for other in players:
				var away: Vector3 = other.global_position - center
				if absf(away.x) >= 8.0 or absf(away.z) >= 8.0:
					other.global_position = p.global_position
			fortress.seal(map["boss"], true)
			relay("rejas", [map["boss"]])
			for each in players:
				each.abilities.flasks = each.abilities.max_flasks
			hud.message("Las rejas caen. Aprietas los dientes: tus frascos vuelven a estar llenos.")
			sfx.play("golpazo")
			boss_fight.emit()
			return


func _use_room(p) -> void:
	var cell := Fortress.cell_of(p.global_position)
	var info: Dictionary = map["rooms"].get(cell, {})
	if info.is_empty() or used.has(cell) or p.global_position.distance_to(Fortress.center(cell)) >= 2.4:
		return
	if info["type"] == "fuente" and (p.hp < p.max_hp or p.abilities.flasks < p.abilities.max_flasks):
		used[cell] = true
		for each in players:
			each.heal(each.max_hp * 0.6)
			each.abilities.flasks = each.abilities.max_flasks
		hud.message("La fuente cura y rellena los frascos.")
		store()
	elif info["type"] == "armeria":
		used[cell] = true
		for each in players:
			each.damage_mult += 0.12
		hud.message("Armas afiladas: +12% de daño en este asalto.")
		store()


func _enter(cell: Vector2i) -> void:
	room = cell
	visited[cell] = true
	fortress.light_around(cell)
	hud.minimap.visited = visited
	hud.minimap.current = cell
	hud.minimap.queue_redraw()
	store()


func swing_fx(f) -> void:
	var last: bool = int(f.weapon["combo"]) > 1 and f.combo_step == int(f.weapon["combo"]) - 1
	SwingFx.spawn(self, f, last)
	if f.weapon_id == "martillo":
		sfx.play_local("golpazo")
		_particles(f.global_position + f.forward() * 2.0 + Vector3(0, 0.15, 0), Color(0.55, 0.45, 0.32), 30, 6.0)
		if f == player:
			player.shake = 0.25
	else:
		sfx.play_local("tajo")


func shockwave(at: Vector3, radius: float) -> void:
	relay("onda", [at, radius])
	player.shake = 0.3
	sfx.play_local("golpazo")
	SwingFx.ring(self, at, radius)
	_particles(at + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.1), int(radius * 25), radius * 2.0)


func sparks(at: Vector3, color: Color, amount := 14, speed := 5.0) -> void:
	relay("chispas", [at, color, amount, speed])
	_particles(at, color, amount, speed)


func _particles(at: Vector3, color: Color, amount: int, speed: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 90.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	mesh.material = Body.material(color, 2.0)
	p.mesh = mesh
	p.position = at
	add_child(p)
	p.finished.connect(p.queue_free)


func float_text(at: Vector3, text: String, color: Color) -> void:
	relay("texto", [at, text, color])
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 60
	l.outline_size = 14
	l.pixel_size = 0.007
	l.position = at
	add_child(l)
	var tween := l.create_tween()
	tween.tween_property(l, "position", at + Vector3(0, 1.0, 0), 0.7)
	tween.tween_callback(l.queue_free)


func _focus():
	var t = player.target
	if t and is_instance_valid(t):
		return t
	var best = null
	var dist := 9.0
	for f in fighters:
		if f.team != 0 and f.is_alive() and (f.awake or client):
			var d: float = player.global_position.distance_to(f.global_position)
			if d < dist:
				dist = d
				best = f
	return best


func _describe(foe) -> String:
	var e: Dictionary = foe.data
	var rank: String = {"soldado": "Ballestero" if foe.is_archer() else "Soldado", "capitan": "Capitán", "comandante": "COMANDANTE"}[foe.rank()]
	var text := "%s — %s %s, nivel %d%s\n%s (%s)  ·  Fuerte: %s  ·  Débil: %s" % [e["nombre"], rank, e["cuerpo"], e["nivel"],
		"  [FIJADO]" if foe == player.target else "",
		str(e["personalidad"]).capitalize(), EnemyGen.PERSONALITIES[e["personalidad"]],
		EnemyGen.STRENGTHS[e["fortaleza"]].get_slice(":", 0) if e["sabe_fortaleza"] else "???",
		EnemyGen.WEAKNESSES[e["debilidad"]].get_slice(":", 0) if e["sabe_debilidad"] else "???"]
	var extra: Array = foe.tactics["notas"].duplicate()
	for type in ["aliado", "rival"]:
		var names: Array = Relations.of(chronicle.data["relaciones"], e["id"], type).filter(func(id): return chronicle.enemy(id).get("vivo", false)).map(_name_of)
		if not names.is_empty():
			extra.append("%s de %s" % [type, ", ".join(names)])
	if not extra.is_empty():
		text += "\n" + " · ".join(extra)
	return text


func _process(_delta: float) -> void:
	if freeze_until > 0 and Time.get_ticks_msec() >= freeze_until:
		freeze_until = 0
		Engine.time_scale = 1.0
	hud.show_abilities(player)
	hud.show_offer(player.offer, Boons.DATA)
	hud.show_health(player)
	if altar:
		altar.get_node("brillo").visible = not used.has(altar_cell)
		hud.show_prompt("[G] Altar de ceniza: entrega %d de vida máxima y elige una mejora" % int(ALTAR_PRICE) if near_altar(player) else "")
	_hints()
	if ash:
		ash.position = player.global_position + Vector3(0, 6.0, 0)
	var fight: bool = sealed and boss != null and is_instance_valid(boss) and boss.is_alive()
	hud.show_boss(boss.display_name if fight else "", boss.hp / boss.max_hp if fight else 0.0)
	hud.hp_bar.ratio = player.hp / player.max_hp
	hud.st_bar.ratio = player.st / player.max_st
	hud.weapon_label.text = "Arma: %s   [1] Espada  [2] Martillo  [3] Lanza" % player.weapon["nombre"]
	var info: Dictionary = map["rooms"].get(room, {})
	hud.place_label.text = "%s\nSemilla: %s  (C copia)" % [MapGen.NAMES.get(info.get("type", ""), ""), seed_text]
	var t = _focus()
	if t:
		hud.show_target(_describe(t), t.hp / t.max_hp)
	else:
		hud.show_target("", 0.0)


## Consejos de una sola vez, en el momento en que sirven.
func _hints() -> void:
	if DisplayServer.get_name() == "headless" or not player.is_alive():
		return
	_hint("moverse", time < 6.0 or client, "W A S D para moverte, ratón para mirar, clic para atacar.")
	var p = player
	for f in fighters:
		if f.team == 0 or not f.is_alive() or p.global_position.distance_to(f.global_position) > 9.0:
			continue
		_hint("rojo", f.state == "ataque", "¡Brilla en rojo! Espacio para esquivar, o clic derecho justo antes del golpe para desviar.")
		_hint("fijar", p.target == null, "Pulsa Tab para fijar al enemigo y no perderlo de vista.")
		_hint("furia", p.abilities.fury >= 35.0, "Tienes Furia: Q golpea a todos los de alrededor, F dispara, R te lanza.")
		_hint("remate", p.abilities.ready_to("remate") and f.hp <= f.max_hp * 0.35, "Está malherido: pulsa E para rematarlo.")
	_hint("ballesta", fighters.any(func(f): return f.team != 0 and f.state == "especial" and f != boss), "Un ballestero te apunta: muévete a un lado, esquiva o desvía la saeta.")
	_hint("frasco", p.hp < p.max_hp * 0.4 and p.abilities.flasks > 0, "Poca vida: pulsa H para beber un frasco.")


func _hint(id: String, when: bool, text: String) -> void:
	if not when or hud.hint_busy():
		return
	var seen: String = Settings.get_value("pistas_vistas")
	if id in seen.split(","):
		return
	Settings.put("pistas_vistas", seen + id + ",")
	hud.hint(text)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_C:
		DisplayServer.clipboard_set(seed_text)
		hud.message("Semilla copiada: " + seed_text)
