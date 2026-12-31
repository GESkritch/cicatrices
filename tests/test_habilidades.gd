## Las cuatro habilidades: gastan Furia, hacen su efecto y el remate mata.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Abilities = preload("res://src/actors/abilities.gd")

var run
var foe
var frames := 0
var errors := 0
var hp_before := 0.0
var far := 0.0


func _initialize() -> void:
	run = Run.new()
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _place(distance: float) -> void:
	var p = run.player
	p.state = "libre"
	p.abilities.fury = 100.0
	p.abilities.cooldowns = {}
	foe.global_position = p.global_position + Vector3(0, 0, -distance)
	foe.hp = foe.max_hp
	foe.state = "libre"
	p.rotation.y = 0.0
	hp_before = foe.hp


func _physics_process(_delta: float) -> bool:
	frames += 1
	var p = run.player
	if frames == 2:
		p.brain = func(_u): pass
		p.max_hp = 100000.0
		p.hp = 100000.0
		for f in run.fighters.duplicate():
			if f != p and f != run.boss:
				if not foe:
					foe = f
				else:
					run._remove(f)
		foe.brain_off = true
		_check(not p.use_ability("saeta"), "sin Furia no debe poder usarse")
		_place(2.5)
		_check(p.use_ability("onda"), "no usa Rompefilas")
		_check(p.abilities.fury < 100.0, "Rompefilas no gasta Furia")
	elif frames == 60:
		_check(foe.hp < hp_before, "Rompefilas no hace daño")
		_place(8.0)
		far = 8.0
		_check(p.use_ability("embate"), "no usa la Carga")
	elif frames == 120:
		_check(p.global_position.distance_to(foe.global_position) < 4.0, "la Carga no acerca")
		_check(foe.hp < hp_before, "la Carga no hace daño")
		_place(7.0)
		_check(p.use_ability("saeta"), "no usa la Saeta")
	elif frames == 200:
		_check(foe.hp < hp_before, "la Saeta no hace daño")
		_place(2.0)
		_check(not p.use_ability("remate"), "no debe rematar a un enemigo sano")
		foe.hp = foe.max_hp * 0.2
		_check(p.use_ability("remate"), "no usa el Remate")
	elif frames == 280:
		_check(not is_instance_valid(foe) or not foe.is_alive(), "el Remate no mata")
		# Rematar al comandante corta su ataque especial.
		var boss = run.boss
		boss.brain_off = true
		foe = boss
		_place(2.0)
		boss.hp = boss.max_hp * 0.3
		boss._begin("salto")
		_check(p.use_ability("remate"), "no remata al comandante")
		_check(boss.special == "" and boss.mark == null, "el Remate no corta el ataque especial")
	elif frames == 360:
		_check(run.boss.is_alive() and run.boss.hp < run.boss.max_hp * 0.3, "el comandante debe perder vida sin morir")
		print("habilidades: %d errores" % errors)
		quit(1 if errors else 0)
	return false
