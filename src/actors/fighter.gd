## Base de todo combatiente: vida, resistencia, ataque, bloqueo, esquiva y golpes.
## El jugador y los enemigos solo deciden "qué quiero hacer" en think().
extends CharacterBody3D

const Looks = preload("res://src/world/looks.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Moves = preload("res://src/core/moves.gd")
const NetTables = preload("res://src/core/net_tables.gd")
const Model = preload("res://src/actors/model.gd")

const CHARGE_TIME := 0.7  # mantener el botón hasta que el golpe cargado está listo

signal died(fighter, killer)
signal hit_landed(attacker, victim, result, amount)

var world: Node  # quien contiene la lista `fighters`
var team := 1
var display_name := "?"
var max_hp := 100.0
var hp := 100.0
var max_st := 100.0
var st := 100.0
var st_regen := 30.0
var base_speed := 5.0
var damage_mult := 1.0
var armor := 1.0  # parte del daño que se recibe (menos es mejor)
var vulnerable := 1.0  # lo contrario: daño de más que se recibe
var sturdy := false  # los golpes normales no lo interrumpen
var finisher_mult := 1.0  # golpe final del combo y golpes fuertes
var attack_speed := 1.0
var reach_mult := 1.0
var shield := 0.0  # escudo que absorbe daño
var shield_t := 0.0
var buff_t := 0.0  # grito de guerra
var slow_t := 0.0

var weapon_id := "espada"
var parry_window := 0.17  # margen para desviar
var dodge_cost := 22.0
var weapon: Dictionary = Weapons.get_data("espada")

var state := "libre"  # libre, ataque, carga, esquiva, aturdido, especial, muerto
var state_t := 0.0
var stun_time := 0.0
var blocking := false
var block_t := 0.0
var combo_step := 0
var combo_window := 0.0
var queued := false
var queued_heavy := false
var leaping := false
var move := {}  # golpe fuerte o cargado en curso (Moves.get_move), o {}
var hit_slice := 0  # en golpes múltiples, cuál va
var swing_id := 0
var already_hit := {}
var wish := Vector3.ZERO
var dodge_dir := Vector3.ZERO
var regen_delay := 0.0
var knock := Vector3.ZERO
var flash_t := 0.0
var samples: Array = []  # invitado: [hora del anfitrión, posición, giro]
var fx_done := false  # la estela del golpe actual ya se dibujó
var react_t := 0.0  # reacción breve al bloquear o desviar
var react_anim := ""

# Daño que sigue haciendo: fuego y veneno.
var burn_t := 0.0
var burn_dps := 0.0
var burn_source
var poison_t := 0.0
var poison_dps := 0.0
var poison_stacks := 0
var poison_source
# Para las combinaciones (ver reactions.gd): frío y electricidad recientes.
var frost_t := 0.0
var frost_source
var shock_t := 0.0
var shock_source
var combo_wait := 0.0
var dot_tick := 0.0
var flags := 0  # en el PC del invitado: lo que llegó del anfitrión (NetTables.FLAG_*)

var model: Node3D
var net_id := ""
var puppet := false  # copia en el PC del invitado: no decide nada, solo imita
var net_pos := Vector3.ZERO
var net_rot := 0.0
var motion := Vector3.ZERO  # velocidad real, para elegir la animación


## La pelea corre a 60 pasos por segundo: en pantallas de 120 el cuerpo se dibuja entre paso y paso.
## Lo que cuelga de él (modelo, avisos, cámara) solo lo acompaña.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	child_entered_tree.connect(func(child: Node):
		child.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)


## Qué modelo 3D usar; las bestias ponen el suyo.
func _make_model(_look: Dictionary) -> Node3D:
	return Model.new()


func set_look(look: Dictionary) -> void:
	if model:
		model.queue_free()
	model = _make_model(look)
	add_child(model)
	model.setup(look)
	Looks.shadow(self)
	equip(weapon_id)


func equip(id: String) -> void:
	weapon_id = id
	weapon = Weapons.get_data(id)
	combo_step = 0
	if model:
		model.equip(id, team == 0)


func forward() -> Vector3:
	return -global_transform.basis.z


