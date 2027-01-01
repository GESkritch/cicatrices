## Las habilidades del jugador y la Furia que las paga. Sin azar salvo la mejora "Eco".
extends RefCounted

const ORDER := ["onda", "remate", "embate", "saeta", "manto", "gancho", "filo_fuego", "torbellino", "grito", "llamarada", "sombra",
	"escarcha", "meteoro", "filo_hielo", "cuervos", "salto", "filo_rayo", "rayo", "filo_veneno", "sed", "juicio"]
## Las que imbuyen tus armas: id -> elemento.
const IMBUES := {"filo_fuego": "fuego", "filo_hielo": "hielo", "filo_rayo": "rayo", "filo_veneno": "veneno"}
const IMBUE_TIME := 15.0
const KEYS := ["Q", "E", "R", "F"]  # la tecla la da la ranura, no la habilidad
## preparar: cuándo ocurre el efecto. dura: cuánto ocupa al personaje. nivel: cuándo se desbloquea.
const DATA := {
	"onda": {"nombre": "Rompefilas", "nivel": 1, "desc": "Onda que daña, aparta y aturde a quienes te rodean.",
		"coste": 35.0, "espera": 8.0, "preparar": 0.35, "dura": 0.75, "anim": "2H_Melee_Attack_Spin"},
	"remate": {"nombre": "Remate", "nivel": 1, "desc": "Acaba con un enemigo muy herido o aturdido y te cura.",
		"coste": 45.0, "espera": 4.0, "preparar": 0.4, "dura": 0.9, "anim": "2H_Melee_Attack_Chop"},
	"embate": {"nombre": "Carga del cuervo", "nivel": 1, "desc": "Te lanzas sobre un enemigo lejano y lo aturdes.",
		"coste": 30.0, "espera": 5.0, "preparar": 0.22, "dura": 0.55, "anim": "1H_Melee_Attack_Stab"},
	"saeta": {"nombre": "Saeta espectral", "nivel": 1, "desc": "Un disparo a distancia.",
		"coste": 20.0, "espera": 2.5, "preparar": 0.25, "dura": 0.55, "anim": "Spellcast_Shoot"},
	"manto": {"nombre": "Manto de ceniza", "nivel": 2, "desc": "Un escudo que aguanta golpes durante 7 segundos.",
		"coste": 30.0, "espera": 14.0, "preparar": 0.2, "dura": 0.5, "anim": "Spellcast_Raise"},
	"gancho": {"nombre": "Gancho de hierro", "nivel": 3, "desc": "Atraes a un enemigo lejano hasta tu arma y lo aturdes.",
		"coste": 25.0, "espera": 6.0, "preparar": 0.25, "dura": 0.6, "anim": "Throw"},
	"filo_fuego": {"nombre": "Filo ígneo", "nivel": 4, "desc": "Tus armas arden 15 segundos: queman al golpear.",
		"coste": 30.0, "espera": 20.0, "preparar": 0.2, "dura": 0.55, "anim": "Spellcast_Raise"},
	"filo_hielo": {"nombre": "Filo de escarcha", "nivel": 10, "desc": "15 segundos de hielo: frenan y acaban congelando.",
		"coste": 30.0, "espera": 20.0, "preparar": 0.2, "dura": 0.55, "anim": "Spellcast_Raise"},
	"filo_rayo": {"nombre": "Filo de tormenta", "nivel": 14, "desc": "15 segundos de rayo: cada tercer golpe salta a otros.",
		"coste": 30.0, "espera": 20.0, "preparar": 0.2, "dura": 0.55, "anim": "Spellcast_Raise"},
	"filo_veneno": {"nombre": "Filo venenoso", "nivel": 17, "desc": "15 segundos de veneno que se acumula.",
		"coste": 30.0, "espera": 20.0, "preparar": 0.2, "dura": 0.55, "anim": "Spellcast_Raise"},
	"torbellino": {"nombre": "Torbellino", "nivel": 4, "desc": "Giras con el arma mientras te mueves, cortando todo.",
		"coste": 40.0, "espera": 10.0, "preparar": 0.15, "dura": 1.5, "anim": "2H_Melee_Attack_Spinning"},
	"grito": {"nombre": "Grito de guerra", "nivel": 5, "desc": "Tú y tus compañeros hacen 35% más daño. Aturde a los cercanos.",
		"coste": 35.0, "espera": 18.0, "preparar": 0.35, "dura": 0.8, "anim": "Cheer"},
	"llamarada": {"nombre": "Llamarada", "nivel": 6, "desc": "Un abanico de fuego que quema a los que tienes delante.",
		"coste": 40.0, "espera": 9.0, "preparar": 0.35, "dura": 0.8, "anim": "Spellcast_Shoot"},
	"sombra": {"nombre": "Paso sombrío", "nivel": 7, "desc": "Apareces a la espalda de un enemigo y lo apuñalas.",
		"coste": 30.0, "espera": 7.0, "preparar": 0.18, "dura": 0.6, "anim": "1H_Melee_Attack_Slice_Diagonal"},
	"escarcha": {"nombre": "Nova de escarcha", "nivel": 8, "desc": "Congela a los cercanos durante dos segundos.",
		"coste": 35.0, "espera": 14.0, "preparar": 0.3, "dura": 0.7, "anim": "Spellcast_Raise"},
	"meteoro": {"nombre": "Meteoro", "nivel": 9, "desc": "Cae fuego sobre tu objetivo: enorme daño en área.",
		"coste": 60.0, "espera": 16.0, "preparar": 0.5, "dura": 1.0, "anim": "Spellcast_Long"},
	"cuervos": {"nombre": "Bandada de cuervos", "nivel": 11, "desc": "Cuervos que te rodean y picotean durante 7 segundos.",
		"coste": 45.0, "espera": 18.0, "preparar": 0.3, "dura": 0.7, "anim": "Spellcast_Long"},
	"salto": {"nombre": "Salto del verdugo", "nivel": 13, "desc": "Saltas sobre tu objetivo y aplastas todo alrededor.",
		"coste": 45.0, "espera": 10.0, "preparar": 0.55, "dura": 0.85, "anim": "Jump_Full_Short"},
	"rayo": {"nombre": "Cadena de rayos", "nivel": 15, "desc": "Un rayo que salta entre hasta cinco enemigos.",
		"coste": 40.0, "espera": 10.0, "preparar": 0.3, "dura": 0.7, "anim": "Spellcast_Shoot"},
	"sed": {"nombre": "Sed voraz", "nivel": 19, "desc": "Durante 8 segundos, cada golpe te cura.",
		"coste": 35.0, "espera": 20.0, "preparar": 0.3, "dura": 0.7, "anim": "Cheer"},
	"juicio": {"nombre": "Juicio de ceniza", "nivel": 22, "desc": "Toda la ceniza estalla a tu alrededor. Devasta la sala.",
		"coste": 90.0, "espera": 35.0, "preparar": 0.7, "dura": 1.2, "anim": "2H_Melee_Attack_Spin"},
	"frasco": {"nombre": "Frasco", "nivel": 1, "desc": "Bebes y recuperas vida.",
		"coste": 0.0, "espera": 1.0, "preparar": 0.55, "dura": 0.9, "anim": "Use_Item"},
}
const MAX_FURY := 100.0
const POWER := 0.8  # balance: las habilidades pegaban de más
const WAVE_RADIUS := 4.5
const SPIN_RADIUS := 3.1
const METEOR_RADIUS := 4.0
const FLAME_REACH := 7.0
const CROWS_RADIUS := 3.3
const JUDGEMENT_RADIUS := 10.0
const NEEDS_FOE := ["remate", "embate", "sombra", "gancho", "rayo"]

