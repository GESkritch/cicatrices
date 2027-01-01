## En qué gastar la ceniza cuando ya lo tienes todo: lujos que solo se ven (para siempre)
## y bendiciones que sí ayudan, pero se gastan en un asalto.
extends RefCounted

const SLOTS := {"aura": "Auras", "estela": "Estelas de tus armas", "mascota": "Mascotas", "titulo": "Títulos"}

## id: [tipo, nombre, precio, color]
const ITEMS := {
	"aura_brasas": ["aura", "Aura de brasas", 600, Color(1.0, 0.45, 0.1)],
	"aura_escarcha": ["aura", "Aura de escarcha", 600, Color(0.5, 0.85, 1.0)],
	"aura_sombras": ["aura", "Aura de sombras", 900, Color(0.6, 0.25, 1.0)],
	"aura_oro": ["aura", "Aura dorada", 1500, Color(1.0, 0.82, 0.25)],
	"estela_carmesi": ["estela", "Estela carmesí", 500, Color(1.0, 0.15, 0.2)],
	"estela_esmeralda": ["estela", "Estela esmeralda", 500, Color(0.25, 1.0, 0.5)],
	"estela_violeta": ["estela", "Estela violeta", 700, Color(0.75, 0.35, 1.0)],
	"estela_oro": ["estela", "Estela dorada", 1200, Color(1.0, 0.8, 0.2)],
	"mascota_chispa": ["mascota", "Chispa errante", 1500, Color(1.0, 0.75, 0.3)],
	"mascota_cuervo": ["mascota", "Cuervo", 2000, Color(0.1, 0.08, 0.14)],
	"mascota_calavera": ["mascota", "Calavera flotante", 2500, Color(0.9, 0.86, 0.74)],
	"mascota_espiritu": ["mascota", "Espíritu", 2500, Color(0.55, 0.9, 1.0)],
	"titulo_tenaz": ["titulo", "el Tenaz", 300, Color(0.8, 0.8, 0.85)],
	"titulo_gigantes": ["titulo", "Matagigantes", 800, Color(0.5, 0.9, 0.55)],
	"titulo_leyenda": ["titulo", "Leyenda de Ceniza", 2500, Color(1.0, 0.6, 0.2)],
	"titulo_senor": ["titulo", "Señor de la Fortaleza", 5000, Color(1.0, 0.82, 0.3)],
}

## id: [nombre, qué hace, precio, dibujo]
const BLESSINGS := {
	"reliquia": ["Reliquia prestada", "Empiezas eligiendo una mejora rara", 250, "herencia"],
	"fenix": ["Pluma de fénix", "Un golpe mortal no te mata, una vez más", 400, "fenix"],
	"cantimplora": ["Frascos de sobra", "+2 frascos de cura", 200, "frasco"],
	"aceite": ["Aceite de guerra", "+10% de daño", 300, "filo"],
}


## El color de lo que lleva puesto en ese hueco, o `null`.
static func color(worn: Dictionary, slot: String):
	var id: String = worn.get(slot, "")
	return ITEMS[id][3] if ITEMS.has(id) else null


static func bless(p, ids: Array) -> void:
	for id in ids:
		match id:
			"reliquia":
				p.pending += 1
				p.premium += 1
			"fenix":
				p.rebirth += 1
			"cantimplora":
				p.abilities.max_flasks += 2
				p.abilities.flasks += 2
			"aceite":
				p.damage_mult += 0.10
