## Mecánicas de la sala del comandante y lecciones que preparan para afrontarlo.
extends Node3D

const Fortress = preload("res://src/world/fortress.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const BossForms = preload("res://src/actors/boss_forms.gd")
const Levels = preload("res://src/core/levels.gd")
const Body = preload("res://src/actors/body.gd")

const COLUMN_HEIGHT := 3.2
const COLUMN_RADIUS := 0.78
const EQUILIBRIUM_RATIO := 0.18

var run
var pillars: Array = []
var pillar_positions: Array[Vector3] = []
var pillar_broken: Array[bool] = []
var shelter_uses: Array[int] = []
var equilibrium := 0.0
var equilibrium_idle := 0.0
var knockdown_t := 0.0
var ash_t := 0.0
var seal_t := 0.0
var seal_active := false
var seal_started := false
var seals: Array = []
var chain_t := 0.0
var chain_cooldown := 14.0
var chain_target
var chain_draw_t := 0.0
var started := false
var cataclysm_t := 0.0
var cataclysm_active := false
var cataclysm_cooldown := 30.0
var cataclysm_count := 0
var ash_active := false
var ash_timer := 0.0
var ash_zones: Array[Vector3] = []
var ash_discs: Array[MeshInstance3D] = []
var ash_counter := 0
var lesson_nodes: Array[Dictionary] = []
var learned: Dictionary = {}
var _boss_previous := Vector3.ZERO
var _boss_seen := false
var _bar_box: VBoxContainer
var _bar: ProgressBar
var _bar_label: Label


func build() -> void:
	_clear_children()
	pillars.clear()
	pillar_positions.clear()
	pillar_broken.clear()
	shelter_uses.clear()
	lesson_nodes.clear()
	learned.clear()
	if not run or not run.map.has("boss"):
		return
	_build_pillars()
	_build_lessons()
	_build_bar()


func _build_pillars() -> void:
	var center := Fortress.center(run.map["boss"])
	var rng := SeedUtil.rng(run.seed_text, "arena")
	var spots := [
		Vector3(-4.8, 0, -4.8), Vector3(4.8, 0, -4.8),
		Vector3(-4.8, 0, 4.8), Vector3(4.8, 0, 4.8),
	]
	for i in spots.size():
		var offset: Vector3 = spots[i]
		offset.x += rng.randf_range(-0.45, 0.45)
		offset.z += rng.randf_range(-0.45, 0.45)
		var pos := center + offset
		pillar_positions.append(pos)
		pillar_broken.append(false)
		shelter_uses.append(0)
		pillars.append(_make_column(pos, "Columna %d" % (i + 1)))


func _make_column(pos: Vector3, label: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.name = "Colision"
	var cylinder := CylinderShape3D.new()
	cylinder.radius = COLUMN_RADIUS
	cylinder.height = COLUMN_HEIGHT
	shape.shape = cylinder
	shape.position.y = COLUMN_HEIGHT * 0.5
	body.add_child(shape)
	var stone := Body.material(Color(0.29, 0.27, 0.25))
	var glow := Body.material(Color(0.78, 0.25, 0.09), 1.25)
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = COLUMN_RADIUS * 0.78
	shaft_mesh.bottom_radius = COLUMN_RADIUS
	shaft_mesh.height = COLUMN_HEIGHT - 0.28
	shaft.mesh = shaft_mesh
	shaft.material_override = stone
	shaft.position.y = COLUMN_HEIGHT * 0.5
	body.add_child(shaft)
	for y in [0.3, COLUMN_HEIGHT - 0.38]:
		var band := MeshInstance3D.new()
		var band_mesh := CylinderMesh.new()
		band_mesh.top_radius = COLUMN_RADIUS * 1.08
		band_mesh.bottom_radius = COLUMN_RADIUS * 1.08
		band_mesh.height = 0.14
		band.mesh = band_mesh
		band.material_override = glow
		band.position.y = y
		body.add_child(band)
	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = COLUMN_RADIUS * 0.96
	cap_mesh.bottom_radius = COLUMN_RADIUS * 0.82
	cap_mesh.height = 0.22
	cap.mesh = cap_mesh
	cap.material_override = stone
	cap.position.y = COLUMN_HEIGHT - 0.12
	body.add_child(cap)
	add_child(body)
	return body


func _build_lessons() -> void:
	var path: Array = run.map.get("path", [])
	var candidates: Array = path.filter(func(cell):
		return cell != run.map.get("start") and cell != run.map.get("boss") and run.map.get("rooms", {}).has(cell))
	if candidates.is_empty():
		return
	var rng := SeedUtil.rng(run.seed_text, "lecciones")
	var pool := _available_lessons()
	if pool.is_empty():
		return
	var count := mini(pool.size(), rng.randi_range(1, mini(3, candidates.size())))
	for i in count:
		var room_index := rng.randi_range(0, candidates.size() - 1)
		var cell: Vector2i = candidates.pop_at(room_index)
		var lesson_index := rng.randi_range(0, pool.size() - 1)
		var lesson_id: String = pool.pop_at(lesson_index)
		var offset := Vector3(rng.randf_range(-2.2, 2.2), 0, rng.randf_range(-2.2, 2.2))
		var pos := Fortress.center(cell) + offset
		var echo := _make_echo(pos)
		var obstacle: StaticBody3D = _make_column(Fortress.center(cell) + Vector3(4.4, 0, 4.4), "Pilar de práctica")
		var mark := _make_lesson_mark(pos)
		var safe_spots := _lesson_safe_spots(pos, lesson_id)
		var safe_discs: Array[MeshInstance3D] = []
		for safe_pos in safe_spots:
			var safe_disc := _safe_disc(safe_pos, Color(0.26, 0.88, 0.44))
			safe_disc.visible = false
			safe_discs.append(safe_disc)
		lesson_nodes.append({
			"id": lesson_id, "room": cell, "pos": pos, "echo": echo, "obstacle": obstacle,
			"mark": mark, "active": false, "done": false, "timer": 0.0, "cooldown": 0.0,
			"hinted": false, "safe": safe_spots, "safe_discs": safe_discs,
		})


## Las mecánicas de mapa que usa el comandante de este nivel.
func uses(id: String) -> bool:
	return BossForms.of(run.level)["mapa"].has(id)


func _available_lessons() -> Array[String]:
	var out: Array[String] = []
	out.assign(Levels.boss_attacks(run.level, run.players.size()))  # solo lo que este jefe sabe hacer
	out.append_array(BossForms.of(run.level)["mapa"])
	return out


func _make_echo(pos: Vector3) -> Node3D:
	var echo := Node3D.new()
	echo.name = "Eco del comandante"
	echo.position = pos
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.52
	sphere.height = 1.15
	mesh.mesh = sphere
	var mat := Body.material(Color(0.9, 0.35, 0.16, 0.7), 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = mat
	mesh.position.y = 1.1
	echo.add_child(mesh)
	var label := Label3D.new()
	label.text = "ECO DEL COMANDANTE"
	label.font_size = 26
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.72, 0.42)
	label.position.y = 2.15
	echo.add_child(label)
	add_child(echo)
	return echo


func _make_lesson_mark(pos: Vector3) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.4
	mesh.bottom_radius = 2.4
	mesh.height = 0.035
	mark.mesh = mesh
	var mat := Body.material(Color(1.0, 0.16, 0.03, 0.34), 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material_override = mat
	mark.position = pos + Vector3(0, 0.08, 0)
	mark.visible = false
	add_child(mark)
	return mark


func _lesson_safe_spots(pos: Vector3, lesson_id: String) -> Array[Vector3]:
	if lesson_id == "ceniza":
		return [pos + Vector3(-3.5, 0, 0), pos + Vector3(3.5, 0, 0), pos + Vector3(0, 0, 3.5)]
	return []


func _build_bar() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Barra de equilibrio"
	add_child(layer)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -160
	box.offset_right = 160
	box.offset_top = 90
	box.offset_bottom = 124
	box.add_theme_constant_override("separation", 1)
	box.visible = false
	layer.add_child(box)
	_bar_box = box
	_bar_label = Label.new()
	_bar_label.text = "EQUILIBRIO"
	_bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_label.add_theme_font_size_override("font_size", 12)
	_bar_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.58))
	box.add_child(_bar_label)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(320, 11)
	_bar.show_percentage = false
	box.add_child(_bar)


func start() -> void:
	started = true
	if run and run.boss:
		_boss_previous = run.boss.global_position
		_boss_seen = true


func tick(delta: float) -> void:
	if not run or run.client:
		return
	_tick_lessons(delta)
	if not started:
		return
	var boss = run.boss
	if not boss or not is_instance_valid(boss) or not boss.is_alive():
		_bar_update()
		return
	_tick_knockdown(delta, boss)
	_tick_pillar_collision(boss)
	_tick_equilibrium(delta, boss)
	if cataclysm_active:
		_tick_cataclysm(delta, boss)
		if cataclysm_active:
			return
	elif uses("cataclismo") and (boss.hp <= boss.max_hp * 0.7 if cataclysm_count == 0 else boss.hp <= boss.max_hp * 0.4):
		_tick_cataclysm(delta, boss)
		if cataclysm_active:
			return
	if boss.hp <= boss.max_hp * 0.5 and uses("sellos") and not seal_started:
		_begin_seals(boss)
	if seal_active:
		_tick_seals(delta, boss)
		if seal_active:
			return
	var haste := 1.6 if BossForms.of(run.level)["planta"] else 1.0  # los de planta no dan respiro
	if uses("ceniza"):
		_tick_ash_floor(delta * haste, boss)
	if uses("cadena"):
		_tick_chain(delta * haste, boss)
	_bar_update()


func _tick_lessons(delta: float) -> void:
	for lesson in lesson_nodes:
		if lesson["done"]:
			continue
		lesson["cooldown"] = maxf(0.0, lesson["cooldown"] - delta)
		var nearby := _players_in_room(lesson["room"])
		if not lesson["active"]:
			if nearby.is_empty() or lesson["cooldown"] > 0.0:
				continue
			lesson["active"] = true
			lesson["timer"] = 3.0
			lesson["echo"].visible = true
			lesson["mark"].visible = true
			for disc in lesson["safe_discs"]:
				disc.visible = true
			if not lesson["hinted"]:
				lesson["hinted"] = true
				_lesson_banner(str(lesson["id"]))
			continue
		lesson["timer"] -= delta
		if lesson["timer"] > 0.0:
			continue
		var succeeded := _lesson_succeeded(lesson, nearby)
		lesson["active"] = false
		lesson["echo"].visible = false
		lesson["mark"].visible = false
		for disc in lesson["safe_discs"]:
			disc.visible = false
		lesson["cooldown"] = 5.0
		if succeeded:
			lesson["done"] = true
			learn(str(lesson["id"]))
			if run.hud:
				run.hud.message("Has aprendido a responder a %s. Tu aviso será un 15 %% más largo." % _lesson_name(str(lesson["id"])))


func _lesson_succeeded(lesson: Dictionary, nearby: Array) -> bool:
	if nearby.is_empty():
		return false
	var id: String = lesson["id"]
	for p in nearby:
		match id:
			"cataclismo", "cadena", "sellos":
				if run.clear_line(lesson["echo"], p):
					continue
				return true
			"ceniza":
				for safe_pos in lesson["safe"]:
					if p.global_position.distance_to(safe_pos) <= 2.2:
						return true
			_:
				if p.global_position.distance_to(lesson["pos"]) > 2.4:
					return true
	return false


func _lesson_banner(id: String) -> void:
	var advice: String = {
		"ola": "LECCIÓN: LA OLA AVANZA EN ANILLO; ESQUIVA HACIA ELLA.",
		"marca": "LECCIÓN: LA MARCA ESTALLA SOBRE UNO; APÁRTENSE DE SUS COMPAÑEROS.",
		"tormenta": "LECCIÓN: CAEN RAYOS SEGUIDOS; NO TE DETENGAS.",
		"lluvia": "LECCIÓN: MIRA LOS CÍRCULOS DEL SUELO Y SAL DE ELLOS.",
		"vortice": "LECCIÓN: EL VÓRTICE TE ARRASTRA; CORRE HACIA FUERA ANTES DEL ESTALLIDO.",
		"mazazos": "LECCIÓN: SON TRES GOLPES; NO VUELVAS HASTA EL TERCERO.",
		"cruz": "LECCIÓN: EL FUEGO SALE EN CRUZ; PONTE EN DIAGONAL.",
		"cataclismo": "LECCIÓN: CÚBRETE TRAS UNA COLUMNA PARA ROMPER LA LÍNEA DE VISIÓN.",
		"cadena": "LECCIÓN: UNA COLUMNA CORTA LA CADENA. MUÉVETE FUERA DE SU LÍNEA.",
		"sellos": "LECCIÓN: ROMPE LOS SELLOS A TIEMPO; SI ESTALLAN, CÚBRETE TRAS UNA COLUMNA.",
		"ceniza": "LECCIÓN: BUSCA UN CÍRCULO VERDE SEGURO ANTES DE QUE CAIGA LA CENIZA.",
		"embestida": "LECCIÓN: APÁRTATE DE LA MARCA; HAZ QUE LA EMBESTIDA CHOQUE.",
		"barrido": "LECCIÓN: SAL DE LA MARCA ROJA ANTES DEL BARRIDO.",
		"salto": "LECCIÓN: EL APLASTAMIENTO CAE DONDE ESTÁS; NO TE QUEDES EN LA MARCA.",
	}.get(id, "LECCIÓN: OBSERVA LA MARCA Y APÁRTATE ANTES DEL GOLPE.")
	if run.hud:
		run.hud.banner(advice, Color(1.0, 0.78, 0.3))


func _lesson_name(id: String) -> String:
	return {
		"ola": "la ola",
		"marca": "la marca",
		"tormenta": "la tormenta",
		"lluvia": "la lluvia",
		"vortice": "el vórtice",
		"mazazos": "los mazazos",
		"cruz": "la cruz de fuego",
		"cataclismo": "el cataclismo", "cadena": "la cadena", "sellos": "los sellos",
		"ceniza": "el suelo de ceniza", "embestida": "la embestida",
		"barrido": "el barrido", "salto": "el aplastamiento",
	}.get(id, id)


func _players_in_room(cell: Vector2i) -> Array:
	var found: Array = []
	for p in run.players:
		if p.is_alive() and Fortress.cell_of(p.global_position) == cell:
			found.append(p)
	return found


func _tick_pillar_collision(boss) -> void:
	if boss.special != "embestida":
		_boss_previous = boss.global_position
		_boss_seen = true
		return
	var from: Vector3 = _boss_previous if _boss_seen else boss.global_position
	var to: Vector3 = boss.global_position
	for i in pillars.size():
		if pillar_broken[i]:
			continue
		if _segment_distance(pillar_positions[i], from, to) <= COLUMN_RADIUS + 0.55:
			break_pillar(i)
			_knock_down(boss, 3.0)
			boss.vulnerable = 1.4
			knockdown_t = 3.0
			_show_effect(pillar_positions[i], Color(1.0, 0.45, 0.12), 18)
			break
	_boss_previous = boss.global_position
	_boss_seen = true


func _segment_distance(point: Vector3, from: Vector3, to: Vector3) -> float:
	var a := Vector3(from.x, 0, from.z)
	var b := Vector3(to.x, 0, to.z)
	var p := Vector3(point.x, 0, point.z)
	var segment := b - a
	var t := clampf((p - a).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + segment * t)


func _tick_knockdown(delta: float, boss) -> void:
	if knockdown_t <= 0.0:
		return
	knockdown_t = maxf(0.0, knockdown_t - delta)
	if knockdown_t == 0.0 and boss.is_alive():
		boss.vulnerable = 1.0


func _tick_equilibrium(delta: float, boss) -> void:
	if equilibrium > 0.0:
		equilibrium_idle += delta
		if equilibrium_idle > 2.0:
			equilibrium = maxf(0.0, equilibrium - boss.max_hp * 0.025 * delta)
	if equilibrium >= boss.max_hp * EQUILIBRIUM_RATIO:
		equilibrium = 0.0
		equilibrium_idle = 0.0
		_knock_down(boss, 4.0)
		boss.vulnerable = 1.4
		knockdown_t = 4.0


func boss_hit(attacker, result: String, amount: float) -> void:
	if not run or run.client or not started or not run.boss or result not in ["golpe", "roto"]:
		return
	if not attacker or attacker.team != 0 or attacker.move.is_empty():
		return
	equilibrium += maxf(amount, 0.0)
	equilibrium_idle = 0.0


func parried(player) -> void:
	if not run or run.client or not started or not run.boss or not player or player.team != 0:
		return
	equilibrium += run.boss.max_hp * 0.09
	equilibrium_idle = 0.0


func _knock_down(boss, duration: float) -> void:
	boss.end_special(duration)
	boss.state = "aturdido"
	boss.state_t = 0.0
	boss.stun_time = duration


func _tick_cataclysm(delta: float, boss) -> void:
	if cataclysm_active:
		cataclysm_t -= delta
		if cataclysm_t > 0.0:
			return
		cataclysm_active = false
		boss.brain_off = false
		var shelters: Dictionary = {}
		var amount := _boss_damage(30.0, boss)
		for p in run.players:
			if not p.is_alive() or not run.clear_line(boss, p):
				var shelter := _shelter_for(boss, p)
				if shelter >= 0:
					shelters[shelter] = true
				continue
			_hurt(p, boss, amount)
		for index in shelters:
			shelter_uses[index] += 1
			if shelter_uses[index] >= 2:
				break_pillar(index)
		cataclysm_cooldown = 30.0
		return
	if cataclysm_count > 0 and cataclysm_cooldown > 0.0:
		cataclysm_cooldown = maxf(0.0, cataclysm_cooldown - delta)
		return
	boss.end_special(3.5)
	boss.brain_off = true
	boss._react_with("Spellcast_Raise", 3.5)
	cataclysm_t = 3.5 * warning_multiplier("cataclismo")
	cataclysm_active = true
	cataclysm_count += 1
	if run.hud:
		run.hud.banner("¡ESCÓNDETE!", Color(1.0, 0.56, 0.18))


func _shelter_for(boss, player) -> int:
	var start: Vector3 = boss.global_position + Vector3(0, 1.2, 0)
	var finish: Vector3 = player.global_position + Vector3(0, 1.2, 0)
	var line := finish - start
	for i in pillars.size():
		if pillar_broken[i]:
			continue
		var center: Vector3 = pillar_positions[i] + Vector3(0, 1.2, 0)
		var t := clampf((center - start).dot(line) / maxf(line.length_squared(), 0.001), 0.0, 1.0)
		if t > 0.0 and t < 1.0 and center.distance_to(start + line * t) <= COLUMN_RADIUS + 0.35:
			return i
	return -1


func _begin_seals(boss) -> void:
	seal_started = true
	seal_active = true
	seal_t = 18.0 * warning_multiplier("sellos")
	boss.end_special(seal_t)
	boss.brain_off = true
	boss.shield = 1e9
	boss.shield_t = 999.0
	seals.clear()
	var r := SeedUtil.rng(run.seed_text, "sellos")
	var offsets := [Vector3(-3.3, 0, 0), Vector3(3.3, 0, 0), Vector3(0, 0, 3.6)]
	for i in offsets.size():
		var offset: Vector3 = offsets[i] + Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))
		var data: Dictionary = run._soldier("sello_%d" % i, r, "sello")
		var foe = run._spawn(data, run.map["boss"], offset)
		if foe:
			seals.append(foe)
			run.relay("aparece", [run._entry(foe)])
	if run.hud:
		run.hud.banner("¡ROMPE LOS SELLOS!", Color(1.0, 0.55, 0.16))