var fury := 0.0
var cooldowns := {}
var current := ""
var done := false
var victim  # objetivo del remate, la carga o el paso sombrío
var aim := Vector3.ZERO  # dónde caerá el meteoro o el salto
var leap_from := Vector3.ZERO
var spin_t := 0.0
var crows_t := 0.0
var crow_bite := 0.0
var drain_t := 0.0  # Sed voraz
var dashed := {}  # a quién ya hirió la carga con "Alas de cuervo"
var flasks := 2
var max_flasks := 2
var flask_heal := 0.4
var cooldown_mult := 1.0
var cost_mult := 1.0
var quick := {}  # habilidades con su mejora "ágil"


static func unlocked(level: int) -> Array:
	return ORDER.filter(func(id): return DATA[id]["nivel"] <= level)


func gain(amount: float) -> void:
	fury = clampf(fury + amount, 0.0, MAX_FURY)


func tick(delta: float, user = null) -> void:
	for id in cooldowns:
		cooldowns[id] = maxf(0.0, cooldowns[id] - delta)
	drain_t = maxf(drain_t - delta, 0.0)
	if crows_t <= 0.0:
		return
	crows_t -= delta
	crow_bite -= delta
	if user and crow_bite <= 0.0 and user.is_alive():
		crow_bite = 0.4
		_around(user, user.global_position, CROWS_RADIUS, 7.0 * user.damage_bonus() * POWER, 1.0, 0.0)


