## Mide la dificultad: un robot que juega como una persona (reacciona tarde y a veces falla).
## Uso: godot --headless --fixed-fps 60 -s res://tools/balance.gd -- <arma> <reflejos 0-1> <dificultad> <nivel> <semillas...>
## El robot lleva las mejoras de La Forja que tendría alguien que ya llegó a ese nivel.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Settings = preload("res://src/core/settings.gd")
const Profile = preload("res://src/core/profile.gd")

var run
var args: Array
var seeds: Array
var index := 0
var frames := 0
var route: Array = []
var step := 0
var reaction := 0.0
var choice := ""
var seen := {}
var rng := RandomNumberGenerator.new()
var results: Array = []
var at_boss := -1.0


func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	seeds = args.slice(4)
	Settings.loaded = true
	Settings.values["dificultad"] = args[2]
	_start()


func _start() -> void:
	rng.seed = hash(seeds[index])
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world(seeds[index])
	var level := int(args[3])
	chronicle.data["nivel"] = level
	var profile := Profile.new()
	profile.path = ""
	profile.data["nivel"] = level
	for id in Profile.UPGRADES:
		var rank := mini(Profile.UPGRADES[id][2], (level - 1) / 3)
		if rank > 0:
			profile.data["forja"][id] = rank
	run = Run.new()
	run.profile = profile
	run.chronicle = chronicle
	run.seed_text = seeds[index]
	root.add_child(run)
	frames = 0
	step = 0
	route = []
	seen = {}
	at_boss = -1.0


func _bot(p) -> void:
	if not p.offer.is_empty():
		p.act("mejora", 0)
	var best = null
	var d := 999.0
	for f in run.fighters:
		if f != p and f.is_alive() and (f.home == run.room or f.awake) and p.global_position.distance_to(f.global_position) < d:
			best = f
			d = p.global_position.distance_to(f.global_position)
	if p.hp < p.max_hp * 0.4 and p.abilities.flasks > 0 and p.state == "libre":
		p.use_ability("frasco")
	if not best:
		p.set_block(false)
		return
	p.target = best
	var to: Vector3 = best.global_position - p.global_position
	# Marcas del jefe: sale de la zona, con la torpeza que le toque.
	if best == run.boss and best.special != "":
		if not seen.has("m%d" % int(run.time)):
			seen["m%d" % int(run.time)] = rng.randf() < float(args[1])
		if seen["m%d" % int(run.time)]:
			p.wish = -to.normalized() * 1.4
			if best.state_t > 0.8 and best.state_t < 1.0:
				p.try_dodge(-to.normalized())
			return
	# Ballesteros: si ve venir el disparo, da un paso al lado.
	for f in run.fighters:
		if f != p and f != run.boss and f.state == "especial" and f.state_t > 0.8 and f.state_t < 1.2:
			var shot := "s%s:%d" % [f.net_id, int(run.time / 2.0)]
			if not seen.has(shot):
				seen[shot] = rng.randf() < float(args[1])
			if seen[shot]:
				p.try_dodge(f.global_transform.basis.x)
				return
	var key := "%s:%d" % [best.net_id, best.swing_id]
	if best.state == "ataque" and d < float(best.weapon["alcance"]) + 1.0 and best.state_t < best.windup_time():
		if not seen.has(key):
			seen[key] = "nada" if rng.randf() > float(args[1]) else ("esquiva" if rng.randf() < 0.5 else "bloquea")
		if seen[key] == "esquiva" and best.state_t > best.windup_time() - 0.15:
			p.try_dodge(p.global_transform.basis.x)
			return
		if seen[key] == "bloquea" and best.state_t > 0.25:
			p.set_block(true)
			return
	p.set_block(false)
	for id in ["remate", "onda", "saeta"]:
		if p.abilities.ready_to(id) and p.state == "libre" and (id != "onda" or d < 3.5) and (id != "saeta" or d > 4.0):
			if id != "remate" or p.abilities.pick(p, id):
				p.use_ability(id)
				return
	if d > float(p.weapon["alcance"]) - 0.3:
		p.wish = to.normalized()
	elif p.st > 25.0:
		p.try_attack()
	else:
		p.wish = -to.normalized() * 0.6


func _busy() -> bool:
	var here: Vector2i = route[step]
	return run.fighters.any(func(f): return f.team != 0 and f.is_alive() and (f.home == here or (f.awake and f.global_position.distance_to(run.player.global_position) < 14.0)))


func _physics_process(_delta: float) -> bool:
	frames += 1
	if not run.ready_done:
		return false
	var p = run.player
	if route.is_empty():
		route = run.map["path"]
	if frames == 2:
		p.brain = _bot
		p.equip(args[0])
	if frames > 2 and frames % 30 == 0 and p.is_alive() and not run.over and not _busy() and step < route.size() - 1:
		step += 1
		p.global_position = Fortress.center(route[step]) + Vector3(0, 0, 5)
		if step == route.size() - 1:
			at_boss = p.hp / p.max_hp
	if run.over or frames > 25000:
		var room_of := step
		results.append("%s %s jefe=%.2f sala %d/%d %.0fs vida=%.0f/%.0f" % [seeds[index], "GANA" if run.won else ("muere" if not p.is_alive() else "atascado"), at_boss,
			room_of, route.size() - 1, frames / 60.0, p.hp if not run.won else -1.0, p.max_hp if not run.won else -1.0])
		var boss_left: float = run.boss.hp / run.boss.max_hp if run.boss and is_instance_valid(run.boss) else -1.0
		print("nivel %s: %s comandante=%.2f %s" % [args[3], results[-1], boss_left, str(run.lore.get("k", 0.0))])
		run.free()
		index += 1
		if index >= seeds.size():
			quit(0)
			return false
		_start()
	return false
