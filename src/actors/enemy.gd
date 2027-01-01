## Enemigo: partes (nombre, cuerpo, arma...), memoria, relaciones e inteligencia.
## Los oficios (escudero, hechicero...) están en src/actors/foes/ y cambian solo lo suyo.
extends "res://src/actors/fighter.gd"

const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const Foes = preload("res://src/core/foes.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const HealthBar = preload("res://src/actors/health_bar.gd")
const Levels = preload("res://src/core/levels.gd")
const Body = preload("res://src/actors/body.gd")
const BeastModel = preload("res://src/actors/beast_model.gd")

signal escaped(enemy)

const LOOKS := {"ballestero": "ballestero", "escudero": "escudero", "asesino": "asesino", "portabrasas": "portabrasas",
	"bruto": "verdugo", "hechicero": "hechicero", "chaman": "chaman", "nigromante": "nigromante", "caballero": "oscuro",
	"lancero": "lancero", "bombardero": "bombardero", "furioso": "furioso", "saqueador": "saqueador",
	"abanderado": "abanderado", "gargola": "gargola", "carcelero": "carcelero", "arquero": "arquero",
	"custodio": "custodio", "segador": "segador", "criomante": "criomante", "desangrador": "desangrador",
	"coloso": "coloso", "espectro": "espectro", "alimana": "alimana",
	"duelista": "duelista", "zapador": "zapador", "brincador": "brincador", "artillero": "artillero", "magnetista": "magnetista", "lanzallamas": "lanzallamas", "trampero": "trampero", "vengador": "vengador", "centinela": "centinela", "eco": "eco"}
const TINTS := {"hechicero": Color(0.55, 0.6, 1.0), "chaman": Color(0.55, 0.95, 0.65), "nigromante": Color(0.6, 0.38, 0.85),
	"caballero": Color(0.24, 0.2, 0.3), "gargola": Color(0.5, 0.52, 0.55), "espectro": Color(0.6, 0.75, 1.0),
	"criomante": Color(0.6, 0.85, 1.0), "desangrador": Color(0.55, 0.08, 0.14), "segador": Color(0.16, 0.14, 0.18),
	"alimana": Color(0.5, 0.42, 0.3),
	"duelista": Color(0.85, 0.75, 0.5), "zapador": Color(0.6, 0.45, 0.28), "brincador": Color(0.5, 0.85, 0.35),
	"artillero": Color(0.4, 0.45, 0.35), "magnetista": Color(0.4, 0.5, 1.0), "lanzallamas": Color(1.0, 0.45, 0.2),
	"trampero": Color(0.45, 0.55, 0.4), "vengador": Color(0.75, 0.15, 0.15), "centinela": Color(0.85, 0.9, 1.0),
	"eco": Color(0.55, 0.9, 0.95)}
## Tamaño del cuerpo que choca: [radio, alto].
const SHAPES := {"rata": [0.25, 0.7], "lobo": [0.45, 1.2], "arana": [0.6, 1.1], "serpiente": [0.45, 1.0],
	"oso": [0.85, 2.0], "jabali": [0.7, 1.5], "cuervo": [0.55, 1.6], "mimico": [0.65, 1.4], "coloso": [0.9, 2.8]}
const LABEL_HEIGHT := {"rata": 1.3, "lobo": 1.9, "arana": 1.9, "serpiente": 1.7, "oso": 3.0, "jabali": 2.3,
	"cuervo": 3.3, "mimico": 2.3, "coloso": 3.9}
## Elementos: a qué es débil y a qué inmune cada tipo (las rarezas mandan).
const WEAK_TO := {"lobo": "fuego", "oso": "fuego", "rata": "fuego", "arana": "fuego", "jabali": "veneno",
	"serpiente": "hielo", "cuervo": "rayo", "escudero": "rayo", "caballero": "rayo", "coloso": "rayo",
	"furioso": "hielo", "asesino": "hielo", "alimana": "fuego", "espectro": "rayo", "gargola": "veneno",
	"segador": "fuego", "abanderado": "fuego", "mimico": "fuego"}
const IMMUNE_TO := {"portabrasas": "fuego", "bombardero": "fuego", "criomante": "hielo", "hechicero": "rayo",
	"desangrador": "veneno", "nigromante": "veneno", "serpiente": "veneno"}
const AFFIX_IMMUNE := {"ardiente": "fuego", "gelido": "hielo", "electrico": "rayo", "toxico": "veneno"}

var data: Dictionary = {}
var tactics: Dictionary = {}
var rng := RandomNumberGenerator.new()
var home := Vector2i.ZERO
var stage := 1  # nivel de campaña
var awake := false
var fleeing := false
var flee_t := 0.0
var flee_decided := false
var flee_sure := false  # para pruebas: huye sin sorteo
var wound_recorded := false
var brain_off := false  # para pruebas: el enemigo se queda quieto
var rival_target  # rival que acaba de golpearme
var grudge_t := 0.0
var sight := 11.0
var cooldown := 1.0
var seen_cast := ""
var health: Node3D
var tags: Array = []  # nombre y anillos: sobran en un cadáver
var seen_swing := -1
var block_hold := 0.0
var strafe := 1.0
var strafe_t := 0.0
var stuck_t := 0.0
var sidestep_t := 0.0
var last_pos := Vector3.ZERO
var special := ""  # movimiento especial en curso
var special_done := false
var special_cd := 2.0
var master  # el nigromante que lo levantó
var duel  # el otro con quien está peleando
var informer := false  # si lo pasa mal, corre a contar cómo peleas
var warning_mark: MeshInstance3D  # aviso en el suelo de un movimiento especial

var frenzied := false  # furia visible (berserker, don iracundo)
var ghost := false  # etéreo: se ve translúcido y no se le puede golpear
var wound_meter := 0.0  # daño que abre una herida
var wound_open := false  # herida abierta: el siguiente golpe fuerte es certero
var wound_t := 0.0
var marked_t := 0.0  # señalado por un caído
var marked_sign: Label3D
var chill_count := 0  # golpes de hielo acumulados
var chill_t := 0.0
var quiet_t := 0.0  # segundos sin recibir golpes (incansable, regenerante)
var don_used := false
var don_t := 0.0
var affix_t := 0.0
var bubble: MeshInstance3D
var wound_mark: Node3D
var ghost_shown := false
var skill_hit := ""  # habilidad que me está pegando (para lo que han aprendido)
var rage := 0  # veces que un "sanguinario" se ha crecido


## `rank`: "soldado", "capitan" o "comandante".
func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	data = enemy_data
	stage = campaign
	net_id = str(data["id"])
	tactics = enemy_tactics
	rng.seed = int(data["azar"])
	display_name = data["nombre"]
	weapon_id = data["arma"]
	weapon = Weapons.get_data(weapon_id)
	# Un capitán no puede llegar a un nivel bajo ya crecido del todo por haberte matado.
	var level := mini(int(data["nivel"]), stage + 1)
	var job: Dictionary = Foes.DATA.get(kind(), Foes.DATA["soldado"])
	var base: float = {"soldado": 42.0, "capitan": 100.0, "comandante": 390.0}[rank()]
	base *= {"enjuto": 0.85, "fornido": 1.0, "mole": 1.3}[data["cuerpo"]]
	max_hp = base * minf(1.0 + 0.12 * level, 1.7) * float(tactics["vida"]) * float(job["vida"]) * Levels.hp(stage) * Levels.early_hp(stage)
	max_st = 100.0
	st = max_st
	st_regen = 24.0
	damage_mult = {"soldado": 0.55, "capitan": 0.75, "comandante": 1.05}[rank()] * minf(1.0 + 0.05 * level, 1.3) \
		* float(tactics["dano"]) * float(job["dano"]) * Levels.damage(stage) * Levels.early_damage(stage)
	base_speed = {"enjuto": 4.8, "fornido": 4.2, "mole": 3.5}[data["cuerpo"]] * float(tactics["velocidad"]) \
		* float(job["vel"]) * Levels.speed(stage)
	if affix("acorazado"):
		armor = 0.7
		sturdy = true
	if affix("veloz"):
		base_speed *= 1.3
	if affix("gigante"):
		max_hp *= 1.6
		damage_mult *= 1.25
	if rank() == "comandante":
		max_hp *= Levels.boss_strength(stage)
		damage_mult *= Levels.boss_strength(stage)
	informer = rank() != "comandante" and int(data["azar"]) % 4 == 1 and kind() != "portabrasas" and not Foes.is_beast(kind())
	max_hp *= 1.0 + 0.12 * mini(int(data.get("huidas", 0)), 3)  # el que ya escapó vuelve más duro
	hp = max_hp
	if affix("escudado"):
		shield = max_hp * 0.4
		shield_t = 1e9
	don_t = 2.0 + rng.randf() * 3.0
	affix_t = 2.0 + rng.randf() * 2.0


func rank() -> String:
	if data.get("es_comandante", false):
		return "comandante"
	return "capitan" if data["capitan"] else "soldado"


func kind() -> String:
	return str(data.get("tipo", "soldado"))


func affix(id: String) -> bool:
	return id in data.get("afijos", [])


func don(id: String) -> bool:
	return str(data.get("don", "")) == id


func is_elite() -> bool:
	return not data.get("afijos", []).is_empty()


func is_named() -> bool:
	return data["capitan"] or data.get("es_comandante", false) or is_elite()


## Cómo se le presenta en pantalla.
func title() -> String:
	if rank() == "comandante":
		return "COMANDANTE"
	var job: String = Foes.DATA.get(kind(), Foes.DATA["soldado"])["nombre"]
	var text := job
	if data["capitan"]:
		text = "Capitán" if kind() == "soldado" else "Capitán %s" % job.to_lower()
	for id in data.get("afijos", []):
		text += " " + Foes.AFFIXES[id]["nombre"]
	if EnemyGen.DONES.has(str(data.get("don", ""))):
		text += " · " + str(EnemyGen.DONES[data["don"]][0])
	return text


func _ready() -> void:
	super()
	var size: Array = SHAPES.get(kind(), [])
	if size.is_empty() or rank() == "comandante":
		return
	for child in get_children():
		if child is CollisionShape3D:
			var capsule := CapsuleShape3D.new()
			capsule.radius = size[0]
			capsule.height = maxf(size[1], size[0] * 2.0)
			child.shape = capsule
			child.position.y = capsule.height / 2.0


func _make_model(look: Dictionary) -> Node3D:
	return BeastModel.new() if look.has("bestia") else super(look)


func dress() -> void:
	var body: String = data["cuerpo"]
	var job := kind()
	if rank() != "comandante" and job != "soldado":
		body = LOOKS.get(job, body)
	elif rank() == "soldado" and body == "fornido" and int(data["azar"]) % 2 == 0:
		body = "soldado"
	elif rank() == "soldado" and body == "enjuto" and int(data["azar"]) % 2 == 0:
		body = "ladron"
	var look := {"cuerpo": body, "color": Color(EnemyGen.COLORS[data["color"]]), "cicatrices": data["heridas"] if data["capitan"] else [],
		"capitan": data["capitan"], "comandante": data.get("es_comandante", false)}
	if TINTS.has(job) and rank() != "comandante":
		look["tinte"] = TINTS[job]
	if Foes.is_beast(job) and rank() != "comandante":
		look["bestia"] = Foes.DATA[job]["bestia"]
	_costume(look)
	set_look(look)
	if affix("gigante"):
		model.scale = Vector3.ONE * 1.3
	var ring_radius := 0.7
	for id in data.get("afijos", []):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring_radius
		torus.outer_radius = ring_radius + 0.12
		ring.mesh = torus
		ring.material_override = Body.material(Foes.AFFIXES[id]["color"], 2.0)
		ring.position.y = 0.08
		add_child(ring)
		tags.append(ring)
		ring_radius += 0.2
	var label := Label3D.new()
	var named: bool = data["capitan"] or data.get("es_comandante", false)
	label.text = data["nombre"] if named else (title() if job != "soldado" or is_elite() else "")
	if named and EnemyGen.DONES.has(str(data.get("don", ""))):
		label.text += "\n" + str(EnemyGen.DONES[data["don"]][0])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44 if named else 30
	label.outline_size = 12
	label.pixel_size = 0.008
	label.modulate = Color(1.0, 0.85, 0.4) if data.get("es_comandante", false) else (Color.WHITE if named else Color(0.85, 0.8, 0.72))
	if is_elite():
		label.modulate = Foes.AFFIXES[data["afijos"][0]]["color"].lightened(0.3)
	var height: float = LABEL_HEIGHT.get(job, 2.7)
	label.position.y = 3.2 if data.get("es_comandante", false) else (height + (0.4 if affix("gigante") else 0.0))
	add_child(label)
	tags.append(label)
	if not data.get("es_comandante", false) and kind() != "sello":
		health = HealthBar.new()
		health.position.y = label.position.y - 0.32
		add_child(health)


## Los jefes cambian aquí de cuerpo y color.
func _costume(_look: Dictionary) -> void:
	pass


## Lo que saben de tu forma de pelear.
func lore() -> Dictionary:
	return world.lore if world else {}


## Número repetible para cada golpe: así el invitado ve lo mismo que el anfitrión.
func _roll(salt: float) -> float:
	return fposmod(float(swing_id) * salt + float(int(data["azar"]) % 97) * 0.0137, 1.0)


## Si saben que esquivas o desvías antes de tiempo, a veces aguantan el golpe.
func feint() -> float:
	var known := lore()
	var early: bool = known.get("debil_rodando", false)
	if target_fighter():
		early = early or bool(_style_of(target_fighter()).get("debil_rodando", false))
	if not (early or known.get("esquivador", false) or known.get("desviador", false)):
		return 0.0
	if early:
		return maxf(_roll(0.618) - 0.35, 0.0) * 0.6
	return maxf(_roll(0.618) - 0.5, 0.0) * 0.6 * float(known["k"])


func unblockable_swing() -> bool:
	var known := lore()
	return known.get("muralla", false) and _roll(0.377) < 0.4 * float(known["k"])


func strike_opts() -> Dictionary:
	var opts := super()
	if unblockable_swing():
		opts["rompe_guardia"] = true
		opts["imparable"] = true
		opts["sin_bloqueo"] = true
	return opts


func windup_time() -> float:
	# avisa en rojo antes de pegar; en niveles altos, menos
	return float(weapon["preparar"]) * Levels.warning(stage) * (0.82 if affix("veloz") or frenzied else 1.0) + 0.14 + feint()


func related(other) -> String:
	if other.team != team:
		return ""
	return Relations.between(world.chronicle.data["relaciones"], data["id"], other.data["id"])


## Los rivales pueden herirse entre ellos.
func can_hurt(other) -> bool:
	return other.team != team or other == duel or related(other) == "rival"


func wake() -> void:
	if not awake:
		awake = true
		world.on_enemy_awake(self)


func untouchable() -> bool:
	return ghost


func take_hit(attacker, amount: float, opts := {}) -> String:
	if data["debilidad"] == "guardia_rota" or opts.get("fuerte", false) and state != "libre":
		opts = opts.merged({"rompe_guardia": true}, true)
	var by_player: bool = attacker != null and attacker.team == 0
	if by_player and affix("fantasmal") and state != "muerto" and rng.randf() < 0.18:
		if world:
			world.float_text(global_position + Vector3(0, 2.4, 0), "lo atraviesa", Color(0.75, 0.7, 1.0))
		return "esquivado"
	var sure: bool = by_player and wound_open and bool(opts.get("fuerte", false))
	if sure:
		amount *= 1.8
	skill_hit = str(opts.get("habilidad", ""))
	var before := hp
	var result := super(attacker, amount, opts)
	skill_hit = ""
	if result in ["golpe", "roto"]:
		quiet_t = 0.0
		if by_player:
			_wounds(attacker, before - hp, sure)
			if affix("espinoso") and attacker.is_alive() and global_position.distance_to(attacker.global_position) < 3.2:
				attacker.take_hit(self, maxf(before - hp, 0.0) * 0.1, {"sin_bloqueo": true, "empuje": 0.0})
	if attacker and attacker.team != 0 and result == "golpe" and state != "muerto" and not duel:
		rival_target = attacker
		grudge_t = 3.0
	if by_player and duel:
		world.break_duel(self)
	if result != "nada" and state != "muerto":
		wake()
	return result


## Las heridas abiertas: pegar mucho las abre; un golpe fuerte sobre ellas es certero.
func _wounds(attacker, dealt: float, sure: bool) -> void:
	if state == "muerto" or dealt <= 0.0:
		return
	if sure:
		wound_open = false
		wound_meter = 0.0
		world.on_sure_hit(attacker, self)
		if rank() != "comandante":
			stun(1.3)
		return
	if wound_open:
		return
	wound_meter += dealt
	if wound_meter >= max_hp * (0.12 if world.is_champion(self) else 0.3):
		wound_open = true
		wound_t = 9.0
		wound_meter = 0.0
		world.float_text(global_position + Vector3(0, 2.8, 0), "¡Herida abierta!", Color(1.0, 0.3, 0.25))


## Golpes de hielo seguidos: al quinto (más en los grandes) se congela.
func chill(strength: float) -> bool:
	chill_count += 1
	chill_t = 4.0
	var need := 10 if world and world.is_champion(self) else 5
	if chill_count * maxf(strength, 0.5) >= need:
		chill_count = 0
		return true
	return false


func element_immune(element: String) -> bool:
	if IMMUNE_TO.get(kind(), "") == element or Levels.theme(stage)["resiste"] == element:
		return true
	return data.get("afijos", []).any(func(id): return AFFIX_IMMUNE.get(id, "") == element)


## Cuánto le afecta un elemento de tus armas (lo que han aprendido lo frena).
func element_mult(element: String) -> float:
	var out := 1.0
	if element_immune(element):
		out = 0.7 if Levels.theme(stage)["resiste"] == element else 0.85
	elif Levels.theme(stage)["teme"] == element or WEAK_TO.get(kind(), "") == element or (affix("acorazado") and element == "rayo"):
		out = 1.25
	return out


func incoming_mult(attacker, used: String) -> float:
	if not attacker or attacker.team != 0:
		return 0.6 if attacker and attacker == duel else 1.0  # entre ellos el duelo dura
	var mult := 1.2 if marked_t > 0.0 else 1.0
	# Lo que aprenden de ti cambia cómo pelean (ver `_counter`), nunca cuánto daño les haces.
	var strength: String = data["fortaleza"]
	if (strength == "coraza" and used == "espada") or (strength == "cuero" and used == "lanza") \
			or (strength == "inquebrantable" and used == "martillo") \
			or (strength == "antimagia" and used == "habilidad") or (strength == "correoso" and used in ["dagas", "sable"]):
		mult *= 0.6 if used != "martillo" else 0.8
		world.discover(self, "sabe_fortaleza", "Resiste")
	var behind: bool = forward().dot((attacker.global_position - global_position).normalized()) < -0.3
	var weak: String = data["debilidad"]
	if (weak == "teme_martillo" and used == "martillo") or (weak == "teme_lanza" and used == "lanza") \
			or (weak == "teme_espada" and used == "espada") or (weak == "espalda" and behind) \
			or (weak == "teme_hacha" and used == "hacha") or (weak == "teme_dagas" and used == "dagas") \
			or (weak == "teme_habilidad" and used == "habilidad") or (weak == "teme_disparo" and used in ["ballesta", "baculo"]):
		mult *= 1.55 if weak == "espalda" else 1.35
		world.discover(self, "sabe_debilidad", "¡Punto débil!")
	return mult


func _unflinching(amount: float) -> bool:
	return data["fortaleza"] == "inquebrantable" and amount < max_hp * 0.4


## "Tenaz" aguanta un golpe mortal una vez.
func _survive() -> bool:
	if data.has("muneco"):  # los muñecos de práctica no caen
		hp = max_hp
		return true
	if not don("tenaz") or don_used:
		return false
	don_used = true
	hp = max_hp * 0.25
	if world:
		world.float_text(global_position + Vector3(0, 3.0, 0), "¡No caigo todavía!", Color(1.0, 0.8, 0.35))
	return true


func dueling() -> bool:
	return duel != null and is_instance_valid(duel) and duel.is_alive()


func target_fighter():
	if dueling():
		return duel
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
		wake()
	cooldown -= delta
	block_hold -= delta
	strafe_t -= delta
	sidestep_t -= delta
	grudge_t -= delta
	special_cd -= delta
	_traits(t, dist, delta)
	if fleeing:
		_flee(t, delta)
		return
	if _wants_to_flee():
		return
	_behave(t, to, dist, delta)
	var known := lore()
	if known.get("tirador", false):
		wish *= 1.0 + 0.2 * float(known["k"])
	# Saben que bebes cuando apuras: se te lanzan encima.
	if known.get("bebedor", false) and not dueling() and t.team == 0 and t.state == "especial" \
			and t.abilities.current == "frasco" and dist < 14.0:
		cooldown = 0.0
		wish = to.normalized() * (1.0 + 0.5 * float(known["k"]))


## Los dones de capitán y las rarezas que hacen cosas cada cierto tiempo.
func _traits(t, dist: float, delta: float) -> void:
	quiet_t += delta
	don_t -= delta
	affix_t -= delta
	if affix("regenerante") and quiet_t > 2.0 and hp < max_hp:
		heal(max_hp * 0.02 * delta)
	if don("incansable") and quiet_t > 4.0 and hp < max_hp:
		heal(max_hp * 0.05 * delta)
	if don("iracundo") and not don_used and hp < max_hp * 0.4:
		don_used = true
		frenzied = true
		base_speed *= 1.25
		damage_mult *= 1.25
		world.float_text(global_position + Vector3(0, 3.0, 0), "¡Enfurece!", Color(1.0, 0.35, 0.2))
	if don("llamador") and not don_used and hp < max_hp * 0.55:
		don_used = true
		world.reinforce(self, 2)
	if don("nigromante") and not don_used and hp < max_hp * 0.65:
		don_used = true
		world.summon(self, 2)
	if don("arengador") and don_t <= 0.0:
		don_t = 0.5
		for ally in world.allies_of(self, 8.0):
			ally.buff_t = maxf(ally.buff_t, 1.0)
	if don("portallama") and don_t <= 0.0 and velocity.length() > 1.0:
		don_t = 0.7
		world.patch(global_position, 1.0, 3.5, 7.0 * damage_mult / 0.55, "fuego", 1)
	if affix("electrico") and affix_t <= 0.0 and dist < 4.5:
		affix_t = 4.5
		world.zone(global_position, 3.0, 0.9, 12.0 * damage_mult / 0.55, false, net_id, "rayo")


func turn_speed() -> float:
	return 4.0 if data["debilidad"] == "lento" else 8.0


## Cómo pelea cuerpo a cuerpo. Cada oficio lo cambia.
func _behave(t, to: Vector3, dist: float, delta: float) -> void:
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, turn_speed())
	_react(t, dist)
	_read_skill(t, dist)
	if state != "libre":
		return
	set_block(block_hold > 0.0)
	_decide(to, dist, delta)


