## Aspecto 3D de un personaje: modelo animado, arma en la mano, escudo y cicatrices.
## Solo dibuja; no decide nada del combate.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const HeroModel = preload("res://src/actors/hero_model.gd")
const DIR := "res://assets/kaykit/personajes/"

const BODIES := {
	"caballero": {"modelo": "Knight.glb", "escala": 0.9},
	"enjuto": {"modelo": "Skeleton_Rogue.glb", "escala": 0.88},
	"fornido": {"modelo": "Skeleton_Warrior.glb", "escala": 0.95},
	"mole": {"modelo": "Barbarian.glb", "escala": 1.08},
	"soldado": {"modelo": "Skeleton_Minion.glb", "escala": 0.9},
	"ladron": {"modelo": "Rogue_Hooded.glb", "escala": 0.9},
	"ballestero": {"modelo": "Rogue_Hooded.glb", "escala": 0.92},
	"escudero": {"modelo": "Skeleton_Warrior.glb", "escala": 1.02},
	"asesino": {"modelo": "Skeleton_Rogue.glb", "escala": 0.9},
	"portabrasas": {"modelo": "Skeleton_Minion.glb", "escala": 0.8},
	"verdugo": {"modelo": "Barbarian.glb", "escala": 1.22},
	"hechicero": {"modelo": "Mage.glb", "escala": 0.9},
	"chaman": {"modelo": "Mage.glb", "escala": 0.98},
	"nigromante": {"modelo": "Mage.glb", "escala": 1.05},
	"oscuro": {"modelo": "Knight.glb", "escala": 1.04},
}
const HIDE := ["Sword", "Shield", "Axe", "Knife", "Crossbow", "Mug", "Throwable", "Spellbook", "Staff", "Wand"]
## Estos llevan el arma que ya trae el modelo, no una de mano.
const NATIVE := {"ballestero": "2H_Crossbow", "hechicero": "1H_Wand", "chaman": "2H_Staff", "nigromante": "2H_Staff"}
const HEAVY := ["martillo", "lanza", "hacha", "guadana"]
const LOOPS := ["Idle", "2H_Melee_Idle", "Running_A", "Walking_A", "Walking_Backwards", "Blocking", "Running_Strafe_Left", "Running_Strafe_Right"]
## Golpes de cada arma: [animación, fracción donde pega (medida en la propia animación)].
## El "estilo" cambia los golpes según el cuerpo: los ágiles y los brutos no pelean igual.
const COMBOS := {
	"espada": {
		"normal": [["1H_Melee_Attack_Slice_Diagonal", 0.43], ["1H_Melee_Attack_Slice_Horizontal", 0.27], ["1H_Melee_Attack_Chop", 0.56]],
		"agil": [["Dualwield_Melee_Attack_Slice", 0.62], ["1H_Melee_Attack_Stab", 0.26], ["Dualwield_Melee_Attack_Chop", 0.4]],
		"bruto": [["2H_Melee_Attack_Slice", 0.36], ["1H_Melee_Attack_Chop", 0.56], ["2H_Melee_Attack_Chop", 0.51]],
	},
	"martillo": {
		"normal": [["2H_Melee_Attack_Chop", 0.51]],
		"agil": [["2H_Melee_Attack_Slice", 0.36]],
		"bruto": [["2H_Melee_Attack_Chop", 0.51], ["2H_Melee_Attack_Slice", 0.36]],
	},
	"lanza": {
		"normal": [["2H_Melee_Attack_Stab", 0.26], ["1H_Melee_Attack_Stab", 0.26]],
		"agil": [["1H_Melee_Attack_Stab", 0.26], ["2H_Melee_Attack_Stab", 0.26]],
		"bruto": [["2H_Melee_Attack_Stab", 0.26], ["2H_Melee_Attack_Slice", 0.36]],
	},
	"dagas": {
		"normal": [["Dualwield_Melee_Attack_Slice", 0.5], ["Dualwield_Melee_Attack_Stab", 0.25], ["Dualwield_Melee_Attack_Chop", 0.4], ["Dualwield_Melee_Attack_Slice", 0.5]],
		"agil": [["Dualwield_Melee_Attack_Stab", 0.25], ["Dualwield_Melee_Attack_Slice", 0.5], ["1H_Melee_Attack_Stab", 0.26], ["Dualwield_Melee_Attack_Chop", 0.4]],
		"bruto": [["Dualwield_Melee_Attack_Chop", 0.4], ["Dualwield_Melee_Attack_Slice", 0.5], ["Dualwield_Melee_Attack_Stab", 0.25], ["Dualwield_Melee_Attack_Chop", 0.4]],
	},
	"hacha": {
		"normal": [["2H_Melee_Attack_Slice", 0.35], ["2H_Melee_Attack_Chop", 0.45]],
		"agil": [["2H_Melee_Attack_Slice", 0.35], ["2H_Melee_Attack_Chop", 0.45]],
		"bruto": [["2H_Melee_Attack_Slice", 0.35], ["2H_Melee_Attack_Spin", 0.48]],
	},
	"guadana": {
		"normal": [["2H_Melee_Attack_Slice", 0.35], ["1H_Melee_Attack_Slice_Horizontal", 0.27], ["2H_Melee_Attack_Spin", 0.48]],
		"agil": [["2H_Melee_Attack_Slice", 0.35], ["1H_Melee_Attack_Slice_Horizontal", 0.27], ["2H_Melee_Attack_Spin", 0.48]],
		"bruto": [["2H_Melee_Attack_Slice", 0.35], ["2H_Melee_Attack_Chop", 0.45], ["2H_Melee_Attack_Spin", 0.48]],
	},
}