func cost(id: String) -> float:
	return float(DATA[id]["coste"]) * cost_mult * (0.8 if quick.has(id) else 1.0)


func ready_to(id: String) -> bool:
	return fury >= cost(id) and float(cooldowns.get(id, 0.0)) <= 0.0


## Un enemigo se puede rematar si está muy herido, o aturdido y a media vida.
static func can_finish(foe) -> bool:
	return foe.is_alive() and (foe.hp <= foe.max_hp * 0.35 or (foe.state == "aturdido" and foe.hp <= foe.max_hp * 0.5))


## Elige objetivo: el fijado si sirve; si no, el más cercano que sirva.
## Sin apuntado automático: solo vale el fijado a mano o aquel hacia el que miras.
## (Los jugadores automáticos de las pruebas, con `brain`, eligen el más cercano.)
func pick(user, id: String):
	var reach := 3.8 if id == "remate" else 12.0
	var automatic: bool = user.brain.is_valid()
	var look := Vector3.FORWARD.rotated(Vector3.UP, user.cam_yaw)
	var cone := 0.8 if id == "remate" else 0.35
	var best = null
	var score := reach if automatic else cone
	for f in user.world.fighters:
		if f.team == user.team or not f.is_alive() or (id == "remate" and not can_finish(f)):
			continue
		var to: Vector3 = f.global_position - user.global_position
		to.y = 0
		var d := to.length()
		if d > reach:
			continue
		if f == user.target:
			return f
		var rank: float = d if automatic else look.angle_to(to.normalized())
		if not automatic and d < 1.5:
			rank *= 0.5  # encima de ti, el ángulo apenas significa nada
		if rank < score:
			score = rank
			best = f
	return best


## Devuelve "" si se usó, o el motivo por el que no.
func try_use(user, id: String) -> String:
	var info: Dictionary = DATA[id]
	var recovering: bool = user.state == "ataque" and user.state_t > user.windup_time() + user.active_time()
	if user.state != "libre" and not recovering:
		return "ocupado"
	if float(cooldowns.get(id, 0.0)) > 0.0:
		return "%s aún no está lista." % info["nombre"]
	if id == "frasco":
		if flasks <= 0:
			return "No te quedan frascos: bebe de una fuente."
		if user.hp >= user.max_hp:
			return "Ya tienes la vida llena."
	if fury < cost(id):
		return "Te falta Furia: pelea para llenarla."
	victim = null
	if id in NEEDS_FOE:
		victim = pick(user, id)
		if not victim:
			return "Apunta a un enemigo herido o aturdido para rematarlo." if id == "remate" else "Apunta a un enemigo (o fíjalo) para usarla."
		user.face(victim.global_position - user.global_position)
		if id == "remate":
			if victim.has_method("interrupt"):
				victim.interrupt()  # corta el ataque especial
			victim.stun(1.2)
	else:
		var seeks := id in ["meteoro", "salto"]
		var foe = user.target if user.target else (pick(user, id) if seeks and user.brain.is_valid() else null)
		if foe:
			user.face(foe.global_position - user.global_position)
		elif not user.brain.is_valid():
			user.face(Vector3.FORWARD.rotated(Vector3.UP, user.cam_yaw))
		aim = foe.global_position if foe else user.global_position + user.forward() * 7.0
		if id == "salto":
			var to: Vector3 = aim - user.global_position
			to.y = 0
			aim = user.world.safe_point(user.global_position, user.global_position + to.limit_length(9.0))
			leap_from = user.global_position
	if not (user.boons.has("eco") and randf() < 0.2):
		fury -= cost(id)
	var wait := float(info["espera"]) * cooldown_mult * (0.7 if quick.has(id) else 1.0)
	if id == "embate" and user.boons.has("carga_doble"):
		wait *= 0.5
	cooldowns[id] = wait
	if id != "frasco":
		user.world.note(user, "habilidad", id)
	else:
		user.world.note(user, "frasco")
	current = id
	done = false
	spin_t = 0.0
	dashed = {}
	user.state = "especial"
	user.state_t = 0.0
	user.blocking = false
	user.end_move()
	if user.model:
		user.model.replay()
	return ""


