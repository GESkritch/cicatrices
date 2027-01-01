## Con amigos: el caído sigue al compañero, le señala un enemigo y ese recibe más daño.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")


class FakeNet extends RefCounted:
	var sent: Array = []

	func send_event(name: String, _args: Array) -> void:
		sent.append(name)

	func send_world(_world: Dictionary) -> void:
		pass


var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("CAIDO")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "CAIDO"
	run.guests = [{"slot": 1, "hero": {}, "perfil": {}}]
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var fake := FakeNet.new()
	var me = run.player
	var friend = run.players[1]
	var foe = run.fighters.filter(func(f): return not f in run.players and f.kind() != "sello")[0]
	run.net = fake
	foe.global_position = me.global_position + Vector3(0, 0, -5)
	friend.remote = true
	friend.hp = 0.0
	friend.state = "muerto"
	_check(run.watched_by(friend) == me, "la cámara del caído no sigue al compañero")
	friend.remote_input = {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": 0.0, "hold": true}
	run._downed_mark(friend, 0.016)
	_check(foe.marked_t > 0.0 and "senalado" in fake.sent, "no señaló al enemigo")
	foe.data["debilidad"] = ""
	foe.data["fortaleza"] = ""
	var marked: float = foe.incoming_mult(me, "espada")
	foe.marked_t = 0.0
	_check(marked > foe.incoming_mult(me, "espada"), "señalado no recibe más daño")
	run.impact(friend, 1)
	_check("impacto" in fake.sent, "no avisa el golpe al invitado")
	run.impact(me, 2)
	run.net = null
	print("caido: %d errores" % errors)
	quit(1 if errors else 0)
	return true
