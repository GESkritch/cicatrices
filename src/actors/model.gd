## Aspecto 3D de un personaje: modelo animado, arma en la mano, escudo y cicatrices.
## Solo dibuja; no decide nada del combate.
extends Node3D

const Looks = preload("res://src/world/looks.gd")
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
	"lancero": {"modelo": "Skeleton_Warrior.glb", "escala": 1.0},
	"bombardero": {"modelo": "Rogue_Hooded.glb", "escala": 0.88},
	"furioso": {"modelo": "Barbarian.glb", "escala": 1.12},
	"saqueador": {"modelo": "Rogue_Hooded.glb", "escala": 0.9},
	"abanderado": {"modelo": "Knight.glb", "escala": 1.0},
	"gargola": {"modelo": "Skeleton_Warrior.glb", "escala": 1.05},
	"carcelero": {"modelo": "Barbarian.glb", "escala": 1.12},
	"arquero": {"modelo": "Rogue_Hooded.glb", "escala": 0.92},
	"custodio": {"modelo": "Skeleton_Warrior.glb", "escala": 1.05},
	"segador": {"modelo": "Skeleton_Rogue.glb", "escala": 0.96},
	"criomante": {"modelo": "Mage.glb", "escala": 0.95},
	"desangrador": {"modelo": "Mage.glb", "escala": 1.0},
	"coloso": {"modelo": "Barbarian.glb", "escala": 1.45},
	"espectro": {"modelo": "Skeleton_Rogue.glb", "escala": 0.95},
	"alimana": {"modelo": "Skeleton_Minion.glb", "escala": 0.7},
	"mercader": {"modelo": "Knight.glb", "escala": 0.9},
	"duelista": {"modelo": "Knight.glb", "escala": 0.92},
	"zapador": {"modelo": "Skeleton_Minion.glb", "escala": 0.95},
	"brincador": {"modelo": "Rogue.glb", "escala": 0.86},
	"artillero": {"modelo": "Skeleton_Warrior.glb", "escala": 1.05},
	"magnetista": {"modelo": "Mage.glb", "escala": 1.15},
	"lanzallamas": {"modelo": "Barbarian.glb", "escala": 1.1},
	"trampero": {"modelo": "Rogue_Hooded.glb", "escala": 0.94},
	"vengador": {"modelo": "Barbarian.glb", "escala": 1.2},
	"centinela": {"modelo": "Knight.glb", "escala": 1.12},
	"eco": {"modelo": "Skeleton_Rogue.glb", "escala": 0.95},
	"mago": {"modelo": "Mage.glb", "escala": 1.0},
	"picaro": {"modelo": "Rogue.glb", "escala": 0.98},
}
const HIDE := ["Sword", "Shield", "Axe", "Knife", "Crossbow", "Mug", "Throwable", "Spellbook", "Staff", "Wand"]
## Estos llevan el arma que ya trae el modelo, no una de mano.
const NATIVE := {"ballestero": "2H_Crossbow", "arquero": "2H_Crossbow", "hechicero": "1H_Wand", "chaman": "2H_Staff", "nigromante": "2H_Staff"}
const HEAVY := ["martillo", "lanza", "hacha", "guadana", "mandoble", "mayal", "alabarda", "baculo"]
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
	"mandoble": {
		"normal": [["2H_Melee_Attack_Chop", 0.51], ["2H_Melee_Attack_Slice", 0.36], ["2H_Melee_Attack_Spin", 0.48]],
		"agil": [["2H_Melee_Attack_Slice", 0.36], ["1H_Melee_Attack_Slice_Diagonal", 0.43], ["2H_Melee_Attack_Chop", 0.51]],
		"bruto": [["2H_Melee_Attack_Chop", 0.51], ["2H_Melee_Attack_Spin", 0.48], ["2H_Melee_Attack_Slice", 0.36]],
	},
	"ballesta": {
		"normal": [["2H_Ranged_Shoot", 0.3]],
		"agil": [["2H_Ranged_Shoot", 0.3], ["2H_Ranged_Aiming", 0.5]],
		"bruto": [["2H_Ranged_Shoot", 0.3]],
	},
	"mayal": {
		"normal": [["2H_Melee_Attack_Spinning", 0.5], ["2H_Melee_Attack_Chop", 0.51]],
		"agil": [["1H_Melee_Attack_Slice_Horizontal", 0.27], ["2H_Melee_Attack_Spinning", 0.5]],
		"bruto": [["2H_Melee_Attack_Chop", 0.51], ["2H_Melee_Attack_Spin", 0.48]],
	},
	"estoque": {
		"normal": [["1H_Melee_Attack_Stab", 0.26], ["2H_Melee_Attack_Stab", 0.26], ["1H_Melee_Attack_Stab", 0.26]],
		"agil": [["1H_Melee_Attack_Stab", 0.26], ["1H_Melee_Attack_Slice_Diagonal", 0.43], ["2H_Melee_Attack_Stab", 0.26]],
		"bruto": [["2H_Melee_Attack_Stab", 0.26], ["1H_Melee_Attack_Stab", 0.26]],
	},
	"guanteletes": {
		"normal": [["Unarmed_Melee_Attack_Punch_A", 0.45], ["Unarmed_Melee_Attack_Punch_B", 0.45], ["Unarmed_Melee_Attack_Kick", 0.45]],
		"agil": [["Unarmed_Melee_Attack_Punch_B", 0.45], ["Unarmed_Melee_Attack_Punch_A", 0.45], ["Unarmed_Melee_Attack_Kick", 0.45]],
		"bruto": [["Unarmed_Melee_Attack_Kick", 0.45], ["Unarmed_Melee_Attack_Punch_B", 0.45]],
	},
	"alabarda": {
		"normal": [["2H_Melee_Attack_Stab", 0.26], ["2H_Melee_Attack_Slice", 0.36], ["2H_Melee_Attack_Chop", 0.51]],
		"agil": [["2H_Melee_Attack_Stab", 0.26], ["1H_Melee_Attack_Slice_Horizontal", 0.27], ["2H_Melee_Attack_Slice", 0.36]],
		"bruto": [["2H_Melee_Attack_Chop", 0.51], ["2H_Melee_Attack_Spin", 0.48], ["2H_Melee_Attack_Stab", 0.26]],
	},
	"baculo": {
		"normal": [["Spellcast_Shoot", 0.4]],
		"agil": [["Spellcast_Shoot", 0.4], ["Spellcast_Raise", 0.5]],
		"bruto": [["Spellcast_Shoot", 0.4]],
	},
	"sable": {
		"normal": [["1H_Melee_Attack_Slice_Diagonal", 0.43], ["2H_Melee_Attack_Spin", 0.48], ["1H_Melee_Attack_Slice_Horizontal", 0.27]],
		"agil": [["1H_Melee_Attack_Slice_Diagonal", 0.43], ["1H_Melee_Attack_Stab", 0.26], ["2H_Melee_Attack_Spin", 0.48]],
		"bruto": [["2H_Melee_Attack_Slice", 0.36], ["2H_Melee_Attack_Spin", 0.48], ["1H_Melee_Attack_Chop", 0.56]],
	},
}

