## Inteligencia de los enemigos. Usa un azar propio con semilla (determinista).
extends "res://src/actors/fighter.gd"

var rng := RandomNumberGenerator.new()
var awake := false
var sight := 13.0
var cooldown := 1.0
var seen_swing := -1
var block_hold := 0.0
var strafe := 1.0
var strafe_t := 0.0
var stuck_t := 0.0
var sidestep_t := 0.0
var last_pos := Vector3.ZERO

# Táctica (la cambian la personalidad y la memoria)
var aggression := 1.0
var block_chance := 0.25
var dodge_chance := 0.15
var keep_distance := 1.0


func _ready() -> void:
	super()
	st_regen = 22.0


func windup_time() -> float:
	return float(weapon["preparar"]) * 1.45 + 0.12  # avisa antes de pegar


func target_fighter():
	return world.player


func think(delta: float) -> void:
	var t = target_fighter()
	if not t or not t.is_alive():
		set_block(false)
		return
	var to: Vector3 = t.global_position - global_position
	to.y = 0
	var dist := to.length()
	if not awake:
		if dist > sight:
			return
		awake = true
		world.on_enemy_awake(self)
	cooldown -= delta
	block_hold -= delta
	strafe_t -= delta
	sidestep_t -= delta
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 7.0)
	_react(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	_decide(t, to, dist, delta)


func _react(t, dist: float) -> void:
	if t.state != "ataque" or t.swing_id == seen_swing or dist > float(t.weapon["alcance"]) + 1.0:
		return
	seen_swing = t.swing_id  # decide una sola vez por cada golpe del jugador
	var roll := rng.randf()
	if roll < dodge_chance:
		try_dodge(global_transform.basis.x * (1.0 if rng.randf() < 0.5 else -1.0) - forward())
	elif roll < dodge_chance + block_chance and state == "libre":
		block_hold = 0.7
		set_block(true)


func _decide(_t, to: Vector3, dist: float, delta: float) -> void:
	var reach: float = weapon["alcance"]
	var ideal: float = reach * 0.8 * keep_distance
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	if cooldown <= 0.0 and st > float(weapon["coste"]):
		if dist <= reach * 0.95 and forward().dot(dir) > 0.85:
			block_hold = 0.0
			blocking = false
			try_attack()
			queued = int(weapon["combo"]) > 1 and rng.randf() < 0.35 * aggression
			cooldown = rng.randf_range(0.9, 2.1) / aggression
		else:
			wish = dir
	elif dist > ideal + 1.2:
		wish = dir
	elif dist < ideal - 0.8:
		wish = -dir * 0.6 + side * 0.4
	else:
		wish = side * 0.45
	# Si choca con un obstáculo, rodea por un lado.
	if wish.length() > 0.3 and global_position.distance_to(last_pos) < 0.01:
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