func _tick_seals(delta: float, boss) -> void:
	if seals.all(func(foe): return not is_instance_valid(foe) or not foe.is_alive()):
		seal_active = false
		boss.shield = 0.0
		boss.shield_t = 0.0
		boss.brain_off = false
		_knock_down(boss, 3.0)
		boss.vulnerable = 1.4
		knockdown_t = 3.0
		if run.hud:
			run.hud.message("Los sellos se rompen. ¡El comandante está expuesto!")
		return
	seal_t -= delta
	if seal_t > 0.0:
		return
	seal_active = false
	boss.shield = 0.0
	boss.shield_t = 0.0
	boss.brain_off = false
	boss.heal(boss.max_hp * 0.15)
	var amount := _boss_damage(22.0, boss)
	for p in run.players:
		if p.is_alive():
			_hurt(p, boss, amount)
	if run.hud:
		run.hud.banner("¡LOS SELLOS ESTALLAN!", Color(1.0, 0.28, 0.08))


func _tick_ash_floor(delta: float, boss) -> void:
	if ash_active:
		ash_timer -= delta
		if ash_timer > 0.0:
			return
		ash_active = false
		var amount := _boss_damage(24.0, boss)
		for p in run.players:
			if not p.is_alive():
				continue
			var safe := false
			for pos in ash_zones:
				if p.global_position.distance_to(pos) <= 2.2:
					safe = true
					break
			if not safe:
				_hurt(p, boss, amount)
		for disc in ash_discs:
			if is_instance_valid(disc):
				disc.queue_free()
		ash_discs.clear()
		ash_zones.clear()
		ash_t = 35.0
		return
	ash_t -= delta
	if ash_t > 0.0:
		return
	_start_ash_floor(boss)


