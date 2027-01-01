## La crónica: la memoria del mundo, guardada en disco entre asaltos.
## Quién te venció, a quién heriste, quién huyó, quién manda y cómo es la fortaleza.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const Habits = preload("res://src/core/habits.gd")
const Foes = preload("res://src/core/foes.gd")
const Levels = preload("res://src/core/levels.gd")
const Weapons = preload("res://src/core/weapons.gd")

const PATH := "user://cronica.json"
const RUN_FORMAT := 4  # un asalto guardado con otro formato ya no encaja en el mapa
## Qué aprende quien sobrevive a cada arma: [táctica, cuánto cambia, cómo se cuenta].
const WOUND_LESSONS := {
	"espada": ["bloqueo", 0.3, "se cubre de tu espada"], "martillo": ["esquiva", 0.3, "esquiva tu martillo"],
	"lanza": ["distancia", -0.45, "se pega a ti para anular la lanza"], "dagas": ["bloqueo", 0.2, "no te deja clavar las dagas"],
	"mandoble": ["esquiva", 0.2, "no se deja alcanzar por tu mandoble"], "hacha": ["esquiva", 0.25, "teme tu hacha"],
	"ballesta": ["distancia", -0.4, "se te echa encima para que no dispares"], "guadana": ["distancia", 0.25, "se aparta de tu guadaña"],
	"mayal": ["esquiva", 0.2, "no se fía de tu mayal"], "estoque": ["bloqueo", 0.2, "adivina tus estocadas"],
	"guanteletes": ["distancia", 0.3, "no te deja acercarte"], "alabarda": ["distancia", -0.35, "se mete dentro del alcance de tu alabarda"],
	"baculo": ["distancia", -0.4, "corre hacia ti antes de que lances fuego"], "sable": ["bloqueo", 0.2, "frena tus tajos curvos"],
}
## Oficios que un capitán puede tener (los animales no son capitanes de salida).
const NO_CAPTAIN := ["portabrasas", "alimana", "mimico"]
const PLACES := ["Umbral Pálido", "Torre de la Vigilia", "Bastión Hundido", "Alcázar de Sal", "La Campana Rota", "Fuerte Insomne"]

static var _writing := -1  # tarea que está escribiendo en disco
var path := PATH
var data: Dictionary = {}


func new_world(world_seed: String) -> void:
	data = {"version": 1, "semilla_mundo": world_seed, "siguiente": 0, "comandante": "", "enemigos": {},
		"relaciones": [], "historia": [], "asalto": null, "victorias": 0, "muertes": 0, "nivel": 1,
		"fortaleza": {"nivel": 0, "nombre": PLACES[0], "rasgos": [], "color": "carmesí"}}
	_replenish()
	_crown(_strongest())
	log_event("Comienza la crónica. %s manda en %s." % [commander()["nombre"], data["fortaleza"]["nombre"]])


## Nivel de campaña: sube al vencer al comandante.
func level() -> int:
	var saved = data.get("nivel")
	if saved is float or saved is int:
		return maxi(1, int(saved))
	return int(data.get("victorias", 0)) + 1


func exists() -> bool:
	flush()
	return FileAccess.file_exists(path)


func load_file() -> bool:
	flush()
	if not exists():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	_upgrade(parsed)
	if not _valid(parsed):
		# Archivo dañado: se guarda aparte para no perderlo.
		DirAccess.copy_absolute(path, path + ".dañado")
		return false
	data = parsed
	return true


## Las crónicas de versiones anteriores no traían oficios ni rarezas.
func _upgrade(d) -> void:
	if not (d is Dictionary and d.get("enemigos") is Dictionary):
		return
	for e in d["enemigos"].values():
		if e is Dictionary:
			if not e.has("tipo") or not Foes.DATA.has(e["tipo"]):
				e["tipo"] = "soldado"
			if not e.has("afijos"):
				e["afijos"] = []
			if not e.has("don") or (e["don"] != "" and not EnemyGen.DONES.has(e["don"])):
				e["don"] = ""


func _knowledge() -> Dictionary:
	var known = data.get("saber")
	if not known is Dictionary:
		known = {}
	var reports = known.get("informes", 0.0)
	return {"habitos": Habits.clean(known.get("habitos")), "informes": float(reports) if reports is float or reports is int else 0.0}


