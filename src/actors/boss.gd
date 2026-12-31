## El comandante: además de su arma tiene ataques propios que avisan en el suelo.
## Cuantos más niveles, más ataques conoce y menos avisa.
extends "res://src/actors/enemy.gd"

const Habits = preload("res://src/core/habits.gd")

## radio/dano en el momento del golpe; todos se evitan esquivando o saliendo de la marca.
const ATTACKS := {
	"barrido": {"aviso": 1.05, "dura": 0.45, "dano": 30.0, "nombre": "Torbellino"},
	"salto": {"aviso": 1.15, "dura": 0.35, "dano": 34.0, "nombre": "Aplastamiento"},
	"embestida": {"aviso": 0.85, "dura": 0.55, "dano": 28.0, "nombre": "Embestida"},
	"lluvia": {"aviso": 1.3, "dura": 0.3, "dano": 26.0, "nombre": "Lluvia de ceniza"},
	"ola": {"aviso": 1.0, "dura": 0.9, "dano": 26.0, "nombre": "Ola de ceniza"},
	"mazazos": {"aviso": 0.9, "dura": 1.1, "dano": 30.0, "nombre": "Tres mazazos"},
}
## Dónde cae la lluvia respecto al jugador (solo por debajo de media vida).
const RAIN := [Vector3.ZERO, Vector3(4.8, 0, 1.8), Vector3(-4.0, 0, 4.0), Vector3(-1.8, 0, -4.8)]
const WAVE_REACH := 11.0
const ANIMS := {"barrido": "2H_Melee_Attack_Spinning", "salto": "Jump_Full_Long", "embestida": "2H_Melee_Attack_Stab",
	"lluvia": "Spellcast_Raise", "ola": "2H_Melee_Attack_Spin", "mazazos": "2H_Melee_Attack_Chop"}

var spot := Vector3.ZERO
var charge := Vector3.ZERO
var mark: MeshInstance3D
var called_help := false
var rain_turn := 0.0
var steps := 0  # mazazos ya dados
var wave: MeshInstance3D
var wave_hit := {}
var reading := {"arma": "", "esquivador": false, "muralla": false, "lejos": false}  # lo que lee de ti ahora
var read_t := 9.0
var seen := Habits.empty()  # lo que has hecho desde la última lectura
var far_time := 0.0


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics, campaign)
	special_cd = 4.0


## Lo que sabe la fortaleza, más lo que él va viendo durante la pelea.
func lore() -> Dictionary:
	var known: Dictionary = super().duplicate()
	if reading["arma"] != "":
		known["arma"] = reading["arma"]
		known["k"] = 1.0
	for key in ["esquivador", "muralla"]:
		if reading[key]:
			known[key] = true
			known["k"] = 1.0
	return known


## Cada pocos segundos repasa lo que has hecho y se adapta. Cambiar de arma lo descoloca.
func _study(delta: float) -> void:
	var t = target_fighter()
	if t and global_position.distance_to(t.global_position) > 6.5:
		far_time += delta
	read_t -= delta
	if read_t > 0.0:
		return
	read_t = 8.0
	var hits := 0.0
	var best := ""
	for id in seen["armas"]:
		hits += seen["armas"][id]
		if best == "" or seen["armas"][id] > seen["armas"][best]:
			best = id
	var now := {"arma": best if hits >= 4.0 and seen["armas"][best] >= hits * 0.75 else "",
		"esquivador": seen["esquiva"] >= 4.0, "muralla": seen["bloqueo"] >= 3.0, "lejos": far_time > 4.0}
	seen = Habits.empty()
	far_time = 0.0
	var line := ""
	if now["arma"] != "" and now["arma"] != reading["arma"]:
		line = "Ya conozco tu %s." % Weapons.DATA[now["arma"]]["nombre"].to_lower()
	elif now["esquivador"] and not reading["esquivador"]:
		line = "Siempre ruedas antes de tiempo..."
	elif now["muralla"] and not reading["muralla"]:
		line = "Escóndete detrás de tu escudo. Ya verás."
	elif now["lejos"] and not reading["lejos"]:
		line = "¿Crees que lejos estás a salvo?"
	if now != reading:
		reading = now
		world.on_boss_reads(self, line)


