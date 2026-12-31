## Peleas justas: rodeado de seis lobos se puede salir, y no atacan todos a la vez.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Fortress = preload("res://src/world/fortress.gd")
const Levels = preload("res://src/core/levels.gd")

var errors := 0


func _initialize() -> void:
	call_deferred("_go")


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _go() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = "user://prueba_justo.json"
	chronicle.new_world("JUSTO")
	chronicle.data["nivel"] = 3
	var run = Run.new()
	run.chronicle = chronicle
	run.profile = Profile.new()
	run.profile.path = ""
	run.seed_text = "JUSTO"
	root.add_child(run)
	await physics_frame
	await physics_frame
	for f in run.fighters.duplicate():
		if f != run.player and f != run.boss:
			run._remove(f)
	var p = run.player
	var cell: Vector2i = run.map["start"]
	var center := Fortress.center(cell)
	p.global_position = center
	p.brain = func(_p): pass
	var r := RandomNumberGenerator.new()
	for i in 6:
		var a := TAU * i / 6.0
		var wolf = run._spawn(run._soldier("lobo%d" % i, r, "lobo"), cell, Vector3(cos(a), 0, sin(a)) * 1.6)
		wolf.awake = true
	var most := 0
	var start_hp: float = p.hp
	for i in 180:  # tres segundos sin hacer nada
		await physics_frame
		most = maxi(most, run.fighters.filter(func(f): return f.team != 0 and f.state in ["ataque", "especial"] and f.special != "aullido").size())
	_check(p.is_alive(), "seis lobos matan en menos de 3 s")
	var lost: float = start_hp - p.hp
	var turns: int = 1 + Levels.attackers(3)
	_check(most <= turns, "atacan %d a la vez (turnos %d)" % [most, turns])
	p.hp = p.max_hp
	p.st = p.max_st
	var from: Vector3 = p.global_position
	var escaped := false
	for i in 240:
		if p.state == "libre":
			p.try_dodge(center + Vector3(0, 0, 6) - p.global_position)
		await physics_frame
		if p.global_position.distance_to(from) > 3.5:
			escaped = true
			break
	_check(escaped, "no se puede escapar esquivando")
	DirAccess.remove_absolute("user://prueba_justo.json")
	print("justo: %d errores (daño en 3 s quieto: %d de %d; atacando a la vez: %d)" % [errors, lost, start_hp, most])
	quit(1 if errors else 0)