var anim: AnimationPlayer
var hand: BoneAttachment3D
var off_hand: BoneAttachment3D
var head: BoneAttachment3D
var spine: BoneAttachment3D
var weapon_node: Node3D
var shield: Node3D
var meshes: Array = []
var flash := Body.material(Color(1, 1, 1, 0.6))
var warn := Body.material(Color(1.0, 0.15, 0.05, 0.4))
var grave := Body.material(Color(0.72, 0.15, 1.0, 0.55))  # no se puede bloquear
var extra_mats := {
	"cargado": Body.material(Color(1.0, 0.72, 0.08, 0.48), 0.8),
	"furia": Body.material(Color(1.0, 0.12, 0.04, 0.48), 0.7),
	"veneno": Body.material(Color(0.22, 1.0, 0.12, 0.48), 0.7),
	"fuego": Body.material(Color(1.0, 0.38, 0.04, 0.5), 0.8),
}
var ghost_material := Body.material(Color(0.66, 0.84, 1.0, 0.28))
var current := ""
var style := "normal"
var hero := {}  # aspecto elegido, si es el personaje de un jugador
var native := ""  # arma propia del modelo (ballesta, vara)
var body_id := ""
var ghost_on := false
var ghost_materials: Dictionary = {}


## look: {"cuerpo", "color", "cicatrices": [armas], "capitan", "comandante", "tinte"}
func setup(look: Dictionary) -> void:
	body_id = str(look.get("cuerpo", "fornido"))
	style = {"enjuto": "agil", "ladron": "agil", "mole": "bruto", "saqueador": "agil",
		"furioso": "bruto", "coloso": "bruto", "espectro": "agil", "alimana": "agil"}.get(body_id, "normal")
	native = NATIVE.get(body_id, "")
	var b: Dictionary = BODIES.get(body_id, BODIES["fornido"])
	if look.has("heroe"):
		hero = look["heroe"]
		b = BODIES["caballero"]
	var rank := 1.3 if look.get("comandante", false) else (1.08 if look.get("capitan", false) else 1.0)
	var inner: Node3D = load(DIR + b["modelo"]).instantiate()
	inner.rotation.y = PI
	inner.scale = Vector3.ONE * float(b["escala"]) * rank
	add_child(inner)
	anim = inner.find_children("*", "AnimationPlayer", true, false)[0]
	if not anim.has_animation("1H_Melee_Attack_Jump_Chop") and anim.has_animation("2H_Melee_Attack_Chop"):
		anim.get_animation_library("").add_animation("1H_Melee_Attack_Jump_Chop", anim.get_animation("2H_Melee_Attack_Chop").duplicate())
	for n in LOOPS:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var skeleton: Skeleton3D = inner.find_children("*", "Skeleton3D", true, false)[0]
	hand = _attach(skeleton, "handslot.r")
	off_hand = _attach(skeleton, "handslot.l")
	head = _attach(skeleton, "head")
	spine = _attach(skeleton, "spine")
	var color: Color = look.get("color", Color.WHITE)
	var oficio_tint: Color = look.get("tinte", Color(0.46, 0.48, 0.5) if body_id == "gargola" else Color(0.82, 0.9, 1.0))
	var tinted_oficio: bool = look.has("tinte") or body_id in ["gargola", "espectro"]
	var ranked: bool = look.get("capitan", false) or look.get("comandante", false)
	for flat in [flash, warn, grave, extra_mats["cargado"], extra_mats["furia"], extra_mats["veneno"], extra_mats["fuego"], ghost_material]:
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
		if tinted_oficio or (body_id == "arquero" and n == native) or n.contains("Cape") or n.contains("Cloak") or n.contains("Body") or n.contains("Arm") or n.contains("Helmet") or n.contains("Hat"):
			var mat = m.get_active_material(0)
			if mat is BaseMaterial3D:
				var tinted: BaseMaterial3D = mat.duplicate()
				if tinted_oficio:
					tinted.albedo_color = oficio_tint
				else:
					tinted.albedo_color = color.lerp(Color.WHITE, 0.2 if n.contains("Cape") or n.contains("Cloak") else 0.45)
				m.material_override = tinted
				if body_id == "arquero" and n == native:
					tinted.albedo_color = Color(0.16, 0.15, 0.18)
	if look.get("comandante", false) and not look.get("sin_corona", false):
		_crown()
	_scars(look.get("cicatrices", []))
	Looks.outline(self)
	_gear(look.get("cuerpo", ""))
	play("Idle")


