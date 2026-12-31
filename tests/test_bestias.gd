## Bestias: cada modelo se arma y se mueve, y cada especial hace lo suyo contra un jugador quieto.
## Con "-- modelos", "-- especiales" o "-- solos" corre solo esa parte (se pueden lanzar a la vez).
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Foes = preload("res://src/core/foes.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const BeastModel = preload("res://src/actors/beast_model.gd")

const KINDS := ["lobo", "oso", "jabali", "rata", "arana", "cuervo", "serpiente", "mimico"]
const SPECIALS := {"lobo": ["aullido", "brinco"], "oso": ["zarpazo", "rugido"], "jabali": ["embiste"], "rata": [],
	"arana": ["telarana"], "cuervo": ["picado"], "serpiente": ["latigazo"], "mimico": ["despertar", "aullido", "brinco"]}
const ANIMS := ["Idle", "2H_Melee_Idle", "Walking_A", "Walking_Backwards", "Running_A", "Blocking", "Block_Hit",
	"Block_Attack", "Dodge_Forward", "Dodge_Backward", "Dodge_Left", "Dodge_Right", "Hit_A", "Death_A"]

var errors := 0
var save_path := "user://prueba_bestias_%d.json" % OS.get_process_id()
var run
var p
var rng := SeedUtil.rng("BESTIAS", "prueba")
var spawned := 0
var hits := 0  # golpes que han llegado al jugador


func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame  # hasta entonces la raíz no está en el árbol
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "modelos" in parts:
		_models()
	if parts.is_empty() or "especiales" in parts or "solos" in parts:
		await _start()
		if parts.is_empty() or "especiales" in parts:
			await _forced()
		if parts.is_empty() or "solos" in parts:
			await _natural()
		run.free()
		DirAccess.remove_absolute(save_path)
	print("bestias: %d errores" % errors)
	quit(1 if errors else 0)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


# --- modelos ---

func _models() -> void:
	for kind in KINDS:
		for rank in ["", "capitan", "comandante"]:
			var model = BeastModel.new()
			root.add_child(model)
			model.setup({"bestia": kind, "color": Color(0.8, 0.2, 0.3), "capitan": rank == "capitan",
				"comandante": rank == "comandante", "cicatrices": ["espada", "martillo"] if rank != "" else []})
			_model(model, "%s %s" % [kind, rank])
			model.free()


func _model(model, label: String) -> void:
	model.equip("dagas", false)
	_step(model, 0.2)
	var low := INF
	var box := AABB()
	for m in model.meshes:
		if m.is_visible_in_tree():
			var part: AABB = m.global_transform * m.mesh.get_aabb()
			low = minf(low, part.position.y)
			box = part if box.size == Vector3.ZERO else box.merge(part)
	_check(low > (0.8 if label.begins_with("cuervo") else -0.12), "%s: se hunde o no vuela (%.2f)" % [label, low])
	_check(box.size.length() > 0.8, "%s: demasiado pequeño para verse" % label)
	for anim in ANIMS:
		model.play(anim, 1.0)
		_step(model, 1.0)
		_finite(model, "%s %s" % [label, anim])
	model.replay()
	for step in 2:
		for i in 14:
			model.attack_pose("dagas", step, i * 0.05, 0.3, 0.1, 0.25)
			_step(model, 0.05)
	model.attack_pose_move({}, 0.2, 0.3, 0.1, 0.25)
	model.charge_pose({}, 0.7)
	_step(model, 0.1)
	for special in SPECIALS[label.get_slice(" ", 0)]:
		for i in 40:
			model.special_warn = 0.8
			model.special_pose(special, i * 0.06)
			model.altitude = 1.6
			_step(model, 0.06)
			_finite(model, "%s %s" % [label, special])
	for extra in ["", "cargado", "furia", "veneno", "fuego"]:
		model.overlay(false, false, false, extra)
	model.overlay(true, false)
	model.overlay(false, true, true)
	var first: Material = model.meshes[0].material_override
	model.set_ghost(true)
	_check(model.meshes[0].material_override != first, "%s: no se vuelve etéreo" % label)
	model._scars(["lanza", "hacha", "ballesta", "dagas", "mayal"])
	model.set_ghost(false)
	_check(model.meshes[0].material_override == first, "%s: no recupera su color" % label)
	var count: int = model.find_children("*", "MeshInstance3D", true, false).size()
	_check(count == model.meshes.size() and count <= 35, "%s: %d mallas" % [label, count])


func _step(model, seconds: float) -> void:
	for i in maxi(int(seconds * 30.0), 1):
		model._process(1.0 / 30.0)


func _finite(model, label: String) -> void:
	for m in model.meshes:
		if not m.global_transform.origin.is_finite() or m.global_transform.origin.length() > 12.0:
			_check(false, "%s: una pieza se va a %s" % [label, m.global_transform.origin])
			return


# --- conducta ---

func _start() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = save_path
	chronicle.new_world("BESTIAS")
	chronicle.data["nivel"] = 5
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "BESTIAS"
	root.add_child(run)
	await _wait(2)
	p = run.player
	p.brain = func(_p): pass
	p.hit_landed.connect(func(_a, _v, _r, _n): pass)
	_clear()


func _clear() -> void:
	for f in run.fighters.duplicate():
		if f != p:
			run.fighters.erase(f)
			f.queue_free()
	run.boss = null


func _center() -> Vector3:
	return Fortress.center(run.map["start"])


## Deja al jugador entero y quieto en su sitio.
func _reset(at: Vector3) -> void:
	p.state = "libre"
	p.state_t = 0.0
	p.max_hp = 100000.0
	p.hp = p.max_hp
	p.shield = 0.0
	p.slow_t = 0.0
	p.poison_t = 0.0
	p.burn_t = 0.0
	p.knock = Vector3.ZERO
	p.global_position = at
	p.rotation.y = 0.0
	hits = 0


func _beast(kind: String, at: Vector3, still := true):
	spawned += 1
	var data: Dictionary = run._soldier("bestia%d" % spawned, rng, kind)
	data["afijos"] = []
	data["arma"] = Foes.DATA[kind]["arma"]
	var foe = load("res://src/actors/foes/%s.gd" % kind).new()
	foe.setup(data, run.chronicle.tactics(data), run.level)
	foe.home = run.map["start"]
	foe.sight = 14.0
	run._add(foe, at)
	foe.dress()
	if not foe.model.has_method("special_pose"):  # mientras dress() no use el modelo de bestia
		foe.model.free()
		foe.model = BeastModel.new()
		foe.add_child(foe.model)
		foe.model.setup({"bestia": kind, "color": Color(0.8, 0.2, 0.3), "capitan": false, "comandante": false, "cicatrices": []})
	foe.died.connect(run._on_enemy_died)
	foe.hit_landed.connect(run._on_hit)
	foe.hit_landed.connect(func(_a, victim, result, _n):
		if victim == p and result in ["golpe", "roto", "bloqueado"]:
			hits += 1)
	foe.awake = true
	foe.brain_off = still
	foe.face(p.global_position - at)
	return foe


## Lanza un especial y espera a que termine. Devuelve los pasos que duró.
func _special(foe, id: String) -> int:
	foe.face(p.global_position - foe.global_position)
	foe.start_special(id)
	var frames := 0
	while frames < 360 and foe.special == id:
		await _wait(1)
		frames += 1
	_check(foe.special == "", "%s: %s no termina" % [foe.kind(), id])
	return frames


func _case(kind: String, dist: float):
	_clear()
	var at := _center() + Vector3(0, 0, -3)
	_reset(at + Vector3(0, 0, dist))
	var foe = _beast(kind, at)
	await _wait(3)
	return foe


func _forced() -> void:
	var foe = await _case("lobo", 4.0)
	var mate = _beast("lobo", _center() + Vector3(3, 0, -3))
	await _special(foe, "aullido")
	_check(foe.buff_t > 0.0 and mate.buff_t > 0.0, "lobo: el aullido no enardece a la manada")
	foe = await _case("lobo", 4.0)
	await _special(foe, "brinco")
	await _wait(20)
	_check(hits == 1, "lobo: el brinco da %d golpes" % hits)

	foe = await _case("oso", 2.2)
	await _special(foe, "zarpazo")
	_check(hits == 1, "oso: el zarpazo no alcanza delante")
	foe = await _case("oso", -2.5)
	foe.start_special("zarpazo")
	foe.rotation.y = PI  # de espaldas a la presa
	foe.state_t = 5.0
	await _wait(5)
	_check(hits == 0, "oso: el zarpazo alcanza por detrás")
	foe = await _case("oso", 4.0)
	foe.start_special("rugido")
	var stunned := false
	for i in 200:
		await _wait(1)
		stunned = stunned or p.state == "aturdido"
	_check(stunned and hits == 1, "oso: el rugido no aturde")
	foe = await _case("oso", 4.0)
	_check(foe.sturdy, "oso: un golpe flojo lo interrumpe")
	foe.start_special("rugido")
	await _wait(int((foe.warn_time()) * 60.0) - 6)
	p.state = "esquiva"
	p.state_t = 0.1
	p.dodge_dir = Vector3.RIGHT
	stunned = false
	for i in 30:
		await _wait(1)
		stunned = stunned or p.state == "aturdido"
	_check(not stunned, "oso: el rugido aturde aunque se esquive")

	foe = await _case("jabali", 5.0)
	await _special(foe, "embiste")
	_check(hits == 1, "jabalí: la carga da %d golpes" % hits)
	_clear()
	var doors = run.map["rooms"][run.map["start"]]["doors"]
	var wall := Vector3.ZERO
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not doors.has(d):
			wall = Vector3(d.x, 0, d.y)
			break
	_check(wall != Vector3.ZERO, "jabalí: la sala no tiene pared para probar")
	_reset(_center() - wall * 7.0)
	foe = _beast("jabali", _center() + wall * 3.0)
	await _wait(3)
	foe.face(wall)
	foe.start_special("embiste")
	foe.state_t = foe.warn_time() - 0.02
	foe.face(wall)
	var crashed := false
	for i in 90:
		if foe.state_t < foe.warn_time():
			foe.face(wall)
		await _wait(1)
		crashed = crashed or foe.state == "aturdido"
	_check(crashed, "jabalí: no queda aturdido al estrellarse")

	foe = await _case("arana", 6.0)
	await _special(foe, "telarana")
	await _wait(60)
	_check(hits == 1 and p.slow_t > 0.0, "araña: la telaraña no frena")
	foe = await _case("arana", 1.3)
	foe.try_attack()
	await _wait(60)
	_check(p.poison_t > 0.0, "araña: la mordedura no envenena")

	foe = await _case("rata", 1.2)
	foe.try_attack()
	await _wait(60)
	_check(p.poison_t > 0.0, "rata: la mordedura no envenena")

	foe = await _case("cuervo", 5.0)
	_check(foe.untouchable(), "cuervo: en vuelo se le puede pegar")
	_check(foe.take_hit(p, 10.0) == "esquivado" and foe.hp == foe.max_hp, "cuervo: el golpe no lo atraviesa")
	foe.start_special("picado")
	var landed := false
	for i in 300:
		await _wait(1)
		if foe.special == "picado" and foe.special_done and not foe.untouchable():
			landed = true
			break
	_check(landed and hits == 1, "cuervo: no cae sobre la presa")
	var before: float = foe.hp
	foe.take_hit(p, 10.0)
	_check(foe.hp < before and foe.special == "picado", "cuervo: posado no se le puede castigar")
	await _wait(150)
	_check(foe.special == "" and foe.untouchable(), "cuervo: no vuelve a alzarse")

	foe = await _case("serpiente", 4.3)
	await _special(foe, "latigazo")
	_check(hits == 1 and p.poison_t > 0.0, "serpiente: el latigazo no envenena")

	foe = await _case("mimico", 4.0)
	foe.brain_off = false
	foe.special_cd = 30.0
	await _wait(3)
	_check(foe.special == foe.wake_move, "mímico: no despierta con su gesto")
	foe.brain_off = true
	await _wait(80)
	_check(foe.special == "" and hits == 0, "mímico: despertar no debe herir")
	await _special(foe, "brinco")
	_check(hits == 1, "mímico: el brinco da %d golpes" % hits)

	# Un aturdimiento corta el salto y lo devuelve al suelo.
	foe = await _case("lobo", 4.0)
	foe.start_special("brinco")
	foe.state_t = foe.warn_time()
	await _wait(8)
	foe.stun(0.5)
	_check(foe.special == "" and foe.model.position.y == 0.0, "lobo: aturdido sigue saltando")
	await _wait(60)


## Cada bestia, pensando sola, hiere a un jugador quieto y luego muere sin errores.
func _natural() -> void:
	for kind in KINDS:
		_clear()
		_reset(_center() + Vector3(0, 0, 3))
		var foe = _beast(kind, _center() + Vector3(0, 0, -3), false)
		var frames := 0
		while frames < 900 and hits == 0:
			await _wait(10)
			frames += 10
		_check(hits > 0, "%s: no llega a herir en 15 s" % kind)
		print("%s: primer golpe a los %.1f s" % [kind, frames / 60.0])
		foe.hp = 0.0
		foe.die(p)
		await _wait(60)
		_check(foe.model.current == "Death_A", "%s: no cae al morir" % kind)
	_clear()
