## La red con un asalto de verdad: las fotos se comprimen y vuelven, y lo raro se rechaza.
extends SceneTree

const Check = preload("res://src/net/check.gd")
const Codec = preload("res://src/net/codec.gd")
const Run = preload("res://src/world/run.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Hero = preload("res://src/core/hero.gd")

var run
var frames := 0
var errors := 0


func _initialize() -> void:
	run = Run.new()
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


## La foto de ahora mismo tiene que pasar entera por el compresor.
func _photo(when: String) -> void:
	var state: Dictionary = run.snapshot()
	var bytes := Codec.encode(state)
	_check(not bytes.is_empty(), "no se puede comprimir la foto " + when)
	var back := Codec.decode(bytes)
	_check(back.get("f", {}).size() == state["f"].size() and back.get("j", {}).size() == state["j"].size(),
		"la foto %s llega incompleta" % when)
	for p in run.players:
		_check(state["f"].has(p.net_id), "falta un jugador en la foto " + when)
	for f in run.fighters:  # los dormidos y lejanos no viajan
		if state["f"].has(f.net_id) and not Check.fighter(state["f"][f.net_id], not f in run.players):
			_check(false, "rechaza un estado correcto de %s %s" % [f.net_id, when])
			return


func _physics_process(_delta: float) -> bool:
	frames += 1
	var p = run.player
	if frames == 3:
		p.brain = func(_p): pass
		p.max_hp = 1000000.0
		p.hp = 1000000.0
		_photo("al empezar")
		p.global_position = Fortress.center(run.map["path"][1]) + Vector3(0, 0, 4)
	elif frames == 400:
		_photo("en plena pelea")
		# Lo que pasa tras muchos minutos, y con un comandante enorme.
		for f in run.fighters:
			f.state_t += 2000.0
			f.flash_t -= 2000.0
			f.react_t -= 2000.0
		run.boss.max_hp = 40000.0
		run.boss.hp = 39000.0
		_photo("tras media hora")
		var back := Codec.decode(Codec.encode(run.snapshot()))
		_check(absf(back["f"][run.boss.net_id][8] - 39000.0) < 1.0, "la vida del comandante se deforma")
		_rest()
	return false


func _rest() -> void:
	_check(Check.world({"semilla": "X", "cronica": {}, "enemigos": [], "jugadores": []}).is_empty(), "acepta un mundo incompleto")
	var good: Dictionary = run._world()
	good["jugadores"].append({"slot": 1, "heroe": Hero.defaults(), "perfil": {}})
	good["yo"] = 1
	_check(not Check.world(good).is_empty(), "rechaza un mundo correcto")
	for event in [["saber", ["jefe", "{}"]], ["zona", [Vector3.ZERO, 2.0, 0.8, true, ""]], ["abrir", ["cofre_1"]],
			["fin", [true, "resumen ".repeat(400), {"p0": 12}, {"p0": {"bajas": 3, "ceniza": 12}}]],
			["saeta", [Vector3.ZERO, Vector3.FORWARD, true, "flecha"]],
			["rayo", [Vector3.ZERO, Vector3.FORWARD, Color.RED]],
			["charco", [Vector3.ZERO, 2.0, 4.0, "veneno", 1]],
			["rejas_reto", [Vector2i(3, 4), true]]]:
		_check(Check.event(event[0], event[1]), "no se manda el aviso " + event[0])
	for bad in [["sonido", []], ["saeta", [1, 2]], ["marca", ["x", Vector3.ZERO, 0.0]], ["aparece", [{}]], ["nada", []],
			["saber", ["otro", "{}"]], ["zona", [Vector3.ZERO, 900.0, 0.8, true, ""]],
			["saeta", [Vector3.ZERO, Vector3.FORWARD, true, "no-es-un-proyectil"]],
			["charco", [Vector3.ZERO, 2.0, 4.0, "veneno", 2]],
			["fin", [true, "fin", {}, {"p0": {"contador": INF}}]]]:
		_check(not Check.event(bad[0], bad[1]), "acepta un aviso raro: " + bad[0])
		run.on_event(bad[0], bad[1])
	run.apply_snapshot({"f": {"p0": [1, 2]}, "j": [[1]], "t": 0.0})
	run.apply_snapshot({})
	print("red: %d errores" % errors)
	quit(1 if errors else 0)
