## El jugador: teclado y ratón + cámara en tercera persona.
extends "res://src/actors/fighter.gd"

const Abilities = preload("res://src/actors/abilities.gd")
const Settings = preload("res://src/core/settings.gd")
const Body = preload("res://src/actors/body.gd")
const SENSITIVITY := 0.003
const BUFFER := 0.25  # una pulsación algo adelantada no se pierde
## Color del nombre según el puesto en la sala, para distinguirse entre cuatro.
const NAME_COLORS := [Color(0.55, 0.85, 1.0), Color(0.6, 1.0, 0.6), Color(1.0, 0.75, 0.4), Color(0.85, 0.65, 1.0)]

var cam_yaw := 0.0
var cam_pitch := -0.48
var rig: Node3D
var camera: Camera3D
var local := true  # tiene la cámara y el teclado de este PC
var remote := false  # lo maneja el amigo por la red
var remote_input := {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": 0.0}
var send: Callable  # en el PC del invitado las acciones viajan al anfitrión
var frozen := false  # hay un menú abierto en partida de dos
var fake_input := {}  # para las pruebas automáticas
var hero := {}
var shake := 0.0  # temblor de cámara en los golpes pesados
var target  # enemigo fijado (o null)
var abilities := Abilities.new()
var boons: Array = []  # mejoras elegidas en este asalto
var offer: Array = []  # tres mejoras esperando elección
var pending := 0  # ofertas en cola
var lifesteal := 0.0
var fury_mult := 1.0
var no_fury := false  # el golpe en curso es de una habilidad
var brain: Callable  # para pruebas automáticas: reemplaza al teclado
var rebirth := 0  # veces que aún puede esquivar la muerte
var weapons: Array = Weapons.BASIC.duplicate()  # las tres de las teclas 1-3
var slots: Array = ["onda", "remate", "embate", "saeta"]  # teclas Q E R F
var ash_mult := 1.0
var ash := 0  # ceniza ganada en este asalto
var bubble: MeshInstance3D  # el escudo, a la vista
var fury_light: OmniLight3D
var lag := 0.1  # retardo con el anfitrión (solo invitado)
var history: Array = []  # posiciones predichas: [segundo, posición]
var clock := 0.0
var burst_swing := -1  # golpe que ya estalló
var dodge_hit := {}
var buffered := ""
var buffered_dir := Vector3.ZERO
var buffered_t := 0.0


func _ready() -> void:
	super()
	team = 0
	display_name = str(hero.get("nombre", "Tú"))
	max_hp = 120.0
	hp = max_hp
	base_speed = 5.4
	set_look({"cuerpo": "caballero", "color": Color(0.25, 0.55, 1.0), "heroe": hero})
	if not local:
		var label := Label3D.new()
		label.text = display_name
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 44
		label.outline_size = 12
		label.pixel_size = 0.008
		label.modulate = NAME_COLORS[int(net_id.trim_prefix("p")) % NAME_COLORS.size()]
		label.position.y = 2.7
		add_child(label)
		set_process(false)
		set_process_unhandled_input(false)
		return
	rig = Node3D.new()
	rig.top_level = true
	add_child(rig)
	var arm := SpringArm3D.new()
	arm.spring_length = 7.0
	arm.collision_mask = 1
	arm.margin = 0.3
	rig.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.2  # más precisión a lo lejos: menos parpadeos entre cosas juntas
	arm.add_child(camera)
	camera.current = true
	_update_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed: float = SENSITIVITY * Settings.get_value("sensibilidad") / 5.0
		cam_yaw -= event.relative.x * speed
		cam_pitch = clamp(cam_pitch - event.relative.y * speed, -1.2, 0.3)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			act("atacar")
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			act("fijar")
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				act("esquivar", _input_dir())
			KEY_J:
				act("atacar")
			KEY_TAB:
				act("fijar")
			KEY_Q:
				act("habilidad", slots[0])
			KEY_E:
				act("habilidad", slots[1])
			KEY_R:
				act("habilidad", slots[2])
			KEY_F:
				act("habilidad", slots[3])
			KEY_H:
				act("habilidad", "frasco")
			KEY_G:
				act("usar")
			KEY_1, KEY_2, KEY_3:
				act("arma", event.physical_keycode - KEY_1)
			KEY_4, KEY_5, KEY_6:
				act("mejora", event.physical_keycode - KEY_4)


## Una pulsación: aquí mismo, o enviada al anfitrión.
func act(action: String, arg = null) -> void:
	if send.is_valid():
		send.call(action, arg)
		return
	match action:
		"mejora":
			if arg is int:
				world.choose_boon(self, arg)
		"atacar":
			if not try_attack() and state != "ataque":
				_buffer("atacar")
		"esquivar":
			if arg is Vector3 and not try_dodge(arg):
				_buffer("esquivar", arg)
		"usar":
			world.use(self)
		"fijar":
			toggle_target()
		"habilidad":
			if arg is String and (arg == "frasco" or arg in slots):
				use_ability(arg)
		"arma":
			if arg is int and arg >= 0 and arg < weapons.size() and state == "libre":
				equip(weapons[arg])


func _buffer(action: String, dir := Vector3.ZERO) -> void:
	buffered = action
	buffered_dir = dir
	buffered_t = BUFFER


func _replay_buffer(delta: float) -> void:
	if buffered == "":
		return
	buffered_t -= delta
	var done: bool = try_dodge(buffered_dir) if buffered == "esquivar" else try_attack()
	if done or buffered_t <= 0.0:
		buffered = ""


## Paso cortante: cada esquiva hiere una vez a quien roce.
func _dodge_blade() -> void:
	if state != "esquiva" or not boons.has("danza"):
		dodge_hit.clear()
		return
	for f in world.fighters.duplicate():
		if f.team != team and f.is_alive() and not dodge_hit.has(f) and global_position.distance_to(f.global_position) < 1.7:
			dodge_hit[f] = true
			world.strike_one(self, f, 16.0 * damage_bonus(), 3.0)


func _survive() -> bool:
	if rebirth <= 0:
		return false
	rebirth -= 1
	hp = max_hp * 0.35
	world.on_rebirth(self)
	return true


func read_keyboard() -> Dictionary:
	if not fake_input.is_empty():
		return fake_input
	if frozen:
		return {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": cam_yaw}
	return {"move": _input_dir(), "sprint": Input.is_physical_key_pressed(KEY_SHIFT),
		"block": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_K), "yaw": cam_yaw}


func try_dodge(dir: Vector3) -> bool:
	var ok := super(dir)
	if ok and world:
		world.note(self, "esquiva")
	return ok


func use_ability(id: String) -> bool:
	var why: String = abilities.try_use(self, id)
	if why != "" and why != "ocupado":
		world.tell(self, why)
	return why == ""


func _special(delta: float) -> Vector3:
	return abilities.update(self, delta)


func _special_animation() -> void:
	if abilities.current == "":
		return
	var info: Dictionary = abilities.DATA[abilities.current]
	var name: String = info["anim"]
	model.play(name, model.anim.get_animation(name).length / float(info["dura"]))


## Durante el remate no te pueden tocar; el resto de habilidades no se interrumpen.
func take_hit(attacker, amount: float, opts := {}) -> String:
	if state == "especial" and abilities.current == "remate":
		return "esquivado"
	return super(attacker, amount, opts)


func _unflinching(_amount: float) -> bool:
	return state == "especial"


func outgoing(other, amount: float) -> float:
	if boons.has("cazador") and other.team != 0 and other.is_named():
		amount *= 1.25
	if boons.has("sangre_fria") and hp < max_hp * 0.5:
		amount *= 1.3
	return amount


func _animate(delta: float) -> void:
	super(delta)
	_show_effects()


## El escudo y el grito se ven, también en el personaje de un amigo.
func _show_effects() -> void:
	if shield > 0.0 and not bubble:
		var mesh := SphereMesh.new()
		mesh.radius = 1.05
		mesh.height = 2.3
		var mat := Body.material(Color(0.95, 0.7, 0.35, 0.22), 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bubble = MeshInstance3D.new()
		bubble.mesh = mesh
		bubble.material_override = mat
		bubble.position.y = 1.1
		add_child(bubble)
	if bubble:
		bubble.visible = shield > 0.0
	if buff_t > 0.0 and not fury_light:
		fury_light = OmniLight3D.new()
		fury_light.light_color = Color(1.0, 0.3, 0.1)
		fury_light.light_energy = 2.5
		fury_light.omni_range = 4.0
		fury_light.position.y = 1.4
		add_child(fury_light)
	if fury_light:
		fury_light.visible = buff_t > 0.0


## En el PC del invitado su propio personaje responde al instante y luego se corrige con lo que dice el anfitrión.
func _puppet_step(delta: float) -> void:
	if not local or state != "libre":
		history.clear()
		super(delta)
		return
	clock += delta
	var i := read_keyboard()
	var move: Vector3 = i["move"]
	var speed := base_speed * float(weapon["velocidad"]) * (0.6 if slow_t > 0.0 else 1.0)
	if i["sprint"] and st > 1.0:
		move *= 1.45
	var before := global_position
	velocity = move.limit_length(1.6) * speed * (0.45 if i["block"] else 1.0)
	move_and_slide()
	global_position.y = 0.0
	history.append([clock, global_position])
	while history.size() > 1 and history[1][0] <= clock - lag:
		history.pop_front()
	var error: Vector3 = net_pos - history[0][1]
	if error.length() > 2.5:
		global_position = net_pos
		history.clear()
	elif error.length() > 0.06:
		var fix := error * minf(1.0, delta * 5.0)
		global_position += fix
		for entry in history:
			entry[1] += fix
	motion = (global_position - before) / delta
	motion.y = 0
	if target:
		face(target.global_position - global_position, delta, 14.0)
	elif i["block"]:
		face(Vector3.FORWARD.rotated(Vector3.UP, cam_yaw), delta, 14.0)
	else:
		face(move, delta, 14.0)
	state_t += delta
	_animate(delta)


func toggle_target() -> void:
	if target:
		target = null
		return
	var best := 18.0
	for f in world.fighters:
		if f != self and f.is_alive():
			var d := global_position.distance_to(f.global_position)
			if d < best:
				best = d
				target = f


func _input_dir() -> Vector3:
	var x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var z := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	return Vector3(x, 0, z).limit_length(1.0).rotated(Vector3.UP, cam_yaw)


func think(delta: float) -> void:
	abilities.tick(delta)
	_replay_buffer(delta)
	_dodge_blade()
	if target and (not is_instance_valid(target) or not target.is_alive() or global_position.distance_to(target.global_position) > 22.0):
		target = null
	if brain.is_valid():
		brain.call(self)
	else:
		var i := remote_input if remote else read_keyboard()
		if remote:
			cam_yaw = i["yaw"]
		wish = i["move"]
		if i["sprint"] and st > 1.0 and state == "libre" and wish.length() > 0.1:
			wish *= 1.45
			_spend(12.0 * delta)
		set_block(i["block"])
	if state == "libre" or (state == "ataque" and state_t < windup_time()):
		if target:
			face(target.global_position - global_position, delta, 14.0)
		elif state == "ataque" or blocking:
			face(Vector3.FORWARD.rotated(Vector3.UP, cam_yaw), delta, 14.0)
		else:
			face(wish, delta, 14.0)


func _process(delta: float) -> void:
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if not rig:
		return
	if target and is_instance_valid(target):
		var to: Vector3 = target.global_position - global_position
		cam_yaw = lerp_angle(cam_yaw, atan2(-to.x, -to.z), min(1.0, 6.0 * delta))
	rig.global_position = get_global_transform_interpolated().origin + Vector3(0, 2.3, 0)
	rig.rotation = Vector3(cam_pitch, cam_yaw, 0)
	shake = maxf(shake - delta, 0.0) if Settings.get_value("temblor") else 0.0
	camera.h_offset = sin(shake * 90.0) * shake * 0.35
	camera.v_offset = cos(shake * 70.0) * shake * 0.35
