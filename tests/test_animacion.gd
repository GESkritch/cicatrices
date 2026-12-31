## Comprueba animaciones, cuerpos, armas y movimiento de los golpes básicos.
extends SceneTree

const Model = preload("res://src/actors/model.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Moves = preload("res://src/core/moves.gd")

var frames := 0
var errors := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames > 1:
		return false
	var animations := _animations_to_check()
	var player_model: Node3D
	for body in Model.BODIES:
		var m = Model.new()
		root.add_child(m)
		m.setup({"cuerpo": body, "color": Color.WHITE})
		if not m.anim:
			errors += 1
			print("falta AnimationPlayer en cuerpo: %s" % body)
			m.free()
			continue
		for animation in animations:
			if not m.anim.has_animation(animation):
				errors += 1
				print("falta animación %s en cuerpo %s" % [animation, body])
		var weapon_index := Model.BODIES.keys().find(body) % Weapons.ORDER.size()
		m.equip(Weapons.ORDER[weapon_index], false)
		if not m.weapon_node:
			errors += 1
			print("no se construyó arma %s en cuerpo %s" % [Weapons.ORDER[weapon_index], body])
		if body == "caballero":
			player_model = m
		else:
			m.free()

	if player_model:
		for weapon in Weapons.ORDER:
			player_model.equip(weapon, false)
			if not player_model.weapon_node:
				errors += 1
				print("no se construyó el arma: %s" % weapon)
		for weapon in Moves.DATA:
			for index in Moves.DATA[weapon]["fuerte"].size():
				var move: Dictionary = Moves.get_move("%s/%d" % [weapon, index])
				player_model.attack_pose_move(move, 0.42, 0.2, 0.6, 0.3)
			player_model.charge_pose(Moves.charged(weapon), 1.0)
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
		player_model.free()
	print("animación: %d errores" % errors)
	quit(1 if errors else 0)
	return true


func _animations_to_check() -> Array:
	var out: Array = []
	for weapon in Model.COMBOS:
		for style in Model.COMBOS[weapon]:
			for combo in Model.COMBOS[weapon][style]:
				if not combo[0] in out:
					out.append(combo[0])
	for weapon in Moves.DATA:
		for move in Moves.DATA[weapon]["fuerte"]:
			if not move[1] in out:
				out.append(move[1])
		var charged: Array = Moves.DATA[weapon]["carga"]
		if not charged[1] in out:
			out.append(charged[1])
	return out