func face(dir: Vector3, delta := 1.0, speed := 100.0) -> void:
	dir.y = 0
	if dir.length() < 0.01:
		return
	rotation.y = rotate_toward(rotation.y, atan2(-dir.x, -dir.z), speed * delta)


func is_alive() -> bool:
	return state != "muerto"


func windup_time() -> float:
	return float(move["preparar"]) if not move.is_empty() else float(weapon["preparar"])


func active_time() -> float:
	return float(move["golpe"]) if not move.is_empty() else float(weapon["golpe"])


func recover_time() -> float:
	return float(move["recuperar"]) if not move.is_empty() else float(weapon["recuperar"])


## Corta el golpe fuerte o la carga en curso.
func end_move() -> void:
	move = {}
	queued_heavy = false
	if state == "carga":
		state = "libre"
		state_t = 0.0
	if state != "muerto":
		collision_mask = 3


func try_attack() -> bool:
	if state == "ataque":
		if state_t > windup_time():
			queued = true
		return false
	if state != "libre" or st <= 1.0:
		return false
	combo_step = combo_step + 1 if combo_window > 0.0 and combo_step < int(weapon["combo"]) - 1 else 0
	_start_attack()
	return true


## Golpe fuerte: depende de cuántos golpes normales llevas encadenados.
func try_heavy() -> bool:
	if state == "ataque":
		if move.is_empty() and state_t > windup_time() * 0.5:
			queued_heavy = true
		return false
	if state != "libre" or st <= 1.0:
		return false
	var lights := combo_step + 1 if combo_window > 0.0 else 0
	_start_move(Moves.heavy(weapon_id, lights))
	return true


func start_charge() -> bool:
	if state != "libre" or st <= 1.0:
		return false
	state = "carga"
	state_t = 0.0
	blocking = false
	move = {}
	return true


## Suelta la carga: si estaba lista, sale el golpe cargado.
func release_charge() -> void:
	if state != "carga":
		return
	var ready := charge_ratio() >= 1.0
	state = "libre"
	state_t = 0.0
	if ready:
		_start_move(Moves.charged(weapon_id))


func charge_ratio() -> float:
	return clampf(state_t / CHARGE_TIME, 0.0, 1.0) if state == "carga" else 0.0


func _start_attack() -> void:
	move = {}
	_begin_swing()
	_spend(float(weapon["coste"]))


func _start_move(data: Dictionary) -> void:
	if data.is_empty():
		return
	move = data
	_begin_swing()
	combo_step = 0
	combo_window = 0.0
	_spend(float(weapon["coste"]) * clampf(float(move["dano"]) * 0.55, 0.9, 1.7))


func _begin_swing() -> void:
	state = "ataque"
	state_t = 0.0
	queued = false
	queued_heavy = false
	blocking = false
	fx_done = false
	hit_slice = 0
	swing_id += 1
	already_hit = {}
	collision_mask = 3
	if model:
		model.replay()


func try_dodge(dir: Vector3) -> bool:
	# Se puede cortar la recuperación de un ataque con una esquiva.
	var in_recovery: bool = state == "ataque" and state_t > windup_time() + active_time()
	if (state != "libre" and state != "carga" and not in_recovery) or st < 8.0:
		return false
	end_move()
	dir.y = 0
	dodge_dir = dir.normalized() if dir.length() > 0.1 else -forward()
	state = "esquiva"
	state_t = 0.0
	blocking = false
	_spend(dodge_cost)
	return true


func set_block(on: bool) -> void:
	if on and state == "carga":
		end_move()  # cubrirse corta la carga
	if on and state == "libre" and st > 0.0:
		if not blocking:
			block_t = 0.0
		blocking = true
	else:
		blocking = false


func _spend(amount: float) -> void:
	st = max(0.0, st - amount)
	regen_delay = 0.45


func stun(time: float) -> void:
	if state == "muerto":
		return
	end_move()
	if state == "esquiva":
		collision_mask = 3
	state = "aturdido"
	state_t = 0.0
	stun_time = time
	blocking = false
	combo_step = 0


func heal(amount: float) -> void:
	hp = min(max_hp, hp + amount)


