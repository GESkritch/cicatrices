## Cada arma tiene lo suyo y ninguna se dispara respecto de las demás.
extends SceneTree

const Weapons = preload("res://src/core/weapons.gd")

var errors := 0


func _initialize() -> void:
	var low := 1e9
	var high := 0.0
	var seen := {}
	for id in Weapons.ORDER:
		var d: Dictionary = Weapons.DATA[id]
		var combo := int(d["combo"])
		var hits: float = float(d["dano"]) * (combo + (0.5 if combo > 1 else 0.0))
		var dps: float = hits / (combo * (float(d["preparar"]) + float(d["golpe"]) + float(d["recuperar"])))
		if not d.has("proyectil"):  # las de lejos pegan menos a cambio de la distancia
			low = minf(low, dps)
			high = maxf(high, dps)
		if seen.has(d["desc"]):
			errors += 1
			print("FALLO: descripción repetida en ", id)
		seen[d["desc"]] = true
	if high > low * 1.35:
		errors += 1
		print("FALLO: armas desparejas: de %.0f a %.0f de daño por segundo" % [low, high])
	print("armas_unicas: %d errores (de %.0f a %.0f de daño por segundo)" % [errors, low, high])
	quit(1 if errors else 0)
