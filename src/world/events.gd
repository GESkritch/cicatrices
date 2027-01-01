## Sucesos del asalto: cofres mímico, mercader, sala de desafío y cacería.
## Dónde cae cada cosa sale solo de la semilla, así que es igual en todos los PC. Decide el anfitrión;
## el invitado solo lo ve.
extends Node3D

const SeedUtil = preload("res://src/core/seed_util.gd")
const MapGen = preload("res://src/core/map_gen.gd")
const Shop = preload("res://src/core/shop.gd")
const Levels = preload("res://src/core/levels.gd")
const Foes = preload("res://src/core/foes.gd")
const Keys = preload("res://src/core/keys.gd")
const Body = preload("res://src/actors/body.gd")
const Model = preload("res://src/actors/model.gd")
const Fortress = preload("res://src/world/fortress.gd")

const MIMIC_CHANCE := 0.07
const SHOP_REACH := 3.0
const SHOP_LEAVE := 4.5  # más lejos que esto, el mercader deja de atenderte
const TOTEM_REACH := 2.6
const WELL_REACH := 2.6
const WELL_CHANCE := 0.5
const WAVES := [3, 4, 5]  # enemigos por oleada (uno más por cada compañero)
const WAVE_PAUSE := 1.2

var run
var mimics := {}  # id del cofre -> true
var shop_cell = null  # Vector2i
var shop_at := Vector3.ZERO
var totem_cell = null  # Vector2i
var totem_at := Vector3.ZERO
var totem_glow: Node3D
var well_cell = null  # Vector2i
var well_at := Vector3.ZERO
var well_glow: Node3D
var well_used := false
var hunt_kind := ""
var lair = null  # Vector2i
var bought := {}  # net_id -> [ids comprados]
var challenge_used := false
var fighting := false  # hay un desafío en curso
var wave := 0  # oleadas ya salidas
var wave_t := 0.0
var wave_foes: Array = []


## Tras el mapa y las cosas. No decide nada: solo coloca y dibuja.
func build() -> void:
	if run.level >= 2:
		for id in run.things.list:
			if run.things.list[id]["tipo"] == "cofre" and SeedUtil.rng(run.seed_text, "mimico " + id).randf() < MIMIC_CHANCE:
				mimics[id] = true
	var r := SeedUtil.rng(run.seed_text, "caceria")
	hunt_kind = Levels.hunt(run.level, r.randf())
	if hunt_kind == "" and "caza" in run.pacts and run.level >= 2:  # el pacto trae una siempre
		var beasts: Array = Levels.HUNTS.values()
		hunt_kind = beasts[r.randi_range(0, beasts.size() - 1)]
	if hunt_kind != "":
		lair = _pick_lair(r)
	if run.level >= 2:
		shop_cell = _pick_room("mercader", [lair], true)
		if shop_cell != null:
			_build_stall()
	if run.level >= 3:
		totem_cell = _pick_room("desafio", [lair, shop_cell], false)
		if totem_cell != null:
			_build_totem()
	if SeedUtil.rng(run.seed_text, "pozo hay").randf() < WELL_CHANCE:
		well_cell = _pick_room("pozo", [lair, shop_cell, totem_cell], false)
		if well_cell != null:
			_build_well()
	_announce.call_deferred()  # cuando ya están los enemigos, también en el invitado


func _announce() -> void:
	if _beast():
		run.hud.message_local("Huele a fiera: %s ha hecho su guarida aquí." % Levels.HUNT_NAMES[hunt_kind])


# --- dónde va cada cosa ---

func _usable_rooms() -> Array:
	var rooms: Dictionary = run.map["rooms"]
	return rooms.keys().filter(func(c): return not rooms[c]["type"] in ["entrada", "trono", "fuente", "armeria"])


func _pick_room(use: String, taken: Array, clear: bool):
	var pool: Array = _usable_rooms().filter(func(c): return not c in taken)
	var wishes: Array = [func(c): return c != run.altar_cell]
	if clear:  # el puesto, mejor sin cofre y contra una pared libre
		wishes.append(func(c): return not run.things.list.has("cofre_%d" % run.map["rooms"][c]["index"]))
		wishes.append(func(c): return _free_wall(c) != Vector2i.ZERO)
	for wish in wishes:
		var better: Array = pool.filter(wish)
		if not better.is_empty():
			pool = better
	if pool.is_empty():
		return null
	return pool[SeedUtil.rng(run.seed_text, use).randi_range(0, pool.size() - 1)]


