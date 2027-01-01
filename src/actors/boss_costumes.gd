## El traje de cada jefe: qué cuerpo usa y qué piezas lleva encima, para reconocerlo de lejos.
## Solo dibuja; no decide nada del combate.
extends RefCounted

const Body = preload("res://src/actors/body.gd")
const Luxury = preload("res://src/core/luxury.gd")

## [cuerpo, tinte, piezas]. Un traje por jefe, en el mismo orden que BossForms.FORMS.
const LOOKS := [
	["caballero", Color(0.95, 0.55, 0.35), ["almenas", "hombreras", "capa:8c1c10"]],
	["ladron", Color(1.00, 0.82, 0.40), ["turbante", "capa:c98a1c", "gema"]],
	["mago", Color(0.55, 0.85, 0.40), ["astas", "hojas", "capa:1f4d1c"]],
	["caballero", Color(0.60, 0.85, 1.00), ["carambanos", "cristales", "capa:bfe6ff"]],
	["verdugo", Color(0.55, 0.80, 0.30), ["mascara_pico", "frascos", "capa:28331a"]],
	["escudero", Color(0.80, 0.66, 0.55), ["penacho", "estandarte:5a1a14", "capa:3c2a22"]],
	["enjuto", Color(0.35, 0.70, 0.80), ["casco_buzo", "cadenas", "algas"]],
	["mole", Color(0.85, 0.45, 0.30), ["yunque", "hombreras", "cuernos:3a3a40"]],
	["picaro", Color(1.00, 0.35, 0.45), ["sombrero:5a0a18", "rosa", "capa:a1102c"]],
	["fornido", Color(0.80, 0.95, 0.80), ["craneos", "corona:d8d2b8", "capa:16281c"]],
	["enjuto", Color(0.80, 0.55, 1.00), ["patas", "cristales"]],
	["mago", Color(0.70, 0.65, 1.00), ["halo:b9a6ff", "rayos", "capa:2a2260"]],
	["mole", Color(0.90, 0.60, 0.90), ["hongo"]],
	["fornido", Color(0.70, 0.90, 0.30), ["capucha_sierpe", "cola"]],
	["verdugo", Color(0.65, 0.72, 0.80), ["sombrero:111214", "ataud", "capa:141418"]],
	["ladron", Color(0.75, 0.60, 0.35), ["corona:ffc830", "saco", "antifaz"]],
	["mole", Color(1.00, 0.30, 0.15), ["nucleo", "chimeneas", "cuernos:2a0d08"]],
	["mago", Color(0.40, 0.80, 0.90), ["libros", "capucha:12404a"]],
	["picaro", Color(1.00, 0.80, 0.15), ["antenas", "alas_insecto", "aguijon"]],
	["caballero", Color(1.00, 0.97, 0.85), ["alas:f4ecd0", "halo:fff0a0"]],
	["verdugo", Color(0.75, 0.90, 1.00), ["cristales", "carambanos", "cuernos:dff4ff"]],
	["escudero", Color(0.55, 0.52, 0.50), ["taladro", "lampara", "hombreras"]],
	["soldado", Color(1.00, 0.85, 0.60), ["penacho", "laurel", "capa:9c1208"]],
	["mole", Color(0.55, 0.40, 0.25), ["astas", "hojas", "ramas"]],
	["fornido", Color(0.80, 0.85, 1.00), ["rayos", "corona:cfe0ff", "capa:1a2a70"]],
	["enjuto", Color(0.95, 0.95, 0.95), ["capucha:e8e4da", "cristales_sal", "capa:cfc8b8"]],
	["verdugo", Color(0.90, 0.55, 0.50), ["delantal", "ganchos", "antifaz"]],
	["ladron", Color(0.08, 0.07, 0.12), ["capucha:08060c", "ojos:c060ff", "humo"]],
	["caballero", Color(0.75, 0.35, 0.20), ["estandarte:c22a08", "llamas", "penacho"]],
	["fornido", Color(0.45, 0.40, 0.42), ["corona:ff5a18", "alas:2a1a18", "llamas", "capa:250806"]],
	["mole", Color(1.00, 0.80, 0.30), ["corona:ffd040", "saco", "monedas"]],
	["escudero", Color(0.80, 0.60, 0.38), ["engranajes", "sombrero:3a2810"]],
	["mago", Color(0.35, 0.90, 0.80), ["coral", "capa:0e5a54", "cola"]],
	["verdugo", Color(0.62, 0.58, 0.72), ["jaula", "cadenas", "antifaz"]],
	["mago", Color(1.00, 0.55, 0.40), ["velas", "halo:ff9040", "capa:5a0c10"]],
	["mole", Color(0.65, 0.95, 0.25), ["patas", "huevos", "antenas"]],
	["caballero", Color(0.90, 0.60, 0.50), ["espaldar_espadas", "penacho", "hombreras"]],
	["picaro", Color(0.85, 0.95, 1.00), ["espejo", "capucha:cfe4ff"]],
	["mole", Color(0.45, 0.25, 0.60), ["cristales", "nucleo", "hombreras"]],
	["caballero", Color(0.35, 0.50, 1.00), ["coral", "corona:60d8ff", "capa:10206a"]],
	["mago", Color(0.65, 1.00, 0.88), ["frascos", "espejo", "turbante"]],
	["enjuto", Color(0.85, 0.88, 0.60), ["sombrero:6a5a24", "craneos", "ramas"]],
	["verdugo", Color(0.60, 0.80, 1.00), ["engranajes", "carambanos", "lampara"]],
	["ladron", Color(0.50, 0.65, 0.28), ["corona:b8a050", "cola", "orejas"]],
	["mago", Color(0.55, 0.48, 1.00), ["orbitas", "capucha:141040", "halo:d0c8ff"]],
	["soldado", Color(1.00, 0.72, 0.30), ["sombrero:b89038", "llamas", "ramas"]],
	["picaro", Color(0.85, 0.97, 1.00), ["carambanos", "alas:d8f2ff", "corona:bfefff"]],
	["caballero", Color(0.90, 0.40, 0.70), ["corona:ff50b0", "capa:3a0830", "orbitas"]],
	["mole", Color(0.95, 0.18, 0.22), ["nucleo", "venas", "cuernos:5a0408"]],
	["verdugo", Color(0.55, 0.20, 0.12), ["corona:ff3000", "alas:160806", "llamas", "nucleo", "capa:100202"]],
]