func burn(dps: float, time: float, source = null) -> void:
	if state == "muerto":
		return
	burn_dps = maxf(burn_dps if burn_t > 0.0 else 0.0, dps)
	burn_t = maxf(burn_t, time)
	burn_source = source


## El veneno se acumula (hasta tres veces).
func poison(dps: float, time: float, source = null) -> void:
	if state == "muerto":
		return
	poison_stacks = mini((poison_stacks if poison_t > 0.0 else 0) + 1, 3)
	poison_dps = dps * poison_stacks
	poison_t = maxf(poison_t, time)
	poison_source = source


## Frío de un arma o habilidad: frena y deja al objetivo listo para combinar.
func frost(time: float, source = null) -> void:
	if state == "muerto":
		return
	slow_t = maxf(slow_t, time)
	frost_t = maxf(frost_t, time)
	frost_source = source


func shock(source = null) -> void:
	if state == "muerto":
		return
	shock_t = 3.0
	shock_source = source


## Lo que dejan los charcos del suelo: no se acumula por quedarse encima.
func seep(effect: String, dps: float, time: float, source = null) -> void:
	if state == "muerto":
		return
	match effect:
		"veneno":
			poison_stacks = maxi(poison_stacks, 1)
			poison_dps = maxf(poison_dps if poison_t > 0.0 else 0.0, dps)
			poison_t = maxf(poison_t, time)
			poison_source = source
		"lento":
			slow_t = maxf(slow_t, time)
		_:
			burn(dps, time, source)


func _damage_over_time(delta: float) -> void:
	if burn_t <= 0.0 and poison_t <= 0.0:
		poison_stacks = 0
		return
	dot_tick -= delta
	burn_t = maxf(burn_t - delta, 0.0)
	poison_t = maxf(poison_t - delta, 0.0)
	if dot_tick > 0.0:
		return
	dot_tick = 0.5
	var source = null
	var amount := 0.0
	if burn_t > 0.0:
		amount += burn_dps * 0.5
		source = burn_source
		if world:
			world.sparks(global_position + Vector3(0, 1.4, 0), Color(1.0, 0.45, 0.1), 5, 2.0)
	if poison_t > 0.0:
		amount += poison_dps * 0.5
		if source == null:
			source = poison_source
		if world:
			world.sparks(global_position + Vector3(0, 1.2, 0), Color(0.4, 0.95, 0.25), 4, 1.5)
	direct_damage(amount, source)


## Daño que no es un golpe: ni se bloquea ni interrumpe.
func direct_damage(amount: float, source = null) -> void:
	if state == "muerto":
		return
	amount *= armor * vulnerable
	var absorbed := minf(shield, amount)
	shield -= absorbed
	amount -= absorbed
	if amount <= 0.0:
		return
	hp -= amount
	if hp <= 0.0 and not _survive():
		hp = 0.0
		die(source if source != null and is_instance_valid(source) else null)


## Multiplicador por fortalezas y debilidades; lo redefine el enemigo.
func incoming_mult(_attacker, _weapon_id: String) -> float:
	return 1.0


## Daño con las ventajas del momento.
func damage_bonus() -> float:
	return damage_mult * (1.35 if buff_t > 0.0 else 1.0)


## Ajustes de un golpe según a quién va; los redefine el jugador.
func outgoing(_other, amount: float) -> float:
	return amount


## Los que vuelan o son etéreos un momento: los golpes los atraviesan.
func untouchable() -> bool:
	return false


