## El premio de cada sala, anunciado en sus puertas: así eliges por dónde ir.
## Sale de la semilla, así que es igual en todos los PC. Lo entrega el anfitrión al limpiarla.
extends Node3D

const SeedUtil = preload("res://src/core/seed_util.gd")
const Fortress = preload("res://src/world/fortress.gd")

## tipo: [letrero, color]
const KINDS := {
	"mejora": ["★ Mejora", Color(0.75, 0.6, 1.0)],
	"ceniza": ["● Ceniza", Color(1.0, 0.72, 0.3)],
	"cura": ["✚ Cura y frasco", Color(0.45, 1.0, 0.5)],
}
const BAG := ["mejora", "ceniza", "mejora", "cura"]  # la mitad de las salas siguen dando mejora

var rooms := {}  # celda -> tipo, mientras no se haya cobrado
var claimed: Array = []  # ids ya cobrados ("premio_<sala>")
var _signs := {}  # celda -> letreros
var _index := {}  # celda -> número de sala


func build(map: Dictionary, seed_text: String) -> void:
	var r := SeedUtil.rng(seed_text, "premios")
	var bag: Array = []
	for cell in map["rooms"]:
		var info: Dictionary = map["rooms"][cell]
		if info["type"] in ["entrada", "trono", "fuente"]:
			continue
		if bag.is_empty():
			bag = BAG.duplicate()
		var kind: String = bag.pop_at(r.randi_range(0, bag.size() - 1))
		rooms[cell] = kind
		_index[cell] = int(info["index"])
		_signs[cell] = []
		for d in info["doors"]:
			_sign(cell, Fortress.center(cell) + Vector3(d.x, 0, d.y) * 8.8, kind)


func _sign(cell: Vector2i, at: Vector3, kind: String) -> void:
	var label := Label3D.new()
	label.text = KINDS[kind][0]
	label.modulate = KINDS[kind][1]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 12
	label.pixel_size = 0.011
	label.position = at + Vector3(0, 3.5, 0)
	label.visibility_range_end = 34.0
	add_child(label)
	_signs[cell].append(label)


func id_of(cell: Vector2i) -> String:
	return "premio_%d" % _index.get(cell, -1)


## Quita los letreros y devuelve qué premio era ("" si no había o ya se cobró).
func claim(cell: Vector2i) -> String:
	if not rooms.has(cell):
		return ""
	var kind: String = rooms[cell]
	claimed.append(id_of(cell))
	rooms.erase(cell)
	for label in _signs[cell]:
		label.queue_free()
	_signs.erase(cell)
	return kind


func claim_id(id: String) -> void:
	for cell in rooms.keys():
		if id_of(cell) == id:
			claim(cell)
			return
