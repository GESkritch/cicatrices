## Base de todo combatiente: vida, resistencia, ataque, bloqueo, esquiva y golpes.
## El jugador y los enemigos solo deciden "qué quiero hacer" en think().
extends CharacterBody3D

const Weapons = preload("res://src/core/weapons.gd")
const Body = preload("res://src/actors/body.gd")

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

var weapon_id := "espada"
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

var model: Node3D
var hand: Node3D
var weapon_model: Node3D
var shield_fx: MeshInstance3D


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
	model = Body.build(look)
	add_child(model)
	hand = Node3D.new()
	hand.position = Vector3(0.48, 1.1, 0)
	model.add_child(hand)
	shield_fx = Body.box(model, Vector3(0.9, 0.9, 0.05), Vector3(0, 1.15, -0.6), Body.material(Color(0.5, 0.75, 1.0), 0.8))
	shield_fx.transparency = 0.65
	shield_fx.visible = false
	equip(weapon_id)


func equip(id: String) -> void:
	weapon_id = id
	weapon = Weapons.get_data(id)
	combo_step = 0
	if hand:
		if weapon_model:
			weapon_model.queue_free()
		weapon_model = Body.build_weapon(id)
		hand.add_child(weapon_model)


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
	swing_id += 1
	already_hit = {}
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
	_spend(22.0)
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
	if blocking and frontal:
		if block_t < 0.17 and not opts.get("imparable", false):
			attacker.stun(1.0)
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
	hp -= amount
	flash_t = 0.12
	if from.length() > 0.01:
		knock = -from.normalized() * float(opts.get("empuje", 2.0))
	if hp <= 0.0:
		hp = 0.0
		die(attacker)
	elif result == "roto":
		stun(0.9)
	elif result == "golpe" and not (state == "ataque" and weapon["firme"]) and not _unflinching(amount):
		stun(0.28)
	return result


func _unflinching(_amount: float) -> bool:
	return false


func die(killer) -> void:
	state = "muerto"
	state_t = 0.0
	blocking = false
	collision_layer = 0
	collision_mask = 1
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
		var amount: float = float(weapon["dano"]) * damage_mult
		if last:
			amount *= 1.5
		if dist < float(weapon["minimo"]):
			amount *= 0.45  # la lanza rinde mal de muy cerca
		var result: String = other.take_hit(self, amount, {
			"arma": weapon_id, "rompe_guardia": weapon["rompe_guardia"], "empuje": weapon["empuje"],
		})
		hit_landed.emit(self, other, result, amount)


func can_hurt(other) -> bool:
	return other.team != team


func think(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if state == "muerto":
		state_t += delta
		if model:
			model.rotation.x = lerp(model.rotation.x, PI / 2, 8.0 * delta)
		if shield_fx:
			shield_fx.visible = false
		return
	wish = Vector3.ZERO
	think(delta)
	state_t += delta
	block_t += delta
	combo_window = max(0.0, combo_window - delta)
	regen_delay -= delta
	if regen_delay <= 0.0 and state != "esquiva":
		st = min(max_st, st + st_regen * delta * (0.4 if blocking else 1.0))

	var move := Vector3.ZERO
	var speed := base_speed * float(weapon["velocidad"])
	match state:
		"libre":
			move = wish.limit_length(1.6) * speed * (0.45 if blocking else 1.0)
		"ataque":
			var w := windup_time()
			var active: float = weapon["golpe"]
			if state_t >= w and state_t < w + active:
				move = forward() * float(weapon["paso"])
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
		"aturdido":
			if state_t >= stun_time:
				state = "libre"
	velocity = move + knock
	knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)
	move_and_slide()
	global_position.y = 0.0
	_animate(delta)


func _animate(delta: float) -> void:
	if not hand:
		return
	flash_t -= delta
	var yaw := 0.0
	var pitch := 25.0
	var push := 0.0
	if state == "ataque":
		var w := windup_time()
		var k: float = clamp(state_t / w, 0.0, 1.0)
		var g: float = clamp((state_t - w) / float(weapon["golpe"]), 0.0, 1.0)
		var side := -1.0 if combo_step % 2 == 1 else 1.0
		match weapon_id:
			"martillo":
				pitch = lerp(25.0, 110.0, k) if state_t < w else lerp(110.0, -35.0, g)
			"lanza":
				pitch = 0.0
				push = lerp(0.0, 0.7, k) if state_t < w else lerp(0.7, -0.9, g)
			_:
				yaw = lerp(0.0, -100.0 * side, k) if state_t < w else lerp(-100.0 * side, 100.0 * side, g)
				pitch = 5.0
	elif blocking:
		yaw = 75.0
		pitch = 10.0
	elif state == "aturdido":
		pitch = -50.0
	var speed := 30.0 if state == "ataque" else 12.0
	hand.rotation.y = lerp(hand.rotation.y, deg_to_rad(yaw), min(1.0, speed * delta))
	hand.rotation.x = lerp(hand.rotation.x, deg_to_rad(pitch), min(1.0, speed * delta))
	hand.position.z = push
	model.rotation.x = -0.45 if state == "esquiva" else (0.2 if state == "aturdido" else 0.0)
	model.position.x = sin(state_t * 60.0) * 0.06 if flash_t > 0.0 else 0.0
	shield_fx.visible = blocking