## Una pared sin puerta y sin nada que usar al lado (Vector2i.ZERO si no hay).
func _free_wall(cell: Vector2i) -> Vector2i:
	for d in MapGen.DIRS:
		if run.map["rooms"][cell]["doors"].has(d) or MapGen.secret_wall(run.map, cell, d):
			continue
		var at := Fortress.center(cell) + Vector3(d.x, 0, d.y) * 6.6
		if run.things.list.values().all(func(t): return t["tipo"] == "jarron" or t["pos"].distance_to(at) > 4.0):
			return d
	return Vector2i.ZERO


## La guarida: una sala sin salida y, si no hay, la más lejana de la entrada.
func _pick_lair(r: RandomNumberGenerator):
	var rooms: Dictionary = run.map["rooms"]
	var pool: Array = _usable_rooms()
	if pool.is_empty():
		return null
	var ends: Array = pool.filter(func(c): return rooms[c]["doors"].size() == 1)
	if not ends.is_empty():
		return ends[r.randi_range(0, ends.size() - 1)]
	var far := {run.map["start"]: 0}
	var queue: Array = [run.map["start"]]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in rooms[c]["doors"]:
			if rooms.has(c + d) and not far.has(c + d):
				far[c + d] = far[c] + 1
				queue.append(c + d)
	var best: Vector2i = pool[0]
	for c in pool:
		if far.get(c, 0) > far.get(best, 0):
			best = c
	return best


func lair_cell():
	return lair if _beast() else null


func _beast():
	if hunt_kind == "":
		return null
	var id := "caza_%d" % run.level
	for f in run.fighters:
		if f.team != 0 and f.is_alive() and str(f.data["id"]) == id:
			return f
	return null


# --- lo que se ve ---