## Lo que distingue a cada oficio de lejos.
func _gear(body: String) -> void:
	var leather := Body.material(Color(0.24, 0.12, 0.07))
	var dark_iron := _metal(Color(0.2, 0.22, 0.25), 0.72)
	var gold := _metal(Color(0.88, 0.65, 0.16), 0.55)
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
		"lancero":
			var plume := Body.material(Color(0.7, 0.08, 0.06))
			Body.box(head, Vector3(0.12, 0.52, 0.12), Vector3(0, 1.16, -0.1), plume, Vector3(0, 0, -12))
			Body.box(head, Vector3(0.44, 0.1, 0.08), Vector3(0, 0.08, 0.32), gold)
		"bombardero":
			var bomb := _metal(Color(0.14, 0.16, 0.17), 0.35)
			for pos in [Vector3(-0.38, 0.1, -0.35), Vector3(0.38, -0.12, -0.34), Vector3(-0.4, -0.28, -0.26)]:
				_ball(spine, 0.2, pos, bomb)
			Body.box(spine, Vector3(0.08, 0.18, 0.08), Vector3(-0.4, 0.28, -0.26), gold)
		"furioso":
			var red := Body.material(Color(0.62, 0.045, 0.035))
			for side in [-1.0, 1.0]:
				Body.box(off_hand, Vector3(0.18, 0.48, 0.18), Vector3(side * 0.42, 0.55, 0.0), red, Vector3(0, 0, side * -24))
				Body.box(head, Vector3(0.14, 0.35, 0.14), Vector3(side * 0.32, 1.02, -0.03), gold, Vector3(0, 0, side * 28))
		"saqueador":
			var sack := Body.material(Color(0.47, 0.31, 0.16))
			Body.box(spine, Vector3(0.62, 0.72, 0.48), Vector3(0.28, 0.42, -0.42), sack, Vector3(0, 0, -8))
			Body.box(spine, Vector3(0.68, 0.08, 0.52), Vector3(0.28, 0.76, -0.42), leather)
		"abanderado":
			Body.box(spine, Vector3(0.08, 1.7, 0.08), Vector3(-0.1, 0.52, -0.42), gold)
			Body.box(spine, Vector3(0.78, 0.86, 0.06), Vector3(0.3, 0.72, -0.42), Body.material(Color(0.68, 0.07, 0.08)))
			Body.box(spine, Vector3(0.32, 0.16, 0.08), Vector3(0.3, 0.72, -0.37), gold)
		"gargola":
			var stone := Body.material(Color(0.42, 0.44, 0.46))
			for side in [-1.0, 1.0]:
				Body.box(spine, Vector3(0.13, 0.82, 0.12), Vector3(side * 0.5, 0.56, -0.3), stone, Vector3(0, 0, side * -28))
				Body.box(spine, Vector3(0.62, 0.08, 0.12), Vector3(side * 0.77, 0.91, -0.3), stone, Vector3(0, 0, side * -32))
			Body.box(head, Vector3(0.15, 0.4, 0.13), Vector3(-0.3, 1.0, 0), stone, Vector3(0, 0, -26))
			Body.box(head, Vector3(0.15, 0.4, 0.13), Vector3(0.3, 1.0, 0), stone, Vector3(0, 0, 26))
		"carcelero":
			var chain := _metal(Color(0.42, 0.43, 0.46), 0.8)
			for i in 6:
				Body.box(off_hand, Vector3(0.12, 0.16, 0.08), Vector3(-0.42 + (i % 2) * 0.13, 0.62 - i * 0.2, 0.22), chain, Vector3(0, 0, 24 if i % 2 == 0 else -24))
			_ball(off_hand, 0.18, Vector3(-0.42, -0.58, 0.22), dark_iron)
		"custodio":
			Body.box(off_hand, Vector3(0.82, 1.05, 0.12), Vector3(0, 0.28, 0.1), dark_iron)
			for side in [-1.0, 1.0]:
				Body.box(off_hand, Vector3(0.1, 0.88, 0.15), Vector3(side * 0.3, 0.28, 0.18), gold)
			Body.box(off_hand, Vector3(0.46, 0.1, 0.16), Vector3(0, 0.28, 0.2), gold)
			Body.box(off_hand, Vector3(0.1, 0.62, 0.1), Vector3(0, 0.28, 0.2), gold)
		"segador":
			var robe := Body.material(Color(0.12, 0.1, 0.16))
			Body.box(spine, Vector3(0.72, 1.22, 0.08), Vector3(0, 0.15, 0.28), robe)
			for side in [-1.0, 1.0]:
				Body.box(spine, Vector3(0.34, 0.74, 0.1), Vector3(side * 0.42, 0.48, -0.12), robe, Vector3(0, 0, side * -18))
			_ball(head, 0.08, Vector3(-0.17, 0.45, 0.58), Body.material(Color(0.45, 1.0, 0.2), 3.0))
			_ball(head, 0.08, Vector3(0.17, 0.45, 0.58), Body.material(Color(0.45, 1.0, 0.2), 3.0))
		"criomante":
			var ice := Body.material(Color(0.55, 0.92, 1.0), 1.5)
			for side in [-1.0, 1.0]:
				Body.box(off_hand, Vector3(0.22, 0.62, 0.22), Vector3(side * 0.5, 0.54, 0), ice, Vector3(0, 0, side * -20))
				_ball(head, 0.12, Vector3(side * 0.3, 0.8, -0.1), ice)
		"desangrador":
			_ball(hand, 0.25, Vector3(0, 0.58, 0.02), Body.material(Color(0.9, 0.035, 0.06), 3.0))
		"alimana":
			var fur := Body.material(Color(0.34, 0.26, 0.19))
			for side in [-1.0, 1.0]:
				Body.box(head, Vector3(0.2, 0.32, 0.12), Vector3(side * 0.34, 0.98, -0.04), fur, Vector3(0, 0, side * -20))
			_ball(off_hand, 0.16, Vector3(0, -0.35, -0.42), fur)
		"duelista":
			Body.box(head, Vector3(0.14, 0.6, 0.14), Vector3(0.3, 1.25, -0.1), Body.material(Color(0.95, 0.95, 0.9)), Vector3(0, 0, -30))
			Body.box(off_hand, Vector3(0.6, 0.6, 0.08), Vector3(0, 0.1, 0.14), gold, Vector3(0, 0, 45))
		"zapador":
			Body.box(head, Vector3(0.9, 0.3, 0.9), Vector3(0, 1.0, 0), _metal(Color(0.75, 0.55, 0.1), 0.4))
			_ball(head, 0.18, Vector3(0, 1.05, 0.5), Body.material(Color(1.0, 0.95, 0.6), 3.0))
		"brincador":
			var green := Body.material(Color(0.3, 0.8, 0.25))
			for side in [-1.0, 1.0]:
				Body.box(head, Vector3(0.14, 0.75, 0.1), Vector3(side * 0.28, 1.35, -0.1), green, Vector3(-20, 0, side * -18))
		"artillero":
			Body.box(spine, Vector3(0.42, 0.42, 1.2), Vector3(0.45, 0.85, -0.25), dark_iron, Vector3(-28, 0, 0))
			Body.box(spine, Vector3(0.5, 0.5, 0.14), Vector3(0.45, 1.14, 0.3), gold, Vector3(-28, 0, 0))
		"magnetista":
			var pole := Body.material(Color(0.4, 0.55, 1.0), 2.5)
			for side in [-1.0, 1.0]:
				Body.box(head, Vector3(0.2, 0.7, 0.2), Vector3(side * 0.42, 1.35, 0), pole)
			Body.box(head, Vector3(1.04, 0.2, 0.2), Vector3(0, 1.0, 0), pole)
		"lanzallamas":
			for side in [-1.0, 1.0]:
				_ball(spine, 0.34, Vector3(side * 0.3, 0.4, -0.55), _metal(Color(0.6, 0.2, 0.08), 0.5))
			_ball(hand, 0.18, Vector3(0, 0.9, 0), Body.material(Color(1.0, 0.45, 0.05), 3.0))
		"trampero":
			for i in 5:
				Body.box(spine, Vector3(0.09, 0.3, 0.09), Vector3(-0.5 + i * 0.25, 0.0, 0.45), dark_iron, Vector3(0, 0, 45 if i % 2 else -45))
			Body.box(head, Vector3(1.3, 0.08, 1.3), Vector3(0, 0.95, 0), leather)
		"vengador":
			var blood := Body.material(Color(0.75, 0.05, 0.05), 1.2)
			for side in [-1.0, 1.0]:
				Body.box(head, Vector3(0.18, 0.55, 0.18), Vector3(side * 0.55, 1.0, 0), blood, Vector3(0, 0, side * -48))
				_ball(spine, 0.26, Vector3(side * 0.72, 0.65, 0), dark_iron)
		"centinela":
			var lamp := Body.material(Color(0.8, 0.9, 1.0), 3.5)
			_ball(head, 0.28, Vector3(0, 1.55, 0), lamp)
			Body.box(head, Vector3(0.1, 0.45, 0.1), Vector3(0, 1.15, 0), dark_iron)
		"eco":
			var ghost := Body.material(Color(0.4, 1.0, 0.95), 2.2)
			for i in 3:
				_ball(spine, 0.2 - i * 0.04, Vector3(0, 0.5 - i * 0.25, -0.7 - i * 0.4), ghost)
		"mercader":
			var pack := Body.material(Color(0.4, 0.25, 0.12))
			Body.box(spine, Vector3(0.7, 0.82, 0.48), Vector3(0, 0.48, -0.4), pack)
			Body.box(spine, Vector3(0.75, 0.12, 0.5), Vector3(0, 0.9, -0.4), leather)
			Body.box(spine, Vector3(0.12, 0.18, 0.08), Vector3(0, 0.46, -0.14), gold)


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
	if native != "" or body_id == "mercader":
		return
	var steel := _metal(Color(0.78, 0.82, 0.9), 0.6)
	var iron := _metal(Color(0.3, 0.31, 0.36), 0.7)
	var dark_iron := _metal(Color(0.2, 0.22, 0.25), 0.72)
	var wood := Body.material(Color(0.36, 0.22, 0.12))
	var leather := Body.material(Color(0.24, 0.12, 0.07))
	var gold := _metal(Color(0.88, 0.65, 0.16), 0.55)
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
		"mandoble":
			_cylinder(weapon_node, 0.055, 0.055, 0.42, 0.1, leather)
			Body.box(weapon_node, Vector3(0.82, 0.12, 0.12), Vector3(0, 0.4, 0), iron)
			Body.box(weapon_node, Vector3(0.42, 1.48, 0.1), Vector3(0, 1.18, 0), steel)
			Body.box(weapon_node, Vector3(0.08, 1.52, 0.12), Vector3(0, 1.18, 0.06), _metal(Color(0.94, 0.95, 0.98), 0.7))
		"ballesta":
			Body.box(weapon_node, Vector3(0.22, 0.82, 0.24), Vector3(0, 0.55, 0), wood)
			Body.box(weapon_node, Vector3(1.08, 0.12, 0.12), Vector3(0, 0.98, 0), iron, Vector3(0, 0, -18))
			Body.box(weapon_node, Vector3(0.8, 0.1, 0.09), Vector3(0, 1.0, 0.02), steel, Vector3(0, 0, 18))
			_cylinder(weapon_node, 0.025, 0.025, 0.9, 1.05, steel)
		"mayal":
			_cylinder(weapon_node, 0.06, 0.06, 0.5, 0.1, leather)
			for i in 6:
				var link := Body.box(weapon_node, Vector3(0.1, 0.14, 0.08), Vector3(0.02 if i % 2 == 0 else -0.02, 0.42 + i * 0.15, 0), iron)
				link.rotation.z = deg_to_rad(22 if i % 2 == 0 else -22)
			_ball(weapon_node, 0.23, Vector3(0, 1.43, 0), dark_iron)
			for side in [-1.0, 1.0]:
				Body.box(weapon_node, Vector3(0.07, 0.25, 0.07), Vector3(side * 0.18, 1.43, 0), steel, Vector3(0, 0, side * 35))
		"estoque":
			_cylinder(weapon_node, 0.04, 0.04, 0.34, 0.08, leather)
			Body.box(weapon_node, Vector3(0.52, 0.06, 0.08), Vector3(0, 0.29, 0), gold)
			_cylinder(weapon_node, 0.008, 0.045, 1.42, 1.16, steel)
		"guanteletes":
			shield = Node3D.new()
			off_hand.add_child(shield)
			_fist(weapon_node, iron)
			_fist(shield, iron)
		"alabarda":
			_cylinder(weapon_node, 0.045, 0.055, 2.55, 0.62, wood)
			Body.box(weapon_node, Vector3(0.18, 0.9, 0.1), Vector3(0.18, 1.66, 0), steel, Vector3(0, 0, -12))
			Body.box(weapon_node, Vector3(0.48, 0.1, 0.1), Vector3(-0.04, 1.84, 0), iron)
			Body.box(weapon_node, Vector3(0.24, 0.28, 0.1), Vector3(-0.12, 1.24, 0), steel, Vector3(0, 0, -34))
		"baculo":
			_cylinder(weapon_node, 0.045, 0.065, 2.25, 0.62, wood)
			Body.box(weapon_node, Vector3(0.48, 0.11, 0.1), Vector3(0, 1.76, 0), iron)
			_ball(weapon_node, 0.2, Vector3(0, 1.98, 0), Body.material(Color(1.0, 0.34, 0.035), 4.0))
			for side in [-1.0, 1.0]:
				Body.box(weapon_node, Vector3(0.08, 0.32, 0.08), Vector3(side * 0.16, 1.8, 0), steel, Vector3(0, 0, side * 28))
		"sable":
			_cylinder(weapon_node, 0.04, 0.04, 0.32, 0.08, leather)
			Body.box(weapon_node, Vector3(0.42, 0.07, 0.08), Vector3(0, 0.27, 0), iron)
			for i in 5:
				var width := 0.2 - i * 0.018
				Body.box(weapon_node, Vector3(width, 0.28, 0.055), Vector3(-0.01 - i * 0.055, 0.48 + i * 0.26, 0), steel, Vector3(0, 0, -8.0 - i * 7.0))
		_:
			weapon_node.add_child(load(DIR + "sword_1handed.gltf").instantiate())
			if player_shield:
				shield = load(DIR + "shield_round.gltf").instantiate() if hero.is_empty() else HeroModel.shield(hero)
				if shield:
					off_hand.add_child(shield)
	Looks.outline(weapon_node)
	if shield:
		Looks.outline(shield)


