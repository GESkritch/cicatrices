## El comandante: además de su arma tiene ataques propios que avisan en el suelo.
extends "res://src/actors/enemy.gd"

const Body = preload("res://src/actors/body.gd")

## radio/dano en el momento del golpe; todos se evitan esquivando o saliendo de la marca.
const ATTACKS := {
	"barrido": {"aviso": 1.05, "dura": 0.45, "dano": 30.0, "nombre": "Torbellino"},
	"salto": {"aviso": 1.15, "dura": 0.35, "dano": 34.0, "nombre": "Aplastamiento"},
	"embestida": {"aviso": 0.85, "dura": 0.55, "dano": 28.0, "nombre": "Embestida"},
	"lluvia": {"aviso": 1.3, "dura": 0.3, "dano": 26.0, "nombre": "Lluvia de ceniza"},
}
## Dónde cae la lluvia respecto al jugador (solo por debajo de media vida).
const RAIN := [Vector3.ZERO, Vector3(4.8, 0, 1.8), Vector3(-4.0, 0, 4.0), Vector3(-1.8, 0, -4.8)]

var special := ""
var special_t := 0.0
var special_cd := 4.0
var special_done := false
var spot := Vector3.ZERO
var charge := Vector3.ZERO
var mark: MeshInstance3D
var called_help := false
var rain_turn := 0.0


func _unflinching(amount: float) -> bool:
	return amount < 60.0


func enraged() -> bool:
	return hp < max_hp * 0.5


func interrupt() -> void:
	if special != "":
		_end_special()


func stun(time: float) -> void:
	if special == "":
		super(time * 0.55)


func think(delta: float) -> void:
	super(delta)
	if not awake or fleeing or state != "libre":
		return
	if enraged() and not called_help:
		called_help = true
		world.summon_help(self)
	special_cd -= delta
	if special_cd <= 0.0 and target_fighter() and target_fighter().is_alive():
		_begin(_choose())


func _choose() -> String:
	var dist := global_position.distance_to(target_fighter().global_position)
	if enraged() and rng.randf() < 0.3:
		return "lluvia"
	if dist > 7.0:
		return "salto" if rng.randf() < 0.5 else "embestida"
	var favorite: String = {"temerario": "embestida", "cauto": "barrido", "rencoroso": "salto",
		"cobarde": "barrido", "astuto": "salto", "orgulloso": "embestida"}[data["personalidad"]]
	return favorite if rng.randf() < 0.45 else ATTACKS.keys()[rng.randi_range(0, 2)]


func rain_points(at: Vector3, turn: float) -> Array:
	return RAIN.map(func(offset): return at + offset.rotated(Vector3.UP, turn))


func _begin(id: String) -> void:
	special = id
	state = "especial"
	state_t = 0.0
	blocking = false
	special_done = false
	spot = target_fighter().global_position
	charge = (spot - global_position).normalized()
	face(charge)
	world.on_boss_attack(self, ATTACKS[id]["nombre"])
	var at := global_position
	if id == "salto":
		at = spot
	elif id == "embestida":
		at = global_position + charge * 5.5
	var turn := rotation.y
	if id == "lluvia":
		at = spot
		turn = rng.randf() * TAU
		rain_turn = turn
	make_mark(id, at, turn)
	world.relay("marca", [id, at, turn])