## Se llama cada paso mientras dura la habilidad; devuelve el movimiento.
func update(user, delta: float) -> Vector3:
	var info: Dictionary = DATA[current]
	var move := Vector3.ZERO
	if current == "embate" and is_instance_valid(victim):
		var to: Vector3 = victim.global_position - user.global_position
		to.y = 0
		if not done and to.length() > 1.5:
			move = to.normalized() * (to.length() - 1.4) / maxf(float(info["preparar"]) - user.state_t, delta)
		if user.boons.has("carga_doble"):
			for f in user.world.fighters.duplicate():
				if f.team != user.team and f.is_alive() and f != victim and not dashed.has(f) \
						and user.global_position.distance_to(f.global_position) < 1.8:
					dashed[f] = true
					_hit(user, f, 14.0 * user.damage_bonus() * POWER, 6.0)
	if current == "salto":
		var k := clampf(user.state_t / float(info["preparar"]), 0.0, 1.0)
		if not done:
			var to: Vector3 = aim - user.global_position
			to.y = 0
			move = to / maxf(float(info["preparar"]) - user.state_t, delta)
			if user.model:
				user.model.position.y = sin(PI * k) * 2.6
		elif user.model:
			user.model.position.y = 0.0
	if current == "torbellino":
		move = user.wish.limit_length(1.0) * user.base_speed * 0.85
		spin_t -= delta
		if done and spin_t <= 0.0:
			spin_t = 0.28
			_around(user, user.global_position, SPIN_RADIUS * user.reach_mult, 11.0 * user.damage_bonus() * POWER * (1.3 if _strong(user) else 1.0), 2.0, 0.0)
	if not done and user.state_t >= float(info["preparar"]):
		done = true
		_effect(user)
	if user.state_t >= float(info["dura"]):
		user.state = "libre"
		user.state_t = 0.0
		current = ""
		if user.model:
			user.model.position.y = 0.0
	return move


## ¿Tiene la mejora "potenciada" de la habilidad que está usando?
func _strong(user) -> bool:
	return user.boons.has("hab_%s_poder" % current)


func _around(user, at: Vector3, radius: float, amount: float, push: float, stun: float) -> void:
	for f in user.world.fighters.duplicate():
		if f.team != user.team and f.is_alive() and at.distance_to(f.global_position) <= radius:
			_hit(user, f, amount, push)
			if stun > 0.0 and f.is_alive():
				f.stun(stun)


