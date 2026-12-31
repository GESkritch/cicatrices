extends "res://src/world/run.gd"

const PvpMap = preload("res://src/world/pvp_map.gd")
const Style = preload("res://src/ui/style.gd")
const Hero = preload("res://src/core/hero.gd")

# El daño de jugador queda en 0.30x; los aturdimientos que pasan por un golpe se limitan a 0.65 s.
const PLAYER_DAMAGE_SCALE := 0.30
const MAX_HIT_STUN := 0.65
const ROUND_LIMIT := 90.0
const WINS_TO_MATCH := 3
const ROUND_BREAK := 3.0

var loadout := {}
var phase := "countdown"
var phase_t := 3.0
var round_number := 1
var round_time := 0.0
var sudden_t := 0.0
var scores: Array[int] = [0, 0, 0, 0]
var winner_slot := -1
var last_countdown := -1
var scoreboard: Label
var duel_map


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level = 1
	if client:
		_setup_client()
	else:
		_setup_host()


func _setup_host() -> void:
	if not net or net.role != "anfitrion":
		push_error("PvP requiere una sala con anfitrión.")
		return
	var lineup: Array = [{"slot": 0, "hero": hero, "perfil": loadout}]
	lineup.append_array(guests)
	_build_duel_world()
	for entry in lineup:
		_add_duel_player(entry["hero"] if entry.has("hero") else entry["heroe"], entry["slot"],
			entry["slot"] == 0, entry.get("perfil", {}), entry["slot"] != 0, false)
	if players.size() < 2:
		push_error("PvP requiere al menos dos jugadores.")
		return
	ready_done = true
	net.send_world(_world())
	_emit_phase()


func _setup_client() -> void:
	var clean := Check.world(world_data)
	if clean.is_empty() or not clean.get("pvp", false):
		push_error("El mundo PvP recibido no es válido.")
		return
	world_data = clean
	seed_text = world_data["semilla"]
	_build_duel_world()
	for entry in world_data["jugadores"]:
		var mine: bool = entry["slot"] == world_data["yo"]
		_add_duel_player(entry["heroe"], entry["slot"], mine, entry["perfil"], false, true)
	ready_done = true
	phase = "countdown"
	phase_t = 3.0
	_emit_phase()


func _build_duel_world() -> void:
	_environment()
	duel_map = PvpMap.new()
	add_child(duel_map)
	duel_map.build()
	map = {"pvp": true, "spawns": PvpMap.SPAWNS.duplicate()}
	hud = Hud.new()
	add_child(hud)
	sfx = Sfx.new()
	add_child(sfx)
	_build_scoreboard()


func _add_duel_player(look: Dictionary, slot: int, is_local: bool, profile_data: Dictionary,
		remote: bool, puppet: bool):
	var p = Player.new()
	p.hero = look
	p.local = is_local
	p.net_id = "p%d" % slot
	p.remote = remote
	p.puppet = puppet
	_add(p, PvpMap.SPAWNS[slot])
	p.team = 10 + slot
	var clean_profile: Dictionary = Profile.clean(profile_data)
	p.weapons = clean_profile["armas"].duplicate()
	p.slots = clean_profile["habilidades"].duplicate()
	p.mastery = {}
	p.damage_mult = PLAYER_DAMAGE_SCALE
	p.boons.clear()
	p.inheritance = 0
	p.rebirth = 0
	p.equip(p.weapons[0])
	p.hit_landed.connect(_on_hit)
	p.died.connect(_on_player_died)
	players.append(p)
	if is_local:
		player = p
	if puppet:
		p.send = net.send_action
	return p


func _build_scoreboard() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MarcadorPvP"
	layer.layer = 7
	add_child(layer)
	scoreboard = Style.label("", 23, Style.BONE, true)
	scoreboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scoreboard.set_anchors_preset(Control.PRESET_TOP_WIDE)
	scoreboard.offset_top = 18
	scoreboard.offset_bottom = 58
	layer.add_child(scoreboard)
	_update_scoreboard()