var anim: AnimationPlayer
var hand: BoneAttachment3D
var off_hand: BoneAttachment3D
var head: BoneAttachment3D
var weapon_node: Node3D
var shield: Node3D
var meshes: Array = []
var flash := Body.material(Color(1, 1, 1, 0.6))
var warn := Body.material(Color(1.0, 0.15, 0.05, 0.4))
var grave := Body.material(Color(0.72, 0.15, 1.0, 0.55))  # no se puede bloquear
var current := ""
var style := "normal"
var hero := {}  # aspecto elegido, si es el personaje de un jugador
var native := ""  # arma propia del modelo (ballesta, vara)


## look: {"cuerpo", "color", "cicatrices": [armas], "capitan", "comandante", "tinte"}
func setup(look: Dictionary) -> void:
	style = {"enjuto": "agil", "ladron": "agil", "mole": "bruto"}.get(look.get("cuerpo", ""), "normal")
	native = NATIVE.get(look.get("cuerpo", ""), "")
	var b: Dictionary = BODIES.get(look.get("cuerpo", "fornido"), BODIES["fornido"])
	if look.has("heroe"):
		hero = look["heroe"]
		b = BODIES["caballero"]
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
	for flat in [flash, warn, grave]:
		flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var original: Array = inner.find_children("*", "MeshInstance3D", true, false)
	if not hero.is_empty():
		HeroModel.dress(self, inner, skeleton, hero)
		for m in original:
			m.visible = false
		original = []
	for m in original:
		var n := str(m.name)
		if HIDE.any(func(word): return n.contains(word)) and n != native:
			m.visible = false
			continue
		# Los soldados van sin casco; los capitanes y comandantes, con él.
		if n.contains("Helmet") and not ranked and not look.get("cuerpo") in ["caballero", "oscuro", "escudero"]:
			m.visible = false
			continue
		meshes.append(m)
		if n.contains("Cape") or n.contains("Cloak") or n.contains("Body") or n.contains("Arm") or n.contains("Helmet") or n.contains("Hat"):
			var mat = m.get_active_material(0)
			if mat is BaseMaterial3D:
				var tinted: BaseMaterial3D = mat.duplicate()
				if look.has("tinte"):  # el oficio manda sobre el color del estandarte
					tinted.albedo_color = look["tinte"]
				else:
					tinted.albedo_color = color.lerp(Color.WHITE, 0.2 if n.contains("Cape") or n.contains("Cloak") else 0.45)
				m.material_override = tinted
	if look.get("comandante", false):
		_crown()
	_scars(look.get("cicatrices", []))
	_gear(look.get("cuerpo", ""))
	play("Idle")


## Lo que distingue a cada oficio de lejos.
func _gear(body: String) -> void:
	match body:
		"escudero":
			var iron := _metal(Color(0.25, 0.26, 0.31), 0.7)
			var trim := _metal(Color(0.62, 0.55, 0.35), 0.6)
			Body.box(off_hand, Vector3(0.95, 1.35, 0.1), Vector3(0, 0.25, 0.14), iron)
			for y in [-0.42, 0.92]:
				Body.box(off_hand, Vector3(1.03, 0.1, 0.14), Vector3(0, y, 0.14), trim)
			Body.box(off_hand, Vector3(0.28, 0.28, 0.2), Vector3(0, 0.25, 0.2), trim)
		"portabrasas":
			var fire := Body.material(Color(1.0, 0.45, 0.05), 3.0)
			for bone in [hand, off_hand]:
				_ball(bone, 0.26, Vector3(0, 0.1, 0), fire)
			_ball(head, 0.2, Vector3(0, 1.15, 0), fire)
		"chaman":
			var leaf := Body.material(Color(0.3, 1.0, 0.45), 2.0)
			for i in 5:
				var angle := TAU * i / 5.0
				_ball(head, 0.1, Vector3(cos(angle) * 0.6, 1.0, sin(angle) * 0.6), leaf)
		"nigromante":
			_ball(head, 0.2, Vector3(0, 1.75, 0), Body.material(Color(0.65, 0.2, 1.0), 3.0))
		"hechicero":
			_ball(hand, 0.14, Vector3(0, 0.75, 0), Body.material(Color(0.45, 0.6, 1.0), 3.0))
		"oscuro", "asesino":
			var eye := Body.material(Color(1.0, 0.05, 0.02) if body == "oscuro" else Color(0.5, 1.0, 0.3), 4.0)
			for x in [-0.17, 0.17]:
				Body.box(head, Vector3(0.13, 0.07, 0.04), Vector3(x, 0.45, 0.57), eye)


