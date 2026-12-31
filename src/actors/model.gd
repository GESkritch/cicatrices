## Aspecto 3D de un personaje: modelo animado, arma en la mano, escudo y cicatrices.
## Solo dibuja; no decide nada del combate.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const DIR := "res://assets/kaykit/personajes/"

const BODIES := {
	"caballero": {"modelo": "Knight.glb", "escala": 0.9},
	"enjuto": {"modelo": "Skeleton_Rogue.glb", "escala": 0.88},
	"fornido": {"modelo": "Skeleton_Warrior.glb", "escala": 0.95},
	"mole": {"modelo": "Barbarian.glb", "escala": 1.08},
	"soldado": {"modelo": "Skeleton_Minion.glb", "escala": 0.9},
	"ladron": {"modelo": "Rogue_Hooded.glb", "escala": 0.9},
}
const HIDE := ["Sword", "Shield", "Axe", "Knife", "Crossbow", "Mug", "Throwable", "Spellbook", "Staff"]
const LOOPS := ["Idle", "2H_Melee_Idle", "Running_A", "Walking_A", "Walking_Backwards", "Blocking", "Running_Strafe_Left", "Running_Strafe_Right"]
const COMBOS := {
	"espada": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop"],
	"martillo": ["2H_Melee_Attack_Chop"],
	"lanza": ["2H_Melee_Attack_Stab", "1H_Melee_Attack_Stab"],
}
## Fracción de la animación donde ocurre el golpe.
const HIT_POINT := {"espada": 0.36, "martillo": 0.45, "lanza": 0.36}

var anim: AnimationPlayer
var hand: BoneAttachment3D
var off_hand: BoneAttachment3D
var head: BoneAttachment3D
var weapon_node: Node3D
var shield: Node3D
var meshes: Array = []
var flash := Body.material(Color(1, 1, 1, 0.6))
var warn := Body.material(Color(1.0, 0.15, 0.05, 0.4))
var current := ""


## look: {"cuerpo", "color", "cicatrices": [armas], "capitan", "comandante"}
func setup(look: Dictionary) -> void:
	var b: Dictionary = BODIES.get(look.get("cuerpo", "fornido"), BODIES["fornido"])
	var rank := 1.3 if look.get("comandante", false) else (1.08 if look.get("capitan", false) else 1.0)
	var inner: Node3D = load(DIR + b["modelo"]).instantiate()
	inner.rotation.y = PI
	inner.scale = Vector3.ONE * float(b["escala"]) * rank
	add_child(inner)
	anim = inner.find_children("*", "AnimationPlayer", true, false)[0]
	for n in LOOPS:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var skeleton: Skeleton3D = inner.find_children("*", "Skeleton3D", true, false)[0]
	hand = _attach(skeleton, "handslot.r")
	off_hand = _attach(skeleton, "handslot.l")
	head = _attach(skeleton, "head")
	var color: Color = look.get("color", Color.WHITE)
	var ranked: bool = look.get("capitan", false) or look.get("comandante", false)
	for flat in [flash, warn]:
		flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for m in inner.find_children("*", "MeshInstance3D", true, false):
		var n := str(m.name)
		if HIDE.any(func(word): return n.contains(word)):
			m.visible = false
			continue
		# Los soldados van sin casco; los capitanes y comandantes, con él.
		if n.contains("Helmet") and not ranked and look.get("cuerpo") != "caballero":
			m.visible = false
			continue
		meshes.append(m)
		if n.contains("Cape") or n.contains("Cloak") or n.contains("Body") or n.contains("Arm") or n.contains("Helmet") or n.contains("Hat"):
			var mat = m.get_active_material(0)
			if mat is BaseMaterial3D:
				var tinted: BaseMaterial3D = mat.duplicate()
				tinted.albedo_color = color.lerp(Color.WHITE, 0.2 if n.contains("Cape") or n.contains("Cloak") else 0.45)
				m.material_override = tinted
	if look.get("comandante", false):
		_crown()
	_scars(look.get("cicatrices", []))
	play("Idle")