## Devuelve "golpe", "bloqueado", "desvio", "roto", "esquivado" o "nada".
func take_hit(attacker, amount: float, opts := {}) -> String:
	if state == "muerto":
		return "nada"
	if untouchable() or (state == "esquiva" and state_t > 0.03 and state_t < 0.32):
		return "esquivado"
	var from: Vector3 = attacker.global_position - global_position if attacker else Vector3.ZERO
	from.y = 0
	var frontal: bool = from.length() > 0.01 and forward().dot(from.normalized()) > 0.3
	var result := "golpe"
	var used_weapon: String = opts.get("arma", attacker.weapon_id if attacker else "")
	amount *= incoming_mult(attacker, used_weapon)
	if blocking and frontal and not opts.get("sin_bloqueo", false):
		if block_t < parry_window and not opts.get("imparable", false):
			if attacker:
				attacker.stun(1.0)
			_react_with("Block_Attack", 0.35)
			return "desvio"
		if opts.get("rompe_guardia", false):
			result = "roto"
			amount *= 0.6
			st = 0.0
			regen_delay = 1.0
		else:
			_spend(amount * 1.1)
			amount *= 1.0 - float(weapon["bloqueo"])
			result = "bloqueado" if st > 0.0 else "roto"
			_react_with("Block_Hit", 0.25)
	amount *= armor * vulnerable
	if shield > 0.0:
		var absorbed := minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if amount <= 0.0 and result == "golpe":
			result = "bloqueado"
		if shield <= 0.0:
			_on_shield_broken()
	hp -= amount
	flash_t = 0.12
	if from.length() > 0.01:
		knock = -from.normalized() * float(opts.get("empuje", 2.0)) * (0.25 if sturdy else 1.0)
	if hp <= 0.0 and _survive():
		return result
	if hp <= 0.0:
		hp = 0.0
		die(attacker)
	elif result == "roto":
		stun(0.9)
	elif result == "golpe" and not sturdy and not _firm() and not _unflinching(amount):
		stun(0.28)
	return result


## En pleno golpe pesado (o cargando un arma pesada) los golpes flojos no lo cortan.
func _firm() -> bool:
	if state == "ataque":
		return bool(weapon["firme"]) or bool(move.get("firme", false))
	return state == "carga" and bool(weapon["firme"])


func _on_shield_broken() -> void:
	pass


## Última oportunidad antes de morir; la usa la mejora "Última brasa".
func _survive() -> bool:
	return false


func _react_with(animation: String, time: float) -> void:
	react_anim = animation
	react_t = time


func _unflinching(_amount: float) -> bool:
	return false


func die(killer) -> void:
	end_move()
	state = "muerto"
	state_t = 0.0
	blocking = false
	shield = 0.0
	buff_t = 0.0
	slow_t = 0.0
	burn_t = 0.0
	poison_t = 0.0
	frost_t = 0.0
	shock_t = 0.0
	collision_layer = 0
	collision_mask = 1
	if model:
		model.overlay(false, false)
		model.play("Death_A")
	died.emit(self, killer)


func _strike() -> void:
	for other in world.fighters:
		if other == self or not is_instance_valid(other) or not other.is_alive() or already_hit.has(other):
			continue
		if not can_hurt(other):
			continue
		var to: Vector3 = other.global_position - global_position
		to.y = 0
		var dist := to.length()
		var arc := float(move.get("arco", weapon["arco"]))
		if move.is_empty():
			arc *= reach_mult
		var reach := float(weapon["alcance"]) * float(move.get("alcance", 1.0)) * reach_mult
		var last: bool = move.is_empty() and int(weapon["combo"]) > 1 and combo_step == int(weapon["combo"]) - 1
		if dist > reach + 0.45:
			continue
		if dist > 0.9 and rad_to_deg(forward().angle_to(to.normalized())) > arc * 0.5 + (20.0 if last else 0.0):
			continue
		already_hit[other] = true
		var amount: float = float(weapon["dano"]) * damage_bonus()
		if last:
			amount *= 1.5 * finisher_mult
		if not move.is_empty():
			amount *= float(move["dano"]) * finisher_mult
		if dist < float(weapon["minimo"]) and move.is_empty():
			amount *= 0.45  # la lanza rinde mal de muy cerca
		if float(weapon["espalda"]) > 1.0 and other.forward().dot(-to.normalized()) < -0.3:
			amount *= float(weapon["espalda"])
		if move.has("ejecuta") and other.hp <= other.max_hp * float(move["ejecuta"]) and not world.is_champion(other):
			amount = other.hp * 3.0 + 10.0
		amount = outgoing(other, amount)
		var result: String = other.take_hit(self, amount, strike_opts())
		if result in ["golpe", "roto"] and not move.is_empty():
			_after_move_hit(other)
		hit_landed.emit(self, other, result, amount)