func _collider(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = pos
	body.add_child(shape)
	parent.add_child(body)


func _lamp(parent: Node3D, color: Color, pos: Vector3, energy := 1.8) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 5.5
	light.position = pos
	parent.add_child(light)


func _build_stall() -> void:
	var center := Fortress.center(shop_cell)
	var d := _free_wall(shop_cell)
	var out := Vector3(d.x, 0, d.y)
	shop_at = center + out * 6.6
	if d == Vector2i.ZERO:  # cuatro puertas: en una esquina despejada
		out = Vector3(1, 0, -1).normalized()
		shop_at = center + out * 4.5
	var stall := Node3D.new()
	stall.position = shop_at
	stall.rotation.y = atan2(-out.x, -out.z)  # el mostrador mira al centro
	add_child(stall)
	var wood := Body.material(Color(0.3, 0.18, 0.09))
	var plank := Body.material(Color(0.45, 0.29, 0.15))
	Body.box(stall, Vector3(2.3, 0.9, 0.7), Vector3(0, 0.45, 0), wood)
	Body.box(stall, Vector3(2.55, 0.1, 0.9), Vector3(0, 0.95, 0), plank)
	_collider(stall, Vector3(2.55, 1.0, 0.9), Vector3(0, 0.5, 0))
	Body.box(stall, Vector3(0.18, 0.3, 0.18), Vector3(-0.8, 1.15, 0), Body.material(Color(0.9, 0.2, 0.25), 0.8))
	Body.box(stall, Vector3(0.16, 0.24, 0.16), Vector3(-0.52, 1.12, 0.1), Body.material(Color(0.25, 0.6, 1.0), 0.8))
	Body.box(stall, Vector3(0.5, 0.12, 0.3), Vector3(0.65, 1.06, 0), Body.material(Color(0.7, 0.72, 0.8)))
	for x in [-1.3, 1.3]:
		for z in [0.35, -1.5]:
			Body.box(stall, Vector3(0.12, 2.8, 0.12), Vector3(x, 1.4, z), wood)
	var red := Body.material(Color(0.62, 0.12, 0.1))
	var cream := Body.material(Color(0.85, 0.78, 0.6))
	for i in 6:  # toldo a rayas
		Body.box(stall, Vector3(0.48, 0.08, 2.2), Vector3(-1.2 + i * 0.48, 2.85, -0.55), red if i % 2 == 0 else cream, Vector3(8, 0, 0))
	Body.box(stall, Vector3(0.22, 0.3, 0.22), Vector3(1.0, 2.35, 0.3), Body.material(Color(1.0, 0.75, 0.3), 2.5))
	_lamp(stall, Color(1.0, 0.72, 0.35), Vector3(0.6, 2.2, 0.4))
	var merchant := Model.new()
	merchant.position = Vector3(0, 0, -0.95)
	merchant.rotation.y = PI
	stall.add_child(merchant)
	merchant.setup({"cuerpo": "mercader", "color": Color(0.75, 0.58, 0.22)})


func _build_totem() -> void:
	totem_at = Fortress.center(totem_cell)
	var totem := Node3D.new()
	totem.position = totem_at
	add_child(totem)
	var stone := Body.material(Color(0.2, 0.18, 0.22))
	var bone := Body.material(Color(0.82, 0.78, 0.66))
	Body.box(totem, Vector3(1.3, 0.25, 1.3), Vector3(0, 0.12, 0), stone)
	Body.box(totem, Vector3(0.55, 1.8, 0.55), Vector3(0, 1.1, 0), stone)
	Body.box(totem, Vector3(0.6, 0.5, 0.6), Vector3(0, 2.2, 0), bone)
	for x in [-0.45, 0.45]:
		Body.box(totem, Vector3(0.14, 0.7, 0.14), Vector3(x, 2.55, 0), bone, Vector3(0, 0, -x * 80.0))
	_collider(totem, Vector3(0.8, 2.4, 0.8), Vector3(0, 1.2, 0))
	totem_glow = Node3D.new()
	totem.add_child(totem_glow)
	var fire := Body.material(Color(1.0, 0.35, 0.08), 3.0)
	for x in [-0.14, 0.14]:
		Body.box(totem_glow, Vector3(0.12, 0.1, 0.66), Vector3(x, 2.25, 0), fire)
	Body.box(totem_glow, Vector3(0.3, 0.3, 0.3), Vector3(0, 2.95, 0), fire, Vector3(45, 0, 45))
	_lamp(totem_glow, Color(1.0, 0.4, 0.15), Vector3(0, 3.0, 0), 2.2)


func _build_well() -> void:
	var middle := Fortress.center(well_cell)
	well_at = run.fortress.first_free([Vector3(-3.4, 0, -3.4), Vector3(3.4, 0, 3.4), Vector3(-3.4, 0, 3.4),
		Vector3(3.4, 0, -3.4), Vector3(-2.6, 0, -2.6), Vector3(2.6, 0, 2.6), Vector3(-2.6, 0, 2.6),
		Vector3(2.6, 0, -2.6)].map(func(off): return middle + off), 0.9)
	var well := Node3D.new()
	well.position = well_at
	add_child(well)
	var stone := Body.material(Color(0.3, 0.28, 0.33))
	for i in 8:
		var angle := TAU * i / 8.0
		Body.box(well, Vector3(0.55, 0.7, 0.3), Vector3(cos(angle), 0, sin(angle)) * 0.65 + Vector3(0, 0.35, 0), stone,
			Vector3(0, -rad_to_deg(angle) + 90.0, 0))
	Body.box(well, Vector3(0.9, 0.08, 0.9), Vector3(0, 0.45, 0), Body.material(Color(0.25, 0.08, 0.4), 1.2))
	_collider(well, Vector3(1.6, 0.8, 1.6), Vector3(0, 0.4, 0))
	run.fortress.solids.append(AABB(well_at - Vector3(0.8, 0, 0.8), Vector3(1.6, 1.0, 1.6)))
	well_glow = Node3D.new()
	well.add_child(well_glow)
	Body.box(well_glow, Vector3(0.34, 0.34, 0.08), Vector3(0, 1.4, 0), Body.material(Color(1.0, 0.8, 0.25), 2.5), Vector3(0, 0, 45))
	_lamp(well_glow, Color(0.7, 0.45, 1.0), Vector3(0, 1.8, 0))
	var label := Label3D.new()
	label.text = "Pozo de la apuesta"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.outline_size = 10
	label.pixel_size = 0.008
	label.modulate = Color(0.85, 0.7, 1.0)
	label.position.y = 2.1
	well_glow.add_child(label)


func well_price() -> int:
	return 20 + 5 * run.level


func _near_well(p) -> bool:
	return well_cell != null and not well_used and p.global_position.distance_to(well_at) < WELL_REACH


func spend_well() -> void:
	well_used = true
	if well_glow:
		well_glow.visible = false


## Una sola tirada por fortaleza: mejora rara, dos veces y media la ceniza, o nada.
func _gamble(p) -> void:
	var cost := well_price()
	if p.ash < cost:
		run.tell(p, "El pozo pide %d de ceniza." % cost)
		return
	p.ash -= cost
	spend_well()
	run.relay("abrir", ["pozo"])
	var roll := SeedUtil.rng(run.seed_text, "apuesta").randf()
	if roll < 0.4:
		p.pending += 1
		p.premium += 1
		run._next_offer(p)
		run.hud.message("El pozo brilla: mejora rara para %s." % p.display_name)
	elif roll < 0.7:
		var won := int(cost * 2.5)
		p.ash += won
		run.hud.message("El pozo devuelve %d de ceniza a %s." % [won, p.display_name])
	else:
		run.hud.message("El pozo se traga la ceniza de %s. Mala suerte." % p.display_name)
	run.sound("desvio" if roll < 0.7 else "aviso")
	run.store()


# --- cofres mímico ---

## Antes del premio normal de un cofre. true = no era un cofre.
func chest(_p, id: String) -> bool:
	if run.client or not mimics.has(id):
		return false
	if _spawn_mimic(id):
		run.hud.message("¡El cofre tenía dientes!")
		run.sound("aviso")
	return true


func _spawn_mimic(id: String):
	var thing: Dictionary = run.things.list[id]
	run.things.conceal(id)
	var data: Dictionary = run._soldier("mimico_" + id, SeedUtil.rng(run.seed_text, "bicho " + id), "mimico")
	data["nombre"] = Foes.DATA["mimico"]["nombre"]
	data["arma"] = Foes.DATA["mimico"]["arma"]
	var cell: Vector2i = thing["cell"]
	var foe = run._spawn(data, cell, thing["pos"] - Fortress.center(cell))
	if foe:
		_wake(foe)
	return foe


## Los que salen en mitad del asalto: despiertos, sin huir, y avisando al invitado.
func _wake(foe) -> void:
	foe.awake = true
	_no_flight(foe)
	run.sparks(foe.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.55, 0.2), 30, 5.0)
	run.relay("aparece", [run._entry(foe)])


