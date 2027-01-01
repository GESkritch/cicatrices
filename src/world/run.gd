## Un asalto a la fortaleza: mapa, jugadores, enemigos, memoria y reglas.
extends Node

const Luxury = preload("res://src/core/luxury.gd")
const Waves = preload("res://src/world/waves.gd")
const Hitch = preload("res://src/core/hitch.gd")
const Reactions = preload("res://src/core/reactions.gd")
const Player = preload("res://src/actors/player.gd")
const Enemy = preload("res://src/actors/enemy.gd")
const Boss = preload("res://src/actors/boss.gd")
const Practice = preload("res://src/world/practice.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Portal = preload("res://src/world/portal.gd")
const Prizes = preload("res://src/world/prizes.gd")
const Orb = preload("res://src/world/orb.gd")
const Things = preload("res://src/world/things.gd")
const Zone = preload("res://src/world/zone.gd")
const Hud = preload("res://src/ui/hud.gd")
const Sfx = preload("res://src/ui/sfx.gd")
const Body = preload("res://src/actors/body.gd")
const SwingFx = preload("res://src/world/swing_fx.gd")
const Bolt = preload("res://src/world/bolt.gd")
const MapGen = preload("res://src/core/map_gen.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const BossForms = preload("res://src/actors/boss_forms.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Settings = preload("res://src/core/settings.gd")
const Levels = preload("res://src/core/levels.gd")
const Foes = preload("res://src/core/foes.gd")
const Habits = preload("res://src/core/habits.gd")
const SIGHT := 54.0  # hasta dónde se ve: dos salas por delante
const Perf = preload("res://src/core/perf.gd")
const Profile = preload("res://src/core/profile.gd")
const Check = preload("res://src/net/check.gd")
const Boons = preload("res://src/core/boons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Patch = preload("res://src/world/patch.gd")
const Events = preload("res://src/world/events.gd")
const Arena = preload("res://src/world/arena.gd")
const Braziers = preload("res://src/world/braziers.gd")
const Pacts = preload("res://src/core/pacts.gd")
const Logros = preload("res://src/core/logros.gd")
const Keys = preload("res://src/core/keys.gd")
const NetTables = preload("res://src/core/net_tables.gd")

const JOBS := {
	"ballestero": preload("res://src/actors/foes/ballestero.gd"), "escudero": preload("res://src/actors/foes/escudero.gd"),
	"asesino": preload("res://src/actors/foes/asesino.gd"), "portabrasas": preload("res://src/actors/foes/portabrasas.gd"),
	"bruto": preload("res://src/actors/foes/verdugo.gd"), "hechicero": preload("res://src/actors/foes/hechicero.gd"),
	"chaman": preload("res://src/actors/foes/chaman.gd"), "nigromante": preload("res://src/actors/foes/nigromante.gd"),
	"caballero": preload("res://src/actors/foes/caballero.gd"), "lobo": preload("res://src/actors/foes/lobo.gd"),
	"oso": preload("res://src/actors/foes/oso.gd"), "alimana": preload("res://src/actors/foes/alimana.gd"),
	"rata": preload("res://src/actors/foes/rata.gd"), "jabali": preload("res://src/actors/foes/jabali.gd"),
	"arana": preload("res://src/actors/foes/arana.gd"), "cuervo": preload("res://src/actors/foes/cuervo.gd"),
	"serpiente": preload("res://src/actors/foes/serpiente.gd"), "mimico": preload("res://src/actors/foes/mimico.gd"),
	"lancero": preload("res://src/actors/foes/lancero.gd"), "bombardero": preload("res://src/actors/foes/bombardero.gd"),
	"furioso": preload("res://src/actors/foes/furioso.gd"), "saqueador": preload("res://src/actors/foes/saqueador.gd"),
	"abanderado": preload("res://src/actors/foes/abanderado.gd"), "gargola": preload("res://src/actors/foes/gargola.gd"),
	"carcelero": preload("res://src/actors/foes/carcelero.gd"), "arquero": preload("res://src/actors/foes/arquero.gd"),
	"custodio": preload("res://src/actors/foes/custodio.gd"), "segador": preload("res://src/actors/foes/segador.gd"),
	"criomante": preload("res://src/actors/foes/criomante.gd"), "desangrador": preload("res://src/actors/foes/desangrador.gd"),
	"coloso": preload("res://src/actors/foes/coloso.gd"), "espectro": preload("res://src/actors/foes/espectro.gd"),
	"duelista": preload("res://src/actors/foes/duelista.gd"), "zapador": preload("res://src/actors/foes/zapador.gd"), "brincador": preload("res://src/actors/foes/brincador.gd"), "artillero": preload("res://src/actors/foes/artillero.gd"), "magnetista": preload("res://src/actors/foes/magnetista.gd"),
	"lanzallamas": preload("res://src/actors/foes/lanzallamas.gd"), "trampero": preload("res://src/actors/foes/trampero.gd"), "vengador": preload("res://src/actors/foes/vengador.gd"), "centinela": preload("res://src/actors/foes/centinela.gd"), "eco": preload("res://src/actors/foes/eco.gd"),
	"sello": preload("res://src/actors/foes/sello.gd"),
}
## Dónde se colocan los guardias dentro de su sala.
const SPOTS := [Vector3(-3.0, 0, -1.5), Vector3(0, 0, -3.4), Vector3(3.0, 0, -1.5), Vector3(-2.2, 0, 2.6), Vector3(2.2, 0, 2.6),
	Vector3(0, 0, 3.6), Vector3(-4.2, 0, 1.0), Vector3(4.2, 0, 1.0)]
## A quién no se pide de refuerzo: bestias, los que apoyan y los muy grandes.
const NO_BACKUP := ["portabrasas", "bruto", "caballero", "coloso", "saqueador", "carcelero", "nigromante", "chaman",
	"abanderado", "custodio", "lobo", "oso", "rata", "jabali", "arana", "cuervo", "serpiente", "alimana",
	"vengador", "centinela", "magnetista"]
## Los que se retan entre ellos.
const DUELLISTS := ["soldado", "escudero", "asesino", "caballero", "lancero", "furioso", "segador"]
## Movimientos especiales que apuntan de lejos: no todos a la vez.
const SHOOTING := ["disparo", "hechizo", "apunte", "telarana", "roca", "escarcha", "bomba", "salva", "ecos"]
const ALTAR_PRICE := 25.0
## Por qué se pelean entre ellos: [lo que grita uno, lo que responde el otro].
const QUARRELS := [
	["¡El mando de esta fortaleza será mío!", "Sobre mi cadáver."],
	["Me debes una desde la última guardia.", "Y te la pago con hierro."],
	["Huiste y me dejaste solo.", "Tú habrías hecho lo mismo."],
	["El intruso es mío, no te metas.", "Llegas tarde: su cabeza me la quedo yo."],
	["Fuiste tú quien abrió la puerta.", "¡Mientes! Y lo vas a tragar."],
	["Tu puesto me queda mejor a mí.", "Ven a quitármelo."],
]

signal ended(won: bool, summary: String)
signal boss_rage
signal boss_fight

var seed_text := "PRUEBA"
var chronicle  # Chronicle
var profile  # Profile de este PC (null en las pruebas)
var resume := false  # continuar el asalto guardado
var fighters: Array = []
var player  # el de este PC
var players: Array = []  # de uno a cuatro
var net  # Net, solo en partida con amigos
var client := false  # PC de un invitado: solo dibuja lo que manda el anfitrión
var world_data: Dictionary = {}  # lo que mandó el anfitrión
var hero: Dictionary = {}
var guests: Array = []  # anfitrión: [{"slot", "hero", "perfil"}]
var level := 1  # nivel de campaña
var lore: Dictionary = {}  # lo que la fortaleza sabe de tu estilo
var danger_t := 6.0  # para el peligro de la zona
var feinted := {}  # en el invitado: a quién le amagan, según el anfitrión
var habits := Habits.empty()  # lo que has hecho en este asalto
var damage_factor := 1.0
var hp_factor := 1.0
var revive := {}  # caído -> segundos con un compañero al lado
var last_killer: Dictionary = {}
var cleared := {}  # salas ya limpiadas
var kills := 0
var ready_done := false
var boss
var lieutenant  # el jefe menor de este nivel, si lo hay
var loot_luck := 1.0  # las pruebas lo suben para que siempre caiga
var practice := false  # sala de práctica: muñecos, sin riesgo ni premios
var sparring
var waves  # modo Oleadas (solo en quien manda la partida)
var horde := false
var blessed := false  # empezó de cero: valieron las bendiciones
var raged := false
var step_t := 0.0
var step_from := Vector3.ZERO
var fortress
var prizes  # Prizes: lo que da cada sala
var daily := ""  # fecha del reto diario ("" = campaña)
var replay := false  # repetición de un nivel ya superado: no mueve la campaña
var banked := 0  # ceniza de este asalto ya pasada al perfil
var personal := {}  # net_id -> lo visto de esa persona en este asalto
var watched := {}  # net_id -> {"estado", "paso"}, para notar cuándo rueda o corta un combo
var noticed := {}  # lo ya avisado
var range_t := 0.0
var secret_hits := 0
var _seal_warned := -10.0  # para no repetir el aviso a cada golpe
var things
var hud
var sfx
var map: Dictionary
var room := Vector2i(999, 999)
var visited := {}
var used := {}  # fuentes, armerías y altar ya usados
var dead := {}  # enemigos que ya no están en este asalto
var summary := ""
var time := 0.0
var spike_hit_t := 0.0
var end_t := -1.0
var won := false
var portal: Node3D  # se abre al caer el comandante; el asalto acaba al cruzarlo
var finished := false  # ya se apuntaron los resultados
var over := false
var sealed := false
var altar_cell := Vector2i(999, 999)
var altar: Node3D
var ember: Node3D  # la brasa que quedó donde caíste la última vez
var ash: CPUParticles3D
var freeze_until := 0  # pausa brevísima al conectar un golpe fuerte (milisegundos reales)
var introduced := {}  # oficios ya presentados
var duel_told := {}
var summoned := 0
var pacts: Array = []  # pactos de ceniza de este asalto
var events  # Events: mercader, desafío, cacería y cofres mímico
var arena  # Arena: columnas, sellos y lecciones del comandante
var braziers  # Braziers: elementos para tus armas
var cull_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if client:
		_ready_client()
		return
	if not chronicle:
		chronicle = Chronicle.new()
		chronicle.path = "user://prueba_asalto.json"
		chronicle.new_world(seed_text)
	var saved = chronicle.data["asalto"] if resume else null
	if saved:
		seed_text = saved["semilla"]
	level = chronicle.level()
	lore = chronicle.lore()
	pacts = Pacts.clean(saved.get("pactos")) if saved else ([] if daily != "" or practice else _chosen_pacts())
	# El reto diario es igual para todos: sin pactos y en la dificultad normal.
	var factors: Array = Settings.DIFFICULTY["normal" if daily != "" else Settings.get_value("dificultad")]
	var team := 1 + guests.size()  # con más amigos, la fortaleza se pone más brava
	hp_factor = factors[0] * Levels.crowd_hp(team, level) * (1.35 if "hierro" in pacts else 1.0)
	damage_factor = factors[1] * Levels.crowd_damage(team, level) * (1.25 if "furia" in pacts else 1.0)
	_build()
	player = _add_player(hero, 0, true, _my_profile())
	var lifted: Array = []  # invitados que pelean con el refuerzo de sala
	for i in guests.size():
		var guest: Dictionary = guests[i].duplicate()
		var boosted := Profile.lift(guest["perfil"], _my_profile())
		var helped: bool = boosted["forja"] != Profile.clean(guest["perfil"])["forja"]
		guest["perfil"] = boosted
		guests[i] = guest  # así viaja ya reforzado en el mundo que reciben
		var friend = _add_player(guest["hero"], guest["slot"], false, boosted)
		friend.remote = true
		if helped:
			lifted.append(friend)
	if saved:
		_restore(saved)
	blessed = not saved and daily == "" and not practice
	if blessed:
		_bless()
	if practice:
		_start_practice()
	elif horde:
		_start_horde()
	else:
		_spawn_enemies()
	if saved:
		_restore_enemies(saved)
	elif not horde and not practice:
		_stage_duels()
	if saved:
		events.restore(saved.get("eventos", {}))
	events.spawn(saved.get("vivos", {}) if saved else {})
	if "memoria" in pacts:
		_remember()
	ready_done = true
	if net:
		net.send_world(_world())
		sfx.relay = relay
		hud.relay = relay
	if not saved and not practice:
		for p in players:  # Herencia (La Forja): se empieza con mejoras elegidas
			p.pending += p.inheritance
			_next_offer(p)
	_welcome()
	for friend in lifted:
		tell(friend, "Refuerzo de sala: en este asalto tus mejoras igualan las del anfitrión.")


func _chosen_pacts() -> Array:
	if not profile or level < Pacts.UNLOCK:
		return []
	return Pacts.clean(profile.data.get("pactos"))


func _ready_client() -> void:
	seed_text = world_data["semilla"]
	level = int(world_data["nivel"])
	chronicle = Chronicle.new()
	chronicle.path = ""  # el invitado no guarda nada
	chronicle.data = world_data["cronica"]
	lore = chronicle.lore()
	pacts = Pacts.clean(world_data.get("pactos"))
	horde = world_data.get("oleadas", false) == true
	_build()
	for entry in world_data["jugadores"]:
		var mine: bool = entry["slot"] == world_data["yo"]
		var p = _add_player(entry["heroe"], entry["slot"], mine, entry["perfil"])
		p.puppet = true
		if mine:
			player = p
			p.send = net.send_action
	for p in players:
		p.net_pos = p.global_position
	events.restore(world_data.get("eventos", {}))
	for entry in world_data["enemigos"]:
		_spawn_puppet(entry)
	for id in world_data["abiertos"]:
		_mark_open(id, false)
	ready_done = true
	_welcome()
	if world_data.get("bendito", false) == true:
		_spend_blessings()
	if horde:
		sealed = true
		fortress.seal(map["boss"], true)


func _build() -> void:
	_environment()
	map = MapGen.generate(seed_text, level)
	fortress = Fortress.new()
	add_child(fortress)
	fortress.banner = {"carmesí": "banner_red", "esmeralda": "banner_green", "turquesa": "banner_blue", "violeta": "banner_blue",
		"ocre": "banner_yellow", "óxido": "banner_brown", "hueso": "banner_white", "ceniza": "banner_white"}[chronicle.data["fortaleza"]["color"]]
	fortress.torch_color = Levels.theme(level)["antorcha"]
	fortress.theme = Levels.theme(level)["estilo"]
	fortress.build(map, seed_text, chronicle.data["fortaleza"]["rasgos"])
	fortress.cover(Levels.theme(level)["suelo"])
	var zone_look: Dictionary = Levels.theme(level)
	fortress.furnish(seed_text, zone_look["adorno"], zone_look["aire"], zone_look["antorcha"])
	things = Things.new()
	add_child(things)
	things.build(map, seed_text, fortress, level)
	prizes = Prizes.new()
	add_child(prizes)
	prizes.build(map, seed_text)
	_build_altar()
	_build_ember()
	hud = Hud.new()
	add_child(hud)
	hud.minimap.map = map
	sfx = Sfx.new()
	add_child(sfx)
	events = Events.new()
	events.run = self
	add_child(events)
	events.build()
	braziers = Braziers.new()
	add_child(braziers)
	braziers.build(map, seed_text, level, [altar_cell, events.shop_cell, events.totem_cell, events.well_cell, events.lair], fortress)
	arena = Arena.new()
	arena.run = self
	add_child(arena)
	arena.build()


func _welcome() -> void:
	if practice:
		hud.message_local("Sala de práctica: aquí no se muere ni se gana nada.")
		hud.message_local("Pausa (Esc) para elegir arma y activar el muñeco que pega.")
		return
	if horde:
		hud.message_local("Oleadas: las rejas están echadas. Aguanten todo lo que puedan.")
		return
	var theme: Dictionary = Levels.theme(level)
	hud.banner_local("NIVEL %d · %s" % [level, theme["nombre"].to_upper()], Color(0.9, 0.78, 0.5))
	var traits: Array = chronicle.data["fortaleza"]["rasgos"]
	hud.message_local("%s. Manda %s." % [chronicle.data["fortaleza"]["nombre"], chronicle.commander()["nombre"]])
	if not traits.is_empty():
		hud.message_local("Bajo su mando la fortaleza tiene: %s." % ", ".join(traits))
	var news: Array = Levels.news(level)
	for i in mini(ceili(news.size() / 3.0), 3):
		hud.message_local(" · ".join(news.slice(i * 3, i * 3 + 3)))
	if theme["teme"] != "":
		hud.message_local("Aquí resisten el %s y temen el %s: busca su brasero." % [theme["resiste"], theme["teme"]])
	if theme["aviso"] != "":
		hud.message_local(theme["aviso"])
	var known := Habits.brief(lore)
	if known != "":
		hud.message_local("Ya te conocen: %s." % known)
	if not pacts.is_empty():
		hud.message_local("Pactos activos: %s (+%d%% de ceniza)." % [
			", ".join(pacts.map(func(id): return Pacts.DATA[id][0])), roundi(Pacts.bonus(pacts) * 100.0)])


func _my_profile() -> Dictionary:
	if profile:
		return profile.summary()
	return {"nivel": level}


func _add_player(look: Dictionary, slot: int, is_local: bool, loadout: Dictionary):
	var p = Player.new()
	p.hero = look
	p.local = is_local
	p.net_id = "p%d" % slot
	p.worn = Profile.clean(loadout)["puesto"]
	_add(p, Fortress.center(map["start"]) + Vector3([0.0, 2.0, -2.0, 4.0][slot % 4], 0, 4))
	Profile.apply(p, loadout)
	if not client and chronicle:
		var past: Dictionary = chronicle.recall(p.display_name)
		if Habits.COUNTS.any(func(key): return past[key] > 0.0):
			personal[p.net_id] = past
	p.st_regen *= float(Levels.theme(level)["aliento"])
	p.base_speed *= float(Levels.theme(level)["paso"])
	if "sequia" in pacts:
		p.abilities.max_flasks = maxi(p.abilities.max_flasks - 1, 0)
		p.abilities.flasks = p.abilities.max_flasks
	p.equip(p.weapons[0])
	p.hit_landed.connect(_on_hit)
	p.died.connect(_on_player_died)
	players.append(p)
	return p


## Las bendiciones compradas en La Forja: cada uno recibe las suyas al empezar.
func _bless() -> void:
	for i in players.size():
		var loadout: Dictionary = _my_profile() if i == 0 else guests[i - 1]["perfil"]
		var ids: Array = Profile.clean(loadout)["bendiciones"]
		Luxury.bless(players[i], ids)
		_next_offer(players[i])
	_spend_blessings()


func _spend_blessings() -> void:
	if profile and not profile.data["bendiciones"].is_empty():
		profile.data["bendiciones"] = []
		profile.save()


## Mete a todos en la sala del comandante y cierra las rejas.
func _arena_gates() -> void:
	sealed = true
	var center := Fortress.center(map["boss"])
	for i in players.size():
		players[i].global_position = center + Vector3(-1.5 + i, 0, 3.0)
		players[i].reset_physics_interpolation()
	fortress.seal(map["boss"], true)


func _start_practice() -> void:
	sparring = Practice.new()
	sparring.run = self
	add_child(sparring)
	_arena_gates()
	sparring.build()


func _start_horde() -> void:
	waves = Waves.new()
	waves.run = self
	waves.record = int(profile.data.get("oleadas", 0)) if profile else 0
	add_child(waves)
	_arena_gates()


## Todo lo que un invitado necesita para montar la misma fortaleza.
func _world() -> Dictionary:
	var list: Array = []
	for f in fighters:
		if not f in players and f.is_alive():
			list.append(_entry(f))
	var team: Array = [{"slot": 0, "heroe": hero, "perfil": _my_profile()}]
	for guest in guests:
		team.append({"slot": guest["slot"], "heroe": guest["hero"], "perfil": guest["perfil"]})
	return {"semilla": seed_text, "nivel": level, "cronica": chronicle.data.duplicate(true), "enemigos": list,
		"jugadores": team, "abiertos": _opened(), "pactos": pacts.duplicate(), "eventos": events.state(), "oleadas": horde, "bendito": blessed}


func _entry(f) -> Dictionary:
	return {"datos": f.data.duplicate(true), "tacticas": f.tactics.duplicate(true), "jefe": f == boss,
		"pos": f.global_position, "vida": f.hp, "vida_max": f.max_hp}


func _new_foe(data: Dictionary, as_boss: bool):
	if as_boss or data.get("subjefe", false):
		return Boss.new()
	return JOBS.get(data.get("tipo", "soldado"), Enemy).new()


func _spawn_puppet(entry: Dictionary) -> void:
	Hitch.mark("apareciendo enemigos")
	var foe = _new_foe(entry["datos"], entry["jefe"])
	foe.setup(entry["datos"], entry["tacticas"], level)
	foe.puppet = true
	_add(foe, entry["pos"])
	foe.net_pos = entry["pos"]
	foe.max_hp = entry["vida_max"]
	foe.hp = entry["vida"]
	foe.dress()
	if entry["jefe"]:
		boss = foe
	elif entry["datos"].get("subjefe", false):
		lieutenant = foe


func _restore(saved: Dictionary) -> void:
	# Primero las mejoras; después, las cifras guardadas mandan.
	for id in saved.get("mejoras", []):
		if Boons.DATA.has(id):
			Boons.apply(player, id)
	player.rebirth = int(saved.get("brasa", player.rebirth))
	player.offer = saved.get("oferta", []).filter(func(id): return Boons.valid(id) and Boons.fits(Boons.base(id), player.slots, player.boons))
	player.pending = int(saved.get("en_cola", 0))
	player.premium = int(saved.get("premium", 0))
	player.ash = int(saved.get("ceniza", 0))
	var bags = saved.get("bolsas")
	if bags is Dictionary:
		for p in players:
			if p != player:
				p.ash = maxi(int(bags.get(p.net_id, 0)), 0)
	var element = saved.get("elemento", "")
	if element is String and element != "" and element in NetTables.ELEMENTS:
		player.base_element = element
		player.imbue(element, -1.0)
	var done = saved.get("estadisticas")
	if done is Dictionary:
		for key in done:
			player.stats[str(key)] = int(done[key])
	kills = int(saved.get("bajas", 0))
	time = float(saved.get("duracion", 0.0))
	habits = Habits.clean(saved.get("habitos"))
	for key in saved.get("limpias", []):
		cleared[str_to_var(key)] = true
	player.max_hp = saved["vida_max"]
	player.hp = saved["vida"]
	player.damage_mult = saved["dano"]
	if saved["arma"] in player.weapons:
		player.equip(saved["arma"])
	player.abilities.flasks = int(saved.get("frascos", 2))
	for id in saved["muertos"]:
		dead[id] = true
	for key in saved["usados"]:
		used[str_to_var(key)] = true
	for id in saved.get("abiertos", []):
		_mark_open(id, false)
	for key in saved["visitadas"]:
		visited[str_to_var(key)] = true
	var cell: Vector2i = str_to_var(saved["sala"])
	if cell == map["boss"] or not map["rooms"].has(cell):
		cell = map["path"][-2]
	player.global_position = Fortress.center(cell) + Vector3(0, 0, 3)


func store() -> void:
	if client or over or not players.any(func(p): return p.is_alive()):
		return
	Hitch.mark("guardando la partida")
	if won:  # ya no hay asalto que reanudar: solo se guarda lo que pase mientras exploran
		chronicle.save()
		if profile:
			profile.save()
		return
	var bags := {}  # la ceniza de los amigos, para devolvérsela al continuar
	for p in players:
		if p != player:
			bags[p.net_id] = p.ash
	chronicle.data["asalto"] = {"formato": Chronicle.RUN_FORMAT, "semilla": seed_text, "bolsas": bags,
		"vida": player.hp if player.is_alive() else player.max_hp * 0.3, "vida_max": player.max_hp,
		"dano": player.damage_mult, "brasa": player.rebirth, "frascos": player.abilities.flasks, "mejoras": player.boons.duplicate(),
		"oferta": player.offer.duplicate(), "en_cola": player.pending, "premium": player.premium, "bajas": kills, "duracion": time, "ceniza": player.ash,
		"limpias": cleared.keys().map(func(c): return var_to_str(c)), "arma": player.weapon_id, "muertos": dead.keys(),
		"usados": used.keys().map(func(c): return var_to_str(c)), "abiertos": _opened(), "habitos": habits.duplicate(true),
		"visitadas": visited.keys().map(func(c): return var_to_str(c)),
		"sala": var_to_str(room if map["rooms"].has(room) else map["start"]),
		"vivos": _alive_state(), "pactos": pacts.duplicate(), "eventos": events.state(),
		"estadisticas": player.stats.duplicate(), "elemento": player.base_element}
	chronicle.save(true)
	if profile:
		profile.save()


## Vida y posición de los enemigos que siguen en pie, para que continuar no los cure.
func _alive_state() -> Dictionary:
	var out := {}
	for f in fighters:
		if not f in players and f.is_alive():
			var pos: Vector3 = f.global_position
			out[f.data["id"]] = [f.hp, pos.x, pos.z, f.wound_recorded]
	return out


func _restore_enemies(saved: Dictionary) -> void:
	var alive: Dictionary = saved.get("vivos", {})
	# Al continuar no entra nadie nuevo: sin esto, el relevo de un capitán caído aparecía de golpe.
	if not alive.is_empty():
		for f in fighters.duplicate():
			if not f in players and f != boss and not alive.has(f.data["id"]):
				_remove(f)
	if boss and range(3).any(func(i): return alive.has("ayuda_%d" % i) or dead.has("ayuda_%d" % i)):
		boss.called_help = true
		for i in 3:
			if alive.has("ayuda_%d" % i):
				_spawn_helper(i)
	for id in things.list:
		if alive.has("trampa_%s_0" % id) or alive.has("trampa_%s_1" % id):
			var r := SeedUtil.rng(seed_text, "premio " + id)
			r.randf()  # la tirada que decidió que era trampa
			_spring_trap(id, r, alive)
	for f in fighters:
		if f in players or not alive.has(f.data["id"]):
			continue
		var state: Array = alive[f.data["id"]]
		f.hp = clampf(float(state[0]), 1.0, f.max_hp)
		f.global_position = Vector3(float(state[1]), 0, float(state[2]))
		f.wound_recorded = bool(state[3])


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var grim: bool = Settings.get_value("estilo") == "sombrío"
	var theme: Dictionary = Levels.theme(level)
	e.background_mode = Environment.BG_COLOR
	e.background_color = theme["niebla"] * 0.18 if grim else Color(0.03, 0.035, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = theme["ambiente"] if grim else Color(0.48, 0.52, 0.72)
	e.ambient_light_energy = 0.32 if grim else 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if not grim:  # un punto más de contraste y color; el fondo toma el tono de la zona
		e.background_color = (theme["niebla"] * 0.22).lerp(Color(0.04, 0.04, 0.1), 0.5)
		e.adjustment_enabled = true
		e.adjustment_saturation = 1.1
		e.adjustment_contrast = 1.07
	if grim:  # apagado y contrastado; los avisos rojos siguen destacando
		e.tonemap_exposure = 0.68
		e.adjustment_enabled = true
		e.adjustment_saturation = 0.72
		e.adjustment_contrast = 1.12
	var high: bool = Settings.get_value("calidad") == "alta"
	if is_inside_tree():
		get_viewport().msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	e.glow_enabled = high
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = theme["niebla"]
	# Niebla por distancia: la sala de al lado se ve bien, la segunda apenas y más allá nada.
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_depth_begin = 22.0 if grim else 28.0
	e.fog_depth_end = SIGHT
	e.fog_density = 1.0
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color = theme["luna"]
	moon.light_energy = 0.25 if grim else 0.45
	moon.shadow_enabled = high
	# Sombras solo cerca y en una pasada: se ven igual y cuestan mucho menos.
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 34.0
	add_child(moon)
	if DisplayServer.get_name() != "headless":
		var perf := Perf.new()
		perf.sun = moon
		add_child(perf)
		var watch := Hitch.new()
		watch.run = self
		add_child(watch)
	if grim:
		_build_ash(90 if high else 35)


func _add(f, pos: Vector3) -> void:
	f.world = self
	add_child(f)
	f.global_position = pos
	f.reset_physics_interpolation()
	fighters.append(f)


func _spawn(data: Dictionary, cell: Vector2i, offset: Vector3, as_boss := false):
	if dead.has(data["id"]):
		return null
	Hitch.mark("apareciendo enemigos")
	var foe = _new_foe(data, as_boss)
	if as_boss:
		data["es_comandante"] = true
	else:
		data.erase("es_comandante")
	foe.setup(data, chronicle.tactics(data), level)
	foe.max_hp *= hp_factor
	if as_boss or data.get("subjefe", false):
		foe.max_hp *= Levels.crowd_boss(players.size())
	foe.hp = foe.max_hp
	foe.damage_mult *= damage_factor
	foe.base_speed *= float(Levels.theme(level)["paso"])
	if "prisa" in pacts:
		foe.base_speed *= 1.12
		foe.attack_speed *= 1.12
	foe.home = cell
	foe.sight = 14.0 if as_boss else 11.0
	_add(foe, Fortress.center(cell) + offset)
	foe.dress()
	foe.died.connect(_on_enemy_died)
	foe.escaped.connect(_on_enemy_escaped)
	foe.hit_landed.connect(_on_hit)
	return foe


## Un soldado cualquiera del nivel: oficio, cuerpo, arma y, a veces, una rareza.
func _soldier(id: String, r: RandomNumberGenerator, job := "") -> Dictionary:
	var data := EnemyGen.make(seed_text, id, false, 0)
	var kind: String = job if job != "" else Foes.pick(r, level)
	if job == "" and r.randf() < 0.35:  # cada zona tiene lo suyo
		var local: Array = Levels.theme(level)["fauna"].filter(func(id): return Foes.DATA.has(id) and Foes.DATA[id]["nivel"] <= level)
		if not local.is_empty():
			kind = local[r.randi_range(0, local.size() - 1)]
	data["tipo"] = kind
	if Foes.DATA[kind]["cuerpo"] != "":
		data["cuerpo"] = Foes.DATA[kind]["cuerpo"]
	if Foes.DATA[kind]["arma"] != "":
		data["arma"] = Foes.DATA[kind]["arma"]
	if job == "" and r.randf() < minf(Levels.affix_chance(level, players.size()) * (2.0 if "rarezas" in pacts else 1.0), 0.7):
		data["afijos"] = Foes.pick_affixes(r, Levels.affix_count(level), level)
	return data


func _spawn_enemies() -> void:
	var r := SeedUtil.rng(seed_text, "capitanes")
	var candidates: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono", "fuente"])
	var free: Array = candidates.duplicate()
	var captains: Array = chronicle.living().filter(func(e): return e["id"] != chronicle.data["comandante"])
	captains.sort_custom(func(a, b): return a["id"] < b["id"])
	var placed := {}  # id -> celda
	for i in mini(Levels.captains(level, players.size()), captains.size()):
		var e: Dictionary = captains.pop_at(r.randi_range(0, captains.size() - 1))
		var cell = null
		for friend in Relations.of(chronicle.data["relaciones"], e["id"], "aliado"):
			if placed.has(friend) and r.randf() < 0.6:
				cell = placed[friend]
		if cell == null:
			if free.is_empty():
				break
			cell = free.pop_at(r.randi_range(0, free.size() - 1))
		placed[e["id"]] = cell
		var offset := Vector3(2.5 if placed.values().count(cell) > 1 else 0.0, 0, -3)
		_spawn(e, cell, offset)
		if str(e.get("don", "")) == "escoltado":  # nunca va solo
			for j in 2:
				var escort := _soldier("esc_%s_%d" % [e["id"], j], r, "escudero" if level >= 4 else "soldado")
				_spawn(escort, cell, offset + Vector3(-1.8 + 3.6 * j, 0, 1.6))

	var lair = null  # la sala del lugarteniente
	if Levels.has_sub(level):
		var spots: Array = map["path"].filter(func(c): return c in candidates and not c in placed.values())
		if spots.is_empty():
			spots = candidates.filter(func(c): return not c in placed.values())
		if not spots.is_empty():
			lair = spots[spots.size() * 2 / 3]
			var data := EnemyGen.make(seed_text, "caza_sub_%d" % level, true, 0)
			data["subjefe"] = true
			var pool: Array = Boss.MINOR_ATTACKS.duplicate()
			var pick := SeedUtil.rng(seed_text, "lugarteniente")
			data["ataques"] = [pool.pop_at(pick.randi_range(0, pool.size() - 1)), pool.pop_at(pick.randi_range(0, pool.size() - 1))]
			lieutenant = _spawn(data, lair, Vector3(0, 0, -2))
	# El enemigo que se estrena en este nivel aparece seguro y pronto.
	var newest := Foes.newest(level)
	var showcase: Array = map["path"].filter(func(c): return c in candidates)
	var sizes: Array = Levels.guards(level)
	for cell in candidates:
		var info: Dictionary = map["rooms"][cell]
		var rr := SeedUtil.rng(seed_text, "guardia %d" % info["index"])
		var amount := rr.randi_range(sizes[0], sizes[1])
		if "guardias" in chronicle.data["fortaleza"]["rasgos"]:
			amount += 1
		amount += mini(players.size() - 1, 2)  # en grupo, salas más llenas
		if "horda" in pacts:
			amount += 2
		if cell in placed.values():
			amount -= 1
		if cell == lair:
			amount = maxi(amount - 2, 1)
		var packs := 0  # una manada por sala (dos desde el nivel 12): que no te encierren
		for i in mini(amount, SPOTS.size()):
			var job := newest if i == 0 and not showcase.is_empty() and cell == showcase[0] else ""
			var soldier := _soldier("s%d_%d" % [info["index"], i], rr, job)
			if int(Foes.DATA[soldier["tipo"]].get("manada", 0)) > 0:
				packs += 1
				if packs > (1 if level < 12 else 2):
					soldier = _soldier("s%d_%d" % [info["index"], i], rr, "soldado")
			_spawn(soldier, cell, SPOTS[i])
			_spawn_pack(soldier, cell, SPOTS[i], rr)
	boss = _spawn(chronicle.commander(), map["boss"], Vector3(0, 0, -4), true)


## Algunos no vienen solos: lobos, ratas y alimañas salen en manada.
func _spawn_pack(leader: Dictionary, cell: Vector2i, spot: Vector3, r: RandomNumberGenerator) -> void:
	var extra := int(Foes.DATA[leader["tipo"]].get("manada", 0))
	if extra <= 0:
		return
	if players.size() >= 3:
		extra += 1
	for m in extra:
		var mate := _soldier("%s_m%d" % [leader["id"], m], r, leader["tipo"])
		_spawn(mate, cell, spot + Vector3(cos(m * 2.2) * 1.3, 0, sin(m * 2.2) * 1.3))


func summon_help(leader) -> void:
	hud.say(leader.display_name, "¡A mí, mis guardias!")
	sfx.play("aviso")
	for i in (3 if players.size() >= 3 else 2):
		_spawn_helper(i)
	store()


func _spawn_helper(i: int) -> void:
	var r := SeedUtil.rng(seed_text, "ayuda %d" % i)
	var soldier := _soldier("ayuda_%d" % i, r, Foes.pick(r, level, NO_BACKUP))
	var foe = _spawn(soldier, map["boss"], [Vector3(-6, 0, 4), Vector3(6, 0, 4), Vector3(0, 0, 5)][i % 3])
	if foe:
		foe.awake = true
		if ready_done:
			relay("aparece", [_entry(foe)])


## Esqueletos levantados por un nigromante.
func summon(master, amount: int) -> void:
	for i in amount:
		summoned += 1
		var data := _soldier("leva_%d" % summoned, master.rng, "soldado")
		data["invocado"] = true
		var cell := Fortress.cell_of(master.global_position)
		var at := safe_point(master.global_position, master.global_position + Vector3(2.4, 0, 0).rotated(Vector3.UP, TAU * summoned / 5.0))
		var foe = _spawn(data, cell, at - Fortress.center(cell))
		if foe:
			foe.awake = true
			foe.master = master
			foe.max_hp *= 0.6
			foe.hp = foe.max_hp
			sparks(at + Vector3(0, 0.6, 0), Color(0.65, 0.2, 1.0), 30, 5.0)
			relay("aparece", [_entry(foe)])


## El don "Llamador": pide refuerzos cuando se ve en apuros.
func reinforce(who, amount: int) -> void:
	if client:
		return
	hud.say(who.display_name, "¡A mí!")
	sfx.play("aviso")
	var cell := Fortress.cell_of(who.global_position)
	for i in amount + (1 if players.size() >= 3 else 0):
		summoned += 1
		var data := _soldier("ref_%d" % summoned, who.rng, Foes.pick(who.rng, level, NO_BACKUP))
		var at := safe_point(who.global_position, who.global_position + Vector3(2.8, 0, 0).rotated(Vector3.UP, TAU * summoned / 5.0 + 1.0))
		var foe = _spawn(data, cell, at - Fortress.center(cell))
		if foe:
			foe.awake = true
			foe.home = who.home
			sparks(at + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.2), 24, 5.0)
			relay("aparece", [_entry(foe)])


## Los enemigos vivos cerca de otro (sin contar jugadores, sellos ni a quien pelea con él).
func allies_of(who, radius: float) -> Array:
	return fighters.filter(func(f): return f != who and not f in players and f.team == who.team and f.is_alive() \
		and f != who.duel and f.kind() != "sello" and f.global_position.distance_to(who.global_position) <= radius)


## El comandante y las bestias de cacería no caen de un remate ni se derriban fácil.
func is_champion(f) -> bool:
	if f == boss:
		return true
	return not f in players and str(f.data.get("id", "")).begins_with("caza_")


func steal_ash(p, amount: int) -> int:
	if client or not p in players:
		return 0
	var got := mini(amount, p.ash)
	if got > 0:
		p.ash -= got
		float_text(p.global_position + Vector3(0, 2.4, 0), "-%d ceniza" % got, Color(1.0, 0.5, 0.3))
	return got


func refund_ash(amount: int) -> void:
	if client:
		return
	for p in players:
		p.ash += amount


## Se escapa sin morir: no cuenta como baja ni queda en la memoria.
func vanish(foe, text: String) -> void:
	if client or not foe.is_alive():
		return
	float_text(foe.global_position + Vector3(0, 2.8, 0), text, Color(0.85, 0.8, 0.7))
	sparks(foe.global_position + Vector3(0, 1.0, 0), Color(0.6, 0.55, 0.5), 30, 5.0)
	dead[foe.data["id"]] = true
	if foe.duel and is_instance_valid(foe.duel):
		foe.duel.duel = null
	var home: Vector2i = foe.home
	_remove(foe)
	_check_cleared(home)
	store()


## Golpe fuerte sobre una herida abierta.
func on_sure_hit(attacker, foe) -> void:
	float_text(foe.global_position + Vector3(0, 3.1, 0), "¡GOLPE CERTERO!", Color(1.0, 0.75, 0.2))
	sparks(foe.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.2), 40, 8.0)
	sound("golpazo")
	shockwave(foe.global_position, 2.2)
	if attacker in players:
		impact(attacker, 2)
		_wound_prize(attacker, foe)
		stat(attacker, "certeros")
		attacker.abilities.gain(15.0 * attacker.fury_mult)
		if attacker == player:
			hitstop(120)


## Cerrar una herida con el golpe certero tiene premio, una vez por enemigo.
func _wound_prize(attacker, foe) -> void:
	if client or foe.has_meta("premiado") or foe.data.get("invocado", false):
		return
	foe.set_meta("premiado", true)
	var big: bool = is_champion(foe) or foe.data["capitan"]
	_reward(8.0 if big else 3.0)
	float_text(foe.global_position + Vector3(0, 3.6, 0), "+%d ceniza" % (8 if big else 3), Color(1.0, 0.68, 0.3))
	attacker.abilities.gain((20.0 if big else 5.0) * attacker.fury_mult)
	if big:
		attacker.heal(attacker.max_hp * 0.1)


## Beber con compañeros al lado: el trago se comparte un poco.
func on_drink(user) -> void:
	if client:
		return
	for p in players:
		if p != user and p.is_alive() and p.global_position.distance_to(user.global_position) < 5.0:
			p.heal(p.max_hp * 0.12)
			float_text(p.global_position + Vector3(0, 2.4, 0), "+trago compartido", Color(0.45, 1.0, 0.5))


## Lo hecho en este asalto por cada jugador, para logros y maestría.
func stat(p, key: String, amount := 1) -> void:
	if client or not p in players:
		return
	p.stats[key] = int(p.stats.get(key, 0)) + amount


func minions_of(master) -> Array:
	return fighters.filter(func(f): return not f in players and f.master == master and f.is_alive())


func release_minions(master) -> void:
	for f in minions_of(master):
		f.hp = 0.0
		f.die(null)


func hurt_allies(who, radius: float) -> Array:
	return fighters.filter(func(f): return not f in players and f != who and f.is_alive() and f.hp < f.max_hp * 0.85 \
		and f.global_position.distance_to(who.global_position) < radius)


## Un punto al que se puede saltar sin atravesar paredes ni muebles.
func safe_point(from: Vector3, to: Vector3) -> Vector3:
	var up := Vector3(0, 0.6, 0)
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, to + up, 1))
	if not hit.is_empty():
		to = hit["position"] - up - (to - from).normalized() * 0.7
	var center := Fortress.center(Fortress.cell_of(from))
	return Vector3(clampf(to.x, center.x - 8.7, center.x + 8.7), 0, clampf(to.z, center.z - 8.7, center.z + 8.7))


