## Saqueador: rápido. Si te alcanza, te roba ceniza y huye. Alcánzalo y la recuperas con creces.
extends "res://src/actors/enemy.gd"

const WARN := 0.55
const DASH := 0.3
const DASH_SPEED := 15.0
const GONE := 16.0  # tan lejos de todos, ya no lo pillas
const GOLD := Color(1.0, 0.78, 0.25)

var loot := 0  # ceniza que lleva encima
var got_away := false
var course := Vector3.FORWARD
var glint_t := 0.0


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics, campaign)
	hit_landed.connect(_steal)


## Con cualquier golpe que entre, no solo el manotazo: bloquear o esquivar salva la bolsa.
func _steal(_attacker, victim, result: String, _amount: float) -> void:
	if loot > 0 or got_away or not victim in world.players or not result in ["golpe", "roto"]:
		return
	loot = int(world.steal_ash(victim, 8 + 2 * stage))
	if loot > 0:
		queued = false
		world.float_text(victim.global_position + Vector3(0, 2.8, 0), "¡-%d de ceniza!" % loot, GOLD)
		world.sound("aviso")


## Con el botín encima huye a su manera (no es de los que van a contarlo).
func _wants_to_flee() -> bool:
	return false if loot > 0 else super()


func think(delta: float) -> void:
	super(delta)
	if loot > 0 and awake and not brain_off and is_alive():
		_run_away(target_fighter(), delta)


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if loot > 0:
		return
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 11.0)
	_react(t, dist)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist > 2.0 and dist < 5.5 and world.clear_line(self, t) and world.may_attack(self):
		start_special("robar")
	else:
		_decide(to, dist, delta)


func _run_away(t, delta: float) -> void:
	if got_away or not t:
		return
	if world.players.all(func(p): return p.global_position.distance_to(global_position) > GONE):
		got_away = true
		world.vanish(self, "¡Se escapa con tu ceniza!")
		return
	var away: Vector3 = world.escape_point(self, t.global_position) - global_position
	away.y = 0
	wish = away.normalized() * 1.1
	set_block(false)
	if state == "libre":
		face(away, delta, 12.0)
	glint_t -= delta
	if glint_t <= 0.0:  # la bolsa tintinea: no lo pierdas de vista
		glint_t = 0.35
		world.sparks(global_position + Vector3(0, 1.3, 0), GOLD, 6, 2.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := WARN * Levels.warning(stage)
	if state_t < warn:
		if t and state_t < warn * 0.65:
			face(t.global_position - global_position)
		course = forward()
		return Vector3.ZERO
	if state_t < warn + DASH:
		if not special_done:
			for p in world.players:
				if p.is_alive() and global_position.distance_to(p.global_position) < 1.7:
					special_done = true
					var amount := 10.0 * damage_mult / 0.55
					var result: String = p.take_hit(self, amount, {"empuje": 3.0})
					hit_landed.emit(self, p, result, amount)
					break
		if loot > 0:
			end_special(2.0)
			return Vector3.ZERO
		return course * DASH_SPEED
	if state_t >= warn + DASH + 0.4:
		end_special(rng.randf_range(3.0, 4.5))
	return Vector3.ZERO


func _special_animation() -> void:
	var warn := WARN * Levels.warning(stage)
	model.play("1H_Melee_Attack_Stab" if state_t >= warn else "2H_Melee_Idle", 1.0)
	model.overlay(flash_t > 0.0, state_t < warn, false, _overlay_extra())
	if state_t < warn:
		show_mark("franja", 5.5)


func die(killer) -> void:
	if not puppet and loot > 0 and not got_away:
		var back := int(ceil(loot * 1.5))
		loot = 0
		world.refund_ash(back)
		world.float_text(global_position + Vector3(0, 2.8, 0), "¡Ceniza recuperada: +%d!" % back, GOLD)
	super(killer)
