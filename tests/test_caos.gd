## Juega solo varios asaltos con un muñeco que pega, bloquea, esquiva y usa de todo:
## sirve para que salten errores de código en enemigos, armas, mejoras y comandantes.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")
const Foes = preload("res://src/core/foes.gd")

const CHRONICLE_PATH := "user://prueba_caos.json"
const LEVELS := [2, 7, 12]
const ROOMS := 7
const ROOM_FRAMES := 90
const BOSS_FRAMES := 540
const ELEMENTS := ["", "fuego", "hielo", "rayo", "veneno"]

var errors := 0
var rng := RandomNumberGenerator.new()
var tipos := {}
var armas := {}
var habilidades := {}
var arma_pendiente := ""
var turno := 0


func _initialize() -> void:
	rng.seed = 40
	call_deferred("_go")


func _go() -> void:
	for level in LEVELS:
		await _assault(level)
	for path in [CHRONICLE_PATH, CHRONICLE_PATH + ".tmp"]:
		DirAccess.remove_absolute(path)
	var sin_usar: Array = Abilities.ORDER.filter(func(id): return id != "frasco" and not habilidades.has(id))
	print("caos: %d errores (%d tipos de enemigo, %d armas, %d habilidades%s)"
		% [errors, tipos.size(), armas.size(), habilidades.size(),
		"" if sin_usar.is_empty() else "; sin probar: " + ", ".join(sin_usar)])
	quit(1 if errors else 0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _assault(level: int) -> void:
	var chronicle := Chronicle.new()
	chronicle.path = CHRONICLE_PATH
	chronicle.new_world("CAOS-%d" % level)
	chronicle.data["nivel"] = level
	var profile := Profile.new()
	profile.path = ""
	var run = Run.new()
	run.chronicle = chronicle
	run.profile = profile
	run.seed_text = "CAOS-%d" % level
	root.add_child(run)
	await _wait(2)
	_check(run.ready_done, "el asalto %d no arranca" % level)
	if not run.ready_done:
		run.free()
		return
	var p = run.player
	p.max_hp = 1000000.0
	p.hp = p.max_hp
	p.weapons = Weapons.ORDER.duplicate()
	p.brain = _bot
	var boons: Array = Boons.DATA.keys()
	for i in 8:
		Boons.apply(p, boons[rng.randi_range(0, boons.size() - 1)])

	var rooms: Array = run.map["rooms"].keys().filter(
		func(c): return c != run.map["start"] and c != run.map["boss"])
	var jobs: Array = run.JOBS.keys()  # todos los oficios y bestias, repartidos por las salas
	var shown: int = mini(rooms.size(), ROOMS)
	var index := 0
	for cell in rooms.slice(0, ROOMS):
		for k in ceili(jobs.size() / float(shown)):
			if index >= jobs.size():
				break
			var data: Dictionary = run._soldier("caos_%d" % index, rng, jobs[index])
			if rng.randf() < 0.5:
				data["afijos"] = Foes.pick_affixes(rng, 2, level)
			run._spawn(data, cell, Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 1)))
			index += 1
		p.global_position = Fortress.center(cell) + Vector3(0, 0, 2.5)
		p.reset_physics_interpolation()
		_loadout(p)
		for i in ROOM_FRAMES:
			await physics_frame
			_sustain(p)
		for f in run.fighters.duplicate():
			if is_instance_valid(f) and f.team != 0 and f.is_alive() and f != run.boss and f.home == cell:
				f.hp = 0.0
				f.die(p)

	await _every_ability(run, p)

	var boss = run.boss
	p.global_position = Fortress.center(run.map["boss"]) + Vector3(0, 0, 5)
	p.reset_physics_interpolation()
	for i in BOSS_FRAMES:
		await physics_frame
		_sustain(p)
		if i % 90 == 0:
			_loadout(p)
		if is_instance_valid(boss) and boss.is_alive():
			var floor_hp: float = 1.0 if i < 140 else (0.7 if i < 260 else (0.45 if i < 400 else 0.2))
			if floor_hp < 1.0:
				boss.hp = minf(boss.hp, boss.max_hp * floor_hp)
			boss.hp = maxf(boss.hp, boss.max_hp * 0.1)
	_check(run.sealed or not is_instance_valid(boss), "asalto %d: la sala del comandante no se cerró" % level)
	if is_instance_valid(boss) and boss.is_alive():
		boss.hp = 0.0
		boss.die(p)
	await _wait(30)
	_check(run.won, "asalto %d: no se ganó al caer el comandante" % level)
	run.free()
	await _wait(2)