## Para no abrumar: un tope de enemigos atacando a la vez (los que pelean entre sí no cuentan).
func may_attack(who) -> bool:
	var busy := 0
	for f in fighters:
		# Los saltos y embestidas también ocupan turno.
		if f != who and f.team != 0 and f.state in ["ataque", "especial"] and f.special != "aullido" and not f.dueling():
			busy += 1
	return busy < players.size() + Levels.attackers(level) + (1 if players.size() >= 3 else 0)


func escape_point(who, from: Vector3) -> Vector3:
	var cell := Fortress.cell_of(who.global_position)
	var c := Fortress.center(cell)
	var best: Vector3 = c + (who.global_position - from).normalized() * 8.0
	var score := -999.0
	if not map["rooms"].has(cell) or sealed:
		return best
	for d in map["rooms"][cell]["doors"]:
		var door := c + Vector3(d.x, 0, d.y) * 9.5
		var value := door.distance_to(from) - door.distance_to(who.global_position)
		if value > score:
			score = value
			best = door if who.global_position.distance_to(door) > 1.2 else c + Vector3(d.x, 0, d.y) * Fortress.SIZE
	return best


func _name_of(id: String) -> String:
	return chronicle.enemy(id).get("nombre", "?")


func on_enemy_awake(foe) -> void:
	var job: String = foe.kind()
	if foe != boss and job != "soldado" and not introduced.has(job):
		introduced[job] = true
		_hint("tipo_" + job, true, "%s: %s" % [Foes.DATA[job]["nombre"], Foes.DATA[job]["consejo"]])
	if foe.dueling():
		_announce_duel(foe, foe.duel)
		return
	var line: String = chronicle.greeting(foe.data)
	if line != "":
		hud.say(foe.display_name, line)
	if not foe.data["capitan"]:
		return
	for other in fighters:
		if other.team == 0 or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 18.0:
			continue
		var rel: String = foe.related(other)
		if rel == "aliado":
			hud.message("%s y %s son aliados." % [foe.display_name, other.display_name])
			other.awake = true
		elif rel == "rival":
			hud.message("%s y %s son rivales: sus golpes pueden herirse entre sí." % [foe.display_name, other.display_name])


