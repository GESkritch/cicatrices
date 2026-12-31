## Oficios nuevos y ataques nuevos del comandante: cada truco se ejecuta y hace lo suyo.
## Los errores de script salen en la salida: revísala además del recuento final.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Levels = preload("res://src/core/levels.gd")
const Habits = preload("res://src/core/habits.gd")
const Boss = preload("res://src/actors/boss.gd")

const PATH := "user://prueba_oficios.json"
## [oficio, distancia al jugador, especial que debe usar]
const CASES := [
	["lancero", 5.0, "estocada"], ["bombardero", 10.0, "bomba"], ["saqueador", 4.0, "robar"],
	["gargola", 7.0, "brinco"], ["carcelero", 7.0, "cadena"], ["arquero", 11.0, "apunte"],
	["segador", 3.0, "giro"], ["criomante", 9.0, "escarcha"], ["desangrador", 6.0, "drenar"],
	["coloso", 3.5, "pisoton"], ["coloso", 11.0, "roca"], ["espectro", 6.0, "desvanecer"],
]

var errors := 0
var spawned := 0
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_go()


func _go() -> void:
	rng.seed = 4
	var run = await _start("OFICIOS")
	for case in CASES:
		await _special_of(run, case[0], case[1], case[2])
	await _thief_escapes(run)
	await _support(run, "abanderado", "estandarte")
	await _support(run, "custodio", "escudar")
	await _berserker(run)
	await _vermin(run)
	run.free()
	await _boss()
	DirAccess.remove_absolute(PATH)
	print("oficios: %d errores" % errors)
	quit(1 if errors else 0)


func _special_of(run, job: String, distance: float, special: String) -> void:
	var p = run.player
	var foe = _place(run, job, distance)
	if not foe:
		return
	p.ash = 100
	var drained: float = foe.max_hp * 0.5
	if job == "desangrador":
		foe.hp = drained
	_check(await _wait_special(foe, special), "%s no usa %s" % [job, special])
	if job == "espectro":
		var before: float = foe.hp
		_check(foe.untouchable() and foe.ghost, "el espectro no se desvanece")
		_check(foe.take_hit(p, 50.0) == "esquivado" and foe.hp == before, "al espectro desvanecido le entran golpes")
		await _until(func(): return foe.special == "")
		_check(not foe.ghost and foe.collision_layer == 2, "el espectro no vuelve a ser sólido")
		_check((foe.global_position - p.global_position).dot(p.forward()) < 0.0, "el espectro no aparece a la espalda")
	await _until(func(): return p.hp < p.max_hp)
	_check(p.hp < p.max_hp, "%s: %s no llega a herir" % [job, special])
	await _wait(40)
	match job:
		"carcelero":
			_check(p.global_position.distance_to(foe.global_position) < 4.0, "la cadena no arrastra")
		"criomante":
			_check(p.slow_t > 0.0, "la escarcha no frena")
		"desangrador":
			await _wait(90)
			_check(foe.hp > drained, "el desangrador no se cura")
		"gargola":
			_check(p.global_position.distance_to(foe.global_position) < 3.5, "la gárgola no cae sobre el jugador")
		"saqueador":
			_check(p.ash < 100 and foe.loot > 0, "el saqueador no roba")
			foe.hp = 0.0
			foe.die(p)
			_check(p.ash > 100, "matarlo no devuelve la ceniza con creces (%d)" % p.ash)
	await _wait(60)


func _thief_escapes(run) -> void:
	var p = run.player
	var foe = _place(run, "saqueador", 4.0)
	if not foe:
		return
	p.ash = 100
	await _until(func(): return foe.loot > 0)
	_check(foe.loot > 0, "el saqueador no llega a robar")
	var gone: WeakRef = weakref(foe)
	p.global_position = Fortress.center(run.map["path"][2])
	await _until(func(): return gone.get_ref() == null or not gone.get_ref() in run.fighters, 120)
	_check(gone.get_ref() == null or not gone.get_ref() in run.fighters, "el saqueador no escapa")
	_check(p.ash < 100, "al escapar no se lleva la ceniza")


