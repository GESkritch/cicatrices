## Braseros de elemento: encienden tus armas hasta acabar el nivel. Uno o dos por fortaleza.
extends Node3D

const Levels = preload("res://src/core/levels.gd")
const Body = preload("res://src/actors/body.gd")
const Fortress = preload("res://src/world/fortress.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Keys = preload("res://src/core/keys.gd")

const REACH := 2.4
const ELEMENTS := ["fuego", "hielo", "rayo", "veneno"]
const NAMES := {"fuego": "de brasas", "hielo": "de escarcha", "rayo": "de tormenta", "veneno": "de ponzoña"}
const COLORS := {"fuego": Color(1.0, 0.45, 0.1), "hielo": Color(0.45, 0.8, 1.0), "rayo": Color(0.95, 0.9, 0.35),
	"veneno": Color(0.45, 0.95, 0.25)}

var list: Array = []  # [{"pos", "cell", "element"}]


## `taken`: celdas que ya tienen algo grande (altar, mercader, guarida...).
func build(map: Dictionary, seed_text: String, level: int, taken: Array, fortress = null) -> void:
	var r := SeedUtil.rng(seed_text, "braseros")
	var pool: Array = map["rooms"].keys().filter(func(c): return not map["rooms"][c]["type"] in ["entrada", "trono"] and not c in taken)
	var order := ELEMENTS.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var swap = order[i]
		order[i] = order[j]
		order[j] = swap
	var feared: String = Levels.theme(level)["teme"]
	if feared in order:  # el que aquí hace falta está siempre
		order.erase(feared)
		order.push_front(feared)
	for i in (1 if level < 5 else 2):
		if pool.is_empty():
			return
		var cell: Vector2i = pool.pop_at(r.randi_range(0, pool.size() - 1))
		var middle := Fortress.center(cell)
		var at := middle + Vector3(4.6, 0, -4.6)
		if fortress != null:
			at = fortress.first_free([Vector3(4.6, 0, -4.6), Vector3(3.2, 0, -3.2), Vector3(-3.2, 0, -3.2),
				Vector3(3.2, 0, 3.2), Vector3(7.0, 0, -3.0), Vector3(2.6, 0, -2.6), Vector3(-2.6, 0, -2.6)].map(func(off): return middle + off), 0.45)
		_add_brazier(at, cell, order[i])


func _add_brazier(pos: Vector3, cell: Vector2i, element: String) -> void:
	var color: Color = COLORS[element]
	var node := Node3D.new()
	node.position = pos + Vector3(0, 0.05, 0)
	add_child(node)
	var stone := Body.material(Color(0.24, 0.22, 0.24))
	Body.box(node, Vector3(0.24, 0.9, 0.24), Vector3(0, 0.45, 0), stone)
	Body.box(node, Vector3(0.7, 0.14, 0.7), Vector3(0, 0.07, 0), stone)
	Body.box(node, Vector3(0.8, 0.22, 0.8), Vector3(0, 1.0, 0), stone, Vector3(0, 45, 0))
	Body.box(node, Vector3(0.5, 0.08, 0.5), Vector3(0, 1.14, 0), Body.material(color, 2.0))
	var flames := CPUParticles3D.new()
	flames.amount = 24
	flames.lifetime = 0.8
	flames.preprocess = 0.8
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.22
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.2 if element != "veneno" else 0.4, 0)
	flames.initial_velocity_min = 0.2
	flames.initial_velocity_max = 0.7
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	mesh.material = Body.material(color, 2.6)
	flames.mesh = mesh
	flames.position.y = 1.25
	node.add_child(flames)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.8
	light.omni_range = 6.0
	light.position.y = 1.8
	node.add_child(light)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.75, 1.2, 0.75)
	shape.shape = box
	shape.position.y = 0.6
	solid.add_child(shape)
	node.add_child(solid)
	var label := Label3D.new()
	label.text = "Brasero " + NAMES[element]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.outline_size = 10
	label.pixel_size = 0.008
	label.modulate = color.lightened(0.35)
	label.position.y = 2.2
	node.add_child(label)
	list.append({"pos": pos, "cell": cell, "element": element})


func _near(p) -> Dictionary:
	for b in list:
		if p.global_position.distance_to(b["pos"]) < REACH:
			return b
	return {}


func prompt(p) -> String:
	var b := _near(p)
	if b.is_empty():
		return ""
	if p.base_element == b["element"] or (p.puppet and p.element == b["element"]):
		return "Tus armas ya tienen este elemento"
	return "[%s] Brasero %s: tus golpes serán de %s hasta acabar el nivel" % [Keys.label("usar"), NAMES[b["element"]], b["element"]]


## Enciende las armas de quien lo usa. Devuelve false si no hay brasero al lado.
func use(p) -> bool:
	var b := _near(p)
	if b.is_empty():
		return false
	if p.base_element != b["element"]:
		p.base_element = b["element"]
		p.imbue(b["element"], -1.0)
	return true