func _unflinching(amount: float) -> bool:
	return amount < 60.0 * Levels.hp(stage)


func enraged() -> bool:
	return hp < max_hp * 0.5


## En los niveles altos tiene un último arranque.
func desperate() -> bool:
	return stage >= Levels.FINAL and hp < max_hp * 0.25


func interrupt() -> void:
	if special != "":
		_end_special()


func stun(time: float) -> void:
	if special == "":
		super(time * 0.55)


func think(delta: float) -> void:
	super(delta)
	if not awake or fleeing or dueling():
		return
	_study(delta)
	if state != "libre":
		return
	if enraged() and not called_help:
		called_help = true
		world.summon_help(self)
	if special_cd <= 0.0 and target_fighter() and target_fighter().is_alive():
		_begin(_choose())


func _choose() -> String:
	var known: Array = Levels.boss_attacks(stage)
	var dist := global_position.distance_to(target_fighter().global_position)
	if enraged() and "lluvia" in known and rng.randf() < (0.45 if desperate() else 0.25):
		return "lluvia"
	if dist > (4.5 if reading["lejos"] else 7.0):
		var far: Array = ["salto", "embestida", "ola"].filter(func(id): return id in known)
		return far[rng.randi_range(0, far.size() - 1)]
	var favorite: String = {"temerario": "embestida", "cauto": "barrido", "rencoroso": "salto",
		"cobarde": "barrido", "astuto": "salto", "orgulloso": "embestida"}[data["personalidad"]]
	if favorite in known and rng.randf() < 0.35:
		return favorite
	var pool: Array = known.filter(func(id): return id != "lluvia" or enraged())
	return pool[rng.randi_range(0, pool.size() - 1)]


func warning_time(id: String) -> float:
	return float(ATTACKS[id]["aviso"]) * Levels.boss_warning(stage) * (0.82 if enraged() else 1.0)


func rain_points(at: Vector3, turn: float) -> Array:
	return RAIN.map(func(offset): return at + offset.rotated(Vector3.UP, turn))


func slam_points(at: Vector3, turn: float) -> Array:
	var dir := Vector3.FORWARD.rotated(Vector3.UP, turn)
	return [at, at + dir * 3.4, at + dir * 6.8]


func _begin(id: String) -> void:
	start_special(id)
	steps = 0
	wave_hit = {}
	spot = target_fighter().global_position
	charge = (spot - global_position).normalized()
	face(charge)
	world.on_boss_attack(self, ATTACKS[id]["nombre"])
	var at := global_position
	var turn := rotation.y
	if id == "salto":
		at = spot
	elif id == "embestida":
		at = global_position + charge * 5.5
	elif id == "mazazos":
		at = global_position + charge * 2.6
	elif id == "lluvia":
		at = spot
		turn = rng.randf() * TAU
		rain_turn = turn
	spot = at if id == "mazazos" else spot
	make_mark(id, at, turn)
	world.relay("marca", [id, at, turn])


