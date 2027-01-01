## El comandante: además de su arma tiene ataques propios que avisan en el suelo.
## Cuantos más niveles, más ataques conoce y menos avisa; cuantos más jugadores, más bravo.
extends "res://src/actors/enemy.gd"

const Habits = preload("res://src/core/habits.gd")
const Forms = preload("res://src/actors/boss_forms.gd")
const Costumes = preload("res://src/actors/boss_costumes.gd")
const MORPH_TIME := 2.2

## radio/dano en el momento del golpe; todos se evitan esquivando o saliendo de la marca.
const ATTACKS := {
	"barrido": {"aviso": 1.05, "dura": 0.45, "dano": 30.0, "nombre": "Torbellino"},
	"salto": {"aviso": 1.15, "dura": 0.35, "dano": 34.0, "nombre": "Aplastamiento"},
	"embestida": {"aviso": 0.85, "dura": 0.55, "dano": 28.0, "nombre": "Embestida"},
	"lluvia": {"aviso": 1.3, "dura": 0.3, "dano": 26.0, "nombre": "Lluvia de ceniza"},
	"ola": {"aviso": 1.0, "dura": 0.9, "dano": 26.0, "nombre": "Ola de ceniza"},
	"mazazos": {"aviso": 0.9, "dura": 1.1, "dano": 30.0, "nombre": "Tres mazazos"},
	"cruz": {"aviso": 1.15, "dura": 0.3, "dano": 30.0, "nombre": "Cruz de fuego"},
	"tormenta": {"aviso": 0.9, "dura": 2.2, "dano": 22.0, "nombre": "Tormenta de ceniza"},
	"vortice": {"aviso": 0.8, "dura": 1.35, "dano": 36.0, "nombre": "Vórtice"},
	"marca": {"aviso": 2.0, "dura": 0.45, "dano": 38.0, "nombre": "Marca de ceniza"},
	"caida": {"aviso": 1.1, "dura": 1.0, "dano": 40.0, "nombre": "Caída del cielo"},
	"cerco": {"aviso": 1.45, "dura": 0.4, "dano": 34.0, "nombre": "Cerco de ceniza"},
	"triple": {"aviso": 0.8, "dura": 2.4, "dano": 28.0, "nombre": "Tres embestidas"},
}
## Los grandes: solo el comandante, desde el nivel 2 y por debajo de media vida.
const GRAND := ["cerco", "caida", "triple"]
const GRAND_EVERY := 18.0
const FALL_RADIUS := 4.5
const FALL_HEIGHT := 7.0
const RING_IN := 3.5  # pegado a él estás a salvo
const RING_OUT := 11.0
const CHARGE_CYCLE := 0.8
const CHARGE_AIM := 0.45
## Los lugartenientes: dos ataques, sin transformarse ni leerte.
const MINOR_ATTACKS := ["barrido", "salto", "embestida", "mazazos"]
const MINOR_SKIN := 7  # visten el cuerpo de un comandante que aún no toca
## Dónde cae la lluvia respecto al jugador (solo por debajo de media vida).
const RAIN := [Vector3.ZERO, Vector3(4.8, 0, 1.8), Vector3(-4.0, 0, 4.0), Vector3(-1.8, 0, -4.8)]
const WAVE_REACH := 11.0
const ANIMS := {"barrido": "2H_Melee_Attack_Spinning", "salto": "Jump_Full_Long", "embestida": "2H_Melee_Attack_Stab",
	"lluvia": "Spellcast_Raise", "ola": "2H_Melee_Attack_Spin", "mazazos": "2H_Melee_Attack_Chop",
	"cruz": "2H_Melee_Attack_Chop", "tormenta": "Spellcast_Long", "vortice": "2H_Melee_Attack_Spinning",
	"marca": "Spellcast_Shoot", "caida": "Jump_Full_Long", "cerco": "Spellcast_Raise", "triple": "2H_Melee_Attack_Stab"}
const CROSS_WIDTH := 2.4
const CROSS_REACH := 10.0
const CROSS_GAP := 0.85  # entre la cruz y el aspa
const CROSS_DOUBLE := 18  # desde este nivel, después de la cruz viene el aspa
const STORM_EVERY := 0.18
const STORM_RADIUS := 2.1
const PULL_TIME := 1.2
const PULL_SPEED := 4.5
const VORTEX_RADIUS := 4.0
const MARK_LOCK := 0.4  # la marca se queda quieta un instante antes de estallar
const MARK_RADIUS := 3.5
## Estos ataques quitan su marca cuando les toca, no al primer golpe.
const KEEPS_MARK := ["mazazos", "cruz", "vortice", "marca", "caida", "triple"]

