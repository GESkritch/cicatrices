## Base de todo combatiente: vida, resistencia, ataque, bloqueo, esquiva y golpes.
## El jugador y los enemigos solo deciden "qué quiero hacer" en think().
extends CharacterBody3D

const Weapons = preload("res://src/core/weapons.gd")
const Model = preload("res://src/actors/model.gd")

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
var sturdy := false  # los golpes normales no lo interrumpen
var finisher_mult := 1.0  # golpe final del combo
var shield := 0.0  # escudo que absorbe daño
var shield_t := 0.0
var buff_t := 0.0  # grito de guerra
var slow_t := 0.0

var weapon_id := "espada"
var parry_window := 0.17  # margen para desviar
var dodge_cost := 22.0
var weapon: Dictionary = Weapons.get_data("espada")

var state := "libre"  # libre, ataque, esquiva, aturdido, muerto
var state_t := 0.0
var stun_time := 0.0
var blocking := false
var block_t := 0.0
var combo_step := 0
var combo_window := 0.0
var queued := false
var swing_id := 0
var already_hit := {}
var wish := Vector3.ZERO
var dodge_dir := Vector3.ZERO
var regen_delay := 0.0
var knock := Vector3.ZERO
var flash_t := 0.0
var fx_done := false  # la estela del golpe actual ya se dibujó
var react_t := 0.0  # reacción breve al bloquear o desviar
var react_anim := ""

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


func set_look(look: Dictionary) -> void:
	if model:
		model.queue_free()
	model = Model.new()
	add_child(model)
	model.setup(look)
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
	return float(weapon["preparar"])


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


func _start_attack() -> void:
	state = "ataque"
	state_t = 0.0
	queued = false
	blocking = false
	fx_done = false
	swing_id += 1
	already_hit = {}
	if model:
		model.replay()
	_spend(float(weapon["coste"]))


func try_dodge(dir: Vector3) -> bool:
	# Se puede cortar la recuperación de un ataque con una esquiva.
	var in_recovery: bool = state == "ataque" and state_t > windup_time() + float(weapon["golpe"])
	if (state != "libre" and not in_recovery) or st < 8.0:
		return false
	dir.y = 0
	dodge_dir = dir.normalized() if dir.length() > 0.1 else -forward()
	state = "esquiva"
	state_t = 0.0
	blocking = false
	_spend(dodge_cost)
	return true


func set_block(on: bool) -> void:
	if on and state == "libre" and st > 0.0:
		if not blocking:
			block_t = 0.0
		blocking = true
	else:
		blocking = false


func _spend(amount: float) -> void:
	st = max(0.0, st - amount)
	regen_delay = 0.6


func stun(time: float) -> void:
	if state == "muerto":
		return
	state = "aturdido"
	state_t = 0.0
	stun_time = time
	blocking = false
	combo_step = 0


func heal(amount: float) -> void:
	hp = min(max_hp, hp + amount)


## Multiplicador por fortalezas y debilidades; lo redefine el enemigo.
func incoming_mult(_attacker, _weapon_id: String) -> float:
	return 1.0


## Daño con las ventajas del momento.
func damage_bonus() -> float:
	return damage_mult * (1.35 if buff_t > 0.0 else 1.0)


## Ajustes de un golpe según a quién va; los redefine el jugador.
func outgoing(_other, amount: float) -> float:
	return amount


## Devuelve "golpe", "bloqueado", "desvio", "roto", "esquivado" o "nada".
func take_hit(attacker, amount: float, opts := {}) -> String:
	if state == "muerto":
		return "nada"
	if state == "esquiva" and state_t > 0.03 and state_t < 0.32:
		return "esquivado"
	var from: Vector3 = attacker.global_position - global_position if attacker else Vector3.ZERO
	from.y = 0
	var frontal: bool = from.length() > 0.01 and forward().dot(from.normalized()) > 0.3
	var result := "golpe"
	var used_weapon: String = opts.get("arma", attacker.weapon_id if attacker else "")
	amount *= incoming_mult(attacker, used_weapon)
	if blocking and frontal and not opts.get("sin_bloqueo", false):
		if block_t < parry_window and not opts.get("imparable", false):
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
	amount *= armor
	if shield > 0.0:
		var absorbed := minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if amount <= 0.0 and result == "golpe":
			result = "bloqueado"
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
	elif result == "golpe" and not sturdy and not (state == "ataque" and weapon["firme"]) and not _unflinching(amount):
		stun(0.28)
	return result


## Última oportunidad antes de morir; la usa la mejora "Última brasa".
func _survive() -> bool:
	return false


func _react_with(animation: String, time: float) -> void:
	react_anim = animation
	react_t = time


func _unflinching(_amount: float) -> bool:
	return false