func _effect(user) -> void:
	var world = user.world
	var strong := _strong(user)
	var power: float = user.damage_bonus() * POWER * (1.3 if strong else 1.0)
	match current:
		"filo_fuego", "filo_hielo", "filo_rayo", "filo_veneno":
			user.imbue(IMBUES[current], IMBUE_TIME + (7.0 if strong else 0.0))
			var color := Color(1.0, 0.45, 0.1) if current == "filo_fuego" else (Color(0.5, 0.85, 1.0) if current == "filo_hielo" \
				else (Color(0.95, 0.9, 0.35) if current == "filo_rayo" else Color(0.45, 0.95, 0.25)))
			world.sparks(user.global_position + Vector3(0, 1.3, 0), color, 45, 5.0)
			world.sound("desvio")
		"frasco":
			flasks -= 1
			user.heal(user.max_hp * flask_heal)
			if user.boons.has("trago"):
				user.buff_t = maxf(user.buff_t, 6.0)
			world.on_drink(user)
		"onda":
			var big: bool = user.boons.has("replica")
			var radius := WAVE_RADIUS * (1.4 if big else 1.0)
			world.shockwave(user.global_position, radius)
			_around(user, user.global_position, radius, 14.0 * power * (1.5 if big else 1.0), 12.0, 1.3)
		"remate":
			if is_instance_valid(victim) and victim.is_alive():
				# Un comandante no cae de un remate: pierde una buena parte de su vida.
				var amount: float = victim.max_hp * 0.18 if world.is_champion(victim) else victim.hp + 1.0
				world.on_finisher(victim, user)
				var at: Vector3 = victim.global_position
				_hit(user, victim, amount, 6.0)
				user.heal(35.0 if strong else 12.0)
				if user.boons.has("remate_fuego"):
					world.burst(user, at, 3.8, 34.0 * power, 8.0, victim)
		"embate":
			if is_instance_valid(victim) and victim.is_alive() and user.global_position.distance_to(victim.global_position) < 2.8:
				_hit(user, victim, 26.0 * power, 5.0)
				victim.stun(0.6)
		"saeta":
			var shots := 3 if user.boons.has("saetas") else 1
			for i in shots:
				world.shoot(user, 22.0 * power, (i - shots / 2) * 0.2)
		"manto":
			user.shield = user.max_hp * (0.55 if strong else 0.35)
			user.shield_t = 7.0
		"torbellino":
			world.sound("golpe")
		"grito":
			for p in world.players:
				if p.is_alive() and p.global_position.distance_to(user.global_position) <= 12.0:
					p.buff_t = 12.0 if strong else 8.0
					if user.boons.has("grito_vital"):
						p.heal(p.max_hp * 0.2)
			world.shockwave(user.global_position, 6.0)
			_around(user, user.global_position, 6.0, 1.0, 3.0, 0.7)
		"sombra":
			if is_instance_valid(victim) and victim.is_alive():
				var behind: Vector3 = victim.global_position - victim.forward() * 1.3
				user.global_position = world.safe_point(victim.global_position, behind)
				user.face(victim.global_position - user.global_position)
				_hit(user, victim, 36.0 * power, 3.0)
		"meteoro":
			world.meteor(user, aim, 70.0 * power)
			if user.boons.has("lluvia"):
				for i in 2:
					var side := Vector3(3.8, 0, 0).rotated(Vector3.UP, user.rotation.y + PI * i + 0.6)
					world.meteor(user, aim + side, 45.0 * power)
		"gancho":
			if is_instance_valid(victim) and victim.is_alive():
				var to: Vector3 = user.global_position - victim.global_position
				to.y = 0
				world.beam(user.global_position, victim.global_position, Color(0.7, 0.72, 0.8))
				_hit(user, victim, 12.0 * power, 0.0)
				if victim.is_alive() and not world.is_champion(victim):
					# Velocidad justa para frenar a un paso de ti.
					victim.knock = to.normalized() * sqrt(60.0 * maxf(to.length() - 1.6, 0.0))
					victim.stun(1.0)
		"llamarada":
			var ahead: Vector3 = user.forward()
			for i in 14:
				var spread := ahead.rotated(Vector3.UP, randf_range(-0.6, 0.6))
				world.sparks(user.global_position + spread * randf_range(1.0, FLAME_REACH) + Vector3(0, 0.8, 0), Color(1.0, 0.45, 0.08), 8, 3.0)
			for f in world.fighters.duplicate():
				var to: Vector3 = f.global_position - user.global_position
				to.y = 0
				if f.team != user.team and f.is_alive() and to.length() <= FLAME_REACH and (to.length() < 1.2 or ahead.angle_to(to.normalized()) < 0.75):
					_hit(user, f, 28.0 * power, 4.0)
					f.burn(6.0 * power, 4.0, user)
			world.sound("golpazo")
		"escarcha":
			world.shockwave(user.global_position, 5.5)
			world.sparks(user.global_position + Vector3(0, 1.0, 0), Color(0.55, 0.85, 1.0), 70, 8.0)
			_around(user, user.global_position, 5.5, 10.0 * power, 2.0, 3.4 if strong else 2.2)
			for f in world.fighters:
				if f.team != user.team and f.is_alive() and user.global_position.distance_to(f.global_position) <= 5.8:
					f.frost(4.0, user)
		"cuervos":
			crows_t = 11.0 if strong else 7.0
			crow_bite = 0.0
		"salto":
			world.shockwave(user.global_position, 3.6)
			_around(user, user.global_position, 3.6, 40.0 * power, 9.0, 1.0)
		"rayo":
			if is_instance_valid(victim) and victim.is_alive():
				var from: Vector3 = user.global_position
				var next = victim
				var struck := {}
				var amount := 30.0 * power
				while next and struck.size() < 5:
					struck[next] = true
					world.beam(from, next.global_position, Color(0.6, 0.85, 1.0))
					from = next.global_position
					_hit(user, next, amount, 3.0)
					amount *= 0.85
					next = _nearest_unstruck(user, from, struck)
				world.sound("desvio")
		"sed":
			drain_t = 12.0 if strong else 8.0
			world.sparks(user.global_position + Vector3(0, 1.4, 0), Color(0.9, 0.1, 0.2), 40, 5.0)
		"juicio":
			world.shockwave(user.global_position, JUDGEMENT_RADIUS)
			world.shockwave(user.global_position, JUDGEMENT_RADIUS * 0.55)
			world.sparks(user.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.55, 0.2), 120, 12.0)
			_around(user, user.global_position, JUDGEMENT_RADIUS, 95.0 * power, 10.0, 1.2)


func _nearest_unstruck(user, from: Vector3, struck: Dictionary):
	var best = null
	var dist := 8.0
	for f in user.world.fighters:
		if f.team != user.team and f.is_alive() and not struck.has(f) and from.distance_to(f.global_position) < dist:
			dist = from.distance_to(f.global_position)
			best = f
	return best


## Daño de habilidad: no rellena la Furia.
func _hit(user, foe, amount: float, push: float) -> void:
	var result: String = foe.take_hit(user, amount, {"arma": "habilidad", "habilidad": current, "sin_bloqueo": true, "empuje": push})
	user.no_fury = true
	user.hit_landed.emit(user, foe, result, amount)
	user.no_fury = false
