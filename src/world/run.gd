## Un asalto a la fortaleza: mapa, jugador, enemigos y reglas de cada sala.
extends Node

const Player = preload("res://src/actors/player.gd")
const Enemy = preload("res://src/actors/enemy.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Hud = preload("res://src/ui/hud.gd")
const MapGen = preload("res://src/core/map_gen.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Weapons = preload("res://src/core/weapons.gd")

var seed_text := "PRUEBA"
var fighters: Array = []
var player
var fortress
var hud
var map: Dictionary
var room := Vector2i(999, 999)
var visited := {}
var used := {}  # fuentes y armerías ya usadas
var time := 0.0
var spike_hit_t := 0.0


func _ready() -> void:
	_environment()
	map = MapGen.generate(seed_text)
	fortress = Fortress.new()
	add_child(fortress)
	fortress.build(map, seed_text)
	hud = Hud.new()
	add_child(hud)
	hud.minimap.map = map
	player = Player.new()
	_add(player, Fortress.center(map["start"]) + Vector3(0, 0, 4))
	_spawn_enemies()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.035, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.48, 0.52, 0.72)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.08, 0.15)
	e.fog_density = 0.008
	env.environment = e
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color = Color(0.75, 0.82, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = true
	add_child(moon)


func _add(f, pos: Vector3) -> void:
	f.world = self
	add_child(f)
	f.global_position = pos
	fighters.append(f)


func _spawn_enemies() -> void:
	for cell in map["rooms"]:
		var info: Dictionary = map["rooms"][cell]
		if info["type"] in ["entrada", "fuente"]:
			continue
		var r := SeedUtil.rng(seed_text, "guardia %d" % info["index"])
		for i in r.randi_range(1, 2):
			var foe = Enemy.new()
			foe.weapon_id = SeedUtil.pick(r, Weapons.ORDER)
			foe.rng.seed = r.randi()
			_add(foe, Fortress.center(cell) + Vector3(-2.0 + 4.0 * i, 0, -2))
			foe.set_look({"cuerpo": SeedUtil.pick(r, ["enjuto", "fornido", "mole"]), "color": Color.from_hsv(r.randf(), 0.6, 0.65)})
			foe.sight = 11.0


func on_enemy_awake(_enemy) -> void:
	pass


func _physics_process(delta: float) -> void:
	time += delta
	var cell := Fortress.cell_of(player.global_position)
	if cell != room and map["rooms"].has(cell):
		_enter(cell)
	var info: Dictionary = map["rooms"].get(room, {})
	if not info.is_empty() and player.global_position.distance_to(Fortress.center(room)) < 2.2 and not used.has(room):
		if info["type"] == "fuente":
			used[room] = true
			player.heal(player.max_hp * 0.6)
			hud.message("Bebes de la fuente: recuperas vida.")
		elif info["type"] == "armeria":
			used[room] = true
			player.damage_mult += 0.12
			hud.message("Afilas tu arma: +12% de daño en este asalto.")
	spike_hit_t -= delta
	if fortress.set_spikes(time) and spike_hit_t <= 0.0:
		for f in fighters:
			if f.is_alive() and fortress.on_spikes(f.global_position) and f == player:
				spike_hit_t = 0.8
				player.hp -= 12.0
				player.flash_t = 0.12
				hud.message("¡Los pinchos!")
				if player.hp <= 0.0:
					player.hp = 0.0
					player.die(null)


func _enter(cell: Vector2i) -> void:
	room = cell
	fortress.light_around(cell)
	visited[cell] = true
	hud.minimap.visited = visited
	hud.minimap.current = cell
	hud.minimap.queue_redraw()


func _process(_delta: float) -> void:
	hud.hp_bar.ratio = player.hp / player.max_hp
	hud.st_bar.ratio = player.st / player.max_st
	hud.weapon_label.text = "Arma: %s   [1] Espada  [2] Martillo  [3] Lanza" % player.weapon["nombre"]
	var info: Dictionary = map["rooms"].get(room, {})
	hud.place_label.text = "%s\nSemilla: %s  (C copia)" % [MapGen.NAMES.get(info.get("type", ""), ""), seed_text]
	var t = player.target
	if t and is_instance_valid(t):
		hud.show_target(t.display_name, t.hp / t.max_hp)
	else:
		hud.show_target("", 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_C:
		DisplayServer.clipboard_set(seed_text)
		hud.message("Semilla copiada: " + seed_text)