func die(killer) -> void:
	state = "muerto"
	state_t = 0.0
	blocking = false
	shield = 0.0
	buff_t = 0.0
	slow_t = 0.0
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
		var arc: float = weapon["arco"]
		var last: bool = int(weapon["combo"]) > 1 and combo_step == int(weapon["combo"]) - 1
		if dist > float(weapon["alcance"]) + 0.45:
			continue
		if dist > 0.9 and rad_to_deg(forward().angle_to(to.normalized())) > arc * 0.5 + (20.0 if last else 0.0):
			continue
		already_hit[other] = true
		var amount: float = float(weapon["dano"]) * damage_bonus()
		if last:
			amount *= 1.5 * finisher_mult
		if dist < float(weapon["minimo"]):
			amount *= 0.45  # la lanza rinde mal de muy cerca
		if float(weapon["espalda"]) > 1.0 and other.forward().dot(-to.normalized()) < -0.3:
			amount *= float(weapon["espalda"])
		amount = outgoing(other, amount)
		var result: String = other.take_hit(self, amount, strike_opts())
		hit_landed.emit(self, other, result, amount)


func can_hurt(other) -> bool:
	return other.team != team


func strike_opts() -> Dictionary:
	return {"arma": weapon_id, "rompe_guardia": weapon["rompe_guardia"], "empuje": weapon["empuje"]}


## Un golpe en preparación que no se puede bloquear (brilla en violeta).
func unblockable_swing() -> bool:
	return false


## Ataques especiales (solo el jefe).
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
	state_t += delta
	block_t += delta
	combo_window = max(0.0, combo_window - delta)
	regen_delay -= delta
	buff_t = maxf(buff_t - delta, 0.0)
	slow_t = maxf(slow_t - delta, 0.0)
	shield_t -= delta
	if shield_t <= 0.0:
		shield = 0.0
	if regen_delay <= 0.0 and state != "esquiva":
		st = min(max_st, st + st_regen * delta * (0.4 if blocking else 1.0))

	var move := Vector3.ZERO
	var speed := base_speed * float(weapon["velocidad"]) * (0.6 if slow_t > 0.0 else 1.0)
	match state:
		"libre":
			move = wish.limit_length(1.6) * speed * (0.45 if blocking else 1.0)
		"ataque":
			var w := windup_time()
			var active: float = weapon["golpe"]
			if state_t >= w and state_t < w + active:
				move = forward() * float(weapon["paso"])
				if not fx_done:
					fx_done = true
					world.swing_fx(self)
				_strike()
			elif state_t >= w + active:
				if queued and combo_step < int(weapon["combo"]) - 1 and state_t > w + active + 0.08 and st > 1.0:
					combo_step += 1
					_start_attack()
				elif state_t >= w + active + float(weapon["recuperar"]):
					state = "libre"
					combo_window = 0.35
		"esquiva":
			move = dodge_dir * 11.0 * (1.0 - state_t / 0.55)
			if state_t >= 0.42:
				state = "libre"
		"especial":
			move = _special(delta)
		"aturdido":
			if state_t >= stun_time:
				state = "libre"
	velocity = move + knock
	knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)
	move_and_slide()
	global_position.y = 0.0
	motion = get_real_velocity()
	_animate(delta)


func revive(health: float) -> void:
	state = "libre"
	state_t = 0.0
	hp = health
	st = max_st
	collision_layer = 2
	collision_mask = 3
	if model:
		model.replay()


## Lo que el anfitrión manda de este combatiente.
func net_state() -> Array:
	return [global_position, rotation.y, state, state_t, weapon_id, combo_step, swing_id, blocking,
		hp, max_hp, st, flash_t, dodge_dir, react_anim, react_t, model.position.y if model else 0.0]


func net_apply(a: Array) -> void:
	net_pos = a[0]
	net_rot = a[1]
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


func _puppet_step(delta: float) -> void:
	var before := global_position
	if global_position.distance_to(net_pos) > 4.0:
		global_position = net_pos
		before = net_pos
	else:
		global_position = global_position.lerp(net_pos, minf(1.0, delta * 18.0))
	rotation.y = lerp_angle(rotation.y, net_rot, minf(1.0, delta * 18.0))
	motion = (global_position - before) / delta
	if state == "muerto":
		return
	state_t += delta
	if state == "ataque" and not fx_done and state_t >= windup_time():
		fx_done = true
		world.swing_fx(self)
	_animate(delta)


func _animate(delta: float) -> void:
	if not model:
		return
	flash_t -= delta
	react_t -= delta
	var warning := team != 0 and state == "ataque" and state_t < windup_time()
	model.overlay(flash_t > 0.0, warning, warning and unblockable_swing())
	var heavy: bool = weapon_id in Model.HEAVY
	match state:
		"ataque":
			model.attack_pose(weapon_id, combo_step, state_t, windup_time(), float(weapon["golpe"]), float(weapon["recuperar"]))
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