func _no_flight(foe) -> void:
	foe.informer = false
	foe.flee_decided = true


# --- mercader ---

func price(p, id: String) -> int:
	var discount = p.get("discount")
	return Shop.price(id, run.level, float(discount) if discount != null else 0.0)


func _for_sale(p) -> Array:
	var mine: Array = bought.get(p.net_id, [])
	return Shop.stock(run.seed_text).filter(func(id): return not id in mine)


func _shop_open(p) -> bool:
	return not p.offer.is_empty() and str(p.offer[0]).begins_with(Shop.PREFIX)


func _near_shop(p, reach := SHOP_REACH) -> bool:
	return shop_cell != null and p.global_position.distance_to(shop_at) < reach


func _show_wares(p) -> void:
	p.offer = _for_sale(p).map(func(id): return Shop.PREFIX + id)


func close_shop(p) -> void:
	if _shop_open(p):
		p.offer = []
		run._next_offer(p)


func _trade(p) -> void:
	if _shop_open(p):
		close_shop(p)
		return
	if _for_sale(p).is_empty():
		run.tell(p, "Mercader: «No me queda nada para ti».")
		return
	if not p.offer.is_empty():
		p.pending += 1  # la mejora sin elegir vuelve, igual, al cerrar el puesto
	_show_wares(p)


func buy(p, id: String) -> void:
	if run.client or not p.is_alive() or not _near_shop(p, SHOP_LEAVE) or not id in _for_sale(p):
		return
	var cost := price(p, id)
	if p.ash < cost:
		run.tell(p, "Mercader: «Te falta ceniza: son %d»." % cost)
		return
	p.ash -= cost
	match id:
		"frasco":
			p.heal(p.max_hp * 0.35)
			p.abilities.flasks = p.abilities.max_flasks
		"reliquia":
			p.pending += 1
		"afilador":
			p.damage_mult += 0.12
		"corazon":
			p.max_hp += 30.0
			p.heal(30.0)
		"brasa":
			p.rebirth += 1
		"rumores":
			_reveal()
		_:
			_lasting(p, id)
	if not bought.has(p.net_id):
		bought[p.net_id] = []
	bought[p.net_id].append(id)
	_stat(p, "compras")
	run.tell(p, "Comprado: %s. %s." % [Shop.DATA[id][0], Shop.DATA[id][1]])
	run.sound("desvio")
	p.offer = []
	if id == "reliquia" or _for_sale(p).is_empty():
		run._next_offer(p)
	else:
		_show_wares(p)
	run.store()


## Lo comprado que el asalto guardado no recuerda por sí solo.
func _lasting(p, id: String) -> void:
	match id:
		"cuero":
			p.armor *= 0.92
		"aceite":
			p.fury_mult *= 1.3