## La marca roja del suelo que avisa dónde caerá el golpe.
func make_mark(id: String, at: Vector3, turn: float) -> void:
	clear_mark()
	var mat := Body.material(Color(1.0, 0.2, 0.05, 0.4), 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark = MeshInstance3D.new()
	if id == "lluvia":
		for point in rain_points(Vector3.ZERO, turn):
			var drop := CylinderMesh.new()
			drop.top_radius = 2.2
			drop.bottom_radius = 2.2
			drop.height = 0.05
			var child := MeshInstance3D.new()
			child.mesh = drop
			child.material_override = mat
			child.position = point
			mark.add_child(child)
	elif id == "embestida":
		var plane := BoxMesh.new()
		plane.size = Vector3(2.2, 0.05, 11.0)
		mark.mesh = plane
	else:
		var disc := CylinderMesh.new()
		disc.top_radius = 4.6 if id == "barrido" else 3.2
		disc.bottom_radius = disc.top_radius
		disc.height = 0.05
		mark.mesh = disc
	mark.material_override = mat
	mark.top_level = true
	add_child(mark)
	mark.global_position = Vector3(at.x, 0.12, at.z)
	if id == "embestida":
		mark.rotation.y = turn


func clear_mark() -> void:
	if mark:
		mark.queue_free()
		mark = null


func _special(delta: float) -> Vector3:
	var info: Dictionary = ATTACKS[special]
	var warn: float = info["aviso"] * (0.8 if enraged() else 1.0)
	var t := state_t - warn
	if t < 0.0:
		return Vector3.ZERO
	var move := Vector3.ZERO
	match special:
		"lluvia":
			if not special_done:
				special_done = true
				for point in rain_points(spot, rain_turn):
					_blast(point, 2.2, info["dano"], true)
		"barrido":
			if not special_done:
				special_done = true
				_blast(global_position, 4.6, info["dano"], true)
		"salto":
			var to := spot - global_position
			to.y = 0
			if t < float(info["dura"]):
				move = to / maxf(float(info["dura"]) - t, delta)
				model.position.y = sin(PI * t / float(info["dura"])) * 3.0
			elif not special_done:
				special_done = true
				model.position.y = 0.0
				_blast(global_position, 3.2, info["dano"], true)
		"embestida":
			move = charge * 18.0
			if not special_done and global_position.distance_to(world.nearest_player(global_position).global_position) < 1.8:
				special_done = true
				_blast(global_position, 1.9, info["dano"], false)
	if t >= float(info["dura"]) + 0.5:
		_end_special()
		return Vector3.ZERO
	if t >= float(info["dura"]) and special == "embestida":
		move = Vector3.ZERO
	if mark and t > 0.15:
		clear_mark()
		world.relay("sin_marca", [])
	return move


func _blast(at: Vector3, radius: float, amount: float, unblockable: bool) -> void:
	world.shockwave(at, radius)
	for p in world.players:
		var to: Vector3 = p.global_position - at
		to.y = 0
		if p.is_alive() and to.length() <= radius + 0.3:
			var dealt: float = amount * (1.0 + 0.07 * int(data["nivel"])) * float(tactics["dano"]) * world.damage_factor
			var result: String = p.take_hit(self, dealt, {"sin_bloqueo": unblockable, "rompe_guardia": true, "empuje": 9.0, "imparable": true})
			hit_landed.emit(self, p, result, dealt)


func _end_special() -> void:
	special = ""
	state = "libre"
	state_t = 0.0
	model.position.y = 0.0
	if mark:
		clear_mark()
		world.relay("sin_marca", [])
	special_cd = rng.randf_range(3.0, 5.0) if enraged() else rng.randf_range(5.0, 7.5)


func net_state() -> Array:
	return super() + [special]


func net_apply(a: Array) -> void:
	super(a)
	special = a[16]


func die(killer) -> void:
	if special != "" and not puppet:
		_end_special()
	super(killer)


func _special_animation() -> void:
	if special == "":
		return
	var name: String = {"barrido": "2H_Melee_Attack_Spinning", "salto": "Jump_Full_Long", "embestida": "2H_Melee_Attack_Stab",
		"lluvia": "Spellcast_Raise"}[special]
	if state_t < float(ATTACKS[special]["aviso"]) * 0.8:
		model.play("Cheer" if special != "salto" else "2H_Melee_Idle", 1.0)
	else:
		model.play(name, 1.0)
	model.overlay(flash_t > 0.0, state_t < float(ATTACKS[special]["aviso"]))
