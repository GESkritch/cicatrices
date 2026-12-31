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

signal ended(won: bool, summary: String)
signal boss_fight

var seed_text := "PRUEBA"
var chronicle  # Chronicle
var resume := false  # continuar el asalto guardado
var fighters: Array = []
var player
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
var freeze_until := 0  # pausa brevísima al conectar un golpe fuerte (milisegundos reales)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if not chronicle:
		chronicle = Chronicle.new()
		chronicle.path = "user://prueba_asalto.json"
		chronicle.new_world(seed_text)
	var saved = chronicle.data["asalto"] if resume else null
	if saved:
		seed_text = saved["semilla"]
	_environment()
	map = MapGen.generate(seed_text)
	fortress = Fortress.new()
	add_child(fortress)
	fortress.banner = {"carmesí": "banner_red", "esmeralda": "banner_green", "turquesa": "banner_blue", "violeta": "banner_blue",
		"ocre": "banner_yellow", "óxido": "banner_brown", "hueso": "banner_white", "ceniza": "banner_white"}[chronicle.data["fortaleza"]["color"]]
	fortress.build(map, seed_text, chronicle.data["fortaleza"]["rasgos"])
	hud = Hud.new()
	add_child(hud)
	hud.minimap.map = map
	sfx = Sfx.new()
	add_child(sfx)
	player = Player.new()
	_add(player, Fortress.center(map["start"]) + Vector3(0, 0, 4))
	player.hit_landed.connect(_on_hit)
	player.died.connect(_on_player_died)
	if saved:
		_restore(saved)
	_spawn_enemies()
	if saved:
		_restore_enemies(saved)
	var traits: Array = chronicle.data["fortaleza"]["rasgos"]
	hud.message("%s — nivel %d. Manda %s." % [chronicle.data["fortaleza"]["nombre"], chronicle.data["fortaleza"]["nivel"], chronicle.commander()["nombre"]])
	if not traits.is_empty():
		hud.message("Bajo su mando la fortaleza tiene: %s." % ", ".join(traits))


func _restore(saved: Dictionary) -> void:
	player.max_hp = saved["vida_max"]
	player.hp = saved["vida"]
	player.damage_mult = saved["dano"]
	player.equip(saved["arma"])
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
	if over or not player.is_alive():
		return
	chronicle.data["asalto"] = {"semilla": seed_text, "vida": player.hp, "vida_max": player.max_hp,
		"dano": player.damage_mult, "arma": player.weapon_id, "muertos": dead.keys(),
		"usados": used.keys().map(func(c): return var_to_str(c)),
		"visitadas": visited.keys().map(func(c): return var_to_str(c)),
		"sala": var_to_str(room if map["rooms"].has(room) else map["start"]),
		"vivos": _snapshot()}
	chronicle.save()


## Vida y posición de los enemigos que siguen en pie, para que continuar no los cure.
func _snapshot() -> Dictionary:
	var out := {}
	for f in fighters:
		if f != player and f.is_alive():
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
		if f == player or not alive.has(f.data["id"]):
			continue
		var state: Array = alive[f.data["id"]]
		f.hp = clampf(float(state[0]), 1.0, f.max_hp)
		f.global_position = Vector3(float(state[1]), 0, float(state[2]))
		f.wound_recorded = bool(state[3])


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.035, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.48, 0.52, 0.72)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.08, 0.15)
	e.fog_density = 0.008
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color = Color(0.75, 0.82, 1.0)
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	add_child(moon)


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
		var amount := rr.randi_range(1, 2)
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


## Para no abrumar: como mucho dos enemigos atacando a la vez.
func may_attack(who) -> bool:
	var busy := 0
	for f in fighters:
		if f != who and f != player and f.state == "ataque":
			busy += 1
	return busy < 2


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
		if other == player or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 18.0:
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
	_remove(foe)
	store()


func _remove(foe) -> void:
	if player.target == foe:
		player.target = null
	fighters.erase(foe)
	foe.queue_free()


func discover(foe, key: String, text: String) -> void:
	float_text(foe.global_position + Vector3(0, 2.6, 0), text, Color(1.0, 0.85, 0.2) if key == "sabe_debilidad" else Color(0.7, 0.75, 0.85))
	foe.data[key] = true


func on_finisher(foe) -> void:
	hitstop(170)
	player.shake = 0.35
	float_text(foe.global_position + Vector3(0, 3.0, 0), "¡REMATE!", Color(1.0, 0.5, 0.2))
	sparks(foe.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.3), 45, 9.0)
	sfx.play("golpazo")


func shoot(from_fighter, damage: float) -> void:
	var bolt = Bolt.new()
	bolt.owner_fighter = from_fighter
	bolt.damage = damage
	bolt.direction = from_fighter.forward()
	bolt.position = from_fighter.global_position + Vector3(0, 1.2, 0) + from_fighter.forward() * 0.4
	add_child(bolt)
	sfx.play("desvio")


