## Enemigo: partes (nombre, cuerpo, arma...), memoria, relaciones e inteligencia.
## Los oficios (escudero, hechicero...) están en src/actors/foes/ y cambian solo lo suyo.
extends "res://src/actors/fighter.gd"

const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const Foes = preload("res://src/core/foes.gd")
const Levels = preload("res://src/core/levels.gd")
const Body = preload("res://src/actors/body.gd")

signal escaped(enemy)

const LOOKS := {"ballestero": "ballestero", "escudero": "escudero", "asesino": "asesino", "portabrasas": "portabrasas",
	"bruto": "verdugo", "hechicero": "hechicero", "chaman": "chaman", "nigromante": "nigromante", "caballero": "oscuro"}
const TINTS := {"hechicero": Color(0.55, 0.6, 1.0), "chaman": Color(0.55, 0.95, 0.65), "nigromante": Color(0.6, 0.38, 0.85),
	"caballero": Color(0.24, 0.2, 0.3)}

var data: Dictionary = {}
var tactics: Dictionary = {}
var rng := RandomNumberGenerator.new()
var home := Vector2i.ZERO
var stage := 1  # nivel de campaña
var awake := false
var fleeing := false
var flee_t := 0.0
var flee_decided := false
var wound_recorded := false
var brain_off := false  # para pruebas: el enemigo se queda quieto
var rival_target  # rival que acaba de golpearme
var grudge_t := 0.0
var sight := 11.0
var cooldown := 1.0
var seen_swing := -1
var block_hold := 0.0
var strafe := 1.0
var strafe_t := 0.0
var stuck_t := 0.0
var sidestep_t := 0.0
var last_pos := Vector3.ZERO
var special := ""  # movimiento especial en curso
var special_done := false
var special_cd := 2.0
var master  # el nigromante que lo levantó
var duel  # el otro con quien está peleando
var informer := false  # si lo pasa mal, corre a contar cómo peleas
var warning_mark: MeshInstance3D  # aviso en el suelo de un movimiento especial


## `rank`: "soldado", "capitan" o "comandante".
func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	data = enemy_data
	stage = campaign
	net_id = str(data["id"])
	tactics = enemy_tactics
	rng.seed = int(data["azar"])
	display_name = data["nombre"]
	weapon_id = data["arma"]
	weapon = Weapons.get_data(weapon_id)
	var level := int(data["nivel"])
	var job: Dictionary = Foes.DATA.get(kind(), Foes.DATA["soldado"])
	var base: float = {"soldado": 42.0, "capitan": 100.0, "comandante": 390.0}[rank()]
	base *= {"enjuto": 0.85, "fornido": 1.0, "mole": 1.3}[data["cuerpo"]]
	max_hp = base * (1.0 + 0.12 * level) * float(tactics["vida"]) * float(job["vida"]) * Levels.hp(stage)
	max_st = 100.0
	st = max_st
	st_regen = 24.0
	damage_mult = {"soldado": 0.55, "capitan": 0.75, "comandante": 1.05}[rank()] * (1.0 + 0.05 * level) \
		* float(tactics["dano"]) * float(job["dano"]) * Levels.damage(stage)
	base_speed = {"enjuto": 4.8, "fornido": 4.2, "mole": 3.5}[data["cuerpo"]] * float(tactics["velocidad"]) \
		* float(job["vel"]) * Levels.speed(stage)
	if affix("acorazado"):
		armor = 0.7
		sturdy = true
	if affix("veloz"):
		base_speed *= 1.3
	if affix("gigante"):
		max_hp *= 1.6
		damage_mult *= 1.25
	if rank() == "comandante":
		max_hp *= Levels.boss_strength(stage)
		damage_mult *= Levels.boss_strength(stage)
	informer = rank() != "comandante" and int(data["azar"]) % 4 == 1 and kind() != "portabrasas"
	hp = max_hp


func rank() -> String:
	if data.get("es_comandante", false):
		return "comandante"
	return "capitan" if data["capitan"] else "soldado"


func kind() -> String:
	return str(data.get("tipo", "soldado"))


func affix(id: String) -> bool:
	return id in data.get("afijos", [])


func is_elite() -> bool:
	return not data.get("afijos", []).is_empty()


func is_named() -> bool:
	return data["capitan"] or data.get("es_comandante", false) or is_elite()