func _disc(radius: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var drop := CylinderMesh.new()
	drop.top_radius = radius
	drop.bottom_radius = radius
	drop.height = 0.05
	var child := MeshInstance3D.new()
	child.mesh = drop
	child.material_override = mat
	child.position = at
	return child


## La marca roja del suelo que avisa dónde caerá el golpe.
func make_mark(id: String, at: Vector3, turn: float) -> void:
	clear_mark()
	var mat := Body.material(Color(1.0, 0.2, 0.05, 0.4), 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark = MeshInstance3D.new()
	match id:
		"lluvia":
			for point in rain_points(Vector3.ZERO, turn):
				mark.add_child(_disc(2.2, point, mat))
		"mazazos":
			for point in slam_points(Vector3.ZERO, turn):
				mark.add_child(_disc(2.0, point, mat))
		"embestida":
			var plane := BoxMesh.new()
			plane.size = Vector3(2.2, 0.05, 11.0)
			mark.mesh = plane
		"ola":  # un anillo alrededor: la ola sale desde aquí
			var ring := TorusMesh.new()
			ring.inner_radius = 2.0
			ring.outer_radius = 2.6
			mark.mesh = ring
		_:
			mark.add_child(_disc(4.6 if id == "barrido" else 3.2, Vector3.ZERO, mat))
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
	var t := state_t - warning_time(special)
	if t < 0.0:
		return Vector3.ZERO
	var move := Vector3.ZERO
	match special:
		"lluvia":
			if not special_done:
				special_done = true
				for point in rain_points(spot, rain_turn):
					_blast(point, 2.2, info["dano"], true)
		"mazazos":
			var points := slam_points(spot, atan2(-charge.x, -charge.z))
			while steps < points.size() and t >= steps * 0.42:
				_blast(points[steps], 2.0, info["dano"], true)
				steps += 1
		"ola":
			# El anillo crece: se atraviesa esquivando hacia él.
			var radius := 2.3 + (WAVE_REACH - 2.3) * clampf(t / float(info["dura"]), 0.0, 1.0)
			for p in world.players:
				var flat: Vector3 = p.global_position - global_position
				flat.y = 0
				if not wave_hit.has(p) and p.is_alive() and absf(flat.length() - radius) < 0.6 \
						and not (p.state == "esquiva" and p.state_t < 0.32):
					wave_hit[p] = true
					_hurt(p, info["dano"], true)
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
	if mark and t > 0.15 and special != "mazazos":
		clear_mark()
		world.relay("sin_marca", [])
	return move


func _amount(base: float) -> float:
	return base * (1.0 + 0.05 * int(data["nivel"])) * float(tactics["dano"]) * world.damage_factor * Levels.damage(stage) * Levels.boss_strength(stage)


func _hurt(p, base: float, unblockable: bool) -> void:
	var dealt := _amount(base)
	var result: String = p.take_hit(self, dealt, {"sin_bloqueo": unblockable, "rompe_guardia": true, "empuje": 9.0, "imparable": true})
	hit_landed.emit(self, p, result, dealt)


func _blast(at: Vector3, radius: float, base: float, unblockable: bool) -> void:
	world.shockwave(at, radius)
	smite(at, radius, _amount(base), 9.0, unblockable)


func _end_special() -> void:
	if mark:
		clear_mark()
		world.relay("sin_marca", [])
	var wait := rng.randf_range(3.0, 5.0) if enraged() else rng.randf_range(5.0, 7.5)
	end_special(wait * Levels.boss_pause(stage) * (0.7 if desperate() else 1.0))


func die(killer) -> void:
	if special != "" and not puppet:
		_end_special()
	super(killer)


func _animate(delta: float) -> void:
	if wave:
		wave.visible = false
	super(delta)


func _special_animation() -> void:
	if special == "" or not ATTACKS.has(special):
		return
	var warn := warning_time(special)
	if state_t < warn * 0.8:
		model.play("Cheer" if special != "salto" else "2H_Melee_Idle", 1.0)
	else:
		model.play(ANIMS[special], 1.0)
	model.overlay(flash_t > 0.0, state_t < warn)
	if special == "ola" and state_t >= warn:
		_show_wave((state_t - warn) / float(ATTACKS["ola"]["dura"]))


## El anillo se dibuja a partir del reloj del ataque: igual en los dos PC.
func _show_wave(k: float) -> void:
	if not wave:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.93
		mesh.outer_radius = 1.0
		wave = MeshInstance3D.new()
		wave.mesh = mesh
		wave.material_override = Body.material(Color(1.0, 0.45, 0.1), 2.5)
		wave.top_level = true
		add_child(wave)
	wave.visible = k < 1.0
	var radius := 2.3 + (WAVE_REACH - 2.3) * clampf(k, 0.0, 1.0)
	wave.global_position = Vector3(global_position.x, 0.3, global_position.z)
	wave.scale = Vector3(radius, 4.0, radius)