func _update_scoreboard() -> void:
	if not is_instance_valid(scoreboard):
		return
	var names: Array[String] = []
	for p in players:
		names.append("%s %d" % [p.display_name, scores[int(p.net_id.trim_prefix("p"))]])
	scoreboard.text = "RONDA %d  ·  %s  ·  PRIMERO A %d" % [round_number, "  |  ".join(names), WINS_TO_MATCH]


func _world() -> Dictionary:
	var team: Array = []
	team.append({"slot": 0, "heroe": Hero.clean(hero), "perfil": Profile.clean(loadout)})
	for guest in guests:
		team.append({"slot": guest["slot"], "heroe": Hero.clean(guest["hero"]), "perfil": Profile.clean(guest["perfil"])})
	return {"pvp": true, "semilla": seed_text, "nivel": 1, "enemigos": [], "jugadores": team,
		"abiertos": []}


func guest_action(slot: int, action: String, arg) -> void:
	if phase != "playing":
		return
	super.guest_action(slot, action, arg)


func guest_input(slot: int, move: Vector3, sprint: bool, block: bool, yaw: float, hold := false) -> void:
	if phase != "playing":
		move = Vector3.ZERO
		sprint = false
		block = false
		hold = false
	super.guest_input(slot, move, sprint, block, yaw, hold)


func _on_hit(attacker, victim, result: String, amount: float) -> void:
	if not (attacker in players and victim in players):
		return
	if result in ["golpe", "roto"]:
		attacker.abilities.gain(7.0)
		victim.abilities.gain(3.0)
	for fighter in [attacker, victim]:
		if fighter.state == "aturdido":
			fighter.stun_time = minf(fighter.stun_time, MAX_HIT_STUN)
	if result == "nada":
		return
	var at: Vector3 = victim.global_position + Vector3(0, 1.3, 0)
	match result:
		"golpe", "roto":
			sfx.play("golpe")
			sparks(at, Color(1.0, 0.25, 0.15))
			float_text(at + Vector3(0, 0.7, 0), str(roundi(amount)), Color(1.0, 0.4, 0.3))
		"bloqueado":
			sfx.play("bloqueo")
			sparks(at, Color(0.8, 0.85, 1.0))
		"desvio":
			sfx.play("desvio")
			sparks(at, Color(1.0, 0.9, 0.4))
			float_text(at + Vector3(0, 0.7, 0), "¡Desvío!", Color(1.0, 0.9, 0.3))
		"esquivado":
			sfx.play("tajo")


func _on_player_died(fallen, _killer) -> void:
	if client or phase != "playing":
		return
	fallen.hp = 0.0
	var survivors: Array = players.filter(func(p): return p.is_alive())
	if survivors.size() <= 1:
		_complete_round(survivors[0] if not survivors.is_empty() else null)


func _complete_round(winner) -> void:
	if phase != "playing":
		return
	if winner:
		winner_slot = int(winner.net_id.trim_prefix("p"))
		scores[winner_slot] += 1
	else:
		winner_slot = -1
	if winner_slot >= 0:
		hud.banner("%s gana la ronda" % winner.display_name, Color(0.9, 0.72, 0.28))
	else:
		hud.banner("Ronda sin ganador", Color(0.78, 0.72, 0.62))
	phase = "round_end"
	phase_t = ROUND_BREAK
	_set_players_frozen(true)
	_update_scoreboard()
	_emit_phase()
	if winner_slot >= 0 and scores[winner_slot] >= WINS_TO_MATCH:
		phase = "finished"
		phase_t = 0.0
		over = true
		var champion = _by_slot(winner_slot)
		var summary := _match_summary(champion)
		_emit_phase(summary)
		ended.emit(true, summary)


func _match_summary(champion) -> String:
	var lines: Array[String] = []
	for p in players:
		lines.append("%s: %d rondas" % [p.display_name, scores[int(p.net_id.trim_prefix("p"))]])
	return "%s gana la partida.\n\n%s" % [champion.display_name if champion else "Nadie", "\n".join(lines)]