## Los que pelean de lejos: ni muy cerca ni muy lejos.
func keep_distance(to: Vector3, dist: float, near: float, far: float) -> void:
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if dist < near:
		wish = -dir * 0.7 + side * 0.5
	elif dist > far:
		wish = dir
	else:
		wish = side * 0.35


# --- movimientos especiales ---

func start_special(id: String) -> void:
	special = id
	state = "especial"
	state_t = 0.0
	blocking = false
	special_done = false
	if model:
		model.replay()


func end_special(wait: float) -> void:
	special = ""
	special_cd = wait
	if state == "especial":
		state = "libre"
		state_t = 0.0
	if model:
		model.position.y = 0.0


func interrupt() -> void:
	if special != "":
		end_special(1.5)


## Un golpe que aturde corta lo que estuviera preparando.
func stun(time: float) -> void:
	interrupt()
	super(time)


## Daño de un movimiento especial a los jugadores que estén en la zona.
func smite(at: Vector3, radius: float, amount: float, push := 9.0, unblockable := true) -> bool:
	var hit := false
	for p in world.players:
		var to: Vector3 = p.global_position - at
		to.y = 0
		if p.is_alive() and to.length() <= radius + 0.3:
			var result: String = p.take_hit(self, amount, {"sin_bloqueo": unblockable, "rompe_guardia": true, "empuje": push, "imparable": true})
			hit_landed.emit(self, p, result, amount)
			hit = true
	return hit