## Alguien que vio cómo peleas lo cuenta. Desde ahí, los demás se preparan.
func learn(seen: Dictionary) -> void:
	var known := _knowledge()
	data["saber"] = {"habitos": Habits.merge(known["habitos"], seen), "informes": minf(known["informes"] + 1.0, Habits.FULL + 1.0)}


## Lo que sabe de cada persona que ha peleado aquí, por el nombre de su personaje. Lo viejo se va
## olvidando al volver, así que cambiar de estilo los descoloca.
func recall(who: String) -> Dictionary:
	var people = data.get("personas")
	if not (people is Dictionary and people.get(who) is Dictionary):
		return Habits.empty()
	return Habits.merge(people[who], Habits.empty())


func keep_person(who: String, seen: Dictionary) -> void:
	if who == "":
		return
	if not data.get("personas") is Dictionary:
		data["personas"] = {}
	data["personas"][who] = Habits.clean(seen)
	while data["personas"].size() > 12:  # solo los últimos que vinieron
		data["personas"].erase(data["personas"].keys()[0])


## Lo que la fortaleza sabe de ti.
func lore() -> Dictionary:
	var known := _knowledge()
	return Habits.lore(known["habitos"], known["informes"])


## Alguien derroca al comandante sin ayuda tuya y se queda con el mando.
func usurp(e: Dictionary) -> void:
	var old: Dictionary = commander()
	old["vivo"] = false
	e["nivel"] = mini(maxi(int(e["nivel"]) + 1, int(old["nivel"])), level() + 3)
	_crown(e)
	log_event("%s derrocó a %s y tomó el mando." % [e["nombre"], old["nombre"]])
	_replenish()
	save()


## Dos de los suyos pelearon y uno cayó: el otro sale más fuerte.
func duel(winner: Dictionary, loser: Dictionary) -> void:
	winner["nivel"] = mini(int(winner["nivel"]) + 1, level() + 3)
	loser["vivo"] = false
	log_event("%s acabó con %s en una pelea entre ellos." % [winner["nombre"], loser["nombre"]])
	save()


## Comprueba que el guardado esté completo. Un asalto a medias dañado solo se descarta.
func _valid(d) -> bool:
	if not (d is Dictionary):
		return false
	var shape := {"version": TYPE_FLOAT, "semilla_mundo": TYPE_STRING, "siguiente": TYPE_FLOAT, "comandante": TYPE_STRING,
		"enemigos": TYPE_DICTIONARY, "relaciones": TYPE_ARRAY, "historia": TYPE_ARRAY, "victorias": TYPE_FLOAT,
		"muertes": TYPE_FLOAT, "fortaleza": TYPE_DICTIONARY}
	for key in shape:
		if typeof(d.get(key)) != shape[key]:
			return false
	if not d["enemigos"].has(d["comandante"]) or not d["fortaleza"].has_all(["nivel", "nombre", "rasgos", "color"]):
		return false
	var fields: Array = EnemyGen.make("x", "x").keys()
	for e in d["enemigos"].values():
		if not (e is Dictionary) or not e.has_all(fields):
			return false
	for rel in d["relaciones"]:
		if not (rel is Dictionary) or not rel.has_all(["a", "b", "tipo"]):
			return false
	var run = d.get("asalto")
	if not (run is Dictionary) or not run.has_all(["semilla", "vida", "vida_max", "dano", "arma", "muertos", "usados", "visitadas", "sala"]) \
			or int(run.get("formato", 0)) != RUN_FORMAT:
		d["asalto"] = null
	return true


## Escribe primero en un temporal para no perder la partida si se cierra a medias.
## Con `later` la escritura va aparte: en Windows puede tardar y congelaba la partida del anfitrión.
func save(later := false) -> void:
	if path == "":
		return
	flush()  # nunca dos escrituras a la vez
	var text := JSON.stringify(data, "\t")
	if later:
		_writing = WorkerThreadPool.add_task(_write.bind(path, text))
	else:
		_write(path, text)


## Espera a que termine la escritura pendiente.
static func flush() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1