func _after_move_hit(other) -> void:
	if move.has("robo"):
		heal(float(move["robo"]))
	if move.has("quema") and other.is_alive():
		other.burn(float(move["quema"]) * damage_bonus(), 3.0, self)
	if move.has("aturde") and other.is_alive():
		other.stun(float(move["aturde"]))


func can_hurt(other) -> bool:
	return other.team != team


func strike_opts() -> Dictionary:
	var opts := {"arma": weapon_id, "rompe_guardia": weapon["rompe_guardia"], "empuje": weapon["empuje"]}
	if not move.is_empty():
		if not move.has("ligero"):
			opts["fuerte"] = true
		opts["empuje"] = float(move["empuje"]) * (-1.0 if move.get("tira", false) else 1.0)
		if float(move["dano"]) >= 1.4 and not move.has("golpes") and not move.has("ligero"):
			opts["rompe_guardia"] = true
	return opts


## Un golpe en preparación que no se puede bloquear (brilla en violeta).
func unblockable_swing() -> bool:
	return false


## Flechas y fuego: armas a distancia y los golpes que lanzan algo.
func _shot_kind() -> String:
	if not move.is_empty():
		return str(move.get("disparo", ""))
	return str(weapon.get("proyectil", ""))


## Lo que pasa justo cuando el golpe "sale": proyectiles y ondas.
func _release() -> void:
	var kind := _shot_kind()
	if kind != "":
		var count := int(move.get("abanico", 1))
		var amount := float(weapon["dano"]) * damage_bonus() * float(move.get("dano", 1.0)) * (finisher_mult if not move.is_empty() else 1.0)
		for i in count:
			world.shoot(self, amount, (i - (count - 1) / 2.0) * 0.18, "jabalina" if move.get("atraviesa", false) else kind, true)
	elif move.has("onda"):
		var ahead := float(move.get("lejos", float(weapon["alcance"]) * float(move["alcance"]) * 0.55))
		var at := global_position + forward() * ahead
		var amount := float(weapon["dano"]) * damage_bonus() * float(move["dano"]) * 0.55 * finisher_mult
		world.burst(self, at, float(move["onda"]) * reach_mult, amount, 8.0, null)


## Ataques especiales (jefe, oficios y habilidades).
func _special(_delta: float) -> Vector3:
	return Vector3.ZERO


func _special_animation() -> void:
	pass


func think(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if puppet:
		_puppet_step(delta)
		return
	if state == "muerto":
		state_t += delta
		return
	wish = Vector3.ZERO
	think(delta)
	state_t += delta * (attack_speed if state == "ataque" else 1.0)
	block_t += delta
	combo_window = max(0.0, combo_window - delta)
	regen_delay -= delta
	buff_t = maxf(buff_t - delta, 0.0)
	slow_t = maxf(slow_t - delta, 0.0)
	shield_t -= delta
	if shield_t <= 0.0:
		shield = 0.0
	if regen_delay <= 0.0 and state != "esquiva":
		st = min(max_st, st + st_regen * delta * (0.4 if blocking or state == "carga" else 1.0))
	_damage_over_time(delta)
	if state == "muerto":
		return

	var step := Vector3.ZERO
	var speed := base_speed * float(weapon["velocidad"]) * (0.6 if slow_t > 0.0 else 1.0)
	match state:
		"libre":
			step = wish.limit_length(1.6) * speed * (0.45 if blocking else 1.0)
		"carga":
			step = wish.limit_length(1.0) * speed * 0.35
		"ataque":
			step = _attack_step()
		"esquiva":
			collision_mask = 1  # al esquivar se pasa entre los enemigos: siempre hay salida
			step = dodge_dir * 11.0 * (1.0 - state_t / 0.55)
			if state_t >= 0.42:
				state = "libre"
				collision_mask = 3
		"especial":
			step = _special(delta)
		"aturdido":
			if state_t >= stun_time:
				state = "libre"
	velocity = step + knock
	knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)
	move_and_slide()
	global_position.y = 0.0
	motion = get_real_velocity()
	_animate(delta)


## El golpe fuerte que se encadena desde un ataque normal.
func _next_heavy() -> Dictionary:
	return Moves.heavy(weapon_id, combo_step + 1)


