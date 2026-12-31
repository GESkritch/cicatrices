## Cuervo gigante: da vueltas en el aire, donde no se le alcanza, y cae en picado.
## Al posarse queda a tiro un momento.
extends "res://src/actors/enemy.gd"

const WARN := 0.8
const DIVE := 0.22
const GROUND := 1.3  # lo que tarda en volver a alzarse: el momento de pegarle
const RISE := 0.35
const RADIUS := 1.8


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0, "esquiva": 0.0}, true), campaign)
	informer = false
	flee_decided = true


func warn_time() -> float:
	return WARN * Levels.warning(stage)


## Altura según lo que hace: sale de la foto de red, así el invitado ve lo mismo.
func height() -> float:
	if state in ["muerto", "aturdido"]:
		return 0.0
	if state != "especial" or special != "picado":
		return BeastModel.FLY
	var warn := warn_time()
	if state_t < warn:
		return BeastModel.FLY + 0.6 * state_t / warn
	if state_t < warn + DIVE:
		return lerpf(BeastModel.FLY + 0.6, 0.0, (state_t - warn) / DIVE)
	return clampf((state_t - warn - DIVE - GROUND) / RISE, 0.0, 1.0) * BeastModel.FLY


func untouchable() -> bool:
	return ghost or (state != "muerto" and height() > 0.9)


func _unflinching(_amount: float) -> bool:
	return special == "picado"


func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre":
		face(to, delta, 8.0)
	if state != "libre":
		return
	if special_cd <= 0.0 and dist < 10.0 and world.may_attack(self) and world.clear_line(self, t):
		start_special("picado")
		return
	if strafe_t <= 0.0 or (global_position.distance_to(last_pos) < 0.012 and strafe_t < 0.8):
		strafe_t = rng.randf_range(1.2, 2.5)
		strafe = -strafe if rng.randf() < 0.5 else strafe
	last_pos = global_position
	var dir := to.normalized()
	wish = (dir.cross(Vector3.UP) * strafe + dir * clampf((dist - 4.5) * 0.6, -0.8, 1.0)).limit_length(1.0)


func _special(_delta: float) -> Vector3:
	var t = target_fighter()
	var warn := warn_time()
	if state_t < warn:
		# Se coloca sobre la presa y fija el sitio antes de caer.
		if t and state_t < warn * 0.65:
			var gap: Vector3 = t.global_position - global_position
			gap.y = 0
			face(gap)
			return gap.normalized() * minf(gap.length() * 6.0, 13.0)
		return Vector3.ZERO
	if state_t < warn + DIVE:
		return Vector3.ZERO
	if not special_done:
		special_done = true
		world.shockwave(global_position, RADIUS)
		smite(global_position, RADIUS, 18.0 * damage_mult / 0.55, 8.0, false)
	if state_t >= warn + DIVE + GROUND + RISE:
		end_special(rng.randf_range(2.0, 3.2))
	return Vector3.ZERO


func _animate(delta: float) -> void:
	if model:
		model.set("altitude", height())
	# En el aire se pasa por debajo de él.
	var flying := height() > 0.9
	collision_layer = 0 if flying else 2
	collision_mask = 1 if flying else 3
	super(delta)


func _special_animation() -> void:
	var warn := warn_time()
	if model.has_method("special_pose"):
		model.set("special_warn", warn)
		model.special_pose(special, state_t)
	model.overlay(flash_t > 0.0, state_t < warn + DIVE, false, _overlay_extra())
	if state_t < warn + DIVE:
		show_mark("disco", RADIUS)
