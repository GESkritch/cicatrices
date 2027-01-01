## Mejoras: se ofrecen al limpiar salas, se eligen, surten efecto y sobreviven al guardado.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Boons = preload("res://src/core/boons.gd")
const Chronicle = preload("res://src/core/chronicle.gd")

var chronicle := Chronicle.new()
var run
var frames := 0
var errors := 0


func _initialize() -> void:
	chronicle.path = "user://prueba_mejoras.json"
	chronicle.new_world("MEJORAS")
	_start(false)


func _start(resume: bool) -> void:
	run = Run.new()
	run.chronicle = chronicle
	run.resume = resume
	run.seed_text = "MEJORAS"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames == 3:
		var p = run.player
		p.brain = func(_u): pass
		_check(p.offer.is_empty(), "no debe haber mejora al empezar")
		var cell: Vector2i
		for f in run.fighters:  # una sala cuyo premio anunciado sea una mejora
			if f != p and f != run.boss and run.prizes.rooms.get(f.home) == "mejora":
				cell = f.home
				break
		for f in run.fighters.duplicate():
			if f != p and f.home == cell:
				f.take_hit(p, 100000.0, {"sin_bloqueo": true})
		_check(p.offer.size() == 3, "limpiar una sala no ofrece 3 mejoras")
		var chosen: String = p.offer[0]
		p.act("mejora", 7)
		p.act("mejora", 0)
		_check(p.boons == [Boons.base(chosen)] and p.offer.is_empty(), "no se aplica la mejora elegida")
		for id in Boons.DATA:
			Boons.apply(p, id)
		_check(p.parry_window > 0.2 and p.abilities.max_flasks >= 3 and p.lifesteal >= 3.0, "las mejoras no surten efecto")
		p.hp = 40.0
		p.no_fury = true  # un golpe de habilidad también debe curar
		run._on_hit(p, run.boss, "golpe", 1.0)
		p.no_fury = false
		_check(p.hp > 40.0, "Sed de sangre no cura con habilidades")
		p.hp = 50.0
		run.store()
		run.free()
		chronicle.load_file()
		_start(true)
	elif frames == 8:
		var p = run.player
		_check(p.boons.size() >= 10 and p.abilities.max_flasks >= 3 and p.parry_window > 0.2, "las mejoras no vuelven al continuar")
		_check(absf(p.hp - 50.0) < 0.5, "la vida cambia al continuar: %s" % p.hp)
		run.free()
		DirAccess.remove_absolute(chronicle.path)
		print("mejoras: %d errores" % errors)
		quit(1 if errors else 0)
	return false
