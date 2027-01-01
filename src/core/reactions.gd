## Combinaciones de estados: dos estados a la vez sobre un enemigo reaccionan y se gastan.
## Solo lo calcula el anfitrión (o tú si juegas solo).
extends RefCounted

const COOLDOWN := 4.0  # por enemigo, para que no se encadene sin parar
const CHAMPION := 0.35  # a jefes y cazadores les quita menos

## En orden: si hay tres estados a la vez sale la primera pareja. "dano" es parte de su vida máxima.
const LIST := [
	{"estados": ["fuego", "hielo"], "nombre": "¡Choque térmico!", "dano": 0.26, "radio": 0.0, "color": Color(1.0, 0.75, 0.55),
		"texto": "Fuego + hielo: golpe enorme a ese enemigo."},
	{"estados": ["fuego", "veneno"], "nombre": "¡Estallido tóxico!", "dano": 0.18, "radio": 3.2, "color": Color(0.75, 0.95, 0.2),
		"texto": "Fuego + veneno: explota y daña a los de al lado."},
	{"estados": ["hielo", "rayo"], "nombre": "¡Conducción!", "dano": 0.1, "radio": 3.5, "aturde": 1.4, "color": Color(0.6, 0.9, 1.0),
		"texto": "Hielo + rayo: aturde al grupo."},
	{"estados": ["fuego", "rayo"], "nombre": "¡Sobrecarga!", "dano": 0.14, "radio": 3.5, "empuje": 14.0, "color": Color(1.0, 0.6, 0.2),
		"texto": "Fuego + rayo: explosión que lanza a todos."},
	{"estados": ["hielo", "veneno"], "nombre": "¡Parálisis!", "dano": 0.08, "radio": 0.0, "aturde": 2.4, "color": Color(0.5, 1.0, 0.8),
		"texto": "Hielo + veneno: lo deja tieso un buen rato."},
	{"estados": ["veneno", "rayo"], "nombre": "¡Contagio!", "dano": 0.1, "radio": 5.0, "contagia": true, "color": Color(0.6, 1.0, 0.35),
		"texto": "Veneno + rayo: el veneno salta a los cercanos."},
]


static func help() -> String:
	return "\n".join(LIST.map(func(r): return r["texto"]))


static func has(foe, state: String) -> bool:
	match state:
		"fuego":
			return foe.burn_t > 0.0
		"veneno":
			return foe.poison_t > 0.0
		"hielo":
			return foe.frost_t > 0.0
		_:
			return foe.shock_t > 0.0


static func tick(run, delta: float) -> void:
	for foe in run.fighters.duplicate():
		if not is_instance_valid(foe) or foe in run.players or foe.team == 0 or not foe.is_alive() or foe.kind() == "sello":
			continue
		# Chispas de vez en cuando para ver quién está helado o electrizado.
		if (foe.frost_t > 0.0 or foe.shock_t > 0.0) and randf() < delta * 5.0:
			var tint := Color(1.0, 0.95, 0.35) if foe.shock_t > 0.0 else Color(0.55, 0.85, 1.0)
			run.sparks(foe.global_position + Vector3(0, 1.4, 0), tint, 5, 2.0)
		foe.frost_t = maxf(foe.frost_t - delta, 0.0)
		foe.shock_t = maxf(foe.shock_t - delta, 0.0)
		foe.combo_wait = maxf(foe.combo_wait - delta, 0.0)
		if foe.combo_wait > 0.0 or foe.untouchable():
			continue
		for reaction in LIST:
			if reaction["estados"].all(func(s): return has(foe, s)):
				_react(run, foe, reaction)
				break


static func _react(run, foe, reaction: Dictionary) -> void:
	var source = _source(run, foe, reaction["estados"])
	if source == null:
		return
	var at: Vector3 = foe.global_position
	var poison: float = foe.poison_dps / maxi(foe.poison_stacks, 1)
	for state in reaction["estados"]:
		match state:
			"fuego":
				foe.burn_t = 0.0
			"veneno":
				foe.poison_t = 0.0
				foe.poison_stacks = 0
			"hielo":
				foe.frost_t = 0.0
				foe.slow_t = 0.0
			"rayo":
				foe.shock_t = 0.0
	foe.combo_wait = COOLDOWN
	run.float_text(at + Vector3(0, 3.2, 0), reaction["nombre"], reaction["color"])
	run.sparks(at + Vector3(0, 1.2, 0), reaction["color"], 30, 6.0)
	var radius: float = reaction["radio"]
	if radius > 0.0:
		run.shockwave(at, radius)
	run.sound("reaccion")
	var targets: Array = [foe]
	for other in run.fighters:
		if radius > 0.0 and other != foe and is_instance_valid(other) and not other in run.players and other.team != 0 \
				and other.is_alive() and other.kind() != "sello" and not other.untouchable() and other.global_position.distance_to(at) <= radius:
			targets.append(other)
	for target in targets:
		var champion: bool = run.is_champion(target)
		# Los de al lado reciben la mitad que el que reacciona.
		var amount: float = target.max_hp * float(reaction["dano"]) * (1.0 if target == foe else 0.5) * (CHAMPION if champion else 1.0)
		if reaction.has("aturde"):
			target.stun(float(reaction["aturde"]))
		if reaction.has("empuje") and not champion and not target.sturdy:
			var away: Vector3 = target.global_position - (at if target != foe else source.global_position)
			away.y = 0
			target.knock = away.normalized() * float(reaction["empuje"])
		if reaction.has("contagia") and target != foe:
			target.poison(poison, 5.0, source)
		# El comandante no se salta su transformación: en la primera fase la reacción no lo remata.
		if target == run.boss and target.phase == 1:
			amount = clampf(amount, 0.0, maxf(target.hp - target.max_hp * 0.45, 0.0))
		target.direct_damage(amount, source)


## El jugador que puso alguno de los dos estados que reaccionan.
static func _source(run, foe, states: Array):
	var by := {"fuego": foe.burn_source, "veneno": foe.poison_source, "hielo": foe.frost_source, "rayo": foe.shock_source}
	for state in states:
		var source = by[state]
		if source != null and is_instance_valid(source) and source in run.players:
			return source
	return null