## Cómo se le presenta en pantalla.
func title() -> String:
	if rank() == "comandante":
		return "COMANDANTE"
	var job: String = Foes.DATA.get(kind(), Foes.DATA["soldado"])["nombre"]
	var text := job
	if data["capitan"]:
		text = "Capitán" if kind() == "soldado" else "Capitán %s" % job.to_lower()
	for id in data.get("afijos", []):
		text += " " + Foes.AFFIXES[id]["nombre"]
	return text


func dress() -> void:
	var body: String = data["cuerpo"]
	var job := kind()
	if rank() != "comandante" and job != "soldado":
		body = LOOKS.get(job, body)
	elif rank() == "soldado" and body == "fornido" and int(data["azar"]) % 2 == 0:
		body = "soldado"
	elif rank() == "soldado" and body == "enjuto" and int(data["azar"]) % 2 == 0:
		body = "ladron"
	var look := {"cuerpo": body, "color": Color(EnemyGen.COLORS[data["color"]]), "cicatrices": data["heridas"] if data["capitan"] else [],
		"capitan": data["capitan"], "comandante": data.get("es_comandante", false)}
	if TINTS.has(job) and rank() != "comandante":
		look["tinte"] = TINTS[job]
	set_look(look)
	if affix("gigante"):
		model.scale = Vector3.ONE * 1.3
	var ring_radius := 0.7
	for id in data.get("afijos", []):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring_radius
		torus.outer_radius = ring_radius + 0.12
		ring.mesh = torus
		ring.material_override = Body.material(Foes.AFFIXES[id]["color"], 2.0)
		ring.position.y = 0.08
		add_child(ring)
		ring_radius += 0.2
	var label := Label3D.new()
	var named: bool = data["capitan"] or data.get("es_comandante", false)
	label.text = data["nombre"] if named else (title() if job != "soldado" or is_elite() else "")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44 if named else 30
	label.outline_size = 12
	label.pixel_size = 0.008
	label.modulate = Color(1.0, 0.85, 0.4) if data.get("es_comandante", false) else (Color.WHITE if named else Color(0.85, 0.8, 0.72))
	if is_elite():
		label.modulate = Foes.AFFIXES[data["afijos"][0]]["color"].lightened(0.3)
	label.position.y = 3.2 if data.get("es_comandante", false) else (3.1 if affix("gigante") else 2.7)
	add_child(label)


## Lo que saben de tu forma de pelear.
func lore() -> Dictionary:
	return world.lore if world else {}


## Número repetible para cada golpe: así el invitado ve lo mismo que el anfitrión.
func _roll(salt: float) -> float:
	return fposmod(float(swing_id) * salt + float(int(data["azar"]) % 97) * 0.0137, 1.0)


## Si saben que esquivas o desvías antes de tiempo, a veces aguantan el golpe.
func feint() -> float:
	var known := lore()
	if not (known.get("esquivador", false) or known.get("desviador", false)):
		return 0.0
	return maxf(_roll(0.618) - 0.5, 0.0) * 0.6 * float(known["k"])


func unblockable_swing() -> bool:
	var known := lore()
	return known.get("muralla", false) and _roll(0.377) < 0.4 * float(known["k"])


func strike_opts() -> Dictionary:
	var opts := super()
	if unblockable_swing():
		opts["rompe_guardia"] = true
		opts["imparable"] = true
		opts["sin_bloqueo"] = true
	return opts


func windup_time() -> float:
	# avisa en rojo antes de pegar; en niveles altos, menos
	return float(weapon["preparar"]) * Levels.warning(stage) * (0.82 if affix("veloz") else 1.0) + 0.14 + feint()


func related(other) -> String:
	if other.team != team:
		return ""
	return Relations.between(world.chronicle.data["relaciones"], data["id"], other.data["id"])


## Los rivales pueden herirse entre ellos.
func can_hurt(other) -> bool:
	return other.team != team or other == duel or related(other) == "rival"


func wake() -> void:
	if not awake:
		awake = true
		world.on_enemy_awake(self)


func take_hit(attacker, amount: float, opts := {}) -> String:
	if data["debilidad"] == "guardia_rota":
		opts = opts.merged({"rompe_guardia": true}, true)
	var result := super(attacker, amount, opts)
	if attacker and attacker.team != 0 and result == "golpe" and state != "muerto" and not duel:
		rival_target = attacker
		grudge_t = 3.0
	if attacker and attacker.team == 0 and duel:
		world.break_duel(self)
	if result != "nada" and state != "muerto":
		wake()
	return result