func on_enemy_flees(foe) -> void:
	if foe.informer:
		hud.say(foe.display_name, "¡Voy a contar cómo peleas!")
		hud.message("%s huye a dar parte. ¡Alcánzalo!" % foe.display_name)
		float_text(foe.global_position + Vector3(0, 3.2, 0), "¡A dar parte!", Color(1.0, 0.35, 0.2))
	else:
		hud.say(foe.display_name, "¡Esto no acaba aquí!")


func _on_enemy_escaped(foe) -> void:
	if not foe.is_alive():
		return
	dead[foe.data["id"]] = true
	var kept: Dictionary = chronicle.fled(foe.data)
	dead[kept["id"]] = true
	_report()
	var known := Habits.brief(lore)
	hud.banner("%s HA DADO PARTE" % kept["nombre"].to_upper(), Color(1.0, 0.5, 0.25))
	hud.message("%s escapó y contó lo que vio. %s." % [kept["nombre"],
		"Ahora saben: " + known if known != "" else "Todavía no sacan nada en claro"])
	var home: Vector2i = foe.home
	_remove(foe)
	_check_cleared(home)
	store()


## La fortaleza aprende lo visto en este asalto.
func _report() -> void:
	_remember_people()
	chronicle.learn(habits)
	lore = chronicle.lore()
	chronicle.save()
	relay("saber", ["fortaleza", JSON.stringify(lore)])
	if "memoria" in pacts:
		_remember()


## Pacto de la memoria: la fortaleza aprende sobre la marcha, sin que nadie se lo cuente.
func _remember() -> void:
	var now := Habits.traits(Habits.merge(chronicle._knowledge()["habitos"], habits))
	now["k"] = 1.0
	lore = now
	relay("saber", ["fortaleza", JSON.stringify(lore)])


func on_boss_reads(who, line: String) -> void:
	if line != "":
		hud.say(who.display_name, line)
		float_text(who.global_position + Vector3(0, 3.6, 0), "¡Te ha leído!", Color(0.8, 0.4, 1.0))
		sfx.play("aviso")
	relay("saber", ["jefe", JSON.stringify(who.reading)])


## Lo que hace cada jugador, para que la fortaleza aprenda.
func note(p, kind: String, key := "") -> void:
	if client or not p in players:
		return
	Habits.note(habits, kind, key)
	if kind in ["arma", "habilidad"]:
		if not personal.has(p.net_id):
			personal[p.net_id] = Habits.empty()
		Habits.note(personal[p.net_id], kind, key)
		_notice_favorite(p, kind)
	if sealed and boss and is_instance_valid(boss):
		Habits.note(boss.seen, kind, key)


## Cómo pelea cada persona: se mira lo que hace, no lo que lleva en la mano.
func _watch_style(delta: float) -> void:
	range_t -= delta
	var sample := range_t <= 0.0
	if sample:
		range_t = 0.5
	for p in players:
		var before: Dictionary = watched.get(p.net_id, {"estado": "libre", "paso": 0, "golpes": 0})
		var state: String = p.state
		var step: int = p.combo_step
		var foe = _closest_foe(p, 12.0)
		if foe:
			var to: Vector3 = foe.global_position - p.global_position
			to.y = 0
			if state == "esquiva" and before["estado"] != "esquiva":
				observe(p, "rueda_" + roll_side(to, p.forward()))
			if state != "ataque" and before["estado"] == "ataque" and state != "aturdido":
				if int(p.weapon["combo"]) > 1:
					observe(p, "combo_entero" if before["paso"] >= int(p.weapon["combo"]) - 1 else "combo_corto")
			if sample and to.length() < 10.0:
				observe(p, "cerca" if to.length() < 3.2 else "lejos")
		if foe and sample:  # dos muestras por segundo mientras hay pelea
			if state == "ataque" or state == "carga" or state == "especial":
				observe(p, "ataca")
			elif p.blocking or foe.global_position.distance_to(p.global_position) > 5.0:
				observe(p, "guarda")
		if foe and state == "especial" and p.abilities.current == "frasco" and before["estado"] != "especial":
			observe(p, "bebe")
		var rolled: float = time if state == "esquiva" else float(before.get("rodo", -9.0))
		watched[p.net_id] = {"estado": state, "paso": step, "rodo": rolled}


## En qué momento te han dado: de ahí salen tus puntos débiles.
func _note_hurt(attacker, p) -> void:
	if not is_instance_valid(attacker) or attacker.team == p.team:
		return
	observe(p, "herido")
	if time - float(watched.get(p.net_id, {}).get("rodo", -9.0)) < 1.1:
		observe(p, "cae_rodando")
	if p.st < p.max_st * 0.3:
		observe(p, "cae_cansado")
	var from: Vector3 = attacker.global_position - p.global_position
	from.y = 0
	if from.length() < 5.0 and p.forward().dot(from.normalized()) < -0.25:
		observe(p, "cae_espalda")


