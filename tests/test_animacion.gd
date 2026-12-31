## Comprueba que al atacar el brazo se mueve de verdad (antes se quedaba en reposo).
extends SceneTree

const Model = preload("res://src/actors/model.gd")

var frames := 0
var errors := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames > 1:
		return false
	for body in ["caballero", "enjuto", "mole"]:
		for weapon in ["espada", "martillo", "lanza"]:
			var m = Model.new()
			root.add_child(m)
			m.setup({"cuerpo": body, "color": Color.WHITE})
			m.equip(weapon, false)
			var skeleton: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var bone := skeleton.find_bone("handslot.r")
			m.anim.advance(0.5)
			for step in 3:
				m.replay()
				var far := 0.0
				var first = null
				for i in 30:
					m.attack_pose(weapon, step, i / 30.0, 0.4, 0.2, 0.4)
					skeleton.force_update_all_bone_transforms()
					var hand := skeleton.get_bone_global_pose(bone)
					var tip: Vector3 = hand.origin + hand.basis.y
					if first == null:
						first = tip
					far = maxf(far, tip.distance_to(first))
				if far < 0.4:
					errors += 1
					print("el arma no se mueve: %s %s golpe %d (%.2f)" % [body, weapon, step, far])
			m.free()
	print("animación: %d errores" % errors)
	quit(1 if errors else 0)
	return true