var spot := Vector3.ZERO
var charge := Vector3.ZERO
var mark: MeshInstance3D
var called_help := false
var rain_turn := 0.0
var steps := 0  # mazazos (o golpes del ataque en curso) ya dados
var wave: MeshInstance3D
var wave_hit := {}
var cross_turn := 0.0
var marked  # el jugador al que sigue la marca
var phase := 1
var trait_t := 0.0
var calm_t := 0.0
var hurt_hp := 0.0
var opened := 0.0
var base_armor := 1.0
var base_pace := 1.0
var blink_hp := 0.0
var snared := 0.0
var clock := 0
var morph_t := 0.0  # transformándose: ni pega ni se le puede tocar
var sig_t := 0.0  # para el ataque propio de su forma
var sig_turn := 0
var orbit: Node3D  # lo que gira a su alrededor ya transformado
var follow_slot := -1  # puesto del jugador al que sigue la marca dibujada (-1: quieta)
var last_attack := ""
var minor := false  # lugarteniente: un jefe menor a mitad de la fortaleza
var grand_cd := 4.0
var grand_turn := 0
## Lo que lee de ti ahora.
var reading := {"arma": "", "esquivador": false, "muralla": false, "lejos": false, "pesado": false, "bebedor": false,
	"habilidad": ""}
var read_t := 9.0
var seen := Habits.empty()  # lo que has hecho desde la última lectura
var total := Habits.empty()  # lo que has hecho en toda la pelea
var far_time := 0.0
var punish_cd := 0.0  # para no castigar cada trago
var seen_strong := {}  # golpes fuertes ya juzgados, por jugador
var told := {}  # frases que ya ha dicho


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	minor = enemy_data.get("subjefe", false)
	var kit: Dictionary = Forms.of(campaign + (MINOR_SKIN if minor else 0))
	enemy_data["arma"] = kit["arma"]
	super(enemy_data, enemy_tactics, campaign)
	if minor:
		kit = {"paso": 1.0, "manas": [], "vida": 3.0}
	max_hp *= float(kit["vida"])
	hp = max_hp
	base_speed *= float(kit["paso"])
	if "esquivo" in kit["manas"]:
		tactics = tactics.duplicate()
		tactics["esquiva"] = float(tactics["esquiva"]) + 0.3
	if "coraza" in kit["manas"]:
		armor *= 0.75
		sturdy = true
	base_armor = armor
	base_pace = base_speed
	blink_hp = max_hp
	hit_landed.connect(func(_a, _v, result, _amount):
		if "vampiro" in kit["manas"] and result in ["golpe", "roto"]:
			hp = minf(max_hp, hp + max_hp * 0.02))
	special_cd = 4.0


## Cada jefe tiene su cuerpo, su color y sus piezas, y su título bajo el nombre.
func _costume(look: Dictionary) -> void:
	look["cuerpo"] = Costumes.LOOKS[form()][0]
	look["tinte"] = Costumes.LOOKS[form()][1]
	look["sin_corona"] = true


func dress() -> void:
	super()
	Costumes.dress(model, form())
	var info: Dictionary = Forms.FORMS[form()]
	model.scale *= 1.12 if minor else 1.0 + (float(info["tamano"]) - 1.0) * 0.5
	for tag in tags:
		if tag is Label3D:
			tag.text += "\n" + ("Lugarteniente" if minor else str(info["titulo"]))
			tag.position.y = 4.9


## Lo que sabe la fortaleza, más lo que él va viendo durante la pelea.
func lore() -> Dictionary:
	var known: Dictionary = super().duplicate()
	# El invitado recibe solo parte de la lectura: lo que falte se da por no sabido.
	if reading.get("arma", "") != "":
		known["arma"] = reading["arma"]
		known["k"] = 1.0
	if reading.get("habilidad", "") != "":
		known["habilidad"] = reading["habilidad"]
		known["k"] = 1.0
	for key in ["esquivador", "muralla", "pesado", "bebedor"]:
		if reading.get(key, false):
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
	_remember(seen)
	var style := Habits.traits(total)
	var now := {"arma": best if hits >= 4.0 and seen["armas"][best] >= hits * 0.75 else "",
		"esquivador": seen["esquiva"] >= 4.0, "muralla": seen["bloqueo"] >= 3.0, "lejos": far_time > 4.0,
		"pesado": style["pesado"], "bebedor": style["bebedor"], "habilidad": style["habilidad"]}
	seen = Habits.empty()
	far_time = 0.0
	var line := ""
	if now["arma"] != "" and now["arma"] != reading.get("arma", ""):
		line = "Ya conozco tu %s." % Weapons.DATA[now["arma"]]["nombre"].to_lower()
	elif now["bebedor"] and not reading.get("bebedor", false):
		line = "Bebes cuando te aprieto. No te dejaré."
	elif now["pesado"] and not reading.get("pesado", false):
		line = "Tus golpes grandes se ven venir desde la puerta."
	elif now["habilidad"] != "" and now["habilidad"] != reading.get("habilidad", ""):
		line = "Otra vez %s... Ya me la sé." % Habits.Abilities.DATA[now["habilidad"]]["nombre"]
	elif now["esquivador"] and not reading.get("esquivador", false):
		line = "Siempre ruedas antes de tiempo..."
	elif now["muralla"] and not reading.get("muralla", false):
		line = "Escóndete detrás de tu escudo. Ya verás."
	elif now["lejos"] and not reading.get("lejos", false):
		line = "¿Crees que lejos estás a salvo?"
	if now != reading:
		reading = now
		world.on_boss_reads(self, line)


