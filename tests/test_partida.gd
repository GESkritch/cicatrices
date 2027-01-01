## Etapas 4 y 5: partidas completas jugadas por un robot (victoria, derrota, guardar y continuar).
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Fortress = preload("res://src/world/fortress.gd")

var chronicle := Chronicle.new()
var run
var phase := "ganar"
var frames := 0
var errors := 0
var result := []
var boss_attacks := 0
var old_commander := ""


func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FALLA: ", what)


func _initialize() -> void:
	chronicle.path = "user://prueba_partida.json"
	chronicle.new_world("PARTIDA")
	_start(false)


func _start(resume: bool) -> void:
	run = Run.new()
	run.chronicle = chronicle
	run.resume = resume
	run.seed_text = "COMBATE"
	run.ended.connect(func(won, text): result = [won, text])
	root.add_child(run)
	frames = 0
	result = []


func _bot(p) -> void:
	var best = null
	var d := 999.0
	for f in run.fighters:
		if f != p and f.is_alive() and f.home == run.room and p.global_position.distance_to(f.global_position) < d:
			best = f
			d = p.global_position.distance_to(f.global_position)
	if best:
		p.target = best
		if d > float(p.weapon["alcance"]) - 0.4:
			p.wish = (best.global_position - p.global_position).normalized()
		else:
			p.try_attack()


## Salta a la siguiente sala con enemigos.
func _next_room() -> void:
	for f in run.fighters:
		if f != run.player and f.is_alive() and f != run.boss:
			if f.home == run.room:
				return
			run.player.global_position = Fortress.center(f.home) + Vector3(0, 0, 5)
			return
	if run.boss and run.boss.is_alive() and run.room != run.map["boss"]:
		run.player.global_position = Fortress.center(run.map["boss"]) + Vector3(0, 0, 5)


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames == 2 and phase != "continuar":
		if phase != "morir":
			run.player.brain = _bot
			run.player.damage_mult = 3.0
			run.player.max_hp = 100000.0
			run.player.hp = 100000.0
		else:
			run.player.brain = func(_p): pass
			run.player.global_position = Fortress.center(run.map["boss"]) + Vector3(0, 0, 2)
	if phase == "ganar":
		if frames % 30 == 0 and run.won and run.portal:
			run.player.global_position = run.portal.position
			run.use(run.player)
		elif frames % 30 == 0 and not run.over and not run.won:
			_next_room()
		if run.boss and is_instance_valid(run.boss) and run.boss.state == "especial":
			boss_attacks += 1
		if not result.is_empty() or frames > 30000:
			print("victoria en ", frames, " pasos; jefe usó ataques durante ", boss_attacks, " pasos")
			check(not result.is_empty() and result[0], "no se logró la victoria")
			check(chronicle.data["victorias"] == 1 and chronicle.data["asalto"] == null, "victoria no guardada")
			check(boss_attacks > 0, "el jefe no usó ataques propios")
			run.free()
			phase = "guardar"
			_start(false)
	elif phase == "guardar":
		if frames == 20:
			run.player.global_position = Fortress.center(run.map["path"][2])
		if frames == 30:
			run.player.hp = 77.0
			run.boss.hp = 33.0
			run.boss.tactics["huye"] = 0.9
			check(not run.boss._wants_to_flee(), "el comandante no debe huir")
			run.store()
			run.free()
			chronicle.load_file()
			phase = "continuar"
			_start(true)
	elif phase == "continuar":
		if frames == 5:
			check(absf(run.player.hp - 77.0) < 0.5, "no recuperó la vida al continuar: %s de %s" % [run.player.hp, run.player.max_hp])
			check(run.room == run.map["path"][2], "no volvió a la sala guardada")
			check(absf(run.boss.hp - 33.0) < 0.5, "el jefe se curó al continuar: %s" % run.boss.hp)
			run.free()
			old_commander = chronicle.data["fortaleza"]["nombre"]
			phase = "morir"
			_start(false)
	elif phase == "morir":
		if not result.is_empty() or frames > 9000:
			print("derrota en ", frames, " pasos: ", "" if result.is_empty() else result[1])
			check(not result.is_empty() and not result[0], "el enemigo no logró matar")
			check(chronicle.data["muertes"] == 1 and chronicle.commander()["victorias"] >= 1, "no ascendió")
			check(chronicle.data["fortaleza"]["nombre"] != old_commander, "la fortaleza no cambió")
			run.free()
			DirAccess.remove_absolute(chronicle.path)
			print("partida: ", errors, " errores")
			quit(1 if errors else 0)
	return false