## Abanderado y custodio, con un soldado quieto a su lado.
func _support(run, job: String, special: String) -> void:
	var foe = _place(run, job, 6.0)
	if not foe:
		return
	var data: Dictionary = run._soldier("amigo_" + job, rng, "soldado")
	data["afijos"] = []
	var ally = run._spawn(data, run.map["start"], Vector3(2.0, 0, -1.0))
	ally.brain_off = true
	_check(await _wait_special(foe, special), "%s no usa %s" % [job, special])
	await _until(func(): return foe.special == "")
	if job == "abanderado":
		_check(ally.buff_t > 2.0, "el estandarte no enardece (%.1f)" % ally.buff_t)
	else:
		_check(ally.shield > 0.0, "el custodio no escuda")


func _berserker(run) -> void:
	var foe = _place(run, "furioso", 6.0)
	if not foe:
		return
	var speed: float = foe.base_speed
	var damage: float = foe.damage_mult
	foe.hp = foe.max_hp * 0.4
	await _wait(10)
	_check(foe.frenzied and foe.base_speed > speed and foe.damage_mult > damage, "el berserker no enloquece")
	speed = foe.base_speed
	await _wait(30)
	_check(foe.base_speed == speed, "enloquece más de una vez")


func _vermin(run) -> void:
	var p = run.player
	var foe = _place(run, "alimana", 2.0)
	if not foe:
		return
	foe.cooldown = 0.0
	await _until(func(): return foe.state == "ataque")
	_check(foe.state == "ataque", "la alimaña no muerde")
	await _until(func(): return foe.state == "libre", 180)
	foe.cooldown = 999.0
	await _wait(50)
	_check(foe.global_position.distance_to(p.global_position) > 3.0,
		"la alimaña no se aparta (%.1f)" % foe.global_position.distance_to(p.global_position))


# --- el comandante ---

func _boss() -> void:
	var run = await _start("JEFE")
	var boss = run.boss
	_clear(run, false)
	var p = run.player
	var room := Fortress.center(run.map["boss"])
	var at := room + Vector3(0, 0, -1.0)
	var near := at + Vector3(0, 0, 4.0)
	boss.brain_off = true
	boss.awake = true

	for id in Boss.ATTACKS:
		_reset(p, near)
		_reset_boss(boss, at)
		boss._begin(id)
		_check(boss.special == id, "el comandante no empieza " + id)
		if id == "marca":
			await _wait(10)
			p.global_position = near + Vector3(2.0, 0, 0)
			await _wait(10)
			_check(boss.mark != null and boss.mark.global_position.distance_to(p.global_position) < 1.0, "la marca no sigue")
		await _until(func(): return boss.special == "", 900)
		_check(boss.special == "", id + " no termina")
		await _wait(100)  # zonas pendientes
		_check(p.hp < p.max_hp, id + " no llega a herir a quien se queda quieto")
		_check(boss.mark == null, id + " deja la marca puesta")

	# En los niveles altos, después de la cruz viene el aspa: la diagonal tampoco es segura.
	_reset(p, near)
	_reset_boss(boss, at)
	boss._begin("cruz")
	p.global_position = at + Vector3(0, 0, 4.0).rotated(Vector3.UP, PI * 0.25)
	await _until(func(): return boss.special == "", 900)
	_check(p.hp < p.max_hp, "el aspa no sale en el nivel alto")

	# Elige bien con cualquier carácter, también los nuevos, y a solas nunca usa la marca.
	_reset(p, near)
	_reset_boss(boss, at)
	for personality in EnemyGen.PERSONALITIES:
		boss.data["personalidad"] = personality
		for i in 80:
			var id: String = boss._choose()
			_check(Boss.ATTACKS.has(id) and id != "marca", "elige mal (%s): %s" % [personality, id])
	var stage: int = boss.stage
	boss.stage = 1
	boss.last_attack = "salto"
	p.global_position = at + Vector3(0, 0, 8.5)
	for i in 40:
		_check(Boss.ATTACKS.has(boss._choose()), "en el primer nivel no sabe qué hacer de lejos")
	boss.stage = stage

	await _reading(run, boss, at)
	run.free()