func _remember(part: Dictionary) -> void:
	for key in Habits.COUNTS:
		total[key] += part[key]
	for group in ["armas", "habilidades"]:
		for id in part[group]:
			total[group][id] = float(total[group].get(id, 0.0)) + part[group][id]


func form() -> int:
	return Forms.index(stage + (MINOR_SKIN if minor else 0))


func title() -> String:
	return "LUGARTENIENTE" if minor else super()


func grand_attacks() -> Array:
	if minor or stage < 2:
		return []
	var out: Array = [GRAND[form() % GRAND.size()]]
	if stage >= 10:
		out.append(GRAND[(form() + 1) % GRAND.size()])
	return out


func untouchable() -> bool:
	return morph_t > 0.0 or super()


func _transform() -> void:
	phase = 2
	morph_t = MORPH_TIME
	sig_t = 1.2
	wish = Vector3.ZERO
	var info: Dictionary = Forms.FORMS[form()]
	base_speed *= float(info["velocidad"])
	damage_mult *= 1.08
	# La onda los aparta: tienen un respiro para ver en qué se ha convertido.
	for p in world.players:
		var away: Vector3 = p.global_position - global_position
		away.y = 0
		if p.is_alive() and away.length() < 7.0:
			p.knock = away.normalized() * 9.0
	world.shockwave(global_position, 6.0)
	world.sound("golpazo")
	world.hud.banner("%s, %s" % [display_name.to_upper(), str(info["titulo"]).to_upper()], info["color"])
	world.hud.message(info["aviso"])
	if info["planta"]:
		world.hud.message("JEFE DE PLANTA: manda en este piso y usa toda la sala.")
	world.relay("fase", [form()])
	show_phase(form())


## Lo que se ve al transformarse (también en los PC de los invitados).
func show_phase(shape: int) -> void:
	if orbit or shape < 0 or shape >= Forms.FORMS.size():
		return
	phase = 2
	var info: Dictionary = Forms.FORMS[shape]
	var color: Color = info["color"]
	var grow: Tween = model.create_tween()
	grow.tween_property(model, "scale", model.scale * float(info["tamano"]), MORPH_TIME * 0.8) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	orbit = Node3D.new()
	add_child(orbit)
	var glow := Body.material(color, 2.2)
	for i in 6:
		var turn := TAU * i / 6.0
		var shard := Body.box(orbit, Vector3(0.16, 0.5, 0.16), Vector3(cos(turn) * 1.35, 1.0 + 0.5 * (i % 2), sin(turn) * 1.35), glow)
		shard.rotation.z = 0.5
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 7.0
	light.position.y = 1.8
	orbit.add_child(light)
	for i in 3:
		world.sparks(global_position + Vector3(0, 0.5 + i, 0), color, 40, 7.0)
	play_morph()


func play_morph() -> void:
	model.play("Cheer", 0.8)