static func _write(to: String, text: String) -> void:
	var file := FileAccess.open(to + ".tmp", FileAccess.WRITE)
	if not file:
		push_error("No se pudo guardar la crónica")
		return
	file.store_string(text)
	file.close()
	DirAccess.rename_absolute(to + ".tmp", to)


func log_event(text: String) -> void:
	data["historia"].append(text)
	if data["historia"].size() > 200:
		data["historia"].pop_front()


func enemy(id: String) -> Dictionary:
	return data["enemigos"].get(id, {})


func commander() -> Dictionary:
	return enemy(data["comandante"])


func living() -> Array:
	return data["enemigos"].values().filter(func(e): return e["vivo"])


## La fortaleza guarda más capitanes cuanto más alto el nivel; los nuevos traen oficios y dones.
func _replenish() -> void:
	while living().size() < Levels.roster(level()):
		var id := "c%d" % int(data["siguiente"])
		data["siguiente"] = int(data["siguiente"]) + 1
		var others: Array = living().map(func(e): return e["id"])
		var e := EnemyGen.make(data["semilla_mundo"], id, true)
		_assign_role(e, SeedUtil.rng(data["semilla_mundo"], "oficio " + id))
		data["enemigos"][id] = e
		Relations.link(data["relaciones"], data["semilla_mundo"], id, others)


func _assign_role(e: Dictionary, r: RandomNumberGenerator) -> void:
	if level() < 3:
		return
	if r.randf() < 0.6:
		_learn_job(e, Foes.pick(r, level(), _not_captains()))
	var dones := EnemyGen.dones_at(level())
	if not dones.is_empty() and r.randf() < minf(0.2 + 0.03 * level(), 0.7):
		e["don"] = SeedUtil.pick(r, dones)


static func _not_captains() -> Array:
	return NO_CAPTAIN + Foes.DATA.keys().filter(func(id): return Foes.is_beast(id))


func _learn_job(e: Dictionary, job: String) -> void:
	e["tipo"] = job
	var info: Dictionary = Foes.DATA[job]
	if info["cuerpo"] != "":
		e["cuerpo"] = info["cuerpo"]
	if info["arma"] != "":
		e["arma"] = info["arma"]


func _strongest() -> Dictionary:
	var best: Dictionary = {}
	for e in living():
		if best.is_empty() or int(e["nivel"]) * 10 + int(e["victorias"]) > int(best["nivel"]) * 10 + int(best["victorias"]):
			best = e
	return best


func _crown(e: Dictionary) -> void:
	data["comandante"] = e["id"]
	var fort: Dictionary = data["fortaleza"]
	fort["color"] = e["color"]
	var traits := {"temerario": ["guardias"], "orgulloso": ["guardias"], "cauto": ["barricadas"],
		"cobarde": ["barricadas", "trampas"], "astuto": ["trampas"], "rencoroso": ["trampas", "guardias"],
		"fanatico": ["guardias", "trampas"], "sadico": ["trampas"], "paciente": ["barricadas"]}
	fort["rasgos"] = traits.get(e["personalidad"], [])


## Un soldado que sobrevive a algo importante pasa a ser capitán con nombre propio.
func remember(e: Dictionary) -> Dictionary:
	if data["enemigos"].has(e["id"]):
		return data["enemigos"][e["id"]]
	var id := "c%d" % int(data["siguiente"])
	data["siguiente"] = int(data["siguiente"]) + 1
	var others: Array = living().map(func(x): return x["id"])
	var copy: Dictionary = e.duplicate(true)
	copy["id"] = id
	copy["capitan"] = true
	copy.erase("invocado")
	if copy.get("tipo") in NO_CAPTAIN or Foes.is_beast(str(copy.get("tipo", ""))):  # quien vive para estallar no llega a capitán así
		copy["tipo"] = "soldado"
	var r := SeedUtil.rng(data["semilla_mundo"], "apodo " + id)
	copy["nombre"] = "%s %s" % [e["nombre"], SeedUtil.pick(r, EnemyGen.EPITHETS)]
	var dones := EnemyGen.dones_at(level())
	if copy.get("don", "") == "" and not dones.is_empty() and r.randf() < 0.45:
		copy["don"] = SeedUtil.pick(r, dones)  # sobrevivir enseña algo
	data["enemigos"][id] = copy
	Relations.link(data["relaciones"], data["semilla_mundo"], id, others)
	log_event("Un soldado gana nombre propio: %s." % copy["nombre"])
	return copy