## Aviso en el suelo: un disco alrededor ("disco", radio) o una franja hacia delante ("franja", largo).
func show_mark(shape: String, size: float) -> void:
	var tag := "%s %s" % [shape, size]
	if warning_mark and warning_mark.get_meta("forma") != tag:
		warning_mark.queue_free()
		warning_mark = null
	if not warning_mark:
		var mat := Body.material(Color(1.0, 0.18, 0.04, 0.35), 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		warning_mark = MeshInstance3D.new()
		if shape == "disco":
			var disc := CylinderMesh.new()
			disc.top_radius = size
			disc.bottom_radius = size
			disc.height = 0.04
			warning_mark.mesh = disc
		else:
			var strip := BoxMesh.new()
			strip.size = Vector3(1.8, 0.04, size)
			warning_mark.mesh = strip
			warning_mark.position.z = -size / 2.0
		warning_mark.material_override = mat
		warning_mark.position.y = 0.11
		warning_mark.set_meta("forma", tag)
		add_child(warning_mark)
	warning_mark.visible = true


func _overlay_extra() -> String:
	var out := super()
	return "furia" if out == "" and frenzied else out


func _animate(delta: float) -> void:
	if warning_mark:
		warning_mark.visible = false  # el movimiento en curso lo vuelve a encender
	if wound_t > 0.0 and not puppet:
		wound_t -= delta
		if wound_t <= 0.0:
			wound_open = false
	marked_t = maxf(marked_t - delta, 0.0)
	if marked_t > 0.0 and not marked_sign:
		marked_sign = Label3D.new()
		marked_sign.text = "▼"
		marked_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marked_sign.no_depth_test = true
		marked_sign.font_size = 96
		marked_sign.outline_size = 20
		marked_sign.pixel_size = 0.008
		marked_sign.modulate = Color(1.0, 0.25, 0.2)
		add_child(marked_sign)
	if marked_sign:
		marked_sign.visible = marked_t > 0.0 and state != "muerto"
		marked_sign.position.y = 3.5 + 0.15 * sin(Time.get_ticks_msec() * 0.008)
	if chill_t > 0.0:
		chill_t -= delta
		if chill_t <= 0.0:
			chill_count = 0
	super(delta)
	_show_effects()
	_show_health()
	_show_tags(state != "muerto")


func _show_tags(alive: bool) -> void:
	if rank() == "comandante" and world and world.sealed:
		alive = false  # ya sale su nombre en la barra de arriba
	for tag in tags:
		if is_instance_valid(tag):  # el sello quita su nombre
			tag.visible = alive


## La vida sobre cada enemigo cercano (el comandante ya tiene su barra grande).
func _show_health() -> void:
	if not health or not world or not world.player:
		return
	var near: float = global_position.distance_to(world.player.global_position)
	health.visible = state != "muerto" and not ghost and near < 22.0 and (hp < max_hp or awake or near < 10.0)
	if health.visible:
		health.set_health(hp / max_hp, data["capitan"] or is_elite())


## Escudo, herida abierta, aspecto etéreo, y se esconde lo que está muy lejos (rinde más).
func _show_effects() -> void:
	if world and not world.players.is_empty():
		var near: bool = world.players.any(func(p): return is_instance_valid(p) and p.global_position.distance_to(global_position) < 36.0)
		visible = near or rank() == "comandante"
	if shield > 0.0 and state != "muerto" and not bubble and shield < 1e8:
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.2
		var mat := Body.material(Color(1.0, 0.85, 0.45, 0.2), 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bubble = MeshInstance3D.new()
		bubble.mesh = mesh
		bubble.material_override = mat
		bubble.position.y = 1.1
		add_child(bubble)
	if bubble:
		bubble.visible = shield > 0.0 and state != "muerto"
	if wound_open and not wound_mark:
		wound_mark = Node3D.new()
		var red := Body.material(Color(1.0, 0.08, 0.05), 3.0)
		Body.box(wound_mark, Vector3(0.34, 0.08, 0.08), Vector3.ZERO, red, Vector3(0, 0, 40))
		Body.box(wound_mark, Vector3(0.34, 0.08, 0.08), Vector3.ZERO, red, Vector3(0, 0, -40))
		wound_mark.position = Vector3(0, 1.45, -0.55)
		add_child(wound_mark)
	if wound_mark:
		wound_mark.visible = wound_open and state != "muerto"
		wound_mark.scale = Vector3.ONE * (1.0 + 0.2 * sin(Time.get_ticks_msec() * 0.012))
	if ghost != ghost_shown and model and model.has_method("set_ghost"):
		ghost_shown = ghost
		model.set_ghost(ghost)


func net_flags() -> int:
	var out := super()
	if wound_open:
		out |= NetTables.FLAG_WOUND
	if frenzied:
		out |= NetTables.FLAG_FRENZY
	if ghost:
		out |= NetTables.FLAG_GHOST
	return out


func apply_flags(value: int) -> void:
	super(value)
	wound_open = value & NetTables.FLAG_WOUND != 0
	frenzied = value & NetTables.FLAG_FRENZY != 0
	ghost = value & NetTables.FLAG_GHOST != 0


func net_state() -> Array:
	return super() + [special]


func net_apply(a: Array) -> void:
	super(a)
	special = a[18]


func die(killer) -> void:
	wound_open = false
	ghost = false
	if not puppet:
		special = ""
		if affix("ardiente"):
			world.zone(global_position, 2.6, 0.8, 20.0 * damage_mult / 0.55)
		if affix("toxico"):
			world.patch(global_position, 2.2, 5.0, 9.0 * damage_mult / 0.55, "veneno", 1)
		if don("nigromante"):
			world.release_minions.call_deferred(self)
	if warning_mark:
		warning_mark.visible = false
	super(killer)
	# Muerto ya no se anima: lo que lleva encima hay que esconderlo aquí.
	_show_tags(false)
	for extra in [health, bubble, wound_mark]:
		if extra:
			extra.visible = false


# --- huida y combate básico ---

func _wants_to_flee() -> bool:
	var limit: float = maxf(float(tactics["huye"]), 0.45 if informer else 0.0)
	if rank() == "comandante" or flee_decided or dueling() or state != "libre" or hp > max_hp * limit:
		return false
	flee_decided = true
	# Huir es raro: los chismosos y los cobardes 1 de cada 5; el resto, casi nunca. Y de a uno.
	var chance := 0.2 if informer or data["personalidad"] == "cobarde" else 0.05
	if not flee_sure and rng.randf() > chance or world.fighters.any(func(f): return f != self and f.team != 0 and f.fleeing and f.is_alive()):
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
	if flee_t > 5.5 or global_position.distance_to(t.global_position) > 16.0:
		escaped.emit(self)


func _react(t, dist: float) -> void:
	if t.state != "ataque" or t.swing_id == seen_swing or dist > float(t.weapon["alcance"]) + 1.0:
		return
	seen_swing = t.swing_id  # decide una sola vez por cada golpe
	var roll := rng.randf()
	var dodge: float = tactics["esquiva"]
	var block: float = tactics["bloqueo"]
	var known := lore()
	if known.get("pesado", false) and not t.move.is_empty():
		dodge += 0.45 * float(known["k"])  # ven venir tus golpes fuertes
	var studied: bool = known.get("arma", "") == t.weapon_id
	var lesson := _counter(t)
	if not lesson.is_empty():
		if lesson[0] == "bloqueo":
			block += float(lesson[1]) * float(known["k"])
		elif lesson[0] == "esquiva":
			dodge += float(lesson[1]) * float(known["k"])
	if known.get("elemento", "") != "" and known.get("elemento", "") == str(t.get("base_element")):
		dodge += 0.2 * float(known["k"])  # no quieren que tu elemento los toque
	var guard := _guard_against(t)
	dodge += float(guard[0]) * 0.75
	block += float(guard[1]) * 0.75
	var style := _style_of(t)
	if style.get("actitud", "") == "agresivo":
		block += 0.25 * float(style["k"])
		dodge += 0.1 * float(style["k"])
	if knows_weapon(t) and str(t.weapon_id) in ["ballesta", "baculo"] and dist > 4.0:
		block += 0.35
	if style["combo"] == "entero" and t.combo_step >= 1:
		dodge += 0.35 * float(style["k"])  # esperan a que cierres el combo y se apartan
	if style["rango"] == "cerca":
		block += 0.2 * float(style["k"])
	if roll < dodge:
		if style["combo"] == "entero":
			cooldown = minf(cooldown, 0.35)  # y devuelven el golpe
		if try_dodge(global_transform.basis.x * (1.0 if rng.randf() < 0.5 else -1.0) - forward()) and studied:
			cooldown = minf(cooldown, 0.35)  # conocen tu arma: esquivan y devuelven
	elif roll < dodge + block and state == "libre":
		block_hold = 0.7
		set_block(true)


## Lo que saben de la manera de pelear de quien tienen delante.
func _style_of(t) -> Dictionary:
	if t and t.team == 0 and world and world.has_method("style_of"):
		return world.style_of(t)
	return {"lado": "", "combo": "", "rango": "", "debil_rodando": false, "debil_cansado": false, "debil_espalda": false, "arma": "", "habilidad": "", "actitud": "", "curandero": false, "k": 0.0}


## Si ya conocen el arma que lleva en la mano (por la crónica o por lo visto en este asalto).
func knows_weapon(t) -> bool:
	var held = t.get("weapon_id")
	return held != null and (lore().get("arma", "") == held or _style_of(t).get("arma", "") == held)


## Contra lo que tiene de especial cada arma: [cuánto más esquivan, cuánto más se cubren].
func _guard_against(t) -> Array:
	if t.team != 0 or not t.get("abilities") or not knows_weapon(t):
		return [0.0, 0.0]
	var big: bool = not t.move.is_empty()
	match str(t.weapon_id):
		"espada", "estoque":
			if t.riposte_t > 0.0:
				return [0.5, 0.0]  # acabas de parar: se apartan antes del contragolpe
		"dagas":
			if t.frenzy >= 4:
				return [0.3, 0.2]  # cortan tu racha
		"sable":
			if t.step_t > 0.0:
				return [0.0, 0.4]
		"martillo":
			if int(get_meta("mareo", 0)) >= 1:
				return [0.4, 0.0]  # no se dejan marear
		"hacha":
			if hp < max_hp * 0.45:
				return [0.35, 0.0]
		"mandoble", "alabarda":
			if big or t.combo_step >= int(t.weapon["combo"]) - 1:
				return [0.35, 0.0]
		"lanza", "ballesta", "baculo":
			return [0.25, 0.0]  # no se quedan en línea
		"guadana", "mayal":
			return [0.25, 0.0]
		"guanteletes":
			if t.combo_step >= 2:
				return [0.3, 0.2]
	return [0.0, 0.0]


## La forma de pelear contra tu arma de siempre: [qué cambian, cuánto], o vacío.
func _counter(t) -> Array:
	var held = t.get("weapon_id")
	if held == null or not knows_weapon(t):
		return []
	return Chronicle.WOUND_LESSONS.get(held, [])


## Si conocen tu habilidad favorita, se quitan de en medio cuando la sacas.
func _read_skill(t, dist: float) -> void:
	var casting: String = t.abilities.current if t.team == 0 and t.state == "especial" and t.get("abilities") else ""
	if casting == seen_cast:
		return
	seen_cast = casting  # decide una sola vez por cada uso
	var known := lore()
	var liked: String = _style_of(t).get("habilidad", "")
	if casting == "" or (casting != known.get("habilidad", "") and casting != liked) or dist > 12.0 or state != "libre":
		return
	if rng.randf() < 0.7 * maxf(float(known["k"]), 0.75 if casting == liked else 0.0):
		try_dodge(global_transform.basis.x * (1.0 if rng.randf() < 0.5 else -1.0))


func _decide(to: Vector3, dist: float, delta: float) -> void:
	var aggression: float = float(tactics["agresion"]) * Levels.aggression(stage) * (1.3 if frenzied else 1.0)
	var reach: float = weapon["alcance"]
	var ideal: float = reach * 0.8 * float(tactics["distancia"])
	var prey = target_fighter()
	if prey:
		var lesson := _counter(prey)
		if not lesson.is_empty() and lesson[0] == "distancia":
			ideal *= 1.0 + float(lesson[1]) * float(lore()["k"])  # se acercan o se alejan según tu arma
	var habit := _style_of(prey)
	if habit["rango"] == "lejos":
		ideal *= 1.0 - 0.3 * float(habit["k"])  # no te dejan respirar
	elif habit["rango"] == "cerca":
		ideal *= 1.0 + 0.35 * float(habit["k"])  # te esperan a un paso más
	if habit["combo"] == "corto":
		aggression *= 1.0 + 0.3 * float(habit["k"])  # si picas y sales, te persiguen
	var winded := false
	var flank := Vector3.ZERO
	var weave := 0.0
	if prey and prey.team == 0:
		var habit_you := _style_of(prey)
		var sure: float = float(habit_you["k"])
		if habit_you.get("actitud", "") == "defensivo":
			aggression *= 1.0 + 0.4 * sure
		elif habit_you.get("actitud", "") == "agresivo" and prey.state == "ataque":
			ideal *= 1.0 + 0.3 * sure  # dejan que falle
		if habit_you.get("curandero", false) and prey.state == "especial" and prey.abilities.current == "frasco":
			aggression *= 2.0
			cooldown = minf(cooldown, 0.15)
			ideal = reach * 0.5
		if knows_weapon(prey):
			match str(prey.weapon_id):
				"ballesta", "baculo":
					ideal = reach * 0.6
					weave = 0.9  # avanzan en zigzag
				"dagas", "guanteletes":
					ideal = maxf(ideal, reach * 1.15)  # pelean desde la punta de su arma
				"lanza", "alabarda":
					ideal = reach * 0.45  # se meten por dentro
				"mandoble", "martillo", "hacha":
					weave = 0.4  # rodean un arma lenta
	if prey and prey.team == 0:
		var known_you := _style_of(prey)
		winded = known_you.get("debil_cansado", false) and prey.st < prey.max_st * 0.35
		if winded:
			aggression *= 1.6
			cooldown = minf(cooldown, 0.5)
		if known_you.get("debil_espalda", false):
			var behind: Vector3 = -prey.forward()
			flank = (prey.global_position + behind * reach * 0.7 - global_position)
			flank.y = 0
			# solo si todavía te tienen de frente
			flank = flank.normalized() if prey.forward().dot(-to.normalized()) > 0.2 and to.length() < 7.0 else Vector3.ZERO
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP) * strafe
	if strafe_t <= 0.0:
		strafe_t = rng.randf_range(0.8, 2.0)
		strafe = 1.0 if rng.randf() < 0.5 else -1.0
	if cooldown <= 0.0 and st > float(weapon["coste"]) and world.may_attack(self):
		if dist <= reach * 0.95 and forward().dot(dir) > 0.85:
			block_hold = 0.0
			blocking = false
			var style := _style_of(prey)
			if style["lado"] in ["izq", "der"]:  # apuntan hacia donde sueles rodar
				var left := Vector3.UP.cross(-dir)
				face(dir + left * (1.0 if style["lado"] == "izq" else -1.0) * 0.4 * float(style["k"]))
			try_attack()
			if style["lado"] == "atras":
				knock += dir * 4.0 * float(style["k"])  # dan un paso más para alcanzarte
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
	if weave > 0.0 and dist > reach:
		wish = (wish + side * weave * sin(float(world.time) * 5.0 + float(data["azar"]))).limit_length(1.0)
	if flank != Vector3.ZERO and cooldown > 0.25:
		wish = flank * 0.9  # mientras recuperan, buscan tu espalda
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