func _signature(delta: float) -> void:
	sig_t -= delta
	if sig_t > 0.0 or state != "libre":
		return
	sig_t = (7.0 if phase == 2 else 11.0) * float(Forms.of(stage)["calma"]) * Levels.boss_pause(stage, world.players.size())
	Forms.signature(self, form(), sig_turn)  # solo el suyo: ningún jefe copia a otro
	# Un jefe de planta, herido a fondo, lo encadena dos veces seguidas.
	if Forms.of(stage)["planta"] and hp < max_hp * 0.35:
		get_tree().create_timer(1.6, false).timeout.connect(func():
			if is_alive() and not world.over:
				Forms.signature(self, form(), sig_turn + 1))
	sig_turn += 1
	cooldown = maxf(cooldown, 0.9)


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
	# Mientras se transforma no hace nada, ni siquiera lo que haría su cabeza de soldado.
	if morph_t > 0.0:
		morph_t -= delta
		wish = Vector3.ZERO
		return
	if not brain_off and awake and not fleeing and not dueling():
		_sidestep()
	super(delta)
	if brain_off or not awake or fleeing or dueling():
		return
	if not minor and phase == 1 and state == "libre" and hp <= max_hp * 0.5:
		_transform()
		return
	if not minor:
		if phase == 2 or stage >= 2:  # su ataque propio; transformado lo usa más seguido
			_signature(delta)
		_trait(delta)
	grand_cd -= delta
	# Contra varios no se toma respiros.
	cooldown -= delta * 0.25 * (world.players.size() - 1)
	punish_cd -= delta
	if not minor:
		_study(delta)
	if state != "libre":
		return
	if not minor and enraged() and not called_help:
		called_help = true
		world.summon_help(self)
	if _punish_drink():
		return
	if special_cd <= 0.0 and target_fighter() and target_fighter().is_alive():
		_begin(_choose())


## Las mañas de este comandante; varias usan el mapa.
func _trait(delta: float) -> void:
	trait_t -= delta
	var manas: Array = Forms.of(stage)["manas"]
	var step := trait_t <= 0.0
	if step:
		trait_t = 1.0
		clock += 1
	opened = opened - delta if special == "" else 1.6
	var guard := base_armor
	if "coraza" in manas and opened > 0.0:
		guard = 1.0  # tras atacar queda al descubierto
	if "brasero" in manas:  # solo le entra el elemento que teme la zona
		var feared: String = Levels.theme(stage)["teme"]
		var lit: bool = feared == "" or world.players.any(func(p): return p.is_alive() and p.element == feared)
		guard *= 1.1 if lit else 0.5
	if "columnas" in manas:  # su coraza cede junto a una columna
		var near := false
		for i in world.arena.pillar_positions.size():
			if not world.arena.pillar_broken[i] and global_position.distance_to(world.arena.pillar_positions[i]) < 3.4:
				near = true
		guard *= 1.15 if near else 0.55
	if "trampa" in manas and snared > 0.0:
		snared -= delta
		guard = 1.4
	armor = guard
	if "estela" in manas and step and wish.length() > 0.2:
		world.patch(global_position, 1.3, 3.5, _amount(5.0), "fuego", 0 if team == 0 else 1)
	if "escarcha" in manas:
		for p in world.players:
			if p.is_alive() and global_position.distance_to(p.global_position) < 3.6:
				p.slow_t = maxf(p.slow_t, 0.35)
	if "escudo" in manas and step and clock % 14 == 1:
		shield = max_hp * 0.07
		shield_t = 12.0
	if "regen" in manas:
		if hp < hurt_hp:
			calm_t = 0.0
		calm_t += delta
		if calm_t > 3.0 and hp < max_hp:
			hp = minf(max_hp, hp + max_hp * 0.012 * delta)
		hurt_hp = hp
	if "furia" in manas:
		base_speed = base_pace * (1.0 + 0.5 * (1.0 - hp / max_hp))
	if "escolta" in manas and step and clock % 22 == 0 and clock <= 66:
		world.summon_help(self)
	if "parpadeo" in manas and state == "libre" and blink_hp - hp > max_hp * 0.12:
		blink_hp = hp
		var t = target_fighter()
		if t:
			world.sparks(global_position + Vector3(0, 0.8, 0), Forms.of(stage)["color"], 30, 5.0)
			global_position = world.safe_point(t.global_position, t.global_position + Vector3(7.0, 0, 0).rotated(Vector3.UP, rng.randf() * TAU))
			reset_physics_interpolation()
	if "peligro" in manas:
		world.danger_t -= delta * 1.5  # el peligro de la zona cae mucho más seguido


## Sus propias trampas (y las de la zona) le abren la coraza.
func take_hit(attacker, amount: float, opts := {}) -> String:
	if attacker == null and "trampa" in Forms.of(stage)["manas"]:
		snared = 4.0
		amount = maxf(amount, max_hp * 0.012)
	return super(attacker, amount, opts)


## Si ya ha visto tus golpes fuertes, se aparta justo cuando vas a descargarlos.
func _sidestep() -> void:
	if state != "libre" or not lore().get("pesado", false):
		return
	for p in world.players:
		var strong = p.get("move")
		if not p.is_alive() or p.state != "ataque" or not strong is Dictionary or strong.is_empty() \
				or seen_strong.get(p.net_id, -1) == p.swing_id:
			continue
		var away: Vector3 = global_position - p.global_position
		away.y = 0
		if away.length() > 5.0 or p.state_t < p.windup_time() - 0.18:
			continue
		seen_strong[p.net_id] = p.swing_id  # decide una sola vez por golpe
		if rng.randf() < 0.75 and try_dodge(away.normalized().rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))):
			if not told.has("pesado"):
				told["pesado"] = true
				world.on_boss_reads(self, "Ese golpe lo vi venir.")
		return