func _attach(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skeleton.add_child(a)
	return a


func _crown() -> void:
	var gold := Body.material(Color(1.0, 0.76, 0.18), 0.35)
	gold.metallic = 0.5
	var band := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.4
	band.mesh = ring
	band.material_override = gold
	band.position.y = 1.08
	head.add_child(band)
	for i in 6:
		var angle := TAU * i / 6.0
		Body.box(head, Vector3(0.09, 0.22, 0.09), Vector3(cos(angle) * 0.35, 1.2, sin(angle) * 0.35), gold)


## Cada arma deja una marca distinta y visible.
func _scars(scars: Array) -> void:
	var red := Body.material(Color(0.8, 0.02, 0.05), 0.9)
	var black := Body.material(Color(0.05, 0.05, 0.06))
	var cloth := Body.material(Color(0.93, 0.9, 0.8))
	for s in scars:
		match str(s):
			"espada":  # tajo cruzando la cara
				Body.box(head, Vector3(0.07, 0.72, 0.04), Vector3(0.16, 0.45, 0.56), red, Vector3(0, 0, 35))
			"martillo":  # cabeza vendada
				Body.box(head, Vector3(1.02, 0.17, 1.02), Vector3(0, 0.78, 0), cloth, Vector3(0, 0, 10))
				Body.box(head, Vector3(0.2, 0.18, 0.04), Vector3(-0.2, 0.8, 0.52), red)
			"lanza":  # parche en un ojo
				Body.box(head, Vector3(0.27, 0.25, 0.06), Vector3(-0.2, 0.46, 0.56), black)
				Body.box(head, Vector3(1.0, 0.06, 0.04), Vector3(0, 0.62, 0.55), black, Vector3(0, 0, -14))


func equip(id: String, player_shield: bool) -> void:
	if weapon_node:
		weapon_node.queue_free()
	if shield:
		shield.queue_free()
		shield = null
	weapon_node = Node3D.new()
	hand.add_child(weapon_node)
	var steel := Body.material(Color(0.78, 0.82, 0.9))
	steel.metallic = 0.6
	steel.roughness = 0.35
	var iron := Body.material(Color(0.3, 0.31, 0.36))
	iron.metallic = 0.7
	var wood := Body.material(Color(0.36, 0.22, 0.12))
	match id:
		"martillo":
			_cylinder(weapon_node, 0.07, 0.07, 1.7, 0.45, wood)
			Body.box(weapon_node, Vector3(0.85, 0.5, 0.5), Vector3(0, 1.35, 0), iron)
			for x in [-0.45, 0.45]:
				Body.box(weapon_node, Vector3(0.1, 0.58, 0.58), Vector3(x, 1.35, 0), steel)
		"lanza":
			_cylinder(weapon_node, 0.05, 0.05, 2.7, 0.55, wood)
			_cylinder(weapon_node, 0.0, 0.15, 0.55, 2.15, steel)
			Body.box(weapon_node, Vector3(0.3, 0.07, 0.07), Vector3(0, 1.86, 0), iron)
		_:
			weapon_node.add_child(load(DIR + "sword_1handed.gltf").instantiate())
			if player_shield:
				shield = load(DIR + "shield_round.gltf").instantiate()
				off_hand.add_child(shield)


func _cylinder(parent: Node3D, top: float, bottom: float, height: float, y: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mi.mesh = mesh
	mi.material_override = mat
	mi.position.y = y
	parent.add_child(mi)


func play(name: String, speed := 1.0) -> void:
	if current != name:
		current = name
		anim.play(name, 0.12)
	anim.speed_scale = speed


## Coloca la animación de ataque según el reloj del combate, para que el golpe coincida.
func attack_pose(weapon_id: String, step: int, t: float, windup: float, active: float, recovery: float) -> void:
	var list: Array = COMBOS[weapon_id]
	var name: String = list[step % list.size()]
	if current != name:
		current = name
		anim.play(name, 0.08)
	anim.speed_scale = 0.0
	var hit: float = HIT_POINT[weapon_id]
	var k := hit * 0.8 * (t / windup)
	if t >= windup + active:
		k = lerpf(hit + 0.15, 1.0, clampf((t - windup - active) / recovery, 0.0, 1.0))
	elif t >= windup:
		k = lerpf(hit * 0.8, hit + 0.15, (t - windup) / active)
	anim.seek(clampf(k, 0.0, 1.0) * anim.get_animation(name).length, true)


func replay() -> void:
	current = ""


func overlay(hurt: bool, telegraph: bool) -> void:
	var mat: Material = flash if hurt else (warn if telegraph else null)
	for m in meshes:
		m.material_overlay = mat
