## Salas ocultas: runas repartidas, pared sellada hasta romperlas y buen premio.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const MapGen = preload("res://src/core/map_gen.gd")

var errors := 0
var run
var frames := 0


func _initialize() -> void:
	var seed_text := ""
	for i in 200:
		if MapGen.generate("S%d" % i, 1).has("secret"):
			seed_text = "S%d" % i
			break
	var chronicle := Chronicle.new()
	chronicle.path = "user://prueba_secretos.json"
	chronicle.new_world(seed_text)
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = seed_text
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var p = run.player
	var seals: Array = run.things.list.keys().filter(func(id): return run.things.list[id]["tipo"] == "runa")
	_check(seals.size() == 2, "deberían ser 2 runas y hay %d" % seals.size())
	var cells: Array = seals.map(func(id): return run.things.list[id]["cell"])
	_check(cells.size() < 2 or cells[0] != cells[1], "dos runas en la misma sala")
	p.global_position = run.fortress.plug.position
	var face: Vector3 = p.forward()
	p.global_position -= face * 1.5
	for i in 4:
		run._hit_secret(p)
	_check(run.fortress.plug != null, "la pared sellada cedió sin romper las runas")
	for id in seals:
		_check(run.things.nearest(run.things.list[id]["pos"]) != id, "la runa no debe usarse con la tecla")
		run._break_jar(id)
	_check(run.things.seals_left() == 0, "siguen runas enteras")
	for i in 3:
		run._hit_secret(p)
	_check(run.fortress.plug == null, "la pared no cede con las runas rotas")
	var offers: int = p.premium + p.pending
	p.hp = 1.0
	run._secret_reward("cofre_secreto")
	_check(p.hp == p.max_hp and p.premium + p.pending > offers and int(p.stats.get("secretos", 0)) == 1, "premio incompleto")
	print("secretos: %d errores" % errors)
	quit(1 if errors else 0)
	return true