func _reveal() -> void:
	for f in run.fighters:
		if f.team != 0 and f.is_alive():
			f.data["sabe_debilidad"] = true
			run.relay("sabe", [f.net_id, "sabe_debilidad"])


# --- usar y aviso en pantalla ---

func _near_totem(p) -> bool:
	return totem_cell != null and not challenge_used and p.global_position.distance_to(totem_at) < TOTEM_REACH


func use(p) -> bool:
	if run.client or not p.is_alive():
		return false
	if _near_shop(p):
		_trade(p)
		return true
	if _near_totem(p):
		_start_challenge(p)
		return true
	if _near_well(p):
		_gamble(p)
		return true
	return false


func prompt(p) -> String:
	if not p.is_alive():
		return ""
	if _near_shop(p):
		return "[%s] %s · tienes %d de ceniza" % [Keys.label("usar"), "Dejar de comerciar" if _shop_open(p) else "Comerciar", p.ash]
	if _near_totem(p):
		return "[%s] Aceptar el desafío: tres oleadas a puerta cerrada" % Keys.label("usar")
	if _near_well(p):
		return "[%s] Apostar %d de ceniza: mejora rara, ceniza de más o nada" % [Keys.label("usar"), well_price()]
	return ""


# --- sala de desafío ---

## Las rejas del desafío; el invitado también pasa por aquí al recibir "rejas_reto".
func bars(cell: Vector2i, closed: bool) -> void:
	run.fortress.seal(cell, closed)
	if closed:
		_spend_totem()


func _spend_totem() -> void:
	challenge_used = true
	if totem_glow:
		totem_glow.visible = false


func _start_challenge(p) -> void:
	if challenge_used or run.sealed:
		return
	var center := Fortress.center(totem_cell)
	for other in run.players:  # nadie se queda fuera
		var away: Vector3 = other.global_position - center
		if absf(away.x) >= 8.0 or absf(away.z) >= 8.0:
			other.global_position = p.global_position
			other.reset_physics_interpolation()
	bars(totem_cell, true)
	run.relay("rejas_reto", [totem_cell, true])
	fighting = true
	wave = 0
	wave_t = WAVE_PAUSE
	wave_foes = []
	run.hud.banner("SALA DE DESAFÍO", Color(0.95, 0.55, 0.2))
	run.hud.message("Las rejas caen. Aguanten tres oleadas.")
	run.sound("golpazo")
	run.store()


func _spawn_wave() -> void:
	var r := SeedUtil.rng(run.seed_text, "reto %d" % wave)
	var amount: int = WAVES[wave] + run.players.size() - 1
	wave += 1
	wave_t = WAVE_PAUSE
	wave_foes = []
	for i in amount:
		var data: Dictionary = run._soldier("reto_%d_%d" % [wave, i], r)
		if wave == WAVES.size() and i % 2 == 0:
			data["afijos"] = Foes.pick_affixes(r, Levels.affix_count(run.level), run.level)
		var angle := TAU * i / amount + wave * 0.6
		var foe = run._spawn(data, totem_cell, Vector3(cos(angle), 0, sin(angle)) * 4.4)
		if foe:
			_wake(foe)
			wave_foes.append(foe)
	run.hud.message("Oleada %d de %d." % [wave, WAVES.size()])
	run.sound("aviso")


func _win_challenge() -> void:
	fighting = false
	bars(totem_cell, false)
	run.relay("rejas_reto", [totem_cell, false])
	for p in run.players:
		p.premium += 1  # aguantar las tres oleadas asegura rareza
		_prize(p, "retos")
	run._reward(30 + 12 * run.level)
	run.hud.banner("DESAFÍO SUPERADO", Color(0.95, 0.76, 0.32))
	run.hud.message("Las rejas suben: ceniza y una mejora rara para todos.")
	run.store()


## Cada paso, solo en el anfitrión.
func tick(delta: float) -> void:
	for p in run.players:
		if _shop_open(p) and (not p.is_alive() or not _near_shop(p, SHOP_LEAVE)):
			close_shop(p)
	if fighting and not wave_foes.any(func(f): return is_instance_valid(f) and f.is_alive()):
		wave_t -= delta
		if wave_t <= 0.0:
			if wave < WAVES.size():
				_spawn_wave()
			else:
				_win_challenge()


# --- premios ---

func _stat(p, key: String) -> void:
	if run.has_method("stat"):
		run.stat(p, key)


