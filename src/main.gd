## Etapa 1: arena de práctica.
extends Node

const Player = preload("res://src/actors/player.gd")
const Enemy = preload("res://src/actors/enemy.gd")
const Body = preload("res://src/actors/body.gd")
const Bar = preload("res://src/ui/bar.gd")

var fighters: Array = []
var player
var hp_bar
var st_bar
var info: Label


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.62, 0.75)
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_build_arena()
	_build_hud()
	player = Player.new()
	_add(player, Vector3(0, 0, 7))
	var i := 0
	for id in ["espada", "martillo", "lanza"]:
		var foe = Enemy.new()
		foe.weapon_id = id
		_add(foe, Vector3(-7 + 7 * i, 0, -6))
		foe.set_look({"cuerpo": ["fornido", "mole", "enjuto"][i], "color": Color.from_hsv(i * 0.13, 0.7, 0.7)})
		foe.rng.seed = 100 + i
		i += 1
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add(f, pos: Vector3) -> void:
	f.world = self
	add_child(f)
	f.global_position = pos
	fighters.append(f)


func on_enemy_awake(_enemy) -> void:
	pass


func _build_arena() -> void:
	_block(Vector3(30, 1, 30), Vector3(0, -0.5, 0), Color(0.28, 0.26, 0.24))
	for s in [-1.0, 1.0]:
		_block(Vector3(30, 3, 1), Vector3(0, 1.5, 15.5 * s), Color(0.4, 0.38, 0.4))
		_block(Vector3(1, 3, 30), Vector3(15.5 * s, 1.5, 0), Color(0.4, 0.38, 0.4))


func _block(size: Vector3, pos: Vector3, color: Color) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	sb.add_child(shape)
	Body.box(sb, size, Vector3.ZERO, Body.material(color))
	add_child(sb)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hp_bar = Bar.new()
	hp_bar.position = Vector2(20, 20)
	hp_bar.size = Vector2(300, 22)
	layer.add_child(hp_bar)
	st_bar = Bar.new()
	st_bar.position = Vector2(20, 48)
	st_bar.size = Vector2(240, 16)
	st_bar.color = Color(0.3, 0.75, 0.3)
	layer.add_child(st_bar)
	info = Label.new()
	info.position = Vector2(20, 72)
	layer.add_child(info)


func _process(_delta: float) -> void:
	hp_bar.ratio = player.hp / player.max_hp
	st_bar.ratio = player.st / player.max_st
	info.text = "Arma: %s  (1/2/3)\nWASD mover · clic atacar · clic der. bloquear · Espacio esquivar\nShift correr · Tab fijar enemigo · R reiniciar" % player.weapon["nombre"]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