func _start_round() -> void:
	round_number += 1
	round_time = 0.0
	sudden_t = 0.0
	phase = "countdown"
	phase_t = 3.0
	for p in players:
		_reset_player(p)
	_set_players_frozen(true)
	_update_scoreboard()
	_emit_phase()


func _reset_player(p) -> void:
	var slot := int(p.net_id.trim_prefix("p"))
	if not p.is_alive():
		p.revive(p.max_hp)
	p.hp = p.max_hp
	p.st = p.max_st
	p.end_move()
	p.state = "libre"
	p.state_t = 0.0
	p.blocking = false
	p.queued = false
	p.fx_done = false
	p.combo_window = 0.0
	p.already_hit.clear()
	p.collision_layer = 2
	p.collision_mask = 3
	p.shield = 0.0
	p.shield_t = 0.0
	p.buff_t = 0.0
	p.slow_t = 0.0
	p.burn_t = 0.0
	p.burn_dps = 0.0
	p.burn_source = null
	p.poison_t = 0.0
	p.poison_dps = 0.0
	p.poison_stacks = 0
	p.poison_source = null
	p.stun_time = 0.0
	p.regen_delay = 0.0
	p.knock = Vector3.ZERO
	p.react_t = 0.0
	p.react_anim = ""
	p.flags = 0
	p.rebirth = 0
	p.element = ""
	p.element_t = 0.0
	p.base_element = ""
	p.element_hits = 0
	p.target = null
	p.sombra_t = 0.0
	p.venganza_t = 0.0
	p.relevo_t = 0.0
	p.abilities = Abilities.new()
	p.abilities.fury = Abilities.MAX_FURY
	p.abilities.flasks = p.abilities.max_flasks
	p.move = {}
	p.combo_step = 0
	p.combo_window = 0.0
	p.global_position = PvpMap.SPAWNS[slot]
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	if p.model:
		p.model.replay()


func _set_players_frozen(frozen: bool) -> void:
	for p in players:
		p.frozen = frozen
		p.blocking = false


func _physics_process(delta: float) -> void:
	time += delta
	if client or over:
		return
	if phase == "countdown":
		var old := ceili(phase_t)
		phase_t -= delta
		var now := ceili(maxf(phase_t, 0.0))
		if now != old and now > 0:
			_emit_phase()
		if phase_t <= 0.0:
			phase = "playing"
			phase_t = ROUND_LIMIT
			round_time = 0.0
			_set_players_frozen(false)
			hud.banner("¡LUCHEN!", Color(0.95, 0.72, 0.28))
			_emit_phase()
		return
	if phase == "round_end":
		phase_t -= delta
		if phase_t <= 0.0:
			_start_round()
		return
	if phase != "playing":
		return
	round_time += delta
	for p in players:
		if p.state == "aturdido":
			p.stun_time = minf(p.stun_time, MAX_HIT_STUN)
	if duel_map.fountain_t > 0.0:
		duel_map.fountain_t = maxf(0.0, duel_map.fountain_t - delta)
	else:
		for p in players:
			if p.is_alive() and Vector2(p.global_position.x, p.global_position.z).length() < 1.9:
				p.heal(minf(28.0, p.max_hp - p.hp))
				if p.hp < p.max_hp:
					duel_map.fountain_t = PvpMap.FOUNTAIN_RECHARGE
					hud.message("%s recupera vida en la fuente." % p.display_name)
					break
	if round_time >= ROUND_LIMIT:
		sudden_t += delta
		if floori(sudden_t) > floori(sudden_t - delta):
			var damage := 9.0 + sudden_t * 0.8
			for p in players.duplicate():
				if p.is_alive():
					p.take_hit(null, damage, {"sin_bloqueo": true})
			if floori(sudden_t) == 1:
				hud.banner("MUERTE SÚBITA", Color(0.95, 0.18, 0.12))


func _process(_delta: float) -> void:
	_update_scoreboard()
	if player and is_instance_valid(player) and is_instance_valid(hud):
		hud.refresh(self, player, "Arena PvP")