func incoming_mult(attacker, used: String) -> float:
	if not attacker or attacker.team != 0:
		return 0.6 if attacker and attacker == duel else 1.0  # entre ellos el duelo dura
	var mult := 1.0
	var known := lore()
	if known.get("arma", "") == used:
		mult *= 1.0 - 0.25 * float(known["k"])
	var strength: String = data["fortaleza"]
	if (strength == "coraza" and used == "espada") or (strength == "cuero" and used == "lanza") \
			or (strength == "inquebrantable" and used == "martillo"):
		mult *= 0.6 if used != "martillo" else 0.8
		world.discover(self, "sabe_fortaleza", "Resiste")
	var behind: bool = forward().dot((attacker.global_position - global_position).normalized()) < -0.3
	var weak: String = data["debilidad"]
	if (weak == "teme_martillo" and used == "martillo") or (weak == "teme_lanza" and used == "lanza") \
			or (weak == "teme_espada" and used == "espada") or (weak == "espalda" and behind):
		mult *= 1.8 if weak == "espalda" else 1.5
		world.discover(self, "sabe_debilidad", "¡Punto débil!")
	return mult


func _unflinching(amount: float) -> bool:
	return data["fortaleza"] == "inquebrantable" and amount < max_hp * 0.4


func dueling() -> bool:
	return duel != null and is_instance_valid(duel) and duel.is_alive()


func target_fighter():
	if dueling():
		return duel
	if grudge_t > 0.0 and rival_target and is_instance_valid(rival_target) and rival_target.is_alive():
		return rival_target
	return world.nearest_player(global_position)


func think(delta: float) -> void:
	if brain_off:
		return
	var t = target_fighter()
	if not t or not t.is_alive():
		set_block(false)
		return
	var to: Vector3 = t.global_position - global_position
	to.y = 0
	var dist := to.length()
	if not awake:
		if dist > sight or not world.player_in(home):
			return
		wake()
	cooldown -= delta
	block_hold -= delta
	strafe_t -= delta
	sidestep_t -= delta
	grudge_t -= delta
	special_cd -= delta
	if fleeing:
		_flee(t, delta)
		return
	if _wants_to_flee():
		return
	_behave(t, to, dist, delta)
	if lore().get("tirador", false):
		wish *= 1.0 + 0.2 * float(lore()["k"])


func turn_speed() -> float:
	return 4.0 if data["debilidad"] == "lento" else 8.0


## Cómo pelea cuerpo a cuerpo. Cada oficio lo cambia.
func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	_decide(to, dist, delta)


## Los que pelean de lejos: ni muy cerca ni muy lejos.
func keep_distance(to: Vector3, dist: float, near: float, far: float) -> void:
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if dist < near:
		wish = -dir * 0.7 + side * 0.5
	elif dist > far:
		wish = dir
	else:
		wish = side * 0.35


# --- movimientos especiales ---

func start_special(id: String) -> void:
	special = id
	state = "especial"
	state_t = 0.0
	blocking = false
	special_done = false
	if model:
		model.replay()


func end_special(wait: float) -> void:
	special = ""
	special_cd = wait
	if state == "especial":
		state = "libre"
		state_t = 0.0
	if model:
		model.position.y = 0.0


func interrupt() -> void:
	if special != "":
		end_special(1.5)


## Un golpe que aturde corta lo que estuviera preparando.
func stun(time: float) -> void:
	interrupt()
	super(time)


## Daño de un movimiento especial a los jugadores que estén en la zona.
func smite(at: Vector3, radius: float, amount: float, push := 9.0, unblockable := true) -> bool:
	var hit := false
	for p in world.players:
		var to: Vector3 = p.global_position - at
		to.y = 0
		if p.is_alive() and to.length() <= radius + 0.3:
			var result: String = p.take_hit(self, amount, {"sin_bloqueo": unblockable, "rompe_guardia": true, "empuje": push, "imparable": true})
			hit_landed.emit(self, p, result, amount)
			hit = true
	return hit


