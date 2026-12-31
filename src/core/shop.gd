## El mercader: tres cosas a la venta por la ceniza que ganes en el asalto.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")

## id: [nombre, qué hace, precio base, precio por nivel, dibujo]
const DATA := {
	"frasco": ["Frascos y vendas", "Rellena los frascos y cura un 35%", 20, 2, "frasco"],
	"reliquia": ["Reliquia", "Elige una mejora nueva", 55, 5, "herencia"],
	"afilador": ["Afilador", "+12% de daño en este asalto", 45, 4, "filo"],
	"corazon": ["Corazón de buey", "+30 de vida máxima", 35, 3, "corazon"],
	"cuero": ["Cuero endurecido", "Recibes un 8% menos de daño", 50, 4, "piel"],
	"brasa": ["Brasa embotellada", "Una vez más, un golpe mortal no te mata", 110, 6, "fenix"],
	"aceite": ["Aceite de guerra", "La Furia se llena un 30% más rápido", 40, 3, "ira"],
	"rumores": ["Rumores", "Descubres los puntos débiles de los de aquí", 25, 2, "reflejos"],
}
const PREFIX := "$"  # las ofertas del mercader viajan como "$id" junto a las mejoras


## Lo que tiene a la venta en este asalto: igual en todos los PC y al reanudar.
static func stock(seed_text: String) -> Array:
	var r := SeedUtil.rng(seed_text, "mercader")
	var pool: Array = DATA.keys()
	var out: Array = []
	for i in 3:
		out.append(pool.pop_at(r.randi_range(0, pool.size() - 1)))
	return out


static func price(id: String, level: int, discount := 0.0) -> int:
	if not DATA.has(id):
		return 0
	return int(roundf((DATA[id][2] + DATA[id][3] * level) * (1.0 - discount)))