## El peligro propio de la zona. Solo cae mientras hay pelea, avisa antes y también daña a los enemigos.
func _zone_danger(delta: float) -> void:
	var kind: String = Levels.theme(level)["peligro"]
	if kind == "" or over or won:
		return
	danger_t -= delta
	if danger_t > 0.0:
		return
	danger_t = 4.5
	var hurt: float = (9.0 + 0.7 * minf(level, 30.0))
	for p in players:
		if not p.is_alive() or not _closest_foe(p, 14.0):
			continue
		var at: Vector3 = p.global_position + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
		match kind:
			"rayos":
				zone(p.global_position, 1.8, 1.3, hurt, true, "", "rayo")
				zone(at, 1.8, 1.7, hurt, true, "", "rayo")
			"fuego":
				zone(at, 2.4, 1.5, hurt, true, "", "fuego")
			"escarcha":
				zone(at, 2.4, 1.4, hurt * 0.6, true, "", "lento")
			"veneno":
				patch(at, 1.8, 6.0, hurt * 0.4, "veneno", -1)  # -1: daña a todos


## Hacia dónde rueda respecto del enemigo que tiene delante.
static func roll_side(to_foe: Vector3, moving: Vector3) -> String:
	var ahead := to_foe.normalized()
	var along := moving.dot(ahead)
	if absf(along) > 0.72:
		return "encima" if along > 0.0 else "atras"
	return "izq" if moving.dot(Vector3.UP.cross(ahead)) > 0.0 else "der"


func _closest_foe(p, reach: float):
	var best = null
	for f in fighters:
		if f.team != p.team and f.is_alive() and f.get("awake") == true:
			var d: float = f.global_position.distance_to(p.global_position)
			if d < reach:
				reach = d
				best = f
	return best


## El arma y la habilidad que más repite alguien, en cuanto se nota.
func favorites(p) -> Dictionary:
	var seen: Dictionary = personal.get(p.net_id, {})
	if seen.is_empty():
		return {"arma": "", "habilidad": ""}
	return {"arma": Habits.favorite(seen["armas"], 0.6, 12.0), "habilidad": Habits.favorite(seen["habilidades"], 0.45, 5.0)}


func _notice_favorite(p, kind: String) -> void:
	var found: String = favorites(p)[kind]
	var mark := "%s %s %s" % [p.net_id, kind, found]
	if found == "" or noticed.has(mark):
		return
	noticed[mark] = true
	var data: Dictionary = Weapons.DATA if kind == "arma" else Abilities.DATA
	if data.has(found):
		tell(p, "Los enemigos lo notan: ya saben defenderse de tu %s." % str(data[found]["nombre"]).to_lower())


## Guarda lo visto de cada persona para la próxima vez.
func _remember_people() -> void:
	if client or not chronicle or daily != "" or practice:
		return
	for p in players:
		if personal.has(p.net_id):
			chronicle.keep_person(p.display_name, personal[p.net_id])


func observe(p, kind: String) -> void:
	if not personal.has(p.net_id):
		personal[p.net_id] = Habits.empty()
	Habits.note(personal[p.net_id], kind)
	Habits.note(habits, kind)  # esto es lo que contará quien escape
	var style: Dictionary = Habits.style(personal[p.net_id])
	for key in style:
		var found: String = style[key]
		var mark := "%s %s %s" % [p.net_id, key, found]
		if found != "" and not noticed.has(mark):
			noticed[mark] = true
			tell(p, "Los enemigos lo notan: %s." % Habits.STYLE_TEXT[key][found])
	var mood: Dictionary = Habits.attitude(personal[p.net_id])
	var lines := {}
	if mood["actitud"] != "":
		lines[mood["actitud"]] = Habits.MOOD_TEXT[mood["actitud"]]
	if mood["curandero"]:
		lines["curandero"] = "te curas a menudo: irán por ti cuando bebas"
	for id in lines:
		var mark := "%s %s" % [p.net_id, id]
		if not noticed.has(mark):
			noticed[mark] = true
			tell(p, "Los enemigos lo notan: %s." % lines[id])
	var weak: Dictionary = Habits.weaknesses(personal[p.net_id])
	for key in weak:
		var mark := "%s %s" % [p.net_id, key]
		if weak[key] and not noticed.has(mark):
			noticed[mark] = true
			tell(p, "Los enemigos lo notan: %s." % Habits.WEAK_TEXT[key])
			if key == "debil_rodando":  # el invitado tiene que ver los mismos amagos
				relay("amagan", [p.net_id])


## Lo que saben de esa persona: lo visto en este asalto y, si no, lo que ya contaban.
func style_of(p) -> Dictionary:
	var seen: Dictionary = personal.get(p.net_id, {})
	var out: Dictionary = Habits.style(seen) if not seen.is_empty() else {"lado": "", "combo": "", "rango": ""}
	var k := 0.75 if out.values().any(func(v): return v != "") else 0.0
	if p == player:  # la crónica es la tuya
		for key in out:
			if out[key] == "" and str(lore.get(key, "")) != "":
				out[key] = lore[key]
				k = maxf(k, float(lore.get("k", 0.0)))
	var weak: Dictionary = Habits.weaknesses(seen)
	for key in weak:
		out[key] = weak[key] or (p == player and bool(lore.get(key, false)))
		if out[key]:
			k = maxf(k, 0.75)
	if feinted.has(p.net_id):
		out["debil_rodando"] = true
		k = maxf(k, 0.75)
	var mood: Dictionary = Habits.attitude(seen)
	out["actitud"] = mood["actitud"] if mood["actitud"] != "" or p != player else str(lore.get("actitud", ""))
	out["curandero"] = mood["curandero"] or (p == player and bool(lore.get("curandero", false)))
	if out["actitud"] != "" or out["curandero"]:
		k = maxf(k, 0.75)
	var liked := favorites(p)
	for key in liked:
		out[key] = liked[key] if liked[key] != "" or p != player else str(lore.get(key, ""))
		if out[key] != "":
			k = maxf(k, 0.75)
	out["k"] = k
	return out


func _remove(foe) -> void:
	for p in players:
		if p.target == foe:
			p.target = null
	relay("fuera", [foe.net_id])
	fighters.erase(foe)
	foe.queue_free()


func discover(foe, key: String, text: String) -> void:
	float_text(foe.global_position + Vector3(0, 2.6, 0), text, Color(1.0, 0.85, 0.2) if key == "sabe_debilidad" else Color(0.7, 0.75, 0.85))
	foe.data[key] = true
	relay("sabe", [foe.net_id, key])


# --- peleas entre ellos ---

## Algunas veces, al llegar, ya hay dos peleando: capitanes entre sí, un soldado ambicioso,
## o alguien disputándole el mando al comandante.
func _stage_duels() -> void:
	var r := SeedUtil.rng(seed_text, "duelos")
	var foes: Array = fighters.filter(func(f): return not f in players and f != boss and not f.data.get("subjefe", false))
	var captains: Array = foes.filter(func(f): return f.data["capitan"])
	var soldiers: Array = foes.filter(func(f): return not f.data["capitan"] and f.kind() in DUELLISTS)
	if boss and r.randf() < 0.3:
		var pool: Array = captains if not captains.is_empty() and r.randf() < 0.6 else soldiers
		if not pool.is_empty():
			var challenger = pool[r.randi_range(0, pool.size() - 1)]
			captains.erase(challenger)
			soldiers.erase(challenger)
			challenger.home = map["boss"]
			_set_duel(boss, challenger, Fortress.center(map["boss"]) + Vector3(0, 0, -3))
	if r.randf() < 0.55 and not captains.is_empty():
		var one = captains.pop_at(r.randi_range(0, captains.size() - 1))
		var rivals: Array = captains.filter(func(f): return one.related(f) == "rival")
		var two = null
		if not rivals.is_empty():
			two = rivals[0]
		elif not soldiers.is_empty() and (captains.is_empty() or r.randf() < 0.5):
			two = soldiers[r.randi_range(0, soldiers.size() - 1)]
		elif not captains.is_empty():
			two = captains[r.randi_range(0, captains.size() - 1)]
		if two:
			two.home = one.home
			_set_duel(one, two, Fortress.center(one.home) + Vector3(0, 0, -3))


func _set_duel(a, b, at: Vector3) -> void:
	a.duel = b
	b.duel = a
	a.global_position = at + Vector3(-1.5, 0, 0)
	b.global_position = at + Vector3(1.5, 0, 0)
	a.face(b.global_position - a.global_position)
	b.face(a.global_position - b.global_position)


func _announce_duel(a, b) -> void:
	if duel_told.has(a) or duel_told.has(b):
		return
	duel_told[a] = true
	var lines: Array = QUARRELS[absi(int(a.data["azar"])) % QUARRELS.size()]
	b.awake = true
	hud.banner("PELEA ENTRE ELLOS", Color(0.9, 0.55, 0.3))
	hud.say(b.display_name, lines[0])
	hud.say(a.display_name, lines[1])
	hud.message("%s y %s se están matando. Puedes dejarlos... o meterte." % [a.display_name, b.display_name])


## El jugador golpea a uno de los que peleaban: ese deja la pelea y va a por él.
func break_duel(foe) -> void:
	if not foe.duel:
		return
	foe.duel = null
	hud.say(foe.display_name, "¡Ah, tú! Esto lo arreglamos después.")


func _duel_won(winner, loser) -> void:
	winner.duel = null
	if loser == boss:
		_usurp(winner)
		return
	if not (winner.data["capitan"] or loser.data["capitan"]):
		return
	if not winner.data.get("invocado", false):
		if not winner.data["capitan"]:  # un soldado cualquiera gana nombre propio
			_promote(winner)
		chronicle.duel(winner.data, loser.data)
	winner.heal(winner.max_hp * 0.5)
	winner.damage_mult *= 1.2
	hud.banner("%s SALE FORTALECIDO" % winner.display_name.to_upper(), Color(1.0, 0.6, 0.25))
	hud.message("%s venció a %s y ahora manda más." % [winner.display_name, loser.display_name])


func _promote(foe) -> void:
	dead[foe.data["id"]] = true
	foe.data = chronicle.remember(foe.data)
	foe.display_name = foe.data["nombre"]


## Quien mata al comandante se queda con su puesto.
func _usurp(winner) -> void:
	if not winner.data["capitan"]:
		_promote(winner)
	var new_data: Dictionary = winner.data
	var at: Vector3 = winner.global_position
	chronicle.usurp(new_data)
	dead[new_data["id"]] = true  # deja su antiguo puesto en la sala
	_remove(winner)
	dead.erase(new_data["id"])
	boss = _spawn(new_data, map["boss"], at - Fortress.center(map["boss"]), true)
	boss.awake = true
	relay("aparece", [_entry(boss)])
	hud.banner("%s TOMA EL MANDO" % boss.display_name.to_upper(), Color(1.0, 0.76, 0.3))
	hud.say(boss.display_name, "Ahora mando yo. Y tú eres lo primero que voy a resolver.")
	sfx.play("golpazo")


# --- mejoras ---

## La primera, tercera, quinta... sala limpiada da a cada jugador una mejora a elegir.
func _check_cleared(cell: Vector2i) -> void:
	if cell == map["boss"] or cleared.has(cell):
		return
	if fighters.any(func(f): return f.team != 0 and f.is_alive() and f.home == cell):
		return
	cleared[cell] = true
	if "memoria" in pacts:
		_remember()
	_give_prize(cell)


## El premio que anunciaban las puertas de la sala.
func _give_prize(cell: Vector2i) -> void:
	var id: String = prizes.id_of(cell)
	var kind: String = prizes.claim(cell)
	if kind == "":
		return
	relay("abrir", [id])
	sfx.play("desvio")
	match kind:
		"mejora":
			for p in players:
				p.pending += 1
				_next_offer(p)
			hud.message("Sala limpia: elijan una mejora.")
		"ceniza":
			var amount := 14 + 5 * level
			_reward(amount, true)
			hud.message("Sala limpia: +%d de ceniza." % amount)
		"cura":
			for p in players:
				if p.is_alive():
					p.heal(p.max_hp * 0.3)
				p.abilities.flasks = mini(p.abilities.flasks + 1, p.abilities.max_flasks)
			hud.message("Sala limpia: recuperan vida y un frasco.")


func _next_offer(p) -> void:
	if not p.offer.is_empty() or p.pending <= 0:
		return
	p.pending -= 1
	var best := 0
	if p.premium > 0:
		p.premium -= 1
		best = 1
	p.offer = Boons.offer(seed_text, p.boons.size(), p.net_id, p.boons, level, best, p.slots)


func choose_boon(p, index: int) -> void:
	if index < 0 or index >= p.offer.size() or not p.is_alive():
		return
	var id: String = p.offer[index]
	if id.begins_with("$"):  # artículo del mercader
		events.buy(p, id.substr(1))
		return
	p.offer = []
	Boons.apply(p, id)
	tell(p, "Mejora: %s. %s." % [Boons.title(id), Boons.text(id)])
	sfx.play("desvio")
	_next_offer(p)
	store()


func price_of(p, id: String) -> int:
	return events.price(p, id)


# --- usar cosas: braseros, mercader, cofres, pergaminos y el altar ---

func use(p) -> void:
	if client or over or not p.is_alive():
		return
	if near_portal(p):
		if players.all(func(each): return not each.is_alive() or near_portal(each, 6.0)):
			leave()
		else:
			tell(p, "Acérquense todos al portal para cruzarlo juntos.")
		return
	if events.use(p):
		store()
		return
	if braziers.use(p):
		tell(p, "Tus golpes serán de %s hasta acabar el nivel." % p.base_element)
		sfx.play("desvio")
		store()
		return
	var id: String = things.nearest(p.global_position)
	if id == "":
		use_altar(p)
		return
	var kind: String = things.list[id]["tipo"]
	_mark_open(id)
	relay("abrir", [id])
	if kind == "cofre":
		stat(p, "cofres")
		if id == "cofre_secreto":
			_secret_reward(id)
		elif not events.chest(p, id):
			_chest_reward(p, id)
	else:
		_read_note(p)
	store()


## Los dos guardias escondidos en un cofre trampa. Dependen solo de la semilla y del cofre, así que
## al reanudar salen los mismos (`only`: los que seguían en pie).
func _spring_trap(id: String, r: RandomNumberGenerator, only = null) -> void:
	var at: Vector3 = things.list[id]["pos"]
	var cell: Vector2i = things.list[id]["cell"]
	for i in 2:
		var soldier := _soldier("trampa_%s_%d" % [id, i], r)
		if only != null and not only.has(soldier["id"]):
			continue
		var spot := safe_point(at, at + (Fortress.center(cell) - at).normalized().rotated(Vector3.UP, i * 1.4 - 0.7) * 3.5)
		var foe = _spawn(soldier, cell, spot - Fortress.center(cell))
		if foe:
			foe.awake = true
			if ready_done:
				relay("aparece", [_entry(foe)])


## Con las runas rotas, tres golpes a la pared agrietada la derriban.
func _hit_secret(f) -> void:
	if fortress.plug == null:
		return
	var to: Vector3 = fortress.plug.position - f.global_position
	to.y = 0
	if to.length() > maxf(float(f.weapon["alcance"]), 2.4) + 0.6 or f.forward().angle_to(to.normalized()) > 1.1:
		return
	var left: int = things.seals_left()
	if left > 0:
		if time - _seal_warned > 5.0:
			_seal_warned = time
			sparks(fortress.plug.position + Vector3(0, 1.4, 0), Color(0.7, 0.3, 1.0), 20, 3.0)
			hud.message("Un sello sostiene la pared: %s en la fortaleza." % ("queda una runa violeta" if left == 1 else "quedan %d runas violetas" % left))
		return
	secret_hits += 1
	var at: Vector3 = fortress.plug.position + Vector3(0, 1.4, 0)
	sparks(at, Color(0.75, 0.68, 0.58), 16, 4.0)
	sound("golpazo")
	if secret_hits < 3:
		return
	sparks(at, Color(0.75, 0.68, 0.58), 60, 8.0)
	_mark_open("secreto")
	relay("abrir", ["secreto"])
	hud.message("¡La pared cede! Había una sala oculta.")
	store()


func _open_secret() -> void:
	if not fortress.open_secret():
		return
	things.add_secret(map)
	fortress.light_around(room)
	hud.minimap.secret = map["secret"]["cell"]


func _mark_open(id: String, animate := true) -> void:
	if id == "pozo":
		events.spend_well()
	elif id.begins_with("premio_"):
		prizes.claim_id(id)
	elif id == "secreto":
		_open_secret()
	elif id.begins_with("columna_"):
		arena.break_pillar(id.get_slice("_", 1).to_int())
	elif id == "altar":
		used[altar_cell] = true
	elif id == "brasa":
		_drop_ember()
	else:
		things.open(id, animate)