func _fist(parent: Node3D, metal: Material) -> void:
	Body.box(parent, Vector3(0.3, 0.25, 0.32), Vector3(0, 0.12, 0.03), metal)
	for i in 4:
		Body.box(parent, Vector3(0.065, 0.16, 0.28), Vector3(-0.105 + i * 0.07, 0.15, 0.2), metal)
	Body.box(parent, Vector3(0.1, 0.2, 0.22), Vector3(0.19, 0.05, 0.14), metal, Vector3(0, 0, -34))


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


func attack_pose_move(move: Dictionary, t: float, windup: float, active: float, recovery: float) -> void:
	var name := str(move.get("anim", ""))
	if name.is_empty() or not anim.has_animation(name):
		return
	var hit := clampf(float(move.get("pega", 0.5)), 0.0, 1.0)
	var weapon_id := str(move.get("id", "").get_slice("/", 0))
	var hits := maxi(int(move.get("golpes", 1)), 1)
	if current != name:
		current = name
		anim.play(name, 0.0)
	anim.speed_scale = 0.0
	var load_k := ease(clampf(t / maxf(windup, 0.001), 0.0, 1.0), 0.45)
	var active_k := clampf((t - windup) / maxf(active, 0.001), 0.0, 1.0)
	var swing := fposmod(active_k * hits, 1.0) if t >= windup and t < windup + active else 0.0
	var back := clampf((t - windup - active) / maxf(recovery, 0.001), 0.0, 1.0)
	var k := hit * 0.7 * load_k
	if t >= windup + active:
		k = lerpf(minf(hit + 0.15, 1.0), 1.0, back)
	elif t >= windup:
		k = lerpf(hit * 0.7, minf(hit + 0.15, 1.0), swing)
	anim.seek(clampf(k, 0.0, 1.0) * anim.get_animation(name).length, true)

	var push := -load_k
	if t >= windup + active:
		push = 1.0 - back
	elif t >= windup:
		push = lerpf(-1.0, 1.0, swing)
	var side := -1.0 if hits > 1 and int(active_k * hits) % 2 == 1 else 1.0
	match weapon_id:
		"martillo", "hacha", "mandoble", "mayal", "alabarda":
			_lean(-push * 0.24, 0.0, -maxf(push, 0.0) * 0.3)
		"lanza", "estoque", "ballesta", "baculo":
			_lean(-maxf(push, 0.0) * 0.18, 0.0, -push * 0.45)
		"dagas", "guanteletes":
			_lean(-maxf(push, 0.0) * 0.12, -push * side * 0.16, -maxf(push, 0.0) * 0.25)
		_:
			_lean(-maxf(push, 0.0) * 0.1, -push * side * 0.3, -maxf(push, 0.0) * 0.15)


