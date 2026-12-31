extends SceneTree

const Fighter = preload("res://src/actors/fighter.gd")
const Bolt = preload("res://src/world/bolt.gd")
const Patch = preload("res://src/world/patch.gd")


class FakeWorld extends Node3D:
	var fighters: Array = []
	var client := false

	func sparks(_at: Vector3, _color: Color, _count: int, _speed: float) -> void:
		pass

	func float_text(_at: Vector3, _text: String, _color: Color) -> void:
		pass

	func is_champion(_fighter) -> bool:
		return false


var world: FakeWorld
var owner_fighter
var errors := 0
var frames := 0


func _initialize() -> void:
	world = FakeWorld.new()
	root.add_child(world)
	owner_fighter = _fighter(0, Vector3.ZERO)


func _fighter(team: int, at: Vector3):
	var fighter = Fighter.new()
	fighter.world = world
	fighter.team = team
	fighter.max_hp = 500.0
	fighter.hp = 500.0
	fighter.sturdy = true
	fighter.set_physics_process(false)
	fighter.position = at
	world.add_child(fighter)
	world.fighters.append(fighter)
	return fighter


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _far_targets() -> void:
	for f in world.fighters:
		if f != owner_fighter:
			f.position = Vector3(100, 0, 100)


func _target(at: Vector3):
	_far_targets()
	return _fighter(1, at)


func _bolt(kind: String):
	var bolt = Bolt.new()
	bolt.kind = kind
	bolt.owner_fighter = owner_fighter
	bolt.damage = 20.0
	bolt.direction = Vector3.FORWARD
	bolt.position = owner_fighter.position
	bolt.set_physics_process(false)
	world.add_child(bolt)
	return bolt


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames < 2:
		return false
	var target = _target(Vector3(0, 0, -1.0))
	var before: float = target.hp
	var bolt = _bolt("saeta")
	bolt._physics_process(0.1)
	_check(target.hp < before, "la saeta no golpea")
	_check(target.stun_time == 0.5, "la saeta no aturde")
	bolt.queue_free()

	var near = _target(Vector3(0, 0, -1.4))
	var second = _fighter(1, Vector3(0, 0, -3.0))
	var hp_near: float = near.hp
	var hp_second: float = second.hp
	bolt = _bolt("brasa")
	bolt._physics_process(0.1)
	_check(near.hp < hp_near and second.hp < hp_second, "la brasa no alcanza a dos cercanos")
	_check(near.burn_t >= 3.0 and second.burn_t >= 3.0, "la brasa no quema a ambos")
	bolt.queue_free()

	var first_spear = _target(Vector3(0, 0, -1.0))
	var second_spear = _fighter(1, Vector3(0, 0, -2.5))
	var spear_hp_1: float = first_spear.hp
	var spear_hp_2: float = second_spear.hp
	bolt = _bolt("jabalina")
	bolt._physics_process(0.1)
	_check(first_spear.hp < spear_hp_1 and second_spear.hp < spear_hp_2, "la jabalina no atraviesa a dos")
	bolt.queue_free()

	target = _target(Vector3(0, 0, -1.0))
	target.sturdy = false
	bolt = _bolt("red")
	bolt._physics_process(0.1)
	_check(target.slow_t >= 3.0 and target.state != "aturdido", "la red frena o aturde")
	bolt.queue_free()

	target = _target(Vector3(0, 0, -1.0))
	bolt = _bolt("roca")
	bolt._physics_process(0.1)
	_check(target.hp < target.max_hp and target.stun_time == 0.8, "la roca no daña y aturde")
	bolt.queue_free()

	target = _target(Vector3(0, 0, 0.5))
	target.team = 0
	target.position = Vector3(0, 0, 0.5)
	var puddle = Patch.new()
	puddle.world = world
	puddle.team = 1
	puddle.effect = "veneno"
	puddle.dps = 8.0
	puddle.position = Vector3.ZERO
	world.add_child(puddle)
	puddle._physics_process(0.5)
	puddle._physics_process(0.5)
	_check(target.poison_stacks == 1 and target.poison_dps == 8.0, "el charco acumula veneno")
	puddle.queue_free()
	print("efectos: %d errores" % errors)
	quit(1 if errors else 0)
	return false