func wounded(e: Dictionary, weapon: String) -> void:
	e["heridas"].append(weapon)
	if e["heridas"].size() > 3:
		e["heridas"].pop_front()


func fled(e: Dictionary) -> Dictionary:
	var kept := remember(e)
	kept["huidas"] = int(kept["huidas"]) + 1
	log_event("%s huyó de ti." % kept["nombre"])
	save()
	return kept


func killed(e: Dictionary) -> void:
	e["vivo"] = false
	if data["enemigos"].has(e["id"]):
		log_event("Derrotaste a %s." % e["nombre"])
		save()


## Devuelve el resumen para la pantalla de derrota. `killer` vacío = trampas.
func player_died(killer: Dictionary) -> String:
	data["muertes"] = int(data["muertes"]) + 1
	data["asalto"] = null
	var fort: Dictionary = data["fortaleza"]
	var old: Dictionary = commander()
	var text := ""
	if killer.is_empty():
		text = "Las trampas acabaron contigo. %s sigue al mando." % old["nombre"]
	elif Foes.is_beast(str(killer.get("tipo", ""))):
		text = "Las fauces de %s acabaron contigo. %s sigue al mando." % [killer.get("nombre", "una bestia"), old["nombre"]]
	else:
		var victor := remember(killer)
		victor["victorias"] = int(victor["victorias"]) + 1
		if victor["id"] == old["id"]:
			victor["nivel"] = mini(int(victor["nivel"]) + 1, level() + 3)
			text = "%s te ha vuelto a vencer y se hace más fuerte (nivel %d)." % [victor["nombre"], victor["nivel"]]
		else:
			# Se hace más fuerte, pero sin dispararse: si no, tras varias muertes sería imposible.
			victor["nivel"] = mini(maxi(int(victor["nivel"]) + 2, int(old["nivel"]) + 1), level() + 3)
			text = "%s te mató y asciende a comandante. %s queda relegado." % [victor["nombre"], old["nombre"]]
		_crown(victor)
	fort["nivel"] = int(fort["nivel"]) + 1
	fort["nombre"] = PLACES[int(fort["nivel"]) % PLACES.size()]
	text += "\nLa fortaleza cambia: ahora es %s." % fort["nombre"]
	log_event(text.replace("\n", " "))
	_replenish()
	save()
	return text


func victory() -> String:
	var old: Dictionary = commander()
	old["vivo"] = false
	data["nivel"] = level() + 1
	data["victorias"] = int(data["victorias"]) + 1
	var known := _knowledge()  # con el comandante se pierde parte de lo que sabían
	data["saber"] = {"habitos": known["habitos"], "informes": known["informes"] * 0.5}
	data["asalto"] = null
	var fort: Dictionary = data["fortaleza"]
	fort["nivel"] = int(fort["nivel"]) + 1
	fort["nombre"] = PLACES[int(fort["nivel"]) % PLACES.size()]
	_captains_learn()
	_replenish()
	_crown(_strongest())
	var text := "Cayó el comandante %s.\n%s toma el mando en %s." % [old["nombre"], commander()["nombre"], fort["nombre"]]
	log_event(text.replace("\n", " "))
	save()
	return text