## Si sabe que bebes cuando apuras, se te lanza encima en cuanto sacas el frasco.
func _punish_drink() -> bool:
	if punish_cd > 0.0 or not lore().get("bebedor", false):
		return false
	for p in world.players:
		if not p.is_alive() or p.state != "especial" or p.abilities.current != "frasco":
			continue
		var dist := global_position.distance_to(p.global_position)
		if dist > 15.0 or not world.clear_line(self, p):
			continue
		punish_cd = 7.0
		var known: Array = Levels.boss_attacks(stage, world.players.size())
		_begin("embestida" if dist <= 8.0 and "embestida" in known else known[0], p)
		world.on_boss_reads(self, "¡No bebas delante de mí!")
		return true
	return false


func _choose() -> String:
	if minor:
		var own: Array = data.get("ataques", MINOR_ATTACKS)
		return own[rng.randi_range(0, own.size() - 1)]
	if enraged() and grand_cd <= 0.0 and not grand_attacks().is_empty():
		var big: Array = grand_attacks()
		grand_cd = GRAND_EVERY
		grand_turn += 1
		return big[(grand_turn - 1) % big.size()]
	var known: Array = Levels.boss_attacks(stage, world.players.size())
	var kit: Array = known.duplicate()
	if world.players.filter(func(p): return p.is_alive()).size() < 2:
		known.erase("marca")
	var dist := global_position.distance_to(target_fighter().global_position)
	if enraged() and "lluvia" in known and rng.randf() < (0.45 if desperate() else 0.25):
		return "lluvia"
	if known.size() > 2:
		known.erase(last_attack)  # que no se repita
	if dist > (4.5 if reading.get("lejos", false) else 7.0):
		var far: Array = ["salto", "embestida", "ola", "vortice", "tormenta"].filter(func(id): return id in known)
		if not far.is_empty():
			return far[rng.randi_range(0, far.size() - 1)]
	var favorite: String = {"temerario": "embestida", "cauto": "barrido", "rencoroso": "salto",
		"cobarde": "barrido", "astuto": "salto", "orgulloso": "embestida", "fanatico": "embestida",
		"sadico": "mazazos", "paciente": "ola"}.get(data["personalidad"], "barrido")
	if favorite in known and rng.randf() < 0.35:
		return favorite
	return known[rng.randi_range(0, known.size() - 1)] if not known.is_empty() else kit[0]


func warning_time(id: String) -> float:
	var arena = world.get("arena") if world else null  # lo aprendido en la sala alarga el aviso
	var learned: float = arena.warning_multiplier(id) if arena else 1.0
	if id == "marca":  # es lo que tienen para separarse: no se acorta
		return float(ATTACKS[id]["aviso"]) * learned
	return float(ATTACKS[id]["aviso"]) * Levels.boss_warning(stage) * (0.82 if enraged() else 1.0) * learned


func _double_cross() -> bool:
	return stage >= CROSS_DOUBLE


func _duration(id: String) -> float:
	var extra := CROSS_GAP if id == "cruz" and _double_cross() else 0.0
	return float(ATTACKS[id]["dura"]) + extra


func rain_points(at: Vector3, turn: float) -> Array:
	return RAIN.map(func(offset): return at + offset.rotated(Vector3.UP, turn))


func slam_points(at: Vector3, turn: float) -> Array:
	var dir := Vector3.FORWARD.rotated(Vector3.UP, turn)
	return [at, at + dir * 3.4, at + dir * 6.8]


## `who`: a quién va dirigido (por defecto, su objetivo).
func _begin(id: String, who = null) -> void:
	var victim = who if who else target_fighter()
	if id == "marca":
		var alive: Array = world.players.filter(func(p): return p.is_alive())
		victim = alive[rng.randi_range(0, alive.size() - 1)] if not alive.is_empty() else victim
		marked = victim
	last_attack = id
	start_special(id)
	steps = 0
	wave_hit = {}
	spot = victim.global_position
	charge = (spot - global_position).normalized()
	face(charge)
	world.on_boss_attack(self, ATTACKS[id]["nombre"])
	var at := global_position
	var turn := rotation.y
	if id in ["salto", "caida"]:
		at = spot
	elif id in ["embestida", "triple"]:
		at = global_position + charge * 5.5
	elif id == "mazazos":
		at = global_position + charge * 2.6
	elif id == "lluvia":
		at = spot
		turn = rng.randf() * TAU
		rain_turn = turn
	elif id == "cruz":
		cross_turn = turn
	elif id == "marca":
		at = spot
		turn = float(int(str(victim.net_id).trim_prefix("p")))  # viaja como giro: a quién sigue
		world.tell(victim, "¡La marca te sigue! Aléjate de los tuyos.")
	spot = at if id == "mazazos" else spot
	make_mark(id, at, turn)
	world.relay("marca", [id, at, turn, net_id])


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