func _prize(p, key: String) -> void:
	p.pending += 1
	run._next_offer(p)
	_stat(p, key)


func enemy_died(foe, _killer) -> void:
	var id := str(foe.data["id"])
	var at: Vector3 = foe.global_position + Vector3(0, 2.4, 0)
	if id.begins_with("mimico_"):
		for p in run.players:
			_prize(p, "mimicos")
		var amount: int = 20 + 6 * run.level
		run._reward(amount)
		run.float_text(at, "+%d ceniza" % amount, Color(1.0, 0.7, 0.35))
		run.hud.message("Dentro del mímico había una mejora y más ceniza.")
		run.store()
	elif id.begins_with("caza_"):
		for p in run.players:
			_prize(p, "cacerias")
		var amount: int = 60 + 15 * run.level
		run._reward(amount)
		run.float_text(at, "+%d ceniza" % amount, Color(1.0, 0.7, 0.35))
		run.hud.banner("%s HA CAÍDO" % str(foe.data["nombre"]).to_upper(), Color(0.95, 0.76, 0.32))
		if run.profile:
			var trophies: Array = run.profile.data["trofeos"]
			if not foe.kind() in trophies:
				trophies.append(foe.kind())
				run.profile.save()
		run.store()


# --- cacería ---

func _spawn_beast():
	var r := SeedUtil.rng(run.seed_text, "bestia %d" % run.level)
	var data: Dictionary = run._soldier("caza_%d" % run.level, r, hunt_kind)
	if Foes.DATA[hunt_kind]["arma"] != "":
		data["arma"] = Foes.DATA[hunt_kind]["arma"]
	data["nombre"] = Levels.HUNT_NAMES[hunt_kind]
	data["capitan"] = true
	var extra: Array = Foes.pick_affixes(r, 2, run.level).filter(func(a): return a != "gigante")
	data["afijos"] = ["gigante"] + extra.slice(0, 1)
	var foe = run._spawn(data, lair, Vector3.ZERO)
	if foe:
		# Cada especie tiene su vida: la legendaria se mide con el comandante del nivel.
		foe.max_hp = run.boss.max_hp * 1.4 if run.boss else foe.max_hp * 1.2
		foe.hp = foe.max_hp
		_no_flight(foe)
	return foe


# --- guardar y continuar ---

func state() -> Dictionary:
	return {"comprado": bought.duplicate(true), "reto": challenge_used, "pozo": well_used,
		"mimicos": mimics.keys().filter(func(id): return run.things.list[id]["abierto"])}


## Del anfitrión solo vuelven sus compras: los compañeros empiezan de nuevo, como con todo lo demás.
func restore(saved) -> void:
	if not saved is Dictionary:
		return
	var purchases = saved.get("comprado")
	var mine: String = run.player.net_id
	if purchases is Dictionary and purchases.get(mine) is Array:
		bought[mine] = purchases[mine].filter(func(id): return id is String and Shop.DATA.has(id))
		if not run.client:
			for id in bought[mine]:
				_lasting(run.player, id)
	if saved.get("reto") == true:
		_spend_totem()
	if saved.get("pozo") == true:
		spend_well()
	var opened = saved.get("mimicos")
	if opened is Array:
		for id in opened:
			if mimics.has(id):
				run.things.conceal(id)
	if not run.client:
		for p in run.players:
			run._next_offer(p)  # por si se guardó con el puesto abierto


## Tras los enemigos normales: la bestia y los mímicos que seguían en pie.
func spawn(alive: Dictionary) -> void:
	if run.client:
		return
	for key in alive:
		var id := str(key)
		if id.begins_with("mimico_") and run.things.list.has(id.substr(7)):
			_as_saved(_spawn_mimic(id.substr(7)), alive)
	if lair != null:
		_as_saved(_spawn_beast(), alive)
	if bought.values().any(func(list): return "rumores" in list):
		_reveal()


func _as_saved(foe, alive: Dictionary) -> void:
	if not foe or not alive.has(foe.data["id"]):
		return
	var saved: Array = alive[foe.data["id"]]
	foe.hp = clampf(float(saved[0]), 1.0, foe.max_hp)
	foe.global_position = Vector3(float(saved[1]), 0, float(saved[2]))
	foe.wound_recorded = bool(saved[3])


## El cofre que era un bicho desaparece también en el invitado, al abrirse.
func _process(_delta: float) -> void:
	for id in mimics:
		if run.things.list[id]["abierto"]:
			run.things.conceal(id)