func hitstop(msec: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	freeze_until = maxi(freeze_until, Time.get_ticks_msec() + msec)
	Engine.time_scale = 0.05


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## La Furia sube al golpear, al aguantar y sobre todo al desviar.
func _gain_fury(attacker, victim, result: String) -> void:
	if attacker == player and not player.no_fury and result in ["golpe", "roto"]:
		player.abilities.gain(9.0)
	elif victim == player and result == "desvio":
		player.abilities.gain(25.0)
	elif victim == player and result in ["golpe", "roto", "bloqueado"]:
		player.abilities.gain(4.0)


func _on_hit(attacker, victim, result: String, amount: float) -> void:
	_gain_fury(attacker, victim, result)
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
			float_text(at + Vector3(0, 0.7, 0), str(roundi(amount)), Color(1, 0.4, 0.3) if victim == player else Color.WHITE)
		"bloqueado":
			sfx.play("bloqueo")
			sparks(at, Color(0.8, 0.85, 1.0))
		"desvio":
			sfx.play("desvio")
			sparks(at, Color(1.0, 0.9, 0.4))
			float_text(at + Vector3(0, 0.7, 0), "¡Desvío!", Color(1.0, 0.9, 0.3))
		"esquivado":
			sfx.play("tajo")
	if attacker == player and result in ["golpe", "roto"] and victim.is_alive() and not victim.wound_recorded and victim.hp < victim.max_hp * 0.6:
		victim.wound_recorded = true
		chronicle.wounded(victim.data, player.weapon_id)
		victim.model._scars([player.weapon_id])
		hud.message("%s queda marcado: lo recordará." % victim.display_name)
		if victim.data["capitan"]:
			chronicle.save()


func _on_enemy_died(foe, killer) -> void:
	sfx.play("muerte")
	dead[foe.data["id"]] = true
	chronicle.killed(foe.data)
	if foe.data["capitan"] and foe != boss:
		player.max_hp += 10.0
		player.heal(25.0)
		hud.message("Cae el capitán %s. Te fortaleces (+10 de vida máxima)." % foe.display_name)
	else:
		player.heal(6.0)
	if foe.data["capitan"]:
		for other in fighters:
			if other == player or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 25.0:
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
		end_t = 2.2
		player.max_hp = 100000.0
		player.hp = 100000.0
		summary = chronicle.victory()
		over = true
	else:
		store()


func _on_player_died(_p, killer) -> void:
	if over:
		return
	over = true
	sfx.play("muerte")
	var data: Dictionary = {}
	if killer and killer != player:
		data = killer.data
		data.erase("es_comandante")
		hud.say(killer.display_name, "Recordaré tu cara.")
	summary = chronicle.player_died(data)
	end_t = 2.5


func on_boss_attack(_who, name: String) -> void:
	sfx.play("aviso")
	hud.message("¡%s! Sal de la marca roja o esquiva." % name)


func _physics_process(delta: float) -> void:
	if end_t > 0.0:
		end_t -= delta
		if end_t <= 0.0:
			ended.emit(won, summary)
		return
	time += delta
	var cell := Fortress.cell_of(player.global_position)
	if cell != room and map["rooms"].has(cell):
		_enter(cell)
	# Las rejas se cierran cuando ya estás dentro de la sala del comandante.
	if not sealed and boss and boss.is_alive() and room == map["boss"]:
		var local: Vector3 = player.global_position - Fortress.center(room)
		if absf(local.x) < 8.0 and absf(local.z) < 8.0:
			sealed = true
			fortress.seal(room, true)
			hud.message("Las rejas caen detrás de ti.")
			sfx.play("golpazo")
			boss_fight.emit()
	var info: Dictionary = map["rooms"].get(room, {})
	if not info.is_empty() and player.global_position.distance_to(Fortress.center(room)) < 2.4 and not used.has(room):
		if info["type"] == "fuente" and player.hp < player.max_hp:
			used[room] = true
			player.heal(player.max_hp * 0.6)
			hud.message("Bebes de la fuente: recuperas vida.")
			store()
		elif info["type"] == "armeria":
			used[room] = true
			player.damage_mult += 0.12
			hud.message("Afilas tu arma: +12% de daño en este asalto.")
			store()
	spike_hit_t -= delta
	if fortress.set_spikes(time) and spike_hit_t <= 0.0 and player.is_alive() and fortress.on_spikes(player.global_position):
		spike_hit_t = 0.8
		player.hp -= 12.0
		player.flash_t = 0.12
		sfx.play("golpe")
		hud.message("¡Los pinchos!")
		if player.hp <= 0.0:
			player.hp = 0.0
			player.die(null)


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
		sfx.play("golpazo")
		sparks(f.global_position + f.forward() * 2.0 + Vector3(0, 0.15, 0), Color(0.55, 0.45, 0.32), 30, 6.0)
		if f == player:
			player.shake = 0.25
	else:
		sfx.play("tajo")


func shockwave(at: Vector3, radius: float) -> void:
	player.shake = 0.3
	sfx.play("golpazo")
	SwingFx.ring(self, at, radius)
	sparks(at + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.1), int(radius * 25), radius * 2.0)


func sparks(at: Vector3, color: Color, amount := 14, speed := 5.0) -> void:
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
		if f != player and f.is_alive() and f.awake:
			var d: float = player.global_position.distance_to(f.global_position)
			if d < dist:
				dist = d
				best = f
	return best


func _describe(foe) -> String:
	var e: Dictionary = foe.data
	var rank: String = {"soldado": "Soldado", "capitan": "Capitán", "comandante": "COMANDANTE"}[foe.rank()]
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_C:
		DisplayServer.clipboard_set(seed_text)
		hud.message("Semilla copiada: " + seed_text)