## Aviso en el suelo: un disco alrededor ("disco", radio) o una franja hacia delante ("franja", largo).
func show_mark(shape: String, size: float) -> void:
	var tag := "%s %s" % [shape, size]
	if warning_mark and warning_mark.get_meta("forma") != tag:
		warning_mark.queue_free()
		warning_mark = null
	if not warning_mark:
		var mat := Body.material(Color(1.0, 0.18, 0.04, 0.35), 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		warning_mark = MeshInstance3D.new()
		if shape == "disco":
			var disc := CylinderMesh.new()
			disc.top_radius = size
			disc.bottom_radius = size
			disc.height = 0.04
			warning_mark.mesh = disc
		else:
			var strip := BoxMesh.new()
			strip.size = Vector3(1.8, 0.04, size)
			warning_mark.mesh = strip
			warning_mark.position.z = -size / 2.0
		warning_mark.material_override = mat
		warning_mark.position.y = 0.11
		warning_mark.set_meta("forma", tag)
		add_child(warning_mark)
	warning_mark.visible = true


func _animate(delta: float) -> void:
	if warning_mark:
		warning_mark.visible = false  # el movimiento en curso lo vuelve a encender
	super(delta)


func net_state() -> Array:
	return super() + [special]


func net_apply(a: Array) -> void:
	super(a)
	special = a[16]


func die(killer) -> void:
	if not puppet:
		special = ""
		if affix("ardiente"):
			world.zone(global_position, 2.6, 0.8, 20.0 * damage_mult / 0.55)
	if warning_mark:
		warning_mark.visible = false
	super(killer)


# --- huida y combate básico ---

func _wants_to_flee() -> bool:
	var limit: float = maxf(float(tactics["huye"]), 0.45 if informer else 0.0)
	if rank() == "comandante" or flee_decided or dueling() or state != "libre" or hp > max_hp * limit:
		return false
	flee_decided = true
	if not informer and data["personalidad"] != "cobarde" and rng.randf() > 0.5:
		return false
	fleeing = true
	world.on_enemy_flees(self)
	return true


## Huye hacia la puerta más alejada del jugador; si se aleja lo bastante, escapa.
func _flee(t, delta: float) -> void:
	flee_t += delta
	var away: Vector3 = world.escape_point(self, t.global_position) - global_position
	away.y = 0
	wish = away.normalized() * 1.1
	set_block(false)
	if state == "libre":
		face(away, delta, 10.0)
	if flee_t > 5.5 or global_position.distance_to(t.global_position) > 16.0:
		escaped.emit(self)


func _react(t, dist: float) -> void:
	if t.state != "ataque" or t.swing_id == seen_swing or dist > float(t.weapon["alcance"]) + 1.0:
		return
	seen_swing = t.swing_id  # decide una sola vez por cada golpe
	var roll := rng.randf()
	var dodge: float = tactics["esquiva"]
	if roll < dodge:
		try_dodge(global_transform.basis.x * (1.0 if rng.randf() < 0.5 else -1.0) - forward())
	elif roll < dodge + float(tactics["bloqueo"]) and state == "libre":
		block_hold = 0.7
		set_block(true)


func _decide(to: Vector3, dist: float, delta: float) -> void:
	var aggression: float = float(tactics["agresion"]) * Levels.aggression(stage)
	var reach: float = weapon["alcance"]
	var ideal: float = reach * 0.8 * float(tactics["distancia"])
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	if cooldown <= 0.0 and st > float(weapon["coste"]) and world.may_attack(self):
		if dist <= reach * 0.95 and forward().dot(dir) > 0.85:
			block_hold = 0.0
			blocking = false
			try_attack()
			queued = int(weapon["combo"]) > 1 and rng.randf() < 0.3 * aggression
			cooldown = rng.randf_range(1.0, 2.3) / aggression
		else:
			wish = dir
	elif dist > ideal + 1.2:
		wish = dir
	elif dist < ideal - 0.8:
		wish = -dir * 0.6 + side * 0.4
	else:
		wish = side * 0.45
	# Si choca con un obstáculo, rodea por un lado.
	if wish.length() > 0.3 and global_position.distance_to(last_pos) < 0.012:
		stuck_t += delta
	else:
		stuck_t = 0.0
	last_pos = global_position
	if stuck_t > 0.25:
		sidestep_t = 0.7
		stuck_t = 0.0
		strafe = -strafe
	if sidestep_t > 0.0:
		wish = dir.cross(Vector3.UP) * strafe
