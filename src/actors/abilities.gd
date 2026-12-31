## Las habilidades del jugador y la Furia que las paga. Sin azar.
extends RefCounted

const ORDER := ["onda", "remate", "embate", "saeta", "manto", "torbellino", "grito", "sombra", "meteoro"]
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
	"torbellino": {"nombre": "Torbellino", "nivel": 4, "desc": "Giras con el arma mientras te mueves, cortando todo.",
		"coste": 40.0, "espera": 10.0, "preparar": 0.15, "dura": 1.5, "anim": "2H_Melee_Attack_Spinning"},
	"grito": {"nombre": "Grito de guerra", "nivel": 5, "desc": "Tú y tus compañeros hacen 35% más daño. Aturde a los cercanos.",
		"coste": 35.0, "espera": 18.0, "preparar": 0.35, "dura": 0.8, "anim": "Cheer"},
	"sombra": {"nombre": "Paso sombrío", "nivel": 7, "desc": "Apareces a la espalda de un enemigo y lo apuñalas.",
		"coste": 30.0, "espera": 7.0, "preparar": 0.18, "dura": 0.6, "anim": "1H_Melee_Attack_Slice_Diagonal"},
	"meteoro": {"nombre": "Meteoro", "nivel": 9, "desc": "Cae fuego sobre tu objetivo: enorme daño en área.",
		"coste": 60.0, "espera": 16.0, "preparar": 0.5, "dura": 1.0, "anim": "Spellcast_Long"},
	"frasco": {"nombre": "Frasco", "nivel": 1, "desc": "Bebes y recuperas vida.",
		"coste": 0.0, "espera": 1.0, "preparar": 0.55, "dura": 0.9, "anim": "Use_Item"},
}
const MAX_FURY := 100.0
const WAVE_RADIUS := 4.5
const SPIN_RADIUS := 3.1
const METEOR_RADIUS := 4.0
const NEEDS_FOE := ["remate", "embate", "sombra"]

var fury := 0.0
var cooldowns := {}
var current := ""
var done := false
var victim  # objetivo del remate, la carga o el paso sombrío
var aim := Vector3.ZERO  # dónde caerá el meteoro
var spin_t := 0.0
var flasks := 2
var max_flasks := 2
var flask_heal := 0.4
var cooldown_mult := 1.0


static func unlocked(level: int) -> Array:
	return ORDER.filter(func(id): return DATA[id]["nivel"] <= level)


func gain(amount: float) -> void:
	fury = clampf(fury + amount, 0.0, MAX_FURY)


func tick(delta: float) -> void:
	for id in cooldowns:
		cooldowns[id] = maxf(0.0, cooldowns[id] - delta)


func ready_to(id: String) -> bool:
	return fury >= float(DATA[id]["coste"]) and float(cooldowns.get(id, 0.0)) <= 0.0


## Un enemigo se puede rematar si está muy herido, o aturdido y a media vida.
static func can_finish(foe) -> bool:
	return foe.is_alive() and (foe.hp <= foe.max_hp * 0.35 or (foe.state == "aturdido" and foe.hp <= foe.max_hp * 0.5))


## Elige objetivo: el fijado si sirve; si no, el más cercano que sirva.
func pick(user, id: String):
	var reach := 3.8 if id == "remate" else 12.0
	var best = null
	var dist := reach
	for f in user.world.fighters:
		if f.team == user.team or not f.is_alive() or (id == "remate" and not can_finish(f)):
			continue
		var d: float = user.global_position.distance_to(f.global_position)
		if f == user.target and d <= reach:
			return f
		if d < dist:
			dist = d
			best = f
	return best


## Devuelve "" si se usó, o el motivo por el que no.
func try_use(user, id: String) -> String:
	var info: Dictionary = DATA[id]
	var recovering: bool = user.state == "ataque" and user.state_t > user.windup_time() + float(user.weapon["golpe"])
	if user.state != "libre" and not recovering:
		return "ocupado"
	if float(cooldowns.get(id, 0.0)) > 0.0:
		return "%s aún no está lista." % info["nombre"]
	if id == "frasco":
		if flasks <= 0:
			return "No te quedan frascos: bebe de una fuente."
		if user.hp >= user.max_hp:
			return "Ya tienes la vida llena."
	if fury < float(info["coste"]):
		return "Te falta Furia: pelea para llenarla."
	victim = null
	if id in NEEDS_FOE:
		victim = pick(user, id)
		if not victim:
			return "No hay a quién rematar: hiérelo más o desvía su golpe." if id == "remate" else "No hay enemigos a tu alcance."
		user.face(victim.global_position - user.global_position)
		if id == "remate":
			if victim.has_method("interrupt"):
				victim.interrupt()  # corta el ataque especial
			victim.stun(1.2)
	else:
		var foe = user.target if user.target else (pick(user, id) if id == "meteoro" else null)
		if foe:
			user.face(foe.global_position - user.global_position)
		elif not user.brain.is_valid():
			user.face(Vector3.FORWARD.rotated(Vector3.UP, user.cam_yaw))
		aim = foe.global_position if foe else user.global_position + user.forward() * 6.0
	fury -= float(info["coste"])
	cooldowns[id] = float(info["espera"]) * cooldown_mult
	if id != "frasco":
		user.world.note(user, "habilidad", id)
	current = id
	done = false
	spin_t = 0.0
	user.state = "especial"
	user.state_t = 0.0
	user.blocking = false
	if user.model:
		user.model.replay()
	return ""


