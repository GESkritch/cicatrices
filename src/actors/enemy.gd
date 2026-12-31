## Enemigo: partes (nombre, cuerpo, arma...), memoria, relaciones e inteligencia.
extends "res://src/actors/fighter.gd"

const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")

signal escaped(enemy)

const AIM := 1.0  # segundos apuntando antes de disparar

var data: Dictionary = {}
var tactics: Dictionary = {}
var rng := RandomNumberGenerator.new()
var home := Vector2i.ZERO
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
var shot_done := false
var shot_cd := 1.5


## `rank`: "soldado", "capitan" o "comandante".
func setup(enemy_data: Dictionary, enemy_tactics: Dictionary) -> void:
	data = enemy_data
	net_id = str(data["id"])
	tactics = enemy_tactics
	rng.seed = int(data["azar"])
	display_name = data["nombre"]
	weapon_id = data["arma"]
	weapon = Weapons.get_data(weapon_id)
	var level := int(data["nivel"])
	var base: float = {"soldado": 42.0, "capitan": 100.0, "comandante": 390.0}[rank()]
	base *= {"enjuto": 0.85, "fornido": 1.0, "mole": 1.3}[data["cuerpo"]]
	max_hp = base * (1.0 + 0.15 * level) * float(tactics["vida"])
	hp = max_hp
	max_st = 100.0
	st = max_st
	st_regen = 24.0
	damage_mult = {"soldado": 0.55, "capitan": 0.75, "comandante": 1.05}[rank()] * (1.0 + 0.07 * level) * float(tactics["dano"])
	base_speed = {"enjuto": 4.8, "fornido": 4.2, "mole": 3.5}[data["cuerpo"]] * float(tactics["velocidad"])


func rank() -> String:
	if data.get("es_comandante", false):
		return "comandante"
	return "capitan" if data["capitan"] else "soldado"


## Algunos soldados pelean de lejos. Sale de sus propias partes, así que es igual en los dos PC.
func is_archer() -> bool:
	return rank() == "soldado" and data["cuerpo"] != "mole" and int(data["azar"]) % 3 == 0


func dress() -> void:
	var body: String = data["cuerpo"]
	if rank() == "soldado" and body == "fornido" and int(data["azar"]) % 2 == 0:
		body = "soldado"
	elif rank() == "soldado" and body == "enjuto" and int(data["azar"]) % 2 == 0:
		body = "ladron"
	if is_archer():
		body = "ballestero"
	set_look({"cuerpo": body, "color": Color(EnemyGen.COLORS[data["color"]]), "cicatrices": data["heridas"],
		"capitan": data["capitan"], "comandante": data.get("es_comandante", false)})
	var label := Label3D.new()
	label.text = data["nombre"] if data["capitan"] else ""
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44
	label.outline_size = 12
	label.pixel_size = 0.008
	label.modulate = Color(1.0, 0.85, 0.4) if data.get("es_comandante", false) else Color.WHITE
	label.position.y = 3.2 if data.get("es_comandante", false) else 2.7
	add_child(label)


func windup_time() -> float:
	return float(weapon["preparar"]) * 1.45 + 0.14  # avisa en rojo antes de pegar


func related(other) -> String:
	if other.team != team:
		return ""
	return Relations.between(world.chronicle.data["relaciones"], data["id"], other.data["id"])


## Los rivales pueden herirse entre ellos.
func can_hurt(other) -> bool:
	return other.team != team or related(other) == "rival"


func take_hit(attacker, amount: float, opts := {}) -> String:
	if data["debilidad"] == "guardia_rota":
		opts = opts.merged({"rompe_guardia": true}, true)
	var result := super(attacker, amount, opts)
	if attacker and attacker.team != 0 and result == "golpe" and state != "muerto":
		rival_target = attacker
		grudge_t = 3.0
	if not awake and result != "nada":
		awake = true
		world.on_enemy_awake(self)
	return result


func incoming_mult(attacker, used: String) -> float:
	if not attacker or attacker.team != 0:
		return 1.0
	var mult := 1.0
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


func target_fighter():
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
		awake = true
		world.on_enemy_awake(self)
	cooldown -= delta
	block_hold -= delta
	strafe_t -= delta
	sidestep_t -= delta
	grudge_t -= delta
	if fleeing:
		_flee(t, delta)
		return
	if _wants_to_flee():
		return
	var turn := 4.0 if data["debilidad"] == "lento" else 8.0
	if is_archer():
		shot_cd -= delta
		if state == "libre":
			face(to, delta, turn)
			_keep_distance(t, to, dist)
		return
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn)
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	_decide(to, dist, delta)


## El ballestero mantiene la distancia y, si ve al jugador, apunta y dispara.
func _keep_distance(t, to: Vector3, dist: float) -> void:
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if dist < 5.0:
		wish = -dir * 0.7 + side * 0.5
	elif dist > 10.0:
		wish = dir
	else:
		wish = side * 0.35
	if shot_cd <= 0.0 and dist > 2.5 and dist < 12.0 and world.may_shoot(self) and world.clear_line(self, t):
		state = "especial"
		state_t = 0.0
		shot_done = false
		if model:
			model.replay()


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	# Deja de corregir la puntería poco antes de soltar: moverse a un lado lo esquiva.
	if state_t < AIM * 0.7 and t:
		face(t.global_position - global_position)
	elif not shot_done and state_t >= AIM:
		shot_done = true
		world.shoot(self, 20.0 * damage_mult)
	if state_t >= AIM + 0.5:
		state = "libre"
		state_t = 0.0
		shot_cd = rng.randf_range(2.2, 3.6)
	return Vector3.ZERO


func _special_animation() -> void:
	model.play("2H_Ranged_Aiming" if state_t < AIM else "2H_Ranged_Shoot")
	model.overlay(flash_t > 0.0, state_t < AIM)


func _wants_to_flee() -> bool:
	if rank() == "comandante" or flee_decided or state != "libre" or hp > max_hp * float(tactics["huye"]):
		return false
	flee_decided = true
	if data["personalidad"] != "cobarde" and rng.randf() > 0.5:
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
	if flee_t > 4.5 or global_position.distance_to(t.global_position) > 16.0:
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
	var aggression: float = tactics["agresion"]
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