func _opened() -> Array:
	var out: Array = things.opened()
	if map.has("secret") and fortress.plug == null:
		out.push_front("secreto")  # primero: las cosas de dentro existen al abrirlo
	if used.has(altar_cell):
		out.append("altar")
	out.append_array(prizes.claimed)
	return out


## El cofre de la sala oculta: dos mejoras raras para todos, vida y frascos llenos y mucha ceniza.
func _secret_reward(id: String) -> void:
	var at: Vector3 = things.list[id]["pos"]
	sparks(at + Vector3(0, 1.1, 0), Color(0.8, 0.55, 1.0), 60, 7.0)
	sfx.play("desvio")
	for each in players:
		each.pending += 2
		each.premium += 2
		_next_offer(each)
		each.heal(each.max_hp)
		each.abilities.flasks = each.abilities.max_flasks
		stat(each, "secretos")
	var amount := 90 + 25 * level
	_reward(amount, true)
	float_text(at + Vector3(0, 1.8, 0), "+%d ceniza" % amount, Color(0.85, 0.65, 1.0))
	hud.message("¡Tesoro oculto! Dos mejoras raras, vida llena y mucha ceniza.")


func _chest_reward(p, id: String) -> void:
	var r := SeedUtil.rng(seed_text, "premio " + id)
	var roll := r.randf()
	var at: Vector3 = things.list[id]["pos"]
	sparks(at + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.35), 40, 6.0)
	sfx.play("desvio")
	if roll < 0.14 and level >= 2:
		hud.message("¡El cofre era una trampa!")
		sfx.play("aviso")
		_spring_trap(id, r)
	elif roll < 0.34:
		for each in players:
			each.pending += 1
			_next_offer(each)
		hud.message("Dentro había una reliquia: elijan una mejora.")
	elif roll < 0.54:
		for each in players:
			each.heal(each.max_hp * 0.35)
			each.abilities.flasks = each.abilities.max_flasks
		hud.message("Dentro había frascos y vendas: vida y frascos repuestos.")
	else:
		var amount := 18 + 6 * level + r.randi_range(0, 10)
		_reward(amount, true)
		float_text(at + Vector3(0, 1.8, 0), "+%d ceniza" % amount, Color(1.0, 0.7, 0.35))
		hud.message("El cofre guardaba ceniza.")


## Un pergamino cuenta el punto débil de alguien, o lo que ellos saben de ti.
func _read_note(p) -> void:
	sfx.play("desvio")
	_boss_lesson()
	var known := Habits.brief(lore)
	var targets: Array = chronicle.living().filter(func(e): return not e["sabe_debilidad"])
	targets.sort_custom(func(a, b): return (a["id"] == chronicle.data["comandante"]) and b["id"] != chronicle.data["comandante"])
	if not targets.is_empty():
		var e: Dictionary = targets[0]
		e["sabe_debilidad"] = true
		for f in fighters:
			if not f in players and f.data["id"] == e["id"]:
				relay("sabe", [f.net_id, "sabe_debilidad"])
		hud.message("Pergamino: «%s — %s»." % [e["nombre"], EnemyGen.WEAKNESSES[e["debilidad"]]])
	else:
		_reward(25 + 5 * level)
		hud.message("El pergamino ya no dice nada nuevo, pero la ceniza que lo envolvía sirve.")
	if known != "":
		tell(p, "También hay un informe sobre ti: %s." % known)


## Los pergaminos también enseñan a enfrentarse al comandante: su aviso se alarga.
func _boss_lesson() -> void:
	for id in arena._available_lessons():
		if arena.learned.has(id):
			continue
		var before: Array = arena.intel()
		arena.learn(id)
		for line in arena.intel():
			if not line in before:
				hud.message("Pergamino del comandante. %s" % line)
		return


func _seal_broken(at: Vector3) -> void:
	sparks(at + Vector3(0, 0.6, 0), Color(0.7, 0.3, 1.0), 40, 5.0)
	sound("desvio")
	var left: int = things.seals_left()
	if left > 0:
		hud.message("Runa rota. %s." % ("Queda una" if left == 1 else "Quedan %d" % left))
	else:
		var where: String = MapGen.NAMES[map["rooms"][map["secret"]["from"]]["type"]]
		hud.message("El sello se ha roto. Una pared quedó floja en: %s." % where)


func _break_jar(id: String) -> void:
	if not things.open(id):
		return
	relay("abrir", [id])
	store.call_deferred()  # roto queda, aunque salgas justo después
	var at: Vector3 = things.list[id]["pos"]
	if things.list[id]["tipo"] == "runa":
		_seal_broken(at)
		return
	sparks(at + Vector3(0, 0.6, 0), Color(0.65, 0.4, 0.25), 24, 4.0)
	sound("golpe")
	var roll := randf()
	if roll < 0.55:
		var amount := 2 + randi() % (3 + level)
		_reward(amount, true)
		float_text(at + Vector3(0, 1.3, 0), "+%d ceniza" % amount, Color(1.0, 0.7, 0.35))
	elif roll < 0.68:
		for p in players:
			p.heal(10.0)
		float_text(at + Vector3(0, 1.3, 0), "+vida", Color(0.45, 1.0, 0.5))


# --- ceniza ---

## Todos ganan lo mismo, cada uno con su bonificación. `loot`: sale de cofres o jarrones.
func _reward(amount: float, loot := false) -> void:
	var bonus := 1.0 + Pacts.bonus(pacts)
	for p in players:
		var mult: float = p.ash_mult * bonus
		if loot:
			mult *= p.chest_mult * (2.0 if p.boons.has("suerte") else 1.0)
		var got := roundi(amount * mult)
		p.ash += got


func _ash_for(foe) -> float:
	if foe.data.get("invocado", false):
		return 0.0
	var base: float = Foes.DATA[foe.kind()]["ceniza"]
	if foe == boss:
		base = 60.0 + 15.0 * level
	elif is_champion(foe):
		base = 30.0 + 6.0 * level
	elif foe.data["capitan"]:
		base = maxf(base, 15.0)
	if foe.is_elite():
		base *= 2.0
	return base * (1.0 + 0.08 * (level - 1))


# --- altar: vida máxima a cambio de una mejora ---

func _build_altar() -> void:
	var rooms: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono", "fuente", "armeria"])
	if rooms.is_empty():
		return
	var r := SeedUtil.rng(seed_text, "altar")
	altar_cell = rooms[r.randi_range(0, rooms.size() - 1)]
	altar = Node3D.new()
	var middle := Fortress.center(altar_cell)
	altar.position = fortress.first_free([Vector3(-4.5, 0, 4.5), Vector3(-3.2, 0, 3.2), Vector3(3.2, 0, 3.2),
		Vector3(-3.2, 0, -3.2), Vector3(-7.0, 0, 3.0), Vector3(-2.6, 0, 2.6), Vector3(2.6, 0, 2.6)].map(func(off): return middle + off), 0.7)
	add_child(altar)
	Body.box(altar, Vector3(1.4, 0.5, 1.4), Vector3(0, 0.25, 0), Body.material(Color(0.22, 0.2, 0.25)))
	Body.box(altar, Vector3(0.8, 0.5, 0.8), Vector3(0, 0.75, 0), Body.material(Color(0.3, 0.27, 0.32)))
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.0, 1.4)
	fortress.solids.append(AABB(altar.position - Vector3(0.7, 0, 0.7), Vector3(1.4, 1.0, 1.4)))
	shape.shape = box
	shape.position.y = 0.5
	solid.add_child(shape)
	altar.add_child(solid)
	var glow := Node3D.new()
	glow.name = "brillo"
	altar.add_child(glow)
	Body.box(glow, Vector3(0.45, 0.45, 0.45), Vector3(0, 1.55, 0), Body.material(Color(1.0, 0.2, 0.35), 2.5), Vector3(45, 0, 45))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.25, 0.35)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position.y = 1.8
	glow.add_child(light)


func near_altar(p) -> bool:
	return altar != null and not used.has(altar_cell) and p.global_position.distance_to(altar.position) < 2.6


func use_altar(p) -> void:
	if client or over or not p.is_alive() or not near_altar(p):
		return
	if p.max_hp - ALTAR_PRICE < 60.0:
		tell(p, "No te queda vida que entregar.")
		return
	used[altar_cell] = true
	p.max_hp -= ALTAR_PRICE
	p.hp = minf(p.hp, p.max_hp)
	p.pending += 1
	_next_offer(p)
	relay("altar", [])
	hud.message("El altar de ceniza cobra su precio a %s: menos vida, más poder." % p.display_name)
	sfx.play("golpazo")
	store()


# --- ambiente y brasa ---

## Ceniza que cae siempre alrededor del jugador.
func _build_ash(amount: int) -> void:
	ash = CPUParticles3D.new()
	ash.amount = amount
	ash.lifetime = 7.0
	ash.preprocess = 7.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(13, 1, 13)
	ash.direction = Vector3(0.3, -1, 0.1)
	ash.spread = 25.0
	ash.gravity = Vector3(0, -0.05, 0)
	ash.initial_velocity_min = 0.5
	ash.initial_velocity_max = 1.1
	var flake := BoxMesh.new()
	flake.size = Vector3(0.07, 0.016, 0.07)
	flake.material = Body.material(Color(0.72, 0.62, 0.55), 0.5)
	ash.mesh = flake
	ash.position.y = 6.0
	add_child(ash)


## Si caíste en el asalto anterior, tu brasa sigue a la misma altura del camino.
func _build_ember() -> void:
	var step: int = int(chronicle.data.get("brasa_caida", -1))
	if step < 0 or map["path"].size() < 3:
		return
	ember = Node3D.new()
	ember.position = Fortress.center(map["path"][clampi(step, 1, map["path"].size() - 2)]) + Vector3(3.5, 0, 3.5)
	add_child(ember)
	for i in 3:
		Body.box(ember, Vector3(0.22, 0.22, 0.22), Vector3(sin(i * 2.1) * 0.25, 0.15 + i * 0.3, cos(i * 2.1) * 0.25),
			Body.material(Color(1.0, 0.55, 0.12), 3.0), Vector3(45, i * 40, 45))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.position.y = 1.2
	ember.add_child(light)


func _take_ember(p) -> void:
	chronicle.data.erase("brasa_caida")
	_drop_ember()
	relay("brasa", [])
	p.heal(p.max_hp * 0.25)
	p.pending += 1
	_next_offer(p)
	_reward(20 + 5 * level)
	hud.message("%s recupera la brasa perdida: elige una mejora." % p.display_name)
	sfx.play("desvio")
	store()


func _drop_ember() -> void:
	if ember:
		ember.queue_free()
		ember = null


## Hasta dónde llegó el asalto por el camino al comandante.
func _depth() -> int:
	var depth := 1
	for i in map["path"].size():
		if visited.has(map["path"][i]):
			depth = maxi(depth, i)
	return depth


# --- zonas y golpes extra ---

## Marca en el suelo que estalla: hechizos, explosiones. `hurt_all` alcanza también a los suyos.
func zone(at: Vector3, radius: float, delay: float, damage: float, hurt_all := false, source_id := "", effect := "") -> void:
	if client:
		return
	var node = _zone_node(at, radius, delay, true, effect)
	node.apply = _explode.bind(Vector3(at.x, 0, at.z), radius, damage, hurt_all, source_id, effect)
	relay("zona", [at, radius, delay, true, effect])


func _zone_node(at: Vector3, radius: float, delay: float, hostile: bool, effect := ""):
	var node = Zone.new()
	node.radius = radius
	node.delay = delay
	node.hostile = hostile
	node.effect = effect
	node.position = Vector3(at.x, 0, at.z)
	add_child(node)
	return node


## Charco que dura (equipo 1 daña a los jugadores; 0, a los enemigos).
func patch(at: Vector3, radius: float, seconds: float, dps: float, effect: String, team: int) -> void:
	if client:
		return
	_patch_node(at, radius, seconds, effect, team).dps = dps
	relay("charco", [at, radius, seconds, effect, team])


func _patch_node(at: Vector3, radius: float, seconds: float, effect: String, team: int):
	var node = Patch.new()
	node.radius = radius
	node.seconds = seconds
	node.effect = effect
	node.team = team
	node.world = self
	node.position = Vector3(at.x, 0, at.z)
	add_child(node)
	return node


## Una línea de luz un instante: cadenas, rayos y miras. Acepta puntos o combatientes.
func beam(from, to, color: Color) -> void:
	var a: Vector3 = from if from is Vector3 else from.global_position + Vector3(0, 1.3, 0)
	var b: Vector3 = to if to is Vector3 else to.global_position + Vector3(0, 1.1, 0)
	relay("rayo", [a, b, color])
	_beam(a, b, color)


func _beam(a: Vector3, b: Vector3, color: Color) -> void:
	var length := a.distance_to(b)
	if length < 0.05:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, length)
	mesh.material = Body.material(color, 2.2)
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.global_position = (a + b) / 2.0
	line.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	line.create_tween().tween_callback(line.queue_free).set_delay(0.1)


func _explode(at: Vector3, radius: float, damage: float, hurt_all: bool, source_id: String, effect := "") -> void:
	if over:
		return
	shockwave(at, radius)
	var source = null
	for f in fighters:
		if f.net_id == source_id and f.is_alive():
			source = f
	for f in fighters.duplicate():
		if not is_instance_valid(f) or not f.is_alive() or f == source or (not f in players and not hurt_all):
			continue
		var flat: Vector3 = f.global_position - at
		flat.y = 0
		if flat.length() > radius + 0.3:
			continue
		var result: String = f.take_hit(source, damage, {"arma": "habilidad", "sin_bloqueo": true, "empuje": 6.0})
		if result in ["golpe", "roto", "bloqueado"] and f.is_alive():
			match effect:
				"lento":
					f.slow_t = maxf(f.slow_t, 2.5)
				"veneno":
					f.poison(damage * 0.12, 4.0, source)
				"fuego":
					f.burn(damage * 0.15, 3.0, source)
				"rayo":
					f.stun(0.5)
		if source:
			_on_hit(source, f, result, damage)
		elif result in ["golpe", "roto"]:
			sound("golpe")
			sparks(f.global_position + Vector3(0, 1.3, 0), Color(1.0, 0.25, 0.15))


## El meteoro de un jugador.
func meteor(user, at: Vector3, damage: float) -> void:
	var node = _zone_node(at, Abilities.METEOR_RADIUS, 0.85, false)
	relay("zona", [at, Abilities.METEOR_RADIUS, 0.85, false, ""])
	node.apply = func():
		if not is_instance_valid(user) or over:
			return
		shockwave(at, Abilities.METEOR_RADIUS)
		for f in fighters.duplicate():
			if f.team != user.team and f.is_alive() and at.distance_to(f.global_position) <= Abilities.METEOR_RADIUS + 0.3:
				strike_one(user, f, damage, 9.0)


## Un golpe extra (no rellena Furia ni vuelve a disparar otras mejoras).
func strike_one(user, foe, amount: float, push: float) -> void:
	var result: String = foe.take_hit(user, amount, {"arma": "habilidad", "sin_bloqueo": true, "empuje": push})
	var before: bool = user.no_fury
	user.no_fury = true
	_on_hit(user, foe, result, amount)
	user.no_fury = before


func burst(user, at: Vector3, radius: float, amount: float, push: float, except) -> void:
	shockwave(at, radius)
	for f in fighters.duplicate():
		if f != except and f.team != user.team and f.is_alive() and at.distance_to(f.global_position) <= radius:
			strike_one(user, f, amount, push)


func on_rebirth(p) -> void:
	shockwave(p.global_position, 3.5)
	float_text(p.global_position + Vector3(0, 3.0, 0), "¡Última brasa!", Color(1.0, 0.6, 0.2))
	tell(p, "La última brasa te sostiene. No habrá otra en este asalto.")
	for f in fighters:
		if f.team != 0 and f.is_alive() and f != boss and p.global_position.distance_to(f.global_position) < 3.5:
			f.stun(1.5)


# --- varios jugadores ---

func nearest_player(from: Vector3):
	var best = players[0]
	var dist := INF
	for p in players:
		if p.is_alive() and from.distance_to(p.global_position) < dist:
			dist = from.distance_to(p.global_position)
			best = p
	return best


func player_in(cell: Vector2i) -> bool:
	return players.any(func(p): return p.is_alive() and Fortress.cell_of(p.global_position) == cell)