func charge_pose(move: Dictionary, k: float) -> void:
	var name := str(move.get("anim", ""))
	if name.is_empty() or not anim.has_animation(name):
		return
	if current != name:
		current = name
		anim.play(name, 0.0)
	anim.speed_scale = 0.0
	var ready := smoothstep(0.82, 1.0, clampf(k, 0.0, 1.0))
	var hit := clampf(float(move.get("pega", 0.5)), 0.0, 1.0)
	anim.seek(lerpf(0.0, hit * 0.7, clampf(k, 0.0, 1.0)) * anim.get_animation(name).length, true)
	var tremble := sin(float(Time.get_ticks_msec()) * 0.04) * 0.018 * ready
	_lean(-0.16 * clampf(k, 0.0, 1.0) + tremble, tremble * 0.6, -0.12 * clampf(k, 0.0, 1.0) + tremble)


func _lean(tilt: float, twist: float, forward: float) -> void:
	rotation.x = tilt
	rotation.y = twist
	position.z = forward


func replay() -> void:
	current = ""


func overlay(hurt: bool, telegraph: bool, unblockable := false, extra := "") -> void:
	var mat: Material
	if hurt:
		mat = flash
	elif telegraph and unblockable:
		mat = grave
	elif telegraph:
		mat = warn
	else:
		mat = extra_mats.get(extra)
	for m in meshes:
		m.material_overlay = mat


func set_ghost(on: bool) -> void:
	if ghost_on == on:
		return
	ghost_on = on
	if on:
		ghost_materials.clear()
		for mesh in find_children("*", "MeshInstance3D", true, false):
			ghost_materials[mesh] = mesh.material_override
			mesh.material_override = ghost_material
	else:
		for mesh in ghost_materials:
			if is_instance_valid(mesh):
				mesh.material_override = ghost_materials[mesh]
		ghost_materials.clear()