## Cómo cambia su forma de pelear por personalidad, fortaleza y recuerdos.
func tactics(e: Dictionary) -> Dictionary:
	var t := {"agresion": 1.0, "bloqueo": 0.2, "esquiva": 0.12, "distancia": 1.0, "dano": 1.0, "vida": 1.0,
		"velocidad": 1.0, "huye": 0.0, "notas": []}
	match e["personalidad"]:
		"temerario":
			t["agresion"] = 1.5
			t["bloqueo"] = 0.08
		"cauto":
			t["agresion"] = 0.75
			t["bloqueo"] = 0.45
			t["distancia"] = 1.15
		"cobarde":
			t["esquiva"] = 0.25
			t["huye"] = 0.4
		"astuto":
			t["esquiva"] = 0.4
		"orgulloso":
			t["vida"] = 1.15
		"fanatico":
			t["agresion"] = 1.3
			t["vida"] = 1.1
		"sadico":
			t["agresion"] = 1.2
			t["dano"] = 1.1
		"paciente":
			t["agresion"] = 0.8
			t["bloqueo"] = 0.35
			t["esquiva"] = 0.25
		"rencoroso":
			if not e["heridas"].is_empty():
				t["agresion"] = 1.6
				t["dano"] = 1.15
	if e["personalidad"] in ["astuto", "cauto", "temerario", "rencoroso"] and e["capitan"]:
		t["huye"] = 0.2
	match e["fortaleza"]:
		"veloz":
			t["velocidad"] = 1.25
		"guardian":
			t["bloqueo"] += 0.25
		"vigoroso":
			t["vida"] *= 1.35
	if e["debilidad"] == "lento":
		t["velocidad"] *= 0.82

	if e.get("don", "") == "escurridizo":
		t["esquiva"] += 0.35

	var notes: Array = t["notas"]
	var learned: Array = []
	for weapon in e["heridas"]:
		if weapon in learned or not WOUND_LESSONS.has(weapon):
			continue
		learned.append(weapon)
		var lesson: Array = WOUND_LESSONS[weapon]
		if lesson[0] == "distancia":
			t["distancia"] *= 1.0 + float(lesson[1])
			if float(lesson[1]) < 0.0:
				t["esquiva"] += 0.1
		else:
			t[lesson[0]] += float(lesson[1])
		notes.append(lesson[2])
	if int(e["victorias"]) > 0:
		var nerve: float = lerpf(0.35, 1.0, Levels.settled(level()))  # al principio se crece menos
		t["agresion"] += 0.3 * nerve
		t["dano"] += 0.1 * mini(int(e["victorias"]), 3) * nerve
		notes.append("confiado tras vencerte")
	if int(e["huidas"]) > 0:
		t["huye"] = 0.0
		t["dano"] += 0.15
		notes.append("no volverá a huir")
	return t


## Lo que dice al verte. Vacío si no tiene nada que decir.
func greeting(e: Dictionary) -> String:
	if Foes.is_beast(str(e.get("tipo", ""))):
		return ""
	if int(e["victorias"]) > 0:
		return "Ya te enterré una vez. Puedo hacerlo otra."
	if "martillo" in e["heridas"]:
		return "Todavía me zumba el cráneo por tu martillo. No me volverás a alcanzar."
	if "lanza" in e["heridas"]:
		return "Me costó un ojo tu lanza. Esta vez no tendrás distancia."
	if "espada" in e["heridas"]:
		return "Me marcaste la cara con esa espada. Ya me sé tus tajos."
	if not e["heridas"].is_empty() and Weapons.DATA.has(e["heridas"][-1]):
		return "Tu %s me dejó huella. No te va a servir dos veces." % Weapons.DATA[e["heridas"][-1]]["nombre"].to_lower()
	if int(e["huidas"]) > 0:
		return "Antes corrí. Hoy no."
	if not e["capitan"]:
		return ""
	return {"temerario": "¡Por fin algo que romper!", "cauto": "Acércate. Yo puedo esperar.",
		"rencoroso": "Anotaré cada golpe que me des.", "cobarde": "¿No puedes molestar a otro?",
		"astuto": "Te vi entrar hace rato.", "orgulloso": "Recuerda mi nombre: %s." % e["nombre"],
		"fanatico": "¡La ceniza me reclama, pero antes vienes conmigo!", "sadico": "Voy a disfrutar cada segundo.",
		"paciente": "Tengo todo el tiempo del mundo."}.get(e["personalidad"], "")


## Al caer un comandante, algunos capitanes que quedan aprenden algo de la derrota.
func _captains_learn() -> void:
	var newest := Foes.newest(level())
	for e in living():
		if e["id"] == data["comandante"]:
			continue
		var r := SeedUtil.rng(data["semilla_mundo"], "aprende %s %d" % [e["id"], level()])
		if newest != "" and not newest in _not_captains() and e["tipo"] == "soldado" and r.randf() < 0.35:
			_learn_job(e, newest)
		var dones := EnemyGen.dones_at(level())
		if e.get("don", "") == "" and not dones.is_empty() and r.randf() < 0.2:
			e["don"] = SeedUtil.pick(r, dones)