func _ball(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _metal(color: Color, metallic: float) -> StandardMaterial3D:
	var m := Body.material(color)
	m.metallic = metallic
	m.roughness = 0.4
	return m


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
	if native != "":
		return
	var steel := _metal(Color(0.78, 0.82, 0.9), 0.6)
	var iron := _metal(Color(0.3, 0.31, 0.36), 0.7)
	var wood := Body.material(Color(0.36, 0.22, 0.12))
	match id:
		"dagas":
			_dagger(weapon_node, steel, iron)
			shield = Node3D.new()
			off_hand.add_child(shield)
			_dagger(shield, steel, iron)
		"hacha":
			_cylinder(weapon_node, 0.07, 0.07, 1.9, 0.55, wood)
			for side in [-1.0, 1.0]:
				var blade := MeshInstance3D.new()
				var prism := PrismMesh.new()
				prism.size = Vector3(0.75, 0.42, 0.09)
				blade.mesh = prism
				blade.material_override = steel
				blade.position = Vector3(side * 0.24, 1.3, 0)
				blade.rotation.z = side * PI / 2
				weapon_node.add_child(blade)
			_cylinder(weapon_node, 0.0, 0.1, 0.35, 1.68, iron)
		"guadana":
			_cylinder(weapon_node, 0.055, 0.055, 2.3, 0.7, wood)
			# La hoja: tramos que se curvan hacia abajo desde la punta del asta.
			for i in 4:
				var angle := -0.12 - i * 0.24
				Body.box(weapon_node, Vector3(0.36, 0.2 - i * 0.038, 0.05),
					Vector3(0.18 + i * 0.3, 1.82 - i * i * 0.04, 0), steel, Vector3(0, 0, rad_to_deg(angle)))
			Body.box(weapon_node, Vector3(0.16, 0.22, 0.14), Vector3(0, 1.82, 0), iron)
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
				shield = load(DIR + "shield_round.gltf").instantiate() if hero.is_empty() else HeroModel.shield(hero)
				if shield:
					off_hand.add_child(shield)


func _dagger(parent: Node3D, steel: Material, iron: Material) -> void:
	_cylinder(parent, 0.04, 0.04, 0.28, 0.0, iron)
	Body.box(parent, Vector3(0.24, 0.05, 0.08), Vector3(0, 0.16, 0), iron)
	_cylinder(parent, 0.0, 0.08, 0.62, 0.5, steel)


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
	if not anim.has_animation(name):
		return
	_lean(0.0, 0.0, 0.0)
	if current != name:
		current = name
		anim.play(name, 0.12)
	anim.speed_scale = speed


## Coloca la animación de ataque según el reloj del combate, para que el golpe coincida.
## Se carga despacio y se suelta de golpe; el cuerpo acompaña según el arma.
func attack_pose(weapon_id: String, step: int, t: float, windup: float, active: float, recovery: float) -> void:
	var list: Array = COMBOS[weapon_id][style]
	var move: Array = list[step % list.size()]
	var name: String = move[0]
	var hit: float = move[1]
	if current != name:
		current = name
		anim.play(name, 0.0)
	anim.speed_scale = 0.0
	var load_k := ease(clampf(t / windup, 0.0, 1.0), 0.45)  # carga
	var swing := clampf((t - windup) / active, 0.0, 1.0)  # golpe
	var back := clampf((t - windup - active) / recovery, 0.0, 1.0)  # vuelta
	var k := hit * 0.7 * load_k
	if t >= windup + active:
		k = lerpf(minf(hit + 0.15, 1.0), 1.0, back)
	elif t >= windup:
		k = lerpf(hit * 0.7, minf(hit + 0.15, 1.0), swing)
	anim.seek(clampf(k, 0.0, 1.0) * anim.get_animation(name).length, true)

	# 0 → cargado (-1) → descargado (+1) → 0
	var push := -load_k
	if t >= windup + active:
		push = 1.0 - back
	elif t >= windup:
		push = lerpf(-1.0, 1.0, swing)
	var side := 1.0 if step % 2 == 0 else -1.0
	match weapon_id:
		"martillo", "hacha":  # se echa atrás y cae con todo el cuerpo
			_lean(-push * 0.24, 0.0, -maxf(push, 0.0) * 0.3)
		"lanza":  # retrocede y se lanza a fondo
			_lean(-maxf(push, 0.0) * 0.18, 0.0, -push * 0.45)
		"dagas":  # cortos y rápidos
			_lean(-maxf(push, 0.0) * 0.12, -push * side * 0.16, -maxf(push, 0.0) * 0.25)
		_:  # espada y guadaña: giro de cadera a un lado y al otro
			_lean(-maxf(push, 0.0) * 0.1, -push * side * 0.3, -maxf(push, 0.0) * 0.15)


func _lean(tilt: float, twist: float, forward: float) -> void:
	rotation.x = tilt
	rotation.y = twist
	position.z = forward


func replay() -> void:
	current = ""


func overlay(hurt: bool, telegraph: bool, unblockable := false) -> void:
	var mat: Material = flash if hurt else (grave if unblockable else (warn if telegraph else null))
	for m in meshes:
		m.material_overlay = mat