## Los trofeos de jefe que lleva puestos un jugador.
static func wear_trophies(model, worn: Dictionary) -> void:
	for slot in ["cabeza_t", "espalda_t", "adorno_t"]:
		var id: String = worn.get(slot, "")
		if Luxury.ITEMS.has(id) and Luxury.ITEMS[id].size() > 4:
			_piece(model, Luxury.ITEMS[id][4], Luxury.ITEMS[id][3])


static func dress(model, index: int) -> void:
	var glow := Color(1.0, 0.5, 0.15)
	for piece in LOOKS[index][2]:
		var parts: PackedStringArray = str(piece).split(":")
		_piece(model, parts[0], Color(parts[1]) if parts.size() > 1 else glow)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, turn := Vector3.ZERO) -> void:
	Body.box(parent, size, pos, mat, turn)


static func _piece(model, id: String, color: Color) -> void:
	var head: Node3D = model.head
	var spine: Node3D = model.spine
	var mat := Body.material(color)
	var iron: StandardMaterial3D = model._metal(Color(0.3, 0.32, 0.37), 0.7)
	var gold: StandardMaterial3D = model._metal(Color(0.9, 0.68, 0.18), 0.55)
	var bone := Body.material(Color(0.88, 0.84, 0.72))
	var wood := Body.material(Color(0.33, 0.2, 0.1))
	var leaf := Body.material(Color(0.2, 0.55, 0.16))
	var ice := Body.material(Color(0.6, 0.9, 1.0), 1.4)
	var fire := Body.material(Color(1.0, 0.42, 0.05), 3.0)
	match id:
		"capa":
			_box(spine, Vector3(1.15, 1.6, 0.08), Vector3(0, -0.12, -0.52), mat, Vector3(9, 0, 0))
		"capucha":
			_box(head, Vector3(1.12, 0.2, 1.1), Vector3(0, 1.08, -0.04), mat)
			_box(head, Vector3(1.12, 1.0, 0.16), Vector3(0, 0.55, -0.56), mat)
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.16, 1.0, 0.9), Vector3(side * 0.56, 0.55, -0.1), mat)
		"cuernos":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.24, 0.6, 0.24), Vector3(side * 0.58, 0.98, 0), mat, Vector3(0, 0, side * -52))
				_box(head, Vector3(0.15, 0.55, 0.15), Vector3(side * 0.86, 1.42, 0), mat, Vector3(0, 0, side * -10))
		"astas":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.12, 0.9, 0.12), Vector3(side * 0.48, 1.38, 0), wood, Vector3(0, 0, side * -32))
				for i in 3:
					_box(head, Vector3(0.09, 0.45, 0.09), Vector3(side * (0.52 + i * 0.2), 1.35 + i * 0.28, 0), wood, Vector3(0, 0, side * (20 - i * 10)))
		"corona":
			var king: StandardMaterial3D = model._metal(color, 0.5)
			for i in 8:
				var a := TAU * i / 8.0
				_box(head, Vector3(0.14, 0.52 if i % 2 == 0 else 0.3, 0.14), Vector3(cos(a) * 0.46, 1.3, sin(a) * 0.46), king)
				_box(head, Vector3(0.38, 0.16, 0.14), Vector3(cos(a) * 0.46, 1.08, sin(a) * 0.46), king, Vector3(0, 90.0 - rad_to_deg(a), 0))
		"almenas":
			_box(head, Vector3(1.08, 0.28, 1.08), Vector3(0, 1.1, 0), iron)
			for x in [-0.42, 0.0, 0.42]:
				for z in [-0.44, 0.44]:
					_box(head, Vector3(0.24, 0.32, 0.18), Vector3(x, 1.38, z), iron)
		"hombreras":
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.62, 0.34, 0.66), Vector3(side * 0.72, 0.62, 0), iron, Vector3(0, 0, side * -18))
				_box(spine, Vector3(0.14, 0.4, 0.14), Vector3(side * 0.86, 0.94, 0), gold, Vector3(0, 0, side * -24))
		"turbante":
			model._ball(head, 0.62, Vector3(0, 1.02, -0.05), Body.material(Color(0.95, 0.9, 0.75)))
			model._ball(head, 0.17, Vector3(0, 1.08, 0.58), Body.material(Color(0.9, 0.1, 0.2), 2.0))
			_box(head, Vector3(0.14, 0.75, 0.1), Vector3(0, 1.7, 0.1), gold)
		"gema":
			model._ball(spine, 0.17, Vector3(0, 0.45, 0.4), Body.material(Color(0.2, 0.9, 1.0), 2.5))
		"hojas":
			for i in 10:
				var a := TAU * i / 10.0
				model._ball(head if i % 2 == 0 else spine, 0.22, Vector3(cos(a) * 0.62, 1.0 if i % 2 == 0 else 0.6, sin(a) * 0.5), leaf)
		"carambanos":
			for i in 5:
				_box(head, Vector3(0.14, 0.4 + 0.2 * (2 - absi(i - 2)), 0.14), Vector3(-0.4 + i * 0.2, 1.3, 0), ice)
				_box(spine, Vector3(0.1, 0.45, 0.1), Vector3(-0.6 + i * 0.3, 0.2, 0.42), ice, Vector3(0, 0, 180))
		"cristales", "cristales_sal":
			var gem: StandardMaterial3D = Body.material(Color(0.96, 0.95, 0.92), 0.4) if id == "cristales_sal" else ice
			for side in [-1.0, 1.0]:
				for i in 3:
					_box(spine, Vector3(0.2, 1.0 - i * 0.22, 0.2), Vector3(side * (0.34 + i * 0.28), 0.9 - i * 0.16, -0.42), gem, Vector3(-16, 0, side * (-18 - i * 22)))
		"mascara_pico":
			_box(head, Vector3(0.3, 0.26, 0.7), Vector3(0, 0.32, 0.82), bone, Vector3(16, 0, 0))
			_box(head, Vector3(0.18, 0.16, 0.34), Vector3(0, 0.16, 1.22), bone, Vector3(28, 0, 0))
			for side in [-1.0, 1.0]:
				model._ball(head, 0.15, Vector3(side * 0.24, 0.52, 0.52), Body.material(Color(0.5, 1.0, 0.1), 2.5))
			_box(head, Vector3(1.4, 0.08, 1.4), Vector3(0, 0.98, 0), Body.material(Color(0.1, 0.12, 0.08)))
			_box(head, Vector3(0.75, 0.42, 0.75), Vector3(0, 1.22, 0), Body.material(Color(0.1, 0.12, 0.08)))
		"frascos":
			for i in 4:
				model._ball(spine, 0.2, Vector3(-0.5 + i * 0.33, -0.15, 0.45), Body.material(Color(0.4, 1.0, 0.15), 2.2))
		"penacho":
			for i in 5:
				_box(head, Vector3(0.18, 0.55 - absi(i - 2) * 0.08, 0.22), Vector3(0, 1.38 - absi(i - 2) * 0.08, 0.4 - i * 0.22), Body.material(Color(0.8, 0.06, 0.05)))
		"estandarte":
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.1, 2.6, 0.1), Vector3(side * 0.55, 0.95, -0.55), wood)
				_box(spine, Vector3(0.52, 0.95, 0.06), Vector3(side * 0.88, 1.7, -0.55), mat)
				model._ball(spine, 0.12, Vector3(side * 0.55, 2.35, -0.55), gold)
		"casco_buzo":
			var brass: StandardMaterial3D = model._metal(Color(0.62, 0.45, 0.18), 0.7)
			model._ball(head, 0.78, Vector3(0, 0.62, -0.06), brass)
			model._ball(head, 0.3, Vector3(0, 0.55, 0.6), Body.material(Color(0.3, 0.95, 1.0), 2.0))
			_box(head, Vector3(0.2, 0.3, 0.2), Vector3(0, 1.45, -0.06), brass)
		"cadenas":
			for side in [-1.0, 1.0]:
				for i in 7:
					_box(spine, Vector3(0.14, 0.2, 0.09), Vector3(side * (0.7 + (i % 2) * 0.08), 0.5 - i * 0.2, 0.25), iron, Vector3(0, 0, 28 if i % 2 == 0 else -28))
				model._ball(spine, 0.26, Vector3(side * 0.74, -0.95, 0.25), iron)
		"algas":
			for i in 6:
				_box(spine, Vector3(0.12, 0.9, 0.06), Vector3(-0.65 + i * 0.26, 0.0, 0.4), leaf, Vector3(0, 0, 12 if i % 2 == 0 else -12))
		"yunque":
			_box(spine, Vector3(0.75, 0.4, 0.5), Vector3(0, 0.85, -0.7), iron)
			_box(spine, Vector3(1.25, 0.34, 0.6), Vector3(0, 1.22, -0.7), iron)
			_box(spine, Vector3(1.1, 0.1, 0.5), Vector3(0, 1.43, -0.7), fire)
		"sombrero":
			_box(head, Vector3(1.75, 0.1, 1.75), Vector3(0, 1.02, 0), mat)
			_box(head, Vector3(0.9, 0.62, 0.9), Vector3(0, 1.36, 0), mat)
			_box(head, Vector3(0.94, 0.12, 0.94), Vector3(0, 1.14, 0), gold)
		"rosa":
			for i in 6:
				var a := TAU * i / 6.0
				model._ball(spine, 0.17, Vector3(0.45 + cos(a) * 0.2, 0.62 + sin(a) * 0.2, 0.42), Body.material(Color(0.95, 0.05, 0.25), 1.2))
			model._ball(spine, 0.14, Vector3(0.45, 0.62, 0.48), gold)
		"craneos":
			for x in [-0.75, 0.75, -0.3, 0.3]:
				var at := Vector3(x, 0.75 if absf(x) > 0.5 else -0.2, 0.25 if absf(x) > 0.5 else 0.48)
				model._ball(spine, 0.24, at, bone)
				for side in [-1.0, 1.0]:
					model._ball(spine, 0.065, at + Vector3(side * 0.09, 0.04, 0.22), Body.material(Color(0.2, 1.0, 0.4), 3.0))
		"patas":
			for side in [-1.0, 1.0]:
				for i in 3:
					var y := 0.85 - i * 0.4
					_box(spine, Vector3(0.95, 0.12, 0.12), Vector3(side * 0.85, y + 0.25, -0.4), mat, Vector3(0, 0, side * (34 - i * 14)))
					_box(spine, Vector3(0.1, 0.95, 0.1), Vector3(side * 1.38, y - 0.05, -0.4), mat, Vector3(0, 0, side * 14))
		"halo":
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.72
			torus.outer_radius = 0.86
			ring.mesh = torus
			ring.material_override = Body.material(color, 3.0)
			ring.position = Vector3(0, 1.75, -0.15)
			head.add_child(ring)
		"rayos":
			var bolt := Body.material(Color(0.75, 0.85, 1.0), 3.5)
			for side in [-1.0, 1.0]:
				for i in 3:
					_box(spine, Vector3(0.12, 0.55, 0.1), Vector3(side * (0.75 + i * 0.22 + (i % 2) * 0.12), 0.5 + i * 0.45, -0.35), bolt, Vector3(0, 0, side * (-55 if i % 2 == 0 else 25)))
		"hongo":
			var cap := Body.material(Color(0.68, 0.12, 0.55))
			_box(head, Vector3(1.3, 0.3, 1.3), Vector3(0, 1.08, 0), Body.material(Color(0.93, 0.87, 0.72)))
			_box(head, Vector3(2.3, 0.32, 2.3), Vector3(0, 1.36, 0), cap)
			_box(head, Vector3(1.6, 0.3, 1.6), Vector3(0, 1.66, 0), cap)
			for spot in [Vector3(-0.7, 1.55, 0.7), Vector3(0.6, 1.55, 0.75), Vector3(0.1, 1.86, 0.2), Vector3(-0.85, 1.55, -0.5), Vector3(0.9, 1.55, -0.3)]:
				model._ball(head, 0.16, spot, Body.material(Color(1.0, 0.9, 1.0), 1.5))
		"capucha_sierpe":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.75, 1.35, 0.1), Vector3(side * 0.8, 0.55, -0.25), mat, Vector3(0, 0, side * -14))
				_box(head, Vector3(0.22, 0.6, 0.08), Vector3(side * 0.85, 0.7, -0.17), Body.material(Color(0.9, 0.75, 0.1), 1.0))
				_box(head, Vector3(0.09, 0.34, 0.09), Vector3(side * 0.2, 0.05, 0.62), bone)
		"cola":
			for i in 7:
				model._ball(spine, 0.34 - i * 0.035, Vector3(sin(i * 0.9) * 0.4, -0.35 - i * 0.14, -0.55 - i * 0.3), mat)
		"ataud":
			_box(spine, Vector3(1.0, 2.1, 0.34), Vector3(0, 0.45, -0.72), wood, Vector3(0, 0, 24))
			_box(spine, Vector3(0.12, 0.9, 0.38), Vector3(0, 0.55, -0.72), bone, Vector3(0, 0, 24))
			_box(spine, Vector3(0.52, 0.12, 0.38), Vector3(-0.09, 0.75, -0.72), bone, Vector3(0, 0, 24))
		"saco":
			model._ball(spine, 0.62, Vector3(0.45, 0.55, -0.7), Body.material(Color(0.5, 0.34, 0.16)))
			for i in 5:
				model._ball(spine, 0.13, Vector3(0.15 + i * 0.16, 1.18, -0.65), gold)
		"antifaz":
			_box(head, Vector3(0.95, 0.26, 0.1), Vector3(0, 0.52, 0.56), Body.material(Color(0.05, 0.04, 0.05)))
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.16, 0.08, 0.06), Vector3(side * 0.22, 0.52, 0.62), Body.material(Color(1.0, 0.9, 0.4), 3.0))
		"nucleo":
			model._ball(spine, 0.34, Vector3(0, 0.3, 0.38), fire)
			for i in 6:
				var a := TAU * i / 6.0
				_box(spine, Vector3(0.14, 0.46, 0.14), Vector3(cos(a) * 0.52, 0.3 + sin(a) * 0.52, 0.34), iron, Vector3(0, 0, rad_to_deg(a) - 90))
		"chimeneas":
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.32, 1.3, 0.32), Vector3(side * 0.45, 0.95, -0.55), iron, Vector3(-14, 0, side * -10))
				model._ball(spine, 0.22, Vector3(side * 0.57, 1.7, -0.72), fire)
		"libros":
			var covers := [Color(0.5, 0.1, 0.1), Color(0.1, 0.25, 0.5), Color(0.15, 0.4, 0.2), Color(0.4, 0.2, 0.45)]
			for i in 6:
				var a := TAU * i / 6.0
				var at := Vector3(cos(a) * 1.25, 0.55 + 0.35 * (i % 2), sin(a) * 1.0)
				_box(spine, Vector3(0.38, 0.5, 0.12), at, Body.material(covers[i % 4], 0.6), Vector3(0, 90.0 - rad_to_deg(a), 10))
		"antenas":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.07, 0.85, 0.07), Vector3(side * 0.3, 1.38, 0.2), Body.material(Color(0.1, 0.08, 0.05)), Vector3(22, 0, side * -24))
				model._ball(head, 0.14, Vector3(side * 0.47, 1.78, 0.36), Body.material(Color(1.0, 0.8, 0.1), 2.0))
		"alas_insecto":
			var wing := Body.material(Color(0.85, 0.95, 1.0, 0.5), 0.8)
			wing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(1.5, 0.5, 0.04), Vector3(side * 0.98, 0.98, -0.5), wing, Vector3(0, 0, side * 30))
				_box(spine, Vector3(1.1, 0.36, 0.04), Vector3(side * 0.85, 0.3, -0.5), wing, Vector3(0, 0, side * -18))
		"aguijon":
			for i in 4:
				model._ball(spine, 0.4 - i * 0.07, Vector3(0, -0.35 - i * 0.18, -0.55 - i * 0.28), Body.material(Color(1.0, 0.75, 0.05) if i % 2 == 0 else Color(0.08, 0.06, 0.04)))
			_box(spine, Vector3(0.1, 0.1, 0.45), Vector3(0, -1.08, -1.65), iron, Vector3(-30, 0, 0))
		"alas":
			for side in [-1.0, 1.0]:
				for i in 5:
					_box(spine, Vector3(1.35 - i * 0.14, 0.26, 0.09), Vector3(side * (1.05 - i * 0.06), 1.2 - i * 0.3, -0.55), mat, Vector3(0, 0, side * (34 - i * 13)))
		"taladro":
			for i in 5:
				_box(spine, Vector3(0.62 - i * 0.12, 0.28, 0.62 - i * 0.12), Vector3(0, 0.95 + i * 0.28, -0.65), iron, Vector3(0, i * 25, 0))
		"lampara":
			_box(head, Vector3(1.1, 0.34, 1.1), Vector3(0, 1.02, 0), Body.material(Color(0.75, 0.55, 0.1)))
			model._ball(head, 0.24, Vector3(0, 1.08, 0.62), Body.material(Color(1.0, 0.95, 0.6), 4.0))
		"laurel":
			for i in 11:
				var a := PI * i / 10.0 - PI / 2.0
				model._ball(head, 0.13, Vector3(sin(a) * 0.6, 0.98 + cos(a) * 0.12, cos(a) * 0.54), gold)
		"ramas":
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.28, 1.25, 0.28), Vector3(side * 0.82, 1.0, -0.3), wood, Vector3(0, 0, side * -34))
				for i in 3:
					model._ball(spine, 0.34, Vector3(side * (1.0 + i * 0.22), 1.55 + (i % 2) * 0.22, -0.3), leaf)
		"delantal":
			_box(spine, Vector3(0.9, 1.25, 0.07), Vector3(0, -0.25, 0.5), Body.material(Color(0.75, 0.7, 0.6)))
			for at in [Vector3(-0.2, 0.0, 0.55), Vector3(0.22, -0.45, 0.55), Vector3(0.05, 0.2, 0.55)]:
				model._ball(spine, 0.13, at, Body.material(Color(0.5, 0.02, 0.02)))
		"ganchos":
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.09, 0.75, 0.09), Vector3(side * 0.78, 0.2, 0.15), iron)
				_box(spine, Vector3(0.36, 0.09, 0.09), Vector3(side * 0.92, -0.2, 0.15), iron)
				_box(spine, Vector3(0.09, 0.28, 0.09), Vector3(side * 1.08, -0.08, 0.15), iron)
		"ojos":
			for side in [-1.0, 1.0]:
				model._ball(head, 0.13, Vector3(side * 0.22, 0.5, 0.58), Body.material(color, 5.0))
		"humo":
			var smoke := Body.material(Color(0.12, 0.05, 0.2, 0.55), 0.8)
			smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for i in 12:
				var a := TAU * i / 12.0
				model._ball(spine, 0.24 + 0.08 * (i % 3), Vector3(cos(a) * 0.95, -0.75 + 0.22 * (i % 4), sin(a) * 0.75), smoke)
		"monedas":
			for i in 10:
				var a := TAU * i / 10.0
				model._ball(spine, 0.15, Vector3(cos(a) * 1.05, -0.5 + 0.3 * (i % 3), sin(a) * 0.8), gold)
		"engranajes":
			for side in [-1.0, 1.0]:
				var at := Vector3(side * 0.72, 0.85 + side * 0.18, -0.5)
				var wheel := MeshInstance3D.new()
				var ring := TorusMesh.new()
				ring.inner_radius = 0.26
				ring.outer_radius = 0.46
				wheel.mesh = ring
				wheel.material_override = gold
				wheel.position = at
				wheel.rotation_degrees.x = 90.0
				spine.add_child(wheel)
				for i in 8:
					var a := TAU * i / 8.0
					_box(spine, Vector3(0.16, 0.16, 0.14), at + Vector3(cos(a), sin(a), 0) * 0.54, gold, Vector3(0, 0, rad_to_deg(a)))
		"coral":
			var pink := Body.material(Color(1.0, 0.45, 0.5), 0.8)
			for side in [-1.0, 1.0]:
				for i in 3:
					var at := Vector3(side * (0.5 + i * 0.28), 0.8 + i * 0.12, -0.4)
					_box(spine, Vector3(0.14, 0.75, 0.14), at, pink, Vector3(0, 0, side * (-15 - i * 18)))
					model._ball(spine, 0.12, at + Vector3(side * (0.14 + i * 0.1), 0.42, 0), pink)
		"jaula":
			for i in 10:
				var a := TAU * i / 10.0
				_box(head, Vector3(0.08, 1.25, 0.08), Vector3(cos(a) * 0.82, 0.6, sin(a) * 0.82), iron)
			for y in [1.22, 0.0]:
				for i in 10:
					var a := TAU * i / 10.0
					_box(head, Vector3(0.54, 0.09, 0.09), Vector3(cos(a) * 0.82, y, sin(a) * 0.82), iron, Vector3(0, 90.0 - rad_to_deg(a), 0))
		"velas":
			for i in 7:
				var x := -0.9 + i * 0.3
				var y := 1.0 - absf(x) * 0.45
				_box(spine, Vector3(0.12, 0.42, 0.12), Vector3(x, y, -0.45), bone)
				model._ball(spine, 0.11, Vector3(x, y + 0.32, -0.45), fire)
		"huevos":
			for i in 6:
				var a := TAU * i / 6.0
				model._ball(spine, 0.28, Vector3(cos(a) * 0.5, 0.15 + sin(a) * 0.5, -0.68), Body.material(Color(0.86, 0.95, 0.6), 0.7))
		"espaldar_espadas":
			for i in 5:
				var turn := -52.0 + i * 26.0
				var at := Vector3(sin(deg_to_rad(turn)) * -1.1, 0.75 + cos(deg_to_rad(turn)) * 0.75, -0.55)
				_box(spine, Vector3(0.14, 1.25, 0.06), at, model._metal(Color(0.8, 0.84, 0.9), 0.7), Vector3(0, 0, turn))
				_box(spine, Vector3(0.42, 0.1, 0.1), at - Vector3(sin(deg_to_rad(turn)) * -0.62, cos(deg_to_rad(turn)) * 0.62, 0), gold, Vector3(0, 0, turn))
		"espejo":
			var glass: StandardMaterial3D = model._metal(Color(0.85, 0.93, 1.0), 0.95)
			for side in [-1.0, 1.0]:
				_box(spine, Vector3(0.55, 1.1, 0.07), Vector3(side * 1.05, 0.5, -0.15), glass, Vector3(0, side * 24, side * -8))
				_box(spine, Vector3(0.65, 0.09, 0.11), Vector3(side * 1.05, 1.08, -0.15), gold, Vector3(0, side * 24, side * -8))
		"orejas":
			for side in [-1.0, 1.0]:
				model._ball(head, 0.36, Vector3(side * 0.62, 1.06, -0.05), Body.material(Color(0.55, 0.4, 0.38)))
				model._ball(head, 0.2, Vector3(side * 0.62, 1.06, 0.2), Body.material(Color(0.95, 0.6, 0.62)))
		"vincha":
			_box(head, Vector3(1.06, 0.14, 1.06), Vector3(0, 0.9, -0.02), mat)
			model._ball(head, 0.1, Vector3(0, 0.9, 0.55), gold)
		"pluma":
			_box(head, Vector3(0.07, 0.75, 0.24), Vector3(0.52, 1.18, -0.1), mat, Vector3(-28, 0, -18))
			_box(head, Vector3(0.05, 0.9, 0.05), Vector3(0.53, 1.12, -0.07), bone, Vector3(-28, 0, -18))
		"orejas_c":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.3, 0.44, 0.16), Vector3(side * 0.44, 1.2, -0.02), mat, Vector3(0, 0, side * -20))
				_box(head, Vector3(0.14, 0.24, 0.06), Vector3(side * 0.44, 1.18, 0.07), bone, Vector3(0, 0, side * -20))
		"bufanda":
			_box(spine, Vector3(0.86, 0.2, 0.82), Vector3(0, 0.62, 0), mat)
			_box(spine, Vector3(0.22, 0.75, 0.1), Vector3(0.24, 0.2, 0.46), mat, Vector3(0, 0, 8))
			_box(spine, Vector3(0.2, 0.9, 0.08), Vector3(-0.2, 0.15, -0.6), mat, Vector3(16, 0, -10))
		"insignia":
			_box(spine, Vector3(0.28, 0.34, 0.07), Vector3(0.26, 0.4, 0.5), mat)
			model._ball(spine, 0.08, Vector3(0.26, 0.4, 0.55), gold)
		"colmillos":
			for side in [-1.0, 1.0]:
				_box(head, Vector3(0.09, 0.32, 0.09), Vector3(side * 0.26, 0.08, 0.6), bone, Vector3(0, 0, side * 22))
				model._ball(head, 0.07, Vector3(side * 0.22, -0.06, 0.6), mat)
		"amuleto":
			for i in 7:
				var a := PI * i / 6.0
				model._ball(spine, 0.05, Vector3(cos(a) * 0.34, 0.6 - sin(a) * 0.34, 0.46), gold)
			model._ball(spine, 0.15, Vector3(0, 0.2, 0.5), Body.material(color, 2.2))
		"cintas":
			for side in [-1.0, 1.0]:
				for i in 2:
					_box(spine, Vector3(0.12, 1.1, 0.05), Vector3(side * (0.62 + i * 0.18), 0.1 - i * 0.12, -0.35), mat, Vector3(14, 0, side * (14 + i * 12)))
		"mochila":
			_box(spine, Vector3(0.72, 0.68, 0.4), Vector3(0, 0.22, -0.68), mat)
			_box(spine, Vector3(0.76, 0.16, 0.44), Vector3(0, 0.6, -0.68), wood)
			_box(spine, Vector3(0.14, 0.14, 0.06), Vector3(0, 0.46, -0.92), gold)
		"flor":
			for i in 5:
				var a := TAU * i / 5.0
				model._ball(head, 0.12, Vector3(-0.5 + cos(a) * 0.14, 1.02 + sin(a) * 0.14, 0.36), mat)
			model._ball(head, 0.09, Vector3(-0.5, 1.02, 0.42), gold)
		"orbitas":
			for i in 6:
				var a := TAU * i / 6.0
				model._ball(spine, 0.13 + 0.05 * (i % 2), Vector3(cos(a) * 1.25, 0.75 + sin(a * 2.0) * 0.45, sin(a) * 0.9), Body.material(Color(1.0, 0.95, 0.7) if i % 2 else Color(0.5, 0.75, 1.0), 2.8))
		"venas":
			var vein := Body.material(Color(1.0, 0.05, 0.12), 2.4)
			for side in [-1.0, 1.0]:
				for i in 4:
					_box(spine, Vector3(0.08, 0.5, 0.08), Vector3(side * (0.28 + i * 0.14), 0.55 - i * 0.24, 0.45), vein, Vector3(0, 0, side * (30 + i * 12)))
		"llamas":
			for i in 9:
				var a := TAU * i / 9.0
				_box(spine, Vector3(0.18, 0.55 + 0.2 * (i % 3), 0.18), Vector3(cos(a) * 0.95, 0.75 + 0.15 * (i % 2), sin(a) * 0.6 - 0.25), fire, Vector3(0, 45, 10 if i % 2 == 0 else -10))