## La marca roja del suelo que avisa dónde caerá el golpe. En "marca", `turn` es el puesto
## del jugador al que sigue (negativo: ya se ha quedado quieta).
func make_mark(id: String, at: Vector3, turn: float) -> void:
	clear_mark()
	var color := Color(0.75, 0.15, 1.0, 0.45) if id == "marca" else Color(1.0, 0.2, 0.05, 0.4)
	var mat := Body.material(color, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark = MeshInstance3D.new()
	match id:
		"lluvia":
			for point in rain_points(Vector3.ZERO, turn):
				mark.add_child(_disc(2.2, point, mat))
		"mazazos":
			for point in slam_points(Vector3.ZERO, turn):
				mark.add_child(_disc(2.0, point, mat))
		"embestida", "triple":
			var plane := BoxMesh.new()
			plane.size = Vector3(2.2, 0.05, 11.0)
			mark.mesh = plane
		"cruz":
			for angle in [0.0, PI * 0.5]:
				var strip := BoxMesh.new()
				strip.size = Vector3(CROSS_WIDTH, 0.05, CROSS_REACH * 2.0)
				var arm := MeshInstance3D.new()
				arm.mesh = strip
				arm.material_override = mat
				arm.rotation.y = angle
				mark.add_child(arm)
		"ola", "tormenta":  # un anillo alrededor: sale desde él
			var ring := TorusMesh.new()
			ring.inner_radius = 2.0
			ring.outer_radius = 2.6
			mark.mesh = ring
		"vortice":
			mark.add_child(_disc(VORTEX_RADIUS, Vector3.ZERO, mat))
		"caida":
			mark.add_child(_disc(FALL_RADIUS, Vector3.ZERO, mat))
		"cerco":  # la corona entera: solo se libra quien se pega a él o sale del todo
			var crown := TorusMesh.new()
			crown.inner_radius = RING_IN
			crown.outer_radius = RING_OUT
			crown.rings = 64
			var flat := MeshInstance3D.new()
			flat.mesh = crown
			flat.material_override = mat
			flat.scale.y = 0.01
			mark.add_child(flat)
		"marca":
			mark.add_child(_disc(MARK_RADIUS, Vector3.ZERO, mat))
		_:
			mark.add_child(_disc(4.6 if id == "barrido" else 3.2, Vector3.ZERO, mat))
	mark.material_override = mat
	mark.top_level = true
	add_child(mark)
	mark.global_position = Vector3(at.x, 0.12, at.z)
	if id in ["embestida", "cruz", "triple"]:
		mark.rotation.y = turn
	if id == "marca" and turn >= 0.0:
		follow_slot = int(turn)


func clear_mark() -> void:
	follow_slot = -1
	if mark:
		mark.queue_free()
		mark = null


## Quita la marca aquí y en los otros PC.
func _drop_mark() -> void:
	if mark:
		clear_mark()
		world.relay("sin_marca", [net_id])


func _special(delta: float) -> Vector3:
	var info: Dictionary = ATTACKS[special]
	var t := state_t - warning_time(special)
	if t < 0.0:
		return Vector3.ZERO
	var step := Vector3.ZERO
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
				step = to / maxf(float(info["dura"]) - t, delta)
				model.position.y = sin(PI * t / float(info["dura"])) * 3.0
			elif not special_done:
				special_done = true
				model.position.y = 0.0
				_blast(global_position, 3.2, info["dano"], true)
		"embestida":
			step = charge * 18.0
			if not special_done and global_position.distance_to(world.nearest_player(global_position).global_position) < 1.8:
				special_done = true
				_blast(global_position, 1.9, info["dano"], false)
		"cruz":
			_cross(t, info["dano"])
		"tormenta":
			_storm(t, info["dano"])
		"vortice":
			_vortex(t, info["dano"])
		"marca":
			_seek(t, info["dano"])
		"caida":
			var over := spot - global_position
			over.y = 0
			if t < float(info["dura"]):
				step = over / maxf(float(info["dura"]) - t, delta)
			elif not special_done:
				special_done = true
				_blast(global_position, FALL_RADIUS, info["dano"], true)
				_drop_mark()
		"cerco":
			if not special_done:
				special_done = true
				_ring_hit(info["dano"])
		"triple":
			step = _charges(t, info["dano"])
	if special == "":  # algo lo cortó al golpear
		return Vector3.ZERO
	var duration := _duration(special)
	if t >= duration + 0.5:
		_end_special()
		return Vector3.ZERO
	if t >= duration and special in ["embestida", "triple"]:
		step = Vector3.ZERO
	if mark and t > 0.15 and not special in KEEPS_MARK:
		_drop_mark()
	return step


func _ring_hit(damage: float) -> void:
	for p in world.players:
		var flat: Vector3 = p.global_position - global_position
		flat.y = 0
		if p.is_alive() and flat.length() > RING_IN and flat.length() < RING_OUT:
			_hurt(p, damage, true)
	world.shockwave(global_position, 3.0)
	for i in 14:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 14.0)
		world.sparks(global_position + dir * 7.0 + Vector3(0, 0.4, 0), Color(1.0, 0.4, 0.1), 18, 5.0)