func _attack_step() -> Vector3:
	var w := windup_time()
	var active := active_time()
	if state_t >= w and state_t < w + active:
		var step := forward() * float(move.get("paso", weapon["paso"]))
		if move.get("atraviesa", false) or float(move.get("paso", 0.0)) > 9.0:
			collision_mask = 1  # las embestidas pasan entre los enemigos
		if not fx_done:
			fx_done = true
			_release()
			world.swing_fx(self)
		var hits := int(move.get("golpes", 1))
		if hits > 1:
			var slice := mini(int((state_t - w) / (active / hits)), hits - 1)
			if slice != hit_slice:
				hit_slice = slice
				already_hit = {}
				world.swing_fx(self)
		if _shot_kind() == "":
			_strike()
		return step
	if state_t >= w + active:
		collision_mask = 3
		if queued_heavy and move.is_empty() and state_t > w + active + 0.06 and st > 1.0:
			_start_move(_next_heavy())
		elif queued and move.is_empty() and combo_step < int(weapon["combo"]) - 1 and state_t > w + active + 0.08 and st > 1.0:
			combo_step += 1
			_start_attack()
		elif state_t >= w + active + recover_time():
			state = "libre"
			combo_window = 0.35 if move.is_empty() else 0.0
			move = {}
	return Vector3.ZERO


func revive(health: float) -> void:
	state = "libre"
	state_t = 0.0
	hp = health
	st = max_st
	burn_t = 0.0
	poison_t = 0.0
	frost_t = 0.0
	shock_t = 0.0
	collision_layer = 2
	collision_mask = 3
	if model:
		model.replay()


## Estados visibles que viajan por la red.
func net_flags() -> int:
	var out := 0
	if shield > 0.0:
		out |= NetTables.FLAG_SHIELD
	if buff_t > 0.0:
		out |= NetTables.FLAG_BUFF
	if burn_t > 0.0:
		out |= NetTables.FLAG_BURN
	if poison_t > 0.0:
		out |= NetTables.FLAG_POISON
	if slow_t > 0.0:
		out |= NetTables.FLAG_SLOW
	if charge_ratio() >= 1.0:
		out |= NetTables.FLAG_READY
	return out


func apply_flags(value: int) -> void:
	flags = value
	shield = maxf(shield, 1.0) if value & NetTables.FLAG_SHIELD else 0.0
	buff_t = 1.0 if value & NetTables.FLAG_BUFF else 0.0
	burn_t = 1.0 if value & NetTables.FLAG_BURN else 0.0
	poison_t = 1.0 if value & NetTables.FLAG_POISON else 0.0
	slow_t = 1.0 if value & NetTables.FLAG_SLOW else 0.0


## Lo que el anfitrión manda de este combatiente.
func net_state() -> Array:
	return [global_position, rotation.y, state, state_t, weapon_id, combo_step, swing_id, blocking,
		hp, max_hp, st, flash_t, dodge_dir, react_anim, react_t, model.position.y if model else 0.0,
		str(move.get("id", "")), net_flags()]


func net_apply(a: Array) -> void:
	net_pos = a[0]
	net_rot = a[1]
	var stamp = world.get("net_stamp") if world else null
	if stamp != null:
		if not samples.is_empty() and stamp - samples[-1][0] > 0.2:  # estaba quieto: no arrastrarlo
			samples.append([stamp - 0.05, samples[-1][1], samples[-1][2]])
		if samples.is_empty() or stamp > samples[-1][0]:
			samples.append([stamp, a[0], a[1]])
		if samples.size() > 12:
			samples.pop_front()
	var next: String = a[2]
	if next == "muerto" and state != "muerto":
		die(null)
	elif next != "muerto" and state == "muerto":
		revive(a[8])
	state = next
	state_t = a[3]
	if a[4] != weapon_id:
		equip(a[4])
	combo_step = a[5]
	if a[6] != swing_id:
		swing_id = a[6]
		fx_done = false
		if model:
			model.replay()
	blocking = a[7]
	hp = a[8]
	max_hp = a[9]
	st = a[10]
	flash_t = a[11]
	dodge_dir = a[12]
	react_anim = a[13]
	react_t = a[14]
	if model:
		model.position.y = a[15]
	if str(a[16]) != str(move.get("id", "")):
		move = Moves.get_move(a[16]) if a[16] != "" else {}
	apply_flags(int(a[17]))