## Usa todas las habilidades una vez, con blancos heridos delante.
func _every_ability(run, p) -> void:
	var cell: Vector2i = run.map["start"]
	p.global_position = Fortress.center(cell) + Vector3(0, 0, 1)
	p.reset_physics_interpolation()
	var blancos: Array = []
	var made := 0
	p.brain = func(_p): pass
	p.cam_yaw = 0.0
	for id in Abilities.ORDER:
		if id == "frasco":
			continue
		for i in 90:
			if p.state == "libre":
				break
			await physics_frame
		_sustain(p)
		p.abilities.cooldowns.clear()
		p.global_position = Fortress.center(cell) + Vector3(0, 0, 1)
		p.reset_physics_interpolation()
		blancos = blancos.filter(func(f): return is_instance_valid(f) and f.is_alive())
		while blancos.size() < 4:
			made += 1
			var foe = run._spawn(run._soldier("blanco_%d" % made, rng, "soldado"), cell, Vector3(blancos.size() * 1.2 - 1.8, 0, -2))
			foe.brain_off = true
			blancos.append(foe)
		for i in blancos.size():
			blancos[i].global_position = Fortress.center(cell) + Vector3(i * 1.2 - 1.8, 0, -2)
			blancos[i].hp = blancos[i].max_hp * 0.2
		await physics_frame
		p.target = blancos[1]
		var why: String = p.abilities.try_use(p, id)
		if why == "":
			habilidades[id] = true
		else:
			print("no sale ", id, ": ", why)
		for i in 40:
			await physics_frame
			_sustain(p)
	p.target = null
	p.brain = _bot
	for foe in blancos:
		if is_instance_valid(foe) and foe.is_alive():
			foe.hp = 0.0
			foe.die(p)


## Deja al muñeco vivo y con todo listo para seguir probando.
func _sustain(p) -> void:
	if arma_pendiente != "" and p.state == "libre":
		p.equip(arma_pendiente)
		armas[arma_pendiente] = true
		arma_pendiente = ""
	p.hp = p.max_hp
	p.st = p.max_st
	p.abilities.fury = 100.0
	if Engine.get_physics_frames() % 30 == 0:
		p.abilities.cooldowns.clear()
		p.abilities.flasks = p.abilities.max_flasks


func _loadout(p) -> void:
	arma_pendiente = Weapons.ORDER[armas.size() % Weapons.ORDER.size()]
	var pool: Array = Abilities.ORDER.filter(func(id): return id != "frasco")
	p.slots = []
	for i in 4:  # por turnos, para que se prueben todas
		p.slots.append(pool[turno % pool.size()])
		turno += 1
	p.imbue(ELEMENTS[rng.randi_range(0, ELEMENTS.size() - 1)], -1.0)


func _bot(p) -> void:
	var foe = null
	var best := 14.0
	for f in p.world.fighters:
		if f.team != 0 and f.is_alive() and p.global_position.distance_to(f.global_position) < best:
			foe = f
			best = p.global_position.distance_to(f.global_position)
	p.wish = Vector3.ZERO
	var block := false
	p.target = foe
	if foe:
		tipos[foe.data.get("tipo", "soldado")] = true
		var to: Vector3 = foe.global_position - p.global_position
		to.y = 0
		p.cam_yaw = atan2(-to.x, -to.z)
		if to.length() > 2.0:
			p.wish = to.normalized()
	if p.state == "libre" and Engine.get_physics_frames() % 12 == 0:
		for id in p.slots:  # primero las que aún no se han probado
			if not habilidades.has(id) and p.use_ability(id):
				habilidades[id] = true
				break
	var roll := rng.randf()
	if roll < 0.10:
		p.act("atacar")
	elif roll < 0.14:
		p.act("fuerte")
	elif roll < 0.155:
		p.act("esquivar", Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized())
	elif roll < 0.23:
		var id: String = p.slots[rng.randi_range(0, p.slots.size() - 1)]
		if p.use_ability(id):
			habilidades[id] = true
	elif roll < 0.235:
		p.act("habilidad", "frasco")
	elif roll < 0.24:
		p.act("usar")
	elif roll < 0.32:
		block = true
	p.set_block(block)
	# Mantener pulsado carga el golpe y soltar lo lanza.
	p._hold((Engine.get_physics_frames() / 45) % 3 == 0, block, 1.0 / 60.0)