## Tres embestidas seguidas: apunta, marca la línea y se lanza; vuelve a apuntar.
func _charges(t: float, damage: float) -> Vector3:
	var turn := int(t / CHARGE_CYCLE)
	if turn > 2:
		return Vector3.ZERO
	if steps <= turn:
		steps = turn + 1
		wave_hit = {}
		var to: Vector3 = world.nearest_player(global_position).global_position - global_position
		to.y = 0
		charge = to.normalized()
		face(charge)
		make_mark("triple", global_position + charge * 4.5, rotation.y)
		world.relay("marca", ["triple", global_position + charge * 4.5, rotation.y, net_id])
	if t - turn * CHARGE_CYCLE < CHARGE_AIM:
		return Vector3.ZERO
	_drop_mark()
	for p in world.players:
		if not wave_hit.has(p) and p.is_alive() and global_position.distance_to(p.global_position) < 1.8:
			wave_hit[p] = true
			_hurt(p, damage, false)
	return charge * 18.0


## Cuatro franjas en +; en los niveles altos, a continuación otras cuatro en x.
func _cross(t: float, damage: float) -> void:
	if steps == 0:
		steps = 1
		_cross_hit(cross_turn, damage)
		if _double_cross():
			make_mark("cruz", global_position, cross_turn + PI * 0.25)
			world.relay("marca", ["cruz", global_position, cross_turn + PI * 0.25, net_id])
		else:
			_drop_mark()
	elif steps == 1 and _double_cross() and t >= CROSS_GAP:
		steps = 2
		_cross_hit(cross_turn + PI * 0.25, damage)
		_drop_mark()


func _cross_hit(turn: float, damage: float) -> void:
	var center := global_position
	var half := CROSS_WIDTH * 0.5 + 0.3
	for p in world.players:
		var flat: Vector3 = p.global_position - center
		flat.y = 0
		var local := flat.rotated(Vector3.UP, -turn)
		if p.is_alive() and ((absf(local.x) <= half and absf(local.z) <= CROSS_REACH) \
				or (absf(local.z) <= half and absf(local.x) <= CROSS_REACH)):
			_hurt(p, damage, true)
	world.shockwave(center, 2.0)
	for i in 4:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, turn + i * PI * 0.5)
		for reach in [3.5, 7.5]:
			world.sparks(center + dir * reach + Vector3(0, 0.4, 0), Color(1.0, 0.45, 0.1), 22, 5.0)