func _interpolates() -> bool:
	return world != null and world.get("render_time") != null


func _puppet_step(delta: float) -> void:
	var before := global_position
	var goal := net_pos
	var turn := net_rot
	var smooth := 18.0
	if _interpolates() and not samples.is_empty():
		var now: float = world.render_time
		while samples.size() > 2 and samples[1][0] <= now:
			samples.pop_front()
		goal = samples[0][1]
		turn = samples[0][2]
		if samples.size() > 1:
			var k := clampf((now - samples[0][0]) / maxf(samples[1][0] - samples[0][0], 0.001), 0.0, 1.0)
			goal = samples[0][1].lerp(samples[1][1], k)
			turn = lerp_angle(samples[0][2], samples[1][2], k)
		smooth = 30.0
	elif not _interpolates():
		smooth = 10.0  # mi propio personaje al atacar o esquivar: sin tirón hacia atrás
	if global_position.distance_to(goal) > 4.0:
		global_position = goal
		before = goal
	else:
		global_position = global_position.lerp(goal, minf(1.0, delta * smooth))
	rotation.y = lerp_angle(rotation.y, turn, minf(1.0, delta * smooth))
	motion = (global_position - before) / delta
	if state == "muerto":
		return
	state_t += delta
	if state == "ataque" and not fx_done and state_t >= windup_time():
		fx_done = true
		world.swing_fx(self)
	_animate(delta)


## El brillo que se ve encima además del golpe recibido y los avisos.
func _overlay_extra() -> String:
	if charge_ratio() >= 1.0 or flags & NetTables.FLAG_READY:
		return "cargado"
	if burn_t > 0.0:
		return "fuego"
	if poison_t > 0.0:
		return "veneno"
	return ""


func _animate(delta: float) -> void:
	if leaping and (state != "ataque" or not move.has("salto")):
		leaping = false
		model.position.y = 0.0
	if not model:
		return
	flash_t -= delta
	react_t -= delta
	var warning := team != 0 and state == "ataque" and state_t < windup_time()
	model.overlay(flash_t > 0.0, warning, warning and unblockable_swing(), _overlay_extra())
	var heavy: bool = weapon_id in Model.HEAVY
	match state:
		"ataque":
			if move.has("salto"):  # el salto sobre una herida
				leaping = true
				model.position.y = sin(PI * clampf(state_t / (windup_time() + active_time()), 0.0, 1.0)) * float(move["salto"])
			if move.is_empty():
				model.attack_pose(weapon_id, combo_step, state_t, windup_time(), active_time(), recover_time())
			else:
				model.attack_pose_move(move, state_t, windup_time(), active_time(), recover_time())
				if "Spin" in str(move.get("anim", "")):  # la animación casi no rota: se gira de verdad
					var whole := clampf((state_t - windup_time() * 0.6) / maxf(active_time() + windup_time() * 0.4, 0.05), 0.0, 1.0)
					model.rotation.y += TAU * clampi(int(move.get("golpes", 1)), 1, 5) * smoothstep(0.0, 1.0, whole)
		"carga":
			model.charge_pose(Moves.charged(weapon_id), charge_ratio())
		"esquiva":
			var local := global_transform.basis.inverse() * dodge_dir
			var side := "Dodge_Forward" if local.z < 0.0 else "Dodge_Backward"
			if absf(local.x) > absf(local.z):
				side = "Dodge_Right" if local.x > 0.0 else "Dodge_Left"
			model.play(side, 1.0)
		"aturdido":
			model.play("Hit_A", 0.8)
		"especial":
			_special_animation()
		_:
			var real := motion
			real.y = 0
			if react_t > 0.0:
				model.play(react_anim, 1.6)
			elif blocking:
				model.play("Blocking")
			elif real.length() > 3.0:
				model.play("Running_A", real.length() / 5.4)
			elif real.length() > 0.4:
				model.play("Walking_A")
			else:
				model.play("2H_Melee_Idle" if heavy else "Idle")