## Se llama cada paso mientras dura la habilidad; devuelve el movimiento.
func update(user, delta: float) -> Vector3:
	var info: Dictionary = DATA[current]
	var move := Vector3.ZERO
	if current == "embate" and not done and is_instance_valid(victim):
		var to: Vector3 = victim.global_position - user.global_position
		to.y = 0
		if to.length() > 1.5:
			move = to.normalized() * (to.length() - 1.4) / maxf(float(info["preparar"]) - user.state_t, delta)
	if current == "torbellino":
		move = user.wish.limit_length(1.0) * user.base_speed * 0.85
		spin_t -= delta
		if done and spin_t <= 0.0:
			spin_t = 0.28
			_around(user, user.global_position, SPIN_RADIUS, 11.0 * user.damage_bonus(), 2.0, 0.0)
	if not done and user.state_t >= float(info["preparar"]):
		done = true
		_effect(user)
	if user.state_t >= float(info["dura"]):
		user.state = "libre"
		user.state_t = 0.0
		current = ""
	return move


func _around(user, at: Vector3, radius: float, amount: float, push: float, stun: float) -> void:
	for f in user.world.fighters.duplicate():
		if f.team != user.team and f.is_alive() and at.distance_to(f.global_position) <= radius:
			_hit(user, f, amount, push)
			if stun > 0.0:
				f.stun(stun)


func _effect(user) -> void:
	match current:
		"frasco":
			flasks -= 1
			user.heal(user.max_hp * flask_heal)
		"onda":
			user.world.shockwave(user.global_position, WAVE_RADIUS)
			_around(user, user.global_position, WAVE_RADIUS, 14.0 * user.damage_bonus(), 12.0, 1.3)
		"remate":
			if is_instance_valid(victim) and victim.is_alive():
				# Un comandante no cae de un remate: pierde una buena parte de su vida.
				var amount: float = victim.max_hp * 0.18 if victim == user.world.boss else victim.hp + 1.0
				user.world.on_finisher(victim)
				_hit(user, victim, amount, 6.0)
				user.heal(12.0)
		"embate":
			if is_instance_valid(victim) and victim.is_alive() and user.global_position.distance_to(victim.global_position) < 2.8:
				_hit(user, victim, 26.0 * user.damage_bonus(), 5.0)
				victim.stun(0.6)
		"saeta":
			user.world.shoot(user, 22.0 * user.damage_bonus())
		"manto":
			user.shield = user.max_hp * 0.35
			user.shield_t = 7.0
		"torbellino":
			user.world.sound("golpe")
		"grito":
			for p in user.world.players:
				if p.is_alive() and p.global_position.distance_to(user.global_position) <= 12.0:
					p.buff_t = 8.0
			user.world.shockwave(user.global_position, 6.0)
			_around(user, user.global_position, 6.0, 1.0, 3.0, 0.7)
		"sombra":
			if is_instance_valid(victim) and victim.is_alive():
				var behind: Vector3 = victim.global_position - victim.forward() * 1.3
				user.global_position = user.world.safe_point(victim.global_position, behind)
				user.face(victim.global_position - user.global_position)
				_hit(user, victim, 36.0 * user.damage_bonus(), 3.0)
		"meteoro":
			user.world.meteor(user, aim, 70.0 * user.damage_bonus())


## Daño de habilidad: no rellena la Furia.
func _hit(user, foe, amount: float, push: float) -> void:
	var result: String = foe.take_hit(user, amount, {"arma": "habilidad", "sin_bloqueo": true, "empuje": push})
	user.no_fury = true
	user.hit_landed.emit(user, foe, result, amount)
	user.no_fury = false