## Una zona tras otra donde estén los jugadores: no hay que parar de moverse.
func _storm(t: float, damage: float) -> void:
	var count := 8 if enraged() or world.players.size() > 1 else 6
	while steps < count and t >= steps * STORM_EVERY:
		var alive: Array = world.players.filter(func(p): return p.is_alive())
		if alive.is_empty():
			return
		var at: Vector3 = alive[steps % alive.size()].global_position
		if steps >= alive.size():  # la primera de cada uno, a los pies; el resto, alrededor
			at += Vector3(rng.randf_range(2.0, 4.5), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		world.zone(at, STORM_RADIUS, Levels.warning(stage), _amount(damage), false, net_id)
		steps += 1


## Te arrastra hacia él y revienta: camina hacia fuera o esquiva.
func _vortex(t: float, damage: float) -> void:
	if t < PULL_TIME:
		for p in world.players:
			var to: Vector3 = global_position - p.global_position
			to.y = 0
			if p.is_alive() and to.length() > 1.4 and to.length() < 12.0 and not (p.state == "esquiva" and p.state_t < 0.32):
				p.knock = to.normalized() * PULL_SPEED
	elif not special_done:
		special_done = true
		_blast(global_position, VORTEX_RADIUS, damage, true)
		_drop_mark()


## La marca ya ha seguido lo suyo: se clava donde esté y estalla.
func _seek(t: float, damage: float) -> void:
	if steps == 0:
		steps = 1
		if is_instance_valid(marked) and marked.is_alive():
			spot = marked.global_position
		make_mark("marca", spot, -1.0)
		world.relay("marca", ["marca", spot, -1.0, net_id])
		world.sound("aviso")
	elif not special_done and t >= MARK_LOCK:
		special_done = true
		_blast(spot, MARK_RADIUS, damage, true)
		_drop_mark()


func _amount(base: float) -> float:
	return base * (1.0 + 0.05 * int(data["nivel"])) * float(tactics["dano"]) * world.damage_factor * Levels.damage(stage) * Levels.early_damage(stage) * Levels.boss_strength(stage) * (0.65 if minor else float(Forms.of(stage)["dano"]))


func _hurt(p, base: float, unblockable: bool) -> void:
	var dealt := _amount(base)
	var result: String = p.take_hit(self, dealt, {"sin_bloqueo": unblockable, "rompe_guardia": true, "empuje": 9.0, "imparable": true})
	hit_landed.emit(self, p, result, dealt)


func _blast(at: Vector3, radius: float, base: float, unblockable: bool) -> void:
	world.shockwave(at, radius)
	smite(at, radius, _amount(base), 9.0, unblockable)


func _end_special() -> void:
	_drop_mark()
	var wait := rng.randf_range(3.0, 5.0) if enraged() else rng.randf_range(5.0, 7.5)
	end_special(wait * Levels.boss_pause(stage, world.players.size()) * (0.7 if desperate() else 1.0))


func die(killer) -> void:
	if special != "" and not puppet:
		_end_special()
	super(killer)


func _animate(delta: float) -> void:
	if orbit:
		orbit.rotation.y += delta * 2.4
		orbit.visible = state != "muerto"
	if wave:
		wave.visible = false
	if model and not special in ["salto", "caida"] and model.position.y != 0.0:
		model.position.y = 0.0
	# La marca que persigue a alguien se mueve igual en todos los PC.
	if mark and follow_slot >= 0:
		for p in world.players:
			if p.net_id == "p%d" % follow_slot:
				mark.global_position = Vector3(p.global_position.x, 0.12, p.global_position.z)
	super(delta)


func _special_animation() -> void:
	if special == "" or not ATTACKS.has(special):
		return
	_animate_attack()
	if special in ["barrido", "vortice", "ola"]:
		model.rotation.y += TAU * 2.0 * clampf((state_t - warning_time(special)) / float(ATTACKS[special]["dura"]), 0.0, 1.0)


func _animate_attack() -> void:
	var warn := warning_time(special)
	var t := state_t - warn
	if state_t < warn * 0.8:
		model.play("Cheer" if special != "salto" else "2H_Melee_Idle", 1.0)
	else:
		model.play(ANIMS[special], 1.0)
	if special == "caida":  # sube hasta perderse y cae sobre la marca (igual en todos los PC)
		model.position.y = sin(PI * clampf(t / float(ATTACKS["caida"]["dura"]), 0.0, 1.0)) * FALL_HEIGHT
	var telegraph := t < 0.0
	if special == "cruz" and _double_cross():
		telegraph = t < 0.0 or (t > 0.2 and t < CROSS_GAP)
	elif special == "vortice":
		telegraph = t < PULL_TIME
	model.overlay(flash_t > 0.0, telegraph, false, _overlay_extra())
	if special == "ola" and t >= 0.0:
		_show_wave(t / float(ATTACKS["ola"]["dura"]))
	elif special == "vortice" and t >= 0.0 and t < PULL_TIME:
		# Anillos que se cierran sobre él: tira hacia dentro.
		_show_ring(lerpf(9.0, 1.2, fposmod(t * 2.0, 1.0)))


## El anillo se dibuja a partir del reloj del ataque: igual en los dos PC.
func _show_wave(k: float) -> void:
	_show_ring(2.3 + (WAVE_REACH - 2.3) * clampf(k, 0.0, 1.0))
	wave.visible = k < 1.0


func _show_ring(radius: float) -> void:
	if not wave:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.93
		mesh.outer_radius = 1.0
		wave = MeshInstance3D.new()
		wave.mesh = mesh
		wave.material_override = Body.material(Color(1.0, 0.45, 0.1), 2.5)
		wave.top_level = true
		add_child(wave)
	wave.visible = true
	wave.global_position = Vector3(global_position.x, 0.3, global_position.z)
	wave.scale = Vector3(radius, 4.0, radius)