func _by_slot(slot: int):
	for p in players:
		if p.net_id == "p%d" % slot:
			return p
	return null


## Mensaje solo para un jugador.
func tell(who, text: String) -> void:
	if who == player:
		hud.message_local(text)
	elif net:
		net.send_event("mensaje", [text])


func relay(name: String, args: Array) -> void:
	if net and not client and ready_done:
		net.send_event(name, args)


func guest_action(slot: int, action: String, arg) -> void:
	if arg is Vector3 and not arg.is_finite():
		return
	var friend = _by_slot(slot)
	if friend and friend != player and friend.is_alive() and not over:
		friend.act(action, arg)


func guest_input(slot: int, move: Vector3, sprint: bool, block: bool, yaw: float, hold := false) -> void:
	var friend = _by_slot(slot)
	if friend and friend != player and move.is_finite() and is_finite(yaw):
		friend.remote_input = {"move": Vector3(move.x, 0, move.z).limit_length(1.0), "sprint": sprint, "block": block, "yaw": yaw,
			"hold": hold}


func remove_guest(slot: int) -> void:
	var friend = _by_slot(slot)
	if not friend or friend == player:
		return
	var gone: String = friend.display_name
	players.erase(friend)
	fighters.erase(friend)
	revive.erase(friend)
	relay("fuera", [friend.net_id])
	friend.queue_free()
	hud.message("%s salió de la partida." % gone)
	if not over and not players.any(func(p): return p.is_alive()):
		if won:
			leave()
		else:
			_defeat()


func snapshot() -> Dictionary:
	# La foto admite 200: primero jugadores, comandante y vivos; luego los caídos cercanos.
	var first: Array = []
	var rest: Array = []
	var last: Array = []
	for f in fighters:  # los dormidos y lejanos no cambian: no hace falta mandarlos
		if f in players or f == boss:
			first.append(f)
		elif f.state != "muerto":
			if f.awake or _near_players(f.global_position, 40.0):
				rest.append(f)
		elif _near_players(f.global_position, 40.0):
			rest.append(f)
		else:
			last.append(f)
	var states := {}
	for f in (first + rest + last).slice(0, 200):
		states[f.net_id] = f.net_state()
	var extra := {}
	for p in players:
		var a = p.abilities
		var target_id := ""
		if p.target and is_instance_valid(p.target):
			target_id = p.target.net_id
		extra[p.net_id] = [a.fury, a.cooldowns, a.flasks, a.current, target_id, p.offer, p.ash, p.shield, p.buff_t]
	return {"f": states, "j": extra, "t": time}


const RENDER_DELAY := 0.1
var net_stamp := 0.0
var render_time := 0.0


func apply_snapshot(state: Dictionary) -> void:
	if not (state.get("f") is Dictionary and state.get("j") is Dictionary and Check.number(state.get("t"))):
		return
	net_stamp = float(state["t"])
	var by_id := {}
	for f in fighters:
		by_id[f.net_id] = f
		if state["f"].has(f.net_id) and Check.fighter(state["f"][f.net_id], not f in players):
			f.net_apply(state["f"][f.net_id])
	for p in players:
		if not state["j"].has(p.net_id) or not Check.extra(state["j"][p.net_id]):
			continue
		var extra: Array = state["j"][p.net_id]
		var a = p.abilities
		a.fury = extra[0]
		a.cooldowns = extra[1]
		a.flasks = int(extra[2])
		a.current = extra[3]
		p.target = by_id.get(extra[4])
		p.offer = extra[5]
		if p == player:
			_my_ash(int(extra[6]))
			if net:
				p.lag = clampf(net.ping_ms() / 1000.0 + 0.05, 0.05, 0.5)
		p.shield = extra[7]
		p.shield_t = 1.0 if extra[7] > 0.0 else 0.0
		p.buff_t = extra[8]
	time = state["t"]


## Invitado: apunta en su perfil la ceniza nueva que dice el anfitrión.
func _my_ash(total: int) -> void:
	player.ash = total


## La ceniza del asalto no es tuya hasta que caes o vences: así no se puede cobrar dos veces el mismo
## cofre saliendo y continuando. Lo que se gane o gaste después de vencer se apunta como diferencia.
func _bank() -> void:
	if not profile or not player:
		return
	var more: int = player.ash - banked
	if more > 0:
		profile.earn(more)
	elif more < 0:
		profile.spend(-more)
	banked = player.ash
	profile.save()


## Lo que pasó en el PC del anfitrión y hay que ver u oír aquí.
func on_event(name: String, args: Array) -> void:
	if not Check.event(name, args):
		return
	var by_id := {}
	for f in fighters:
		by_id[f.net_id] = f
	match name:
		"sonido":
			sfx.play_local(args[0])
		"mensaje":
			hud.message_local(args[0])
		"habla":
			hud.say_local(args[0], args[1])
		"texto":
			float_text(args[0], args[1], args[2])
		"chispas":
			sparks(args[0], args[1], args[2], args[3])
		"onda":
			shockwave(args[0], args[1])
		"saeta":
			_bolt(null, 0.0, args[0], args[1], args[2], args[3])
		"rayo":
			_beam(args[0], args[1], args[2])
		"charco":
			_patch_node(args[0], args[1], args[2], args[3], args[4])
		"rejas_reto":
			if map["rooms"].has(args[0]):
				events.bars(args[0], args[1])
		"altar":
			used[altar_cell] = true
		"brasa":
			_drop_ember()
		"abrir":
			_mark_open(args[0])
		"zona":
			_zone_node(args[0], args[1], args[2], args[3], args[4])
		"saber":
			_hear(args[0], args[1])
		"letrero":
			hud.banner_local(args[0], args[1])
		"rejas":
			if not map["rooms"].has(args[0]):
				return
			fortress.seal(args[0], true)
			sealed = true
			if arena:
				arena.start()
			boss_fight.emit()
		"marca":
			if by_id.has(args[3]):
				by_id[args[3]].make_mark(args[0], args[1], args[2])
		"sin_marca":
			if by_id.has(args[0]):
				by_id[args[0]].clear_mark()
		"aparece":
			if not by_id.has(args[0]["datos"]["id"]) or args[0]["jefe"]:
				if by_id.has(args[0]["datos"]["id"]):
					_remove(by_id[args[0]["datos"]["id"]])
				_spawn_puppet(args[0])
		"fuera":
			if by_id.has(args[0]):
				var gone = by_id[args[0]]
				players.erase(gone)
				if gone != player:
					_remove(gone)
		"sabe":
			if by_id.has(args[0]) and not by_id[args[0]] in players:
				by_id[args[0]].data[args[1]] = true
		"cicatriz":
			if by_id.has(args[0]) and not by_id[args[0]] in players:
				by_id[args[0]].model._scars([args[1]])
		"senalado":
			for f in fighters:
				if not f in players and f.net_id == args[0]:
					mark_foe(f)
		"impacto":
			if player.net_id == args[0]:
				_feel(int(args[1]))
		"combo":
			for p in players:
				if p.net_id == args[0]:
					p.combo = int(args[1])
		"orbe":
			_drop_orb(args[0], args[1])
		"trofeo":
			_claim_trophy(args[0])
		"botin":
			_claim_loot(args[0], args[1])
		"fase":
			if boss:
				boss.show_phase(int(args[0]))
		"portal":
			_show_portal(args[0])
			_bank()
		"salida":
			_depart()
		"amagan":
			feinted[args[0]] = true
		"fin":
			over = true
			if player and args[2].has(player.net_id):
				_my_ash(int(args[2][player.net_id]))
			_bank()
			var mine := ""
			if profile and player and args[3].has(player.net_id):
				mine = _record(args[3][player.net_id])
				profile.save()
			ended.emit(args[0], args[1] + mine)


## Invitado: lo que ahora saben de ustedes.
func _hear(who: String, text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var out := Habits.blank()
	for key in ["esquivador", "muralla", "desviador", "tirador", "pesado", "bebedor"]:
		out[key] = parsed.get(key) == true
	var weapon = parsed.get("arma")
	if weapon is String and Weapons.DATA.has(weapon):
		out["arma"] = weapon
	var skill = parsed.get("habilidad")
	if skill is String and Abilities.DATA.has(skill):
		out["habilidad"] = skill
	var element = parsed.get("elemento")
	if element is String and element in NetTables.ELEMENTS:
		out["elemento"] = element
	if who == "jefe":
		if boss:
			out["lejos"] = parsed.get("lejos") == true
			boss.reading = out
		return
	var k = parsed.get("k")
	out["k"] = clampf(float(k), 0.0, 1.0) if k is float or k is int else 0.0
	lore = out


func on_finisher(foe, user = null) -> void:
	if user != null:
		stat(user, "remates")
	hitstop(170)
	player.shake = 0.35
	float_text(foe.global_position + Vector3(0, 3.0, 0), "¡REMATE!", Color(1.0, 0.5, 0.2))
	sparks(foe.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.3), 45, 9.0)
	sfx.play("golpazo")


## `angle` abre el abanico; `kind`: saeta, flecha, brasa, jabalina, sol, red o roca.
## `from_weapon`: es el golpe de tu arma (llena Furia y aplica tus mejoras).
func shoot(from_fighter, damage: float, angle := 0.0, kind := "saeta", from_weapon := false) -> void:
	var dir: Vector3 = from_fighter.forward().rotated(Vector3.UP, angle)
	var at: Vector3 = from_fighter.global_position + Vector3(0, 1.2, 0) + dir * 0.4
	var hostile: bool = from_fighter.team != 0
	_bolt(from_fighter, damage, at, dir, hostile, kind, from_weapon)
	relay("saeta", [at, dir, hostile, kind])
	sfx.play("tajo" if hostile else "desvio")


func _bolt(from_fighter, damage: float, at: Vector3, direction: Vector3, hostile: bool, kind := "saeta",
		from_weapon := false) -> void:
	var bolt = Bolt.new()
	bolt.owner_fighter = from_fighter
	bolt.damage = damage
	bolt.direction = direction
	bolt.hostile = hostile
	bolt.kind = kind
	bolt.from_weapon = from_weapon
	bolt.position = at
	add_child(bolt)


func sound(name: String) -> void:
	sfx.play(name)


## Como mucho un tirador o hechicero apuntando por cada jugador.
func may_shoot(who) -> bool:
	var aiming := 0
	for f in fighters:
		if f != who and f != boss and f.team != 0 and f.special in SHOOTING:
			aiming += 1
	return aiming < players.size() + (1 if level >= 15 else 0)


func clear_line(from, to) -> bool:
	var up := Vector3(0, 1.2, 0)
	var query := PhysicsRayQueryParameters3D.create(from.global_position + up, to.global_position + up, 1)
	return from.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Temblor (y destello en los golpes que rematan) para quien pega; se nota aunque el tiempo no pueda pararse.
func impact(who, strength: int) -> void:
	if who == player:
		_feel(strength)
	else:
		relay("impacto", [who.net_id, strength])


func _feel(strength: int) -> void:
	if not Settings.get_value("temblor"):
		return
	player.shake = maxf(player.shake, [0.08, 0.17, 0.24][clampi(strength, 0, 2)])
	if strength >= 2:
		hud.flash()


func hitstop(msec: int) -> void:
	if net or DisplayServer.get_name() == "headless":
		return  # con amigos el tiempo no se detiene
	freeze_until = maxi(freeze_until, Time.get_ticks_msec() + msec)
	Engine.time_scale = 0.05


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Chronicle.flush()


## La Furia sube al golpear, al aguantar y sobre todo al desviar.
func _gain_fury(attacker, victim, result: String) -> void:
	if attacker in players and result in ["golpe", "roto"]:
		attacker.heal(attacker.lifesteal)  # también con las habilidades
		if not attacker.no_fury:
			attacker.heal(float(attacker.weapon["robo"]))
	if attacker in players and not attacker.no_fury and result in ["golpe", "roto"]:
		attacker.abilities.gain(9.0 * attacker.fury_mult)
	elif victim in players and result == "desvio":
		victim.abilities.gain(25.0 * victim.fury_mult)
	elif victim in players and result in ["golpe", "roto", "bloqueado"]:
		victim.abilities.gain(4.0 * victim.fury_mult)


func _on_hit(attacker, victim, result: String, amount: float) -> void:
	_gain_fury(attacker, victim, result)
	if result == "nada":
		return
	_style(attacker, victim, result)
	var weapon_hit: bool = attacker in players and not attacker.no_fury and result in ["golpe", "roto"]
	if attacker in players and not attacker.no_fury and result != "esquivado":
		note(attacker, "arma", attacker.weapon_id)
		note(attacker, "fuerte" if not attacker.move.is_empty() else "golpe")
	if victim in players and result in ["golpe", "roto"]:
		_note_hurt(attacker, victim)
	if victim in players and result == "bloqueado":
		note(victim, "bloqueo")
	elif victim in players and result == "desvio":
		note(victim, "desvio")
		stat(victim, "desvios")
		if victim.boons.has("contra"):
			victim.contra_ready = true
		if victim.boons.has("desvio_cura"):
			victim.heal(10.0)
		if attacker == boss:
			arena.parried(victim)
	if victim == boss:
		# Herirlo desde la puerta también empieza el combate: no se le puede ir gastando desde fuera.
		if not sealed and attacker in players and result in ["golpe", "roto", "bloqueado"] and boss.is_alive():
			_close_boss_gates(attacker.global_position)
		arena.boss_hit(attacker, result, amount)
	if weapon_hit:
		var heavy: bool = not attacker.move.is_empty() or attacker.combo_step >= int(attacker.weapon["combo"]) - 1
		impact(attacker, 2 if not victim.is_alive() else (1 if heavy else 0))
		attacker.on_weapon_hit(victim, amount)
	if attacker in players and result in ["golpe", "roto"] and attacker.abilities.drain_t > 0.0:
		attacker.heal(maxf(amount * 0.1, 2.0))
	# Rarezas de quien pega.
	if not attacker in players and victim in players and result in ["golpe", "roto"]:
		if attacker.affix("vampirico"):
			attacker.heal(amount * 1.5)
		if attacker.affix("gelido"):
			victim.slow_t = 2.5
	if victim in players and result == "desvio" and victim.boons.has("trueno"):
		# Al que fue desviado no se le toca: así no se le acorta el aturdimiento.
		burst(victim, victim.global_position, 3.5, 18.0 * victim.damage_mult, 9.0, attacker)
	if victim in players and not attacker in players and result in ["golpe", "roto", "bloqueado"] and victim.boons.has("espinas") \
			and attacker.is_alive() and attacker.global_position.distance_to(victim.global_position) < 4.0:
		strike_one(victim, attacker, 8.0 + amount * 0.3, 2.0)
	if attacker in players and result in ["golpe", "roto"] and not attacker.no_fury and attacker.state == "ataque" \
			and attacker.boons.has("estallido") and attacker.burst_swing != attacker.swing_id \
			and attacker.combo_step == int(attacker.weapon["combo"]) - 1:
		attacker.burst_swing = attacker.swing_id
		burst(attacker, victim.global_position, 2.8, amount * 0.45, 5.0, victim)
	if attacker == player and result in ["golpe", "roto"]:
		var last: bool = player.combo_step == int(player.weapon["combo"]) - 1
		hitstop(90 if player.weapon_id in ["martillo", "hacha"] else (75 if last else 35))
	elif result == "desvio":
		hitstop(90)
	var at: Vector3 = victim.global_position + Vector3(0, 1.3, 0)
	match result:
		"golpe", "roto":
			sfx.play("golpe")
			sparks(at, Color(1.0, 0.25, 0.15))
			var tint := Color(1, 0.4, 0.3) if victim in players else Color.WHITE
			var number := str(roundi(amount))
			if attacker in players:  # el color del elemento y, si fue un golpe fuerte, más grande
				tint = SwingFx.ELEMENT.get(str(attacker.element), Color.WHITE)
				if not attacker.move.is_empty() or attacker.state == "especial":
					number += "!"
			float_text(at + Vector3(0, 0.7, 0), number, tint)
		"bloqueado":
			sfx.play("bloqueo")
			sparks(at, Color(0.8, 0.85, 1.0))
		"desvio":
			sfx.play("desvio")
			sparks(at, Color(1.0, 0.9, 0.4))
			float_text(at + Vector3(0, 0.7, 0), "¡Desvío!", Color(1.0, 0.9, 0.3))
		"esquivado":
			sfx.play("tajo")
	# Las heridas se recuerdan; solo los que tienen nombre quedan marcados a la vista.
	if attacker in players and not victim in players and result in ["golpe", "roto"] and victim.is_alive() \
			and not victim.wound_recorded and victim.hp < victim.max_hp * 0.6 and not victim.data.get("invocado", false):
		victim.wound_recorded = true
		chronicle.wounded(victim.data, attacker.weapon_id)
		if victim.data["capitan"] or victim == boss:
			victim.model._scars([attacker.weapon_id])
			relay("cicatriz", [victim.net_id, attacker.weapon_id])
			hud.message("%s queda marcado: lo recordará." % victim.display_name)
			chronicle.save(true)