func _start_ash_floor(boss) -> void:
	ash_active = true
	ash_timer = 3.0 * warning_multiplier("ceniza")
	ash_counter += 1
	var rng := SeedUtil.rng(run.seed_text, "suelo_ceniza_%d" % ash_counter)
	var center := Fortress.center(run.map["boss"])
	var count := clampi(run.players.size(), 2, 3)
	if run.players.size() == 1:
		count = 2
	for i in count:
		var angle := TAU * float(i) / count + rng.randf_range(-0.2, 0.2)
		var radius := rng.randf_range(2.0, 4.5)
		var pos := center + Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		ash_zones.append(pos)
		ash_discs.append(_safe_disc(pos, Color(0.26, 0.88, 0.44)))
		run.relay("zona", [pos, 2.2, ash_timer, false, ""])


func _safe_disc(pos: Vector3, color: Color) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.2
	mesh.bottom_radius = 2.2
	mesh.height = 0.035
	disc.mesh = mesh
	var mat := Body.material(Color(color, 0.36), 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = mat
	disc.position = Vector3(pos.x, 0.12, pos.z)
	add_child(disc)
	return disc


func _tick_chain(delta: float, boss) -> void:
	if chain_t > 0.0:
		chain_t -= delta
		chain_draw_t -= delta
		if chain_target and is_instance_valid(chain_target) and chain_target.is_alive():
			if chain_draw_t <= 0.0 and run.has_method("beam"):
				run.beam(boss, chain_target, Color(0.9, 0.3, 0.18))
				chain_draw_t = 0.22
			if not run.clear_line(boss, chain_target):
				chain_t = 0.0
				chain_cooldown = 14.0
				if run.hud:
					run.hud.message("La columna corta la cadena.")
				return
		if chain_t <= 0.0 and chain_target and is_instance_valid(chain_target) and chain_target.is_alive():
			chain_target.knock += (boss.global_position - chain_target.global_position).normalized() * 8.0
			_hurt(chain_target, boss, _boss_damage(30.0, boss))
			chain_cooldown = 14.0
		return
	chain_cooldown -= delta
	if chain_cooldown > 0.0:
		return
	chain_target = _farthest_player(boss)
	if not chain_target:
		return
	chain_t = 4.0 * warning_multiplier("cadena")
	chain_draw_t = 0.0
	if run.hud:
		run.hud.banner("¡CORTA LA LÍNEA CON UNA COLUMNA!", Color(1.0, 0.4, 0.2))
	if run.has_method("beam"):
		run.beam(boss, chain_target, Color(0.9, 0.3, 0.18))


func _farthest_player(boss):
	var best = null
	var distance := -1.0
	for p in run.players:
		if p.is_alive():
			var d: float = boss.global_position.distance_squared_to(p.global_position)
			if d > distance:
				distance = d
				best = p
	return best


func _hurt(player, boss, amount: float) -> void:
	var result: String = player.take_hit(boss, amount, {"sin_bloqueo": true, "imparable": true})
	run._on_hit(boss, player, result, amount)


func _boss_damage(base: float, boss) -> float:
	return base * boss.damage_mult / 1.05 * (1.0 + 0.08 * maxf(0.0, run.players.size() - 1))


func _show_effect(pos: Vector3, color: Color, count: int) -> void:
	if run.has_method("sparks"):
		run.sparks(pos + Vector3(0, 1.0, 0), color, count, 3.0)


func break_pillar(index: int) -> void:
	if index < 0 or index >= pillars.size() or pillar_broken[index]:
		return
	pillar_broken[index] = true
	var pillar = pillars[index]
	if is_instance_valid(pillar):
		var tween := create_tween()
		tween.tween_property(pillar, "scale", Vector3(0.05, 0.05, 0.05), 0.18)
		tween.tween_callback(pillar.queue_free)
	if run and not run.client:
		run.relay("abrir", ["columna_%d" % index])


func warning_multiplier(id: String) -> float:
	return 1.15 if learned.has(id) or learned.has("ataque_" + id) else 1.0


func learn(id: String) -> void:
	if id != "":
		learned[id] = true


func intel() -> Array:
	var out: Array = []
	for id in ["embestida", "barrido", "salto", "ola", "marca", "tormenta", "lluvia", "vortice", "mazazos", "cruz", "cataclismo", "sellos", "ceniza", "cadena"]:
		if learned.has(id):
			out.append({
				"embestida": "Embestida: apártate de la marca o haz que choque con una columna.",
				"barrido": "Barrido: sal de la marca roja antes del golpe.",
				"salto": "Aplastamiento: no te quedes en el punto marcado.",
				"ola": "Ola: esquiva a través del anillo.",
				"marca": "Marca: el marcado se aleja de los demás.",
				"tormenta": "Tormenta: no dejes de moverte.",
				"lluvia": "Lluvia: sal de los círculos.",
				"vortice": "Vórtice: corre hacia fuera.",
				"mazazos": "Mazazos: espera a que caiga el tercero.",
				"cruz": "Cruz: colócate en diagonal.",
				"cataclismo": "Cataclismo: escóndete tras una columna para cortar la línea de visión.",
				"sellos": "Sellos: destrúyelos a tiempo; una columna también te protege de la explosión.",
				"ceniza": "Ceniza: entra en un círculo seguro antes de que caiga.",
				"cadena": "Cadena: rompe la línea de visión con una columna antes de que te arrastre.",
			}[id])
	for id in learned:
		if str(id).begins_with("ataque_"):
			out.append("Ataque %s: sal de la marca antes del golpe." % str(id).trim_prefix("ataque_"))
	return out


func _bar_update() -> void:
	if not _bar or not _bar_box:
		return
	if not run or not run.boss:
		_bar_box.visible = false
		return
	_bar.value = 100.0 * clampf(equilibrium / maxf(run.boss.max_hp * EQUILIBRIUM_RATIO, 1.0), 0.0, 1.0)
	var visible: bool = started and run.boss.is_alive()
	_bar_box.visible = visible


func _clear_children() -> void:
	for child in get_children():
		child.free()


func _process(delta: float) -> void:
	for lesson in lesson_nodes:
		var echo = lesson.get("echo")
		if is_instance_valid(echo):
			echo.rotation.y += delta * 1.4