func _reading(run, boss, at: Vector3) -> void:
	var p = run.player
	boss.seen["frasco"] = 3.0
	boss.seen["fuerte"] = 10.0
	boss.seen["golpe"] = 10.0
	boss.seen["habilidades"] = {"onda": 9.0}
	boss.read_t = 0.0
	boss._study(0.1)
	var known: Dictionary = boss.lore()
	_check(known.get("pesado", false) and known.get("bebedor", false) and known.get("habilidad", "") == "onda",
		"no lee las costumbres nuevas: %s" % boss.reading)
	# Lo que recibe el invitado puede venir sin las claves nuevas.
	boss.reading = {"arma": "", "esquivador": false, "muralla": false, "lejos": false}
	_check(boss.lore() is Dictionary, "lectura incompleta")
	boss.reading = Habits.blank().merged({"lejos": false}, true)

	# Si sabe que bebes, se te lanza encima.
	_reset(p, at + Vector3(0, 0, 5.0))
	_reset_boss(boss, at)
	boss.brain_off = false
	boss.special_cd = 999.0
	boss.cooldown = 999.0
	boss.reading["bebedor"] = true
	p.hp = p.max_hp * 0.5
	p.abilities.flasks = 2
	p.abilities.cooldowns = {}
	p.act("habilidad", "frasco")
	await _until(func(): return boss.special != "", 30)
	_check(boss.special in ["embestida", "salto"], "no castiga el trago (%s)" % boss.special)
	await _until(func(): return boss.special == "", 600)

	# Si ha visto tus golpes fuertes, se aparta.
	boss.reading["pesado"] = true
	var dodged := false
	for i in 10:
		await _wait(60)
		_reset(p, at + Vector3(0, 0, 2.5))
		_reset_boss(boss, at)
		boss.special_cd = 999.0
		boss.cooldown = 999.0
		p.face(boss.global_position - p.global_position)
		p.equip("espada")
		p.try_heavy()
		for frame in 90:
			dodged = dodged or boss.state == "esquiva"
			await physics_frame
		if dodged:
			break
	_check(dodged, "no se aparta de los golpes fuertes")


# --- utilidades ---

## Un enemigo de ese oficio frente al jugador, sin ataques normales: solo su truco.
func _place(run, job: String, distance: float):
	_clear(run, true)
	var p = run.player
	var cell: Vector2i = run.map["start"]
	_reset(p, Fortress.center(cell) + Vector3(0, 0, 5))
	spawned += 1
	var data: Dictionary = run._soldier("oficio%d" % spawned, rng, job)
	data["afijos"] = []
	data["personalidad"] = "orgulloso"
	data["fortaleza"] = "cuero"
	data["debilidad"] = "espalda"
	var foe = run._spawn(data, cell, Vector3(0, 0, 5.0 - distance))
	if foe.get_script().resource_path.get_file() != job + ".gd":
		_check(false, "run.gd no tiene el oficio " + job)
		return null
	foe.awake = true
	foe.special_cd = 0.0
	foe.cooldown = 999.0
	p.face(foe.global_position - p.global_position)
	return foe


func _reset(p, pos: Vector3) -> void:
	p.end_move()
	p.state = "libre"
	p.state_t = 0.0
	p.hp = p.max_hp
	p.st = p.max_st
	p.knock = Vector3.ZERO
	p.slow_t = 0.0
	p.burn_t = 0.0
	p.poison_t = 0.0
	p.shield = 0.0
	p.global_position = pos


func _reset_boss(boss, pos: Vector3) -> void:
	boss.end_move()
	boss.state = "libre"
	boss.state_t = 0.0
	boss.hp = boss.max_hp
	boss.st = boss.max_st
	boss.knock = Vector3.ZERO
	boss.global_position = pos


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
	chronicle.path = PATH
	chronicle.new_world(seed_text)
	chronicle.data["nivel"] = Levels.FINAL
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = seed_text
	root.add_child(run)
	await _wait(2)
	run.player.brain = func(_p): pass
	run.player.max_hp = 1000000.0
	run.player.hp = 1000000.0
	return run


func _wait_special(foe, id: String) -> bool:
	for i in 600:
		if foe.special == id:
			return true
		await physics_frame
	return false


func _until(done: Callable, limit := 500) -> void:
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