## La racha de golpes y la esquiva en el último instante.
func _style(attacker, victim, result: String) -> void:
	if attacker in players and not victim in players and result in ["golpe", "roto"]:
		attacker.combo += 1
		attacker.combo_t = 3.5
		attacker.best_combo = maxi(attacker.best_combo, attacker.combo)
		if attacker.combo % 10 == 0:  # cada diez seguidos, un empujón de Furia y algo de vida
			attacker.abilities.gain(15.0)
			attacker.heal(attacker.max_hp * 0.04)
			float_text(attacker.global_position + Vector3(0, 2.6, 0), "¡Racha %d!" % attacker.combo, Color(1.0, 0.8, 0.25))
		relay("combo", [attacker.net_id, mini(attacker.combo, 500)])
	elif victim in players and result in ["golpe", "roto"]:
		if victim.combo > 0:
			victim.combo = 0
			relay("combo", [victim.net_id, 0])
	elif victim in players and result == "esquivado" and victim.state == "esquiva" and victim.state_t < 0.18 \
			and Time.get_ticks_msec() - victim.perfect_at > 900:
		victim.perfect_at = Time.get_ticks_msec()
		victim.perfect += 1
		victim.abilities.gain(22.0)
		float_text(victim.global_position + Vector3(0, 2.4, 0), "¡Esquiva perfecta!", Color(0.35, 0.95, 1.0))
		sparks(victim.global_position + Vector3(0, 1.0, 0), Color(0.35, 0.9, 1.0), 26, 6.0)
		if not net and DisplayServer.get_name() != "headless":  # el mundo se frena un instante
			freeze_until = maxi(freeze_until, Time.get_ticks_msec() + 320)
			Engine.time_scale = 0.4


func _tick_combos(delta: float) -> void:
	for p in players:
		if p.combo > 0:
			p.combo_t -= delta
			if p.combo_t <= 0.0:
				p.combo = 0
				relay("combo", [p.net_id, 0])


func _drop_orb(at: Vector3, fury: bool) -> void:
	var orb := Orb.new()
	orb.run = self
	orb.fury = fury
	orb.position = at + Vector3(0, 0.9, 0)
	add_child(orb)


func _on_enemy_died(foe, killer) -> void:
	sfx.play("muerte")
	dead[foe.data["id"]] = true
	events.enemy_died(foe, killer)
	var by_enemy: bool = killer != null and is_instance_valid(killer) and not killer in players and killer.team != 0
	if not by_enemy and foe.kind() != "sello":
		kills += 1
		_count_kill(foe, killer)
		if randf() < 0.22:
			var fury := randf() < 0.5
			_drop_orb(foe.global_position, fury)
			relay("orbe", [foe.global_position, fury])
	# Los sanguinarios se crecen cuando caen los suyos.
	for other in fighters:
		if other != foe and not other in players and other.is_alive() and other.affix("sanguinario") and other.rage < 3 \
				and other.global_position.distance_to(foe.global_position) < 14.0:
			other.rage += 1
			other.damage_mult *= 1.12
			other.heal(other.max_hp * 0.1)
			float_text(other.global_position + Vector3(0, 3.0, 0), "¡Se crece!", Color(0.8, 0.2, 0.6))
	if not by_enemy:
		_roll_loot(foe)
	var reward := _ash_for(foe) * (0.5 if by_enemy else 1.0)
	if reward > 0.0:
		_reward(reward)
		float_text(foe.global_position + Vector3(0, 1.9, 0), "+%d" % roundi(reward), Color(1.0, 0.68, 0.3))
	if foe.duel and is_instance_valid(foe.duel):
		foe.duel.duel = null
	_check_cleared(foe.home)
	if not by_enemy and killer in players and "ceniza_viva" in killer.boons:
		# Diferido: el estallido puede matar a otros y no debe hacerlo a mitad de este golpe.
		burst.call_deferred(killer, foe.global_position, 3.0, 20.0 * killer.damage_mult, 5.0, null)
	if by_enemy:
		if foe != boss:
			chronicle.killed(foe.data)
		_duel_won(killer, foe)
		store()
		return
	chronicle.killed(foe.data)
	if foe.data["capitan"] and foe != boss:
		for p in players:
			p.max_hp += 10.0
			p.heal(25.0)
		hud.message("Cae el capitán %s. Te fortaleces (+10 de vida máxima)." % foe.display_name)
		if foe.data.get("subjefe", false):
			hud.message("Era un lugarteniente: eliges una mejora extra.")
			_drop_trophy(Luxury.sub_drop(level))
			for p in players:
				p.pending += 1
				_next_offer(p)
	else:
		for p in players:
			p.heal(6.0)
	if foe.data["capitan"]:
		for other in fighters:
			if other.team == 0 or other == foe or not other.is_alive() or other.global_position.distance_to(foe.global_position) > 25.0:
				continue
			match Relations.between(chronicle.data["relaciones"], foe.data["id"], other.data["id"]):
				"aliado":
					other.tactics["agresion"] *= 1.5
					other.damage_mult *= 1.25
					hud.say(other.display_name, "¡%s! Pagarás por esto." % foe.display_name)
				"rival":
					hud.say(other.display_name, "Por fin %s deja de estorbar. Gracias... ahora muere." % foe.display_name)
	if foe == boss:
		_victory()
	else:
		store()


## Para logros y maestría: la baja es de todo el grupo; el arma, de quien remató.
func _count_kill(foe, killer) -> void:
	for p in players:
		stat(p, "bajas")
		if foe == boss:
			stat(p, "comandantes")
		elif foe.data["capitan"] and not is_champion(foe):
			stat(p, "capitanes")
	if killer != null and killer in players:
		stat(killer, "arma_" + killer.weapon_id)
		if killer.boons.has("cosecha"):
			killer.abilities.gain(12.0 * killer.fury_mult)
		if killer.boons.has("vampiro"):
			killer.heal(7.0)
		if killer.boons.has("adrenalina"):
			killer.st = killer.max_st


func _victory() -> void:
	won = true
	for p in players:
		if not p.is_alive():
			p.revive(p.max_hp)
		p.hp = p.max_hp
	chronicle.data.erase("brasa_caida")
	_reward(40 + 10 * level)
	for p in players:
		if not pacts.is_empty():
			stat(p, "victorias_pacto")
		if players.size() > 1:
			stat(p, "victorias_amigos")
	_remember_people()
	chronicle.learn(habits)
	summary = chronicle.victory()
	if replay:
		summary = "Nivel %d superado otra vez. Tu campaña sigue donde estaba." % level
	else:
		var news: Array = Levels.news(chronicle.level())
		summary += "\n\nSubes al nivel %d." % chronicle.level()
		if not news.is_empty():
			summary += "\n" + "\n".join(news)
	hud.banner("COMANDANTE CAÍDO", Color(0.95, 0.76, 0.32))
	_drop_trophy(Luxury.boss_drop(level))
	if profile and daily == "":  # si se cierra el juego antes de la pantalla final, no se pierde nada
		profile.reach(chronicle.level())
		profile.save()
	_bank()
	_open_portal.call_deferred()


## Los enemigos comunes sueltan cosméticos normales; capitanes y élites, épicos.
func _roll_loot(foe) -> void:
	if client or daily != "" or practice or horde or foe == boss or foe.data.get("invocado", false) or foe.data.get("subjefe", false):
		return
	var tier := ""
	if (foe.data["capitan"] and randf() < 0.35 * loot_luck) or (foe.is_elite() and randf() < 0.18 * loot_luck):
		tier = "e"
	elif randf() < 0.1 * loot_luck:
		tier = "n"
	if tier == "":
		return
	relay("botin", [foe.kind(), tier])
	_claim_loot(foe.kind(), tier)


## Cada PC se queda con el primero de ese tipo que aún no tenga.
func _claim_loot(kind: String, tier: String) -> void:
	for id in Luxury.drops(kind, tier):
		if _claim_trophy(id):
			return


## Cada jefe deja un cosmético a todos los del grupo (no en el reto diario).
func _drop_trophy(id: String) -> void:
	if client or id == "" or daily != "":
		return
	relay("trofeo", [id])
	_claim_trophy(id)


func _claim_trophy(id: String) -> bool:
	if not profile or not profile.grant(id):
		return false
	var rank: Array = Luxury.RARITY[Luxury.rarity(id)]
	hud.message_local("¡Cosmético %s: %s! Póntelo en Mi personaje." % [rank[0].to_lower(), Luxury.ITEMS[id][1]])
	float_text_local(player.global_position + Vector3(0, 3.4, 0), "+ %s" % Luxury.ITEMS[id][1], rank[1])
	sfx.play_local("marca")
	return true


## Con el comandante caído, sus guardias se deshacen, suben las rejas y se abre la salida.
func _open_portal() -> void:
	var cell: Vector2i = map["boss"]
	for f in fighters.duplicate():
		if not f in players and f != boss and f.home == cell and f.is_alive():
			relay("fuera", [f.net_id])
			_remove(f)
	var at := Fortress.center(cell)
	_show_portal(at)
	relay("portal", [at])
	hud.message("Se abre un portal. Crúzalo con %s cuando quieras irte, o sigue explorando." % Keys.label("usar"))


func _show_portal(at: Vector3) -> void:
	won = true
	fortress.seal(map["boss"], false)
	portal = Portal.new()
	portal.position = at
	add_child(portal)
	sfx.play("desvio")


func near_portal(p, reach := 2.8) -> bool:
	return portal != null and p.global_position.distance_to(portal.position) <= reach


## Cruzar el portal: se ve cómo se los traga y después sale el resumen.
func leave() -> void:
	if over or not won:
		return
	over = true
	end_t = 1.6
	relay("salida", [])
	_depart()


