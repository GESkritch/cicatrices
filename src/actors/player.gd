## El jugador: teclado y ratón + cámara en tercera persona.
extends "res://src/actors/fighter.gd"

const Abilities = preload("res://src/actors/abilities.gd")
const SENSITIVITY := 0.003

var cam_yaw := 0.0
var cam_pitch := -0.48
var rig: Node3D
var camera: Camera3D
var shake := 0.0  # temblor de cámara en los golpes pesados
var target  # enemigo fijado (o null)
var abilities := Abilities.new()
var no_fury := false  # el golpe en curso es de una habilidad
var brain: Callable  # para pruebas automáticas: reemplaza al teclado


func _ready() -> void:
	super()
	team = 0
	display_name = "Tú"
	max_hp = 120.0
	hp = max_hp
	base_speed = 5.4
	set_look({"cuerpo": "caballero", "color": Color(0.25, 0.55, 1.0)})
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
	arm.add_child(camera)
	camera.current = true
	_update_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= event.relative.x * SENSITIVITY
		cam_pitch = clamp(cam_pitch - event.relative.y * SENSITIVITY, -1.2, 0.3)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			try_attack()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			toggle_target()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				try_dodge(_input_dir())
			KEY_J:
				try_attack()
			KEY_TAB:
				toggle_target()
			KEY_Q:
				use_ability("onda")
			KEY_E:
				use_ability("remate")
			KEY_R:
				use_ability("embate")
			KEY_F:
				use_ability("saeta")
			KEY_1, KEY_2, KEY_3:
				if state == "libre":
					equip(Weapons.ORDER[event.physical_keycode - KEY_1])


func use_ability(id: String) -> bool:
	var why: String = abilities.try_use(self, id)
	if why != "" and why != "ocupado":
		world.hud.message(why)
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
	if target and (not is_instance_valid(target) or not target.is_alive() or global_position.distance_to(target.global_position) > 22.0):
		target = null
	if brain.is_valid():
		brain.call(self)
	else:
		wish = _input_dir()
		if Input.is_physical_key_pressed(KEY_SHIFT) and st > 1.0 and state == "libre" and wish.length() > 0.1:
			wish *= 1.45
			_spend(12.0 * delta)
		set_block(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_K))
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
	if target and is_instance_valid(target):
		var to: Vector3 = target.global_position - global_position
		cam_yaw = lerp_angle(cam_yaw, atan2(-to.x, -to.z), min(1.0, 6.0 * delta))
	rig.global_position = global_position + Vector3(0, 2.3, 0)
	rig.rotation = Vector3(cam_pitch, cam_yaw, 0)
	shake = maxf(shake - delta, 0.0)
	camera.h_offset = sin(shake * 90.0) * shake * 0.35
	camera.v_offset = cos(shake * 70.0) * shake * 0.35