func swing_fx(f) -> void:
	var last: bool = int(f.weapon["combo"]) > 1 and f.combo_step == int(f.weapon["combo"]) - 1
	SwingFx.spawn(self, f, last)
	sfx.play_local("golpazo" if f.weapon_id in ["martillo", "hacha"] else "tajo")


func _emit_phase(summary := "") -> void:
	var wire_scores: Array[int] = [scores[0], scores[1], scores[2], scores[3]]
	relay("duelo", [phase, round_number, wire_scores, maxf(phase_t, 0.0), winner_slot, summary])
	if phase == "countdown":
		var count := ceili(maxf(phase_t, 0.0))
		if count > 0 and count != last_countdown:
			last_countdown = count
			hud.banner(str(count), Color(0.9, 0.72, 0.28))
	_update_scoreboard()


func on_event(name: String, args: Array) -> void:
	if name != "duelo":
		super.on_event(name, args)
		return
	if not Check.event(name, args):
		return
	phase = args[0]
	round_number = args[1]
	scores.assign(args[2])
	phase_t = args[3]
	winner_slot = args[4]
	over = phase == "finished"
	if phase == "countdown":
		for p in players:
			_reset_player(p)
		_set_players_frozen(true)
		var count := ceili(maxf(phase_t, 0.0))
		if count > 0 and count != last_countdown:
			last_countdown = count
			hud.banner(str(count), Color(0.9, 0.72, 0.28))
	elif phase == "playing":
		round_time = 0.0
		_set_players_frozen(false)
		hud.banner("¡LUCHEN!", Color(0.95, 0.72, 0.28))
	elif phase in ["round_end", "finished"]:
		_set_players_frozen(true)
	if args[5] != "":
		ended.emit(true, args[5])
	_update_scoreboard()


func remove_guest(slot: int) -> void:
	var departed = _by_slot(slot)
	if not departed:
		return
	var departed_name: String = departed.display_name
	players.erase(departed)
	fighters.erase(departed)
	departed.queue_free()
	relay("fuera", ["p%d" % slot])
	if phase != "finished" and players.size() == 1:
		var last = players[0]
		var last_slot: int = int(last.net_id.trim_prefix("p"))
		scores[last_slot] = WINS_TO_MATCH
		winner_slot = last_slot
		phase = "finished"
		over = true
		_set_players_frozen(true)
		var summary := "%s gana por desconexión.\n\n%s" % [last.display_name, _score_lines()]
		_emit_phase(summary)
		ended.emit(true, summary)
	hud.message("%s se desconectó." % departed_name)
	_update_scoreboard()


func _score_lines() -> String:
	var lines: Array[String] = []
	for p in players:
		lines.append("%s: %d rondas" % [p.display_name, scores[int(p.net_id.trim_prefix("p"))]])
	return "\n".join(lines)


func use(p) -> void:
	if client or phase != "playing" or not p.is_alive():
		return
	if Vector2(p.global_position.x, p.global_position.z).length() < 2.2:
		hud.message("La fuente central se recarga tras cada uso.")


func safe_point(from: Vector3, to: Vector3) -> Vector3:
	var up := Vector3(0, 0.6, 0)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from + up, to + up, 1))
	if not hit.is_empty():
		to = hit["position"] - up - (to - from).normalized() * 0.7
	return Vector3(clampf(to.x, -14.0, 14.0), 0.0, clampf(to.z, -14.0, 14.0))


func note(_p, _kind: String, _key := "") -> void:
	pass


func stat(_p, _key: String, _amount := 1) -> void:
	pass


func store() -> void:
	pass


func on_drink(_user) -> void:
	pass


func on_finisher(foe, _user = null) -> void:
	float_text(foe.global_position + Vector3(0, 3.0, 0), "¡REMATE!", Color(1.0, 0.5, 0.2))
	sparks(foe.global_position + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.3), 45, 9.0)
	sfx.play("golpazo")


func is_champion(_fighter) -> bool:
	return false