func _depart() -> void:
	sfx.play("golpazo")
	if portal:
		portal.swallow()
	for p in players:
		p.frozen = true
		if portal and p.is_alive():
			Portal.burst(self, p.global_position)
			var tween: Tween = p.model.create_tween().set_parallel()
			tween.tween_property(p.model, "scale", Vector3.ONE * 0.05, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tween.tween_property(p.model, "rotation:y", p.model.rotation.y + TAU * 2.0, 1.1).set_ease(Tween.EASE_IN)


func _on_player_died(fallen, killer) -> void:
	if over or client:
		return
	sfx.play("muerte")
	last_killer = {}
	if killer and not killer in players:
		last_killer = killer.data
		hud.say(killer.display_name, "Recordaré tu cara.")
	if won and not players.any(func(p): return p.is_alive()):
		leave()  # la victoria ya es suya: caer explorando solo los saca
		return
	if players.any(func(p): return p.is_alive()):
		revive[fallen] = 0.0
		hud.message("%s ha caído. Quédense a su lado para levantarlo." % fallen.display_name)
		return
	_defeat()


func _defeat() -> void:
	over = true
	for p in players:
		stat(p, "muertes")
	last_killer.erase("es_comandante")
	chronicle.data["brasa_caida"] = _depth()
	hud.banner("HAS CAÍDO", Color(0.72, 0.1, 0.08))
	if not last_killer.is_empty():
		_remember_people()
		chronicle.learn(habits)  # quien te mató lo cuenta
		if last_killer.get("invocado", false):
			last_killer = {}
	summary = chronicle.player_died(last_killer)
	if waves:
		var survived: int = maxi(waves.wave - 1, 0)
		summary = "Aguantaron %d oleadas.%s" % [survived, " ¡Nueva marca!" if survived > waves.record else " Tu marca: %d." % waves.record]
	elif replay:
		summary = "Has caído en el nivel %d. Tu campaña sigue donde estaba." % level
	var known := Habits.brief(chronicle.lore())
	if known != "":
		summary += "\nAhora saben: %s." % known
	end_t = 3.2
	if profile:
		profile.save()


## Quien sigue en pie levanta al caído quedándose a su lado.
func _revive(delta: float) -> void:
	for down in players:
		if down.is_alive():
			continue
		var helped: bool = players.any(func(p): return p.is_alive() and p.global_position.distance_to(down.global_position) < 2.6)
		revive[down] = float(revive.get(down, 0.0)) + delta if helped else 0.0
		_downed_mark(down, delta)
		if revive[down] >= 3.0:
			revive.erase(down)
			down.revive(down.max_hp * 0.4)
			hud.message("%s vuelve a levantarse." % down.display_name)


## El caído mira a un compañero y, con atacar, le señala un enemigo: recibe más daño un rato.
func _downed_mark(down, delta: float) -> void:
	if not net:
		return
	var input: Dictionary = down.remote_input if down.remote else down.read_keyboard()
	var pressed: bool = bool(input.get("hold", false))
	var fresh: bool = pressed and not down.get_meta("apretado", false)
	down.set_meta("apretado", pressed)
	var left: float = maxf(float(down.get_meta("marca", 0.0)) - delta, 0.0)
	down.set_meta("marca", left)
	if not fresh or left > 0.0:
		return
	var from = watched_by(down)
	if not from:
		return
	var look := Vector3.FORWARD.rotated(Vector3.UP, float(input.get("yaw", 0.0)))
	var best = null
	var closest := 1.4
	for f in fighters:
		if f.team != 0 and f.is_alive() and f.kind() != "sello":
			var to: Vector3 = f.global_position - from.global_position
			to.y = 0
			if to.length() < 20.0 and look.angle_to(to.normalized()) < closest:
				closest = look.angle_to(to.normalized())
				best = f
	if not best:
		return
	down.set_meta("marca", 4.0)
	mark_foe(best)
	relay("senalado", [best.net_id])
	hud.message("%s señala a %s: ¡a por él!" % [down.display_name, best.display_name])


## El compañero en pie más cercano al caído: a quien sigue su cámara.
func watched_by(down):
	var standing: Array = players.filter(func(p): return p != down and p.is_alive())
	standing.sort_custom(func(a, b): return down.global_position.distance_squared_to(a.global_position) < down.global_position.distance_squared_to(b.global_position))
	return standing[0] if not standing.is_empty() else null


func mark_foe(foe) -> void:
	foe.marked_t = 6.0
	sfx.play_local("marca")


func on_boss_attack(_who, name: String) -> void:
	sfx.play("aviso")
	hud.message("¡%s! Sal de la marca roja o esquiva." % name)


func _physics_process(delta: float) -> void:
	if end_t > 0.0:
		end_t -= delta
		if end_t <= 0.0:
			_finish()
		return
	time += delta
	var cell := Fortress.cell_of(player.global_position)
	if cell != room and map["rooms"].has(cell):
		_enter(cell)
	if not client:
		_watch_style(delta)
		_zone_danger(delta)
	var spikes: bool = fortress.set_spikes(time)
	if client:  # los demás se dibujan un pelín atrasados, para tapar los saltos de la red
		var behind := net_stamp - RENDER_DELAY - render_time
		render_time += delta + (behind if absf(behind) > 0.5 else behind * 0.05)
	_cull(delta)
	if client or over:
		return
	events.tick(delta)
	arena.tick(delta)
	_tick_combos(delta)
	if sparring:
		sparring.tick(delta)
	if waves:
		waves.tick(delta)
	Reactions.tick(self, delta)
	_revive(delta)
	_leash_boss()
	_seal_boss_room()
	for p in players:
		if p.is_alive():
			_use_room(p)
			if ember and p.global_position.distance_to(ember.position) < 2.0:
				_take_ember(p)
	spike_hit_t -= delta
	if spikes and spike_hit_t <= 0.0:
		for p in players:
			if p.is_alive() and fortress.on_spikes(p.global_position):
				spike_hit_t = 0.8
				p.hp -= 12.0
				p.flash_t = 0.12
				sfx.play("golpe")
				tell(p, "¡Los pinchos!")
				if p.hp <= 0.0 and not p._survive():
					p.hp = 0.0
					p.die(null)


func _near_players(at: Vector3, radius: float) -> bool:
	return players.any(func(p): return is_instance_valid(p) and p.global_position.distance_to(at) < radius)


## Los enemigos lejanos y dormidos ni se mueven ni se dibujan: caben muchos sin perder fluidez.
func _cull(delta: float) -> void:
	cull_t -= delta
	if cull_t > 0.0:
		return
	cull_t = 0.25
	for f in fighters:
		if f in players or f == boss:
			continue
		var at: Vector3 = f.net_pos if client else f.global_position
		var busy: bool = f.state == "muerto" or f.awake or f.duel != null or _near_players(at, 32.0)
		if busy != (f.process_mode != Node.PROCESS_MODE_DISABLED):
			f.process_mode = Node.PROCESS_MODE_INHERIT if busy else Node.PROCESS_MODE_DISABLED
			f.visible = busy


## `show` falso: se sale por el menú tras ganar; se apunta lo hecho sin pantalla final.
func _finish(show := true) -> void:
	if finished:
		return
	finished = true
	summary += "\n\nNivel %d · %d:%02d · Enemigos vencidos: %d · Salas limpiadas: %d\nCeniza ganada: %d" % [
		level, int(time) / 60, int(time) % 60, kills, cleared.size(), player.ash]
	for p in players:
		if not p.boons.is_empty():
			var owner_name: String = "Tus mejoras" if players.size() == 1 else "Mejoras de " + p.display_name
			summary += "\n%s: %s" % [owner_name, ", ".join(p.boons.map(func(id): return Boons.DATA[id][0]))]
	for p in players:
		if p.best_combo >= 5 or p.perfect > 0:
			summary += "\n%sMejor racha: %d · Esquivas perfectas: %d" % ["" if players.size() == 1 else p.display_name + " · ", p.best_combo, p.perfect]
	var earned := {}
	var done := {}
	for p in players:
		earned[p.net_id] = p.ash
		var record: Dictionary = p.stats.duplicate()
		if won and daily == "":
			record["nivel"] = chronicle.level()
		if waves:  # para que la marca quede también en el PC de cada amigo
			record["oleadas"] = maxi(waves.wave - 1, 0)
		done[p.net_id] = record
	if show:
		relay("fin", [won, summary, earned, done])
	if profile:
		_bank()
		if daily != "":
			profile.record_daily(daily, won, int(time), kills)
		elif won:
			profile.reach(chronicle.level())
		summary += _record(done.get(player.net_id, {}))
		profile.save()
	if show:
		ended.emit(won, summary)


func settle() -> void:
	_remember_people()
	if not client and chronicle and daily == "":
		chronicle.save()
	if (won or over) and not client:  # también si se cierra el juego justo al caer
		_finish(false)
	elif won:
		_bank()


## Apunta lo hecho en el perfil de este PC y anuncia logros y maestrías nuevas.
func _record(done: Dictionary) -> String:
	var added := done.duplicate()
	var high := {}
	if added.has("oleadas"):
		profile.data["oleadas"] = maxi(int(profile.data.get("oleadas", 0)), int(added["oleadas"]))
		added.erase("oleadas")
	if added.has("nivel"):
		high["nivel"] = mini(int(added["nivel"]), profile.level() + 1) if client else int(added["nivel"])
		added.erase("nivel")
	var before := {}
	for id in Weapons.ORDER:
		before[id] = profile.mastery_rank(id)
	var fresh: Array = profile.record(added, high)
	var lines: Array = []
	for id in Weapons.ORDER:
		var rank: int = profile.mastery_rank(id)
		if rank > before[id]:
			lines.append("Maestría de %s: rango %d" % [Weapons.DATA[id]["nombre"], rank])
	for id in fresh:
		lines.append("Logro: %s (+%d ceniza)" % [Logros.DATA[id][0], Logros.DATA[id][4]])
	for line in lines:
		hud.toast(line.get_slice(":", 0), line.get_slice(":", 1).strip_edges())
	return "" if lines.is_empty() else "\n\n" + "\n".join(lines)


## Las rejas se cierran cuando alguien ya está dentro de la sala del comandante.
func _seal_boss_room() -> void:
	if sealed or not boss or not boss.is_alive():
		return
	var center := Fortress.center(map["boss"])
	for p in players:
		var local: Vector3 = p.global_position - center
		if p.is_alive() and absf(local.x) < 8.0 and absf(local.z) < 8.0:
			_close_boss_gates(p.global_position)
			return


## Caen las rejas con todos dentro. `at` es donde está quien provocó el combate.
func _close_boss_gates(at: Vector3) -> void:
	sealed = true
	var center := Fortress.center(map["boss"])
	var inside := _within(at, center, 7.5)
	for other in players:  # los compañeros entran también: nadie se queda fuera
		var away: Vector3 = other.global_position - center
		if absf(away.x) >= 8.0 or absf(away.z) >= 8.0:
			other.global_position = inside
			other.reset_physics_interpolation()
	fortress.seal(map["boss"], true)
	arena.start()
	relay("rejas", [map["boss"]])
	for each in players:
		each.abilities.flasks = each.abilities.max_flasks
	hud.message("Las rejas caen. Aprietas los dientes: tus frascos vuelven a estar llenos.")
	sfx.play("golpazo")
	boss_fight.emit()


static func _within(at: Vector3, center: Vector3, half: float) -> Vector3:
	return Vector3(clampf(at.x, center.x - half, center.x + half), at.y, clampf(at.z, center.z - half, center.z + half))


## El comandante no sale de su sala: si te siguiera fuera, las rejas lo dejarían al otro lado.
func _leash_boss() -> void:
	if boss and is_instance_valid(boss) and boss.is_alive():
		var kept := _within(boss.global_position, Fortress.center(map["boss"]), 8.0)
		if not kept.is_equal_approx(boss.global_position):
			boss.global_position = kept


func _use_room(p) -> void:
	var cell := Fortress.cell_of(p.global_position)
	var info: Dictionary = map["rooms"].get(cell, {})
	if info.is_empty() or used.has(cell) or p.global_position.distance_to(fortress.fountains.get(cell, Fortress.center(cell))) >= 2.6:
		return
	if info["type"] == "fuente" and (p.hp < p.max_hp or p.abilities.flasks < p.abilities.max_flasks):
		used[cell] = true
		for each in players:
			each.heal(each.max_hp * 0.6)
			each.abilities.flasks = each.abilities.max_flasks
		hud.message("La fuente cura y rellena los frascos.")
		store()
	elif info["type"] == "armeria":
		used[cell] = true
		for each in players:
			each.damage_mult += 0.12
		hud.message("Armas afiladas: +12% de daño en este asalto.")
		store()


func _enter(cell: Vector2i) -> void:
	room = cell
	visited[cell] = true
	fortress.light_around(cell)
	hud.minimap.visited = visited
	hud.minimap.current = cell
	hud.minimap.queue_redraw()
	store()


func swing_fx(f) -> void:
	var last: bool = int(f.weapon["combo"]) > 1 and f.combo_step == int(f.weapon["combo"]) - 1
	SwingFx.spawn(self, f, last)
	if f.weapon_id in ["martillo", "hacha"]:
		sfx.play_local("golpazo")
		_particles(f.global_position + f.forward() * 2.0 + Vector3(0, 0.15, 0), Color(0.55, 0.45, 0.32), 30, 6.0)
		if f == player:
			player.shake = 0.25
	else:
		sfx.play_local("tajo")
	if not client and f in players:
		_hit_secret(f)
		for id in things.jars_near(f.global_position, f.forward(), float(f.weapon["alcance"]), float(f.weapon["arco"])):
			_break_jar(id)


func shockwave(at: Vector3, radius: float) -> void:
	relay("onda", [at, radius])
	player.shake = 0.3
	sfx.play_local("golpazo")
	SwingFx.ring(self, at, radius)
	_particles(at + Vector3(0, 0.3, 0), Color(1.0, 0.5, 0.1), int(radius * 25), radius * 2.0)


func sparks(at: Vector3, color: Color, amount := 14, speed := 5.0) -> void:
	relay("chispas", [at, color, amount, speed])
	_particles(at, color, amount, speed)


func _particles(at: Vector3, color: Color, amount: int, speed: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = maxi(amount, 1)
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 90.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	mesh.material = Body.material(color, 2.0)
	p.mesh = mesh
	p.position = at
	add_child(p)
	p.finished.connect(p.queue_free)


func float_text(at: Vector3, text: String, color: Color) -> void:
	relay("texto", [at, text, color])
	float_text_local(at, text, color)


func float_text_local(at: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 88 if text.ends_with("!") and text.trim_suffix("!").is_valid_int() else 60
	l.outline_size = 14
	l.pixel_size = 0.007
	l.position = at
	add_child(l)
	var tween := l.create_tween()
	tween.tween_property(l, "position", at + Vector3(0, 1.0, 0), 0.7)
	tween.tween_callback(l.queue_free)


func _focus():
	# La ficha solo sale para el que fijas tú; la vida de los demás va sobre sus cabezas.
	var t = player.target
	return t if t and is_instance_valid(t) else null


## La ficha del enemigo que miras.
func describe(foe) -> Dictionary:
	var e: Dictionary = foe.data
	var notes: Array = foe.tactics["notas"].duplicate()
	for id in e.get("afijos", []):
		notes.append(Foes.AFFIXES[id]["efecto"])
	for type in ["aliado", "rival"]:
		var names: Array = Relations.of(chronicle.data["relaciones"], e["id"], type).filter(func(id): return chronicle.enemy(id).get("vivo", false)).map(_name_of)
		if not names.is_empty():
			notes.append("%s de %s" % [type, ", ".join(names)])
	if EnemyGen.DONES.has(str(e.get("don", ""))):
		notes.append("%s: %s" % [EnemyGen.DONES[e["don"]][0], EnemyGen.DONES[e["don"]][1]])
	var named: bool = e["capitan"] or foe == boss
	return {
		"nombre": e["nombre"] if named else foe.title(),
		"rango": (foe.title() if named else str(e["personalidad"]).capitalize()) + " · nivel %d" % (level + int(e["nivel"])),
		"vida": foe.hp / foe.max_hp,
		"fijado": foe == player.target,
		"fuerte": EnemyGen.STRENGTHS[e["fortaleza"]].get_slice(":", 0) if e["sabe_fortaleza"] else "???",
		"debil": EnemyGen.WEAKNESSES[e["debilidad"]].get_slice(":", 0) if e["sabe_debilidad"] else "???",
		"notas": notes if named or foe.is_elite() else [],
	}


## Tus pasos suenan según el suelo.
func _footsteps(delta: float) -> void:
	step_t -= delta
	var moved: float = player.global_position.distance_to(step_from)
	if step_t > 0.0:
		return
	step_t = 0.31
	step_from = player.global_position
	if player.is_alive() and player.state in ["libre", "carga"] and moved > 0.7 and moved < 6.0:
		var kind: String = map["rooms"].get(Fortress.cell_of(player.global_position), {}).get("type", "")
		sfx.play_local("paso_tierra" if kind in ["patio", "murallas"] else ("paso_madera" if kind in ["almacen", "cuartel"] else "paso_piedra"))


func _process(_delta: float) -> void:
	if freeze_until > 0 and Time.get_ticks_msec() >= freeze_until:
		freeze_until = 0
		Engine.time_scale = 1.0
	if altar:
		altar.get_node("brillo").visible = not used.has(altar_cell)
	var prompt := ""
	if player.is_alive() and near_portal(player) and not over:
		prompt = "[%s] Cruzar el portal y terminar el nivel" % Keys.label("usar")
	elif not player.is_alive() and net and watched_by(player):
		prompt = "Has caído: sigues a %s. [%s] señala el enemigo que mira la cámara." % [watched_by(player).display_name, Keys.label("atacar")]
	elif player.is_alive():
		prompt = events.prompt(player)
		if prompt == "" and player.state == "libre" and player.wounded_prey():
			prompt = "[%s] Golpe certero sobre la herida" % Keys.label("fuerte")
		if prompt == "":
			prompt = braziers.prompt(player)
		var near: String = things.nearest(player.global_position)
		if prompt == "" and near != "":
			prompt = things.prompt(near)
		elif prompt == "" and near_altar(player):
			prompt = "[%s] Altar de ceniza: entrega %d de vida máxima y elige una mejora" % [Keys.label("usar"), int(ALTAR_PRICE)]
	hud.show_prompt(prompt)
	_hints()
	_footsteps(_delta)
	if sealed and not raged and boss and is_instance_valid(boss) and boss.is_alive() and boss.phase == 2:
		raged = true
		boss_rage.emit()
	if ash:
		ash.position = player.global_position + Vector3(0, 6.0, 0)
	var fight: bool = sealed and boss != null and is_instance_valid(boss) and boss.is_alive()
	if not fight and lieutenant and is_instance_valid(lieutenant) and lieutenant.is_alive() \
			and player.global_position.distance_to(lieutenant.global_position) < 13.0:
		hud.show_boss("%s, lugarteniente" % lieutenant.display_name, lieutenant.hp / lieutenant.max_hp, "")
	else:
		hud.show_boss("%s, %s" % [boss.display_name, BossForms.FORMS[boss.form()]["titulo"]] if fight else "", boss.hp / boss.max_hp if fight else 0.0,
			Habits.brief(boss.lore()) if fight else "")
	var info: Dictionary = map["rooms"].get(room, {})
	hud.minimap.chests = things.chest_cells()
	hud.minimap.lair = events.lair_cell()
	hud.refresh(self, player, MapGen.NAMES.get(info.get("type", ""), ""))
	var t = _focus()
	hud.show_target(describe(t) if t and not fight else {})


## Consejos de una sola vez, en el momento en que sirven.
func _hints() -> void:
	if DisplayServer.get_name() == "headless" or not player.is_alive():
		return
	_hint("moverse", time < 6.0 or client, "%s %s %s %s para moverte, ratón para mirar, clic para atacar." % [
		Keys.label("adelante"), Keys.label("izquierda"), Keys.label("atras"), Keys.label("derecha")])
	var p = player
	for f in fighters:
		if f.team == 0 or not f.is_alive() or p.global_position.distance_to(f.global_position) > 9.0:
			continue
		_hint("rojo", f.state == "ataque", "¡Brilla en rojo! %s para esquivar, o %s justo antes del golpe para desviar." % [
			Keys.label("esquivar"), Keys.label("bloquear")])
		_hint("violeta", f.state == "ataque" and f.unblockable_swing(), "¡Violeta! Ese golpe no se puede bloquear: esquívalo.")
		_hint("fijar", p.target == null, "Pulsa %s para fijar al enemigo y no perderlo de vista." % Keys.label("fijar"))
		_hint("furia", p.abilities.fury >= 35.0, "Tienes Furia: usa tus habilidades con %s, %s, %s y %s." % [
			Keys.label("hab1"), Keys.label("hab2"), Keys.label("hab3"), Keys.label("hab4")])
		_hint("remate", "remate" in p.slots and p.abilities.ready_to("remate") and f.hp <= f.max_hp * 0.35,
			"Está malherido: pulsa %s para rematarlo." % Keys.label("hab%d" % (maxi(p.slots.find("remate"), 0) + 1)))
		_hint("herida", f.wound_open, "¡Herida abierta! Acércate y usa el golpe fuerte: saltarás sobre ella.")
	_hint("fuerte", time > 45.0, "%s o mantén el clic: golpes fuertes y cargados. Tras varios golpes, rematan el combo." % Keys.label("fuerte"))
	_hint("frasco", p.hp < p.max_hp * 0.4 and p.abilities.flasks > 0, "Poca vida: pulsa %s para beber un frasco." % Keys.label("frasco"))
	_hint("runa", things.list.values().any(func(t): return t["tipo"] == "runa" and not t["abierto"] and t["pos"].distance_to(p.global_position) < 4.0),
		"Una runa violeta: algo está sellado. Golpéala.")
	_hint("secreto", fortress.plug != null and p.global_position.distance_to(fortress.plug.position) < 2.6,
		"Esa pared suena hueca. Golpéala.")
	_hint("cofre", things.nearest(p.global_position) != "", "Los cofres y pergaminos esconden ceniza, reliquias y secretos (a veces, trampas).")


func _hint(id: String, when: bool, text: String) -> void:
	if not when or DisplayServer.get_name() == "headless" or hud.hint_busy():
		return
	var seen: String = Settings.get_value("pistas_vistas")
	if id in seen.split(","):
		return
	Settings.put("pistas_vistas", seen + id + ",")
	hud.hint(text)


