## Versión 2.2: ballestero, lluvia del comandante, mejoras de combate, altar y brasa.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Boons = preload("res://src/core/boons.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Fortress = preload("res://src/world/fortress.gd")

var chronicle := Chronicle.new()
var run
var frames := 0
var errors := 0
var archer
var hp_before := 0.0


func _initialize() -> void:
	chronicle.path = "user://prueba_novedades.json"
	chronicle.new_world("NOVEDADES")
	_start()


func _start() -> void:
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "NOVEDADES"
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _quiet() -> void:
	for f in run.fighters:
		if f != run.player:
			f.brain_off = true


## Un soldado que dispara, puesto delante del jugador en la sala de entrada.
func _make_archer() -> void:
	var data := {}
	for i in 200:
		data = EnemyGen.make("NOVEDADES", "tirador%d" % i)
		if data["cuerpo"] != "mole":
			break
	data["tipo"] = "ballestero"
	archer = run._spawn(data, run.map["start"], Vector3(0, 0, -4))
	archer.awake = true
	_check(archer.kind() == "ballestero", "no se creó un ballestero")


func _physics_process(_delta: float) -> bool:
	frames += 1
	var p = run.player
	if frames == 3:
		p.brain = func(_u): pass
		_quiet()
		_make_archer()
		p.global_position = archer.global_position + Vector3(0, 0, 7)
		hp_before = p.hp
	elif frames == 240:
		_check(p.hp < hp_before, "la saeta del ballestero no hiere")
		archer.brain_off = true
		archer.state = "libre"
	elif frames == 300:
		# Mejoras de combate.
		for id in ["trueno", "estallido", "danza", "fenix"]:
			Boons.apply(p, id)
		archer.global_position = p.global_position + Vector3(0, 0, -2)
		archer.max_hp = 500.0
		archer.hp = 500.0
		run._on_hit(p, archer, "desvio", 0.0)
		_check(archer.hp == 500.0, "la onda del desvío no debe tocar a quien fue desviado")
		run._on_hit(archer, p, "desvio", 0.0)
		p.equip("martillo")
		p.state = "ataque"
		p.combo_step = 0
		p.swing_id += 1
		var other = run.fighters.filter(func(f): return f != p and f != archer and f != run.boss)[0]
		other.global_position = archer.global_position + Vector3(1.5, 0, 0)
		var before: float = other.hp
		run._on_hit(p, archer, "golpe", 40.0)
		_check(other.hp < before, "el golpe final no estalla")
		p.state = "libre"
		p.equip("espada")
		p.state = "esquiva"
		p.state_t = 0.0
		archer.global_position = p.global_position + Vector3(1.0, 0, 0)
		before = archer.hp
		p._dodge_blade()
		p._dodge_blade()
		_check(absf(before - archer.hp - 16.0 * p.damage_mult) < 0.1, "Paso cortante debe herir una sola vez")
		p.state = "libre"
		p.hp = 5.0
		p.take_hit(archer, 100.0, {"sin_bloqueo": true})
		_check(p.is_alive() and p.hp > 10.0 and p.rebirth == 0, "Última brasa no salva")
	elif frames == 400:
		# Altar.
		p.state = "libre"
		p.offer = []
		p.pending = 0
		p.global_position = run.altar.position
		var top: float = p.max_hp
		p.act("usar")
		_check(p.max_hp == top - 25.0 and p.offer.size() == 3, "el altar no cobra o no ofrece")
		p.act("usar")
		_check(p.max_hp == top - 25.0, "el altar se usa dos veces")
		# Pulsación adelantada: esquivar mientras está aturdido.
		p.stun(0.1)
		p.act("esquivar", Vector3.RIGHT)
		p.st = 100.0
	elif frames == 409:
		_check(p.state == "esquiva", "se pierde la pulsación adelantada: " + p.state)
	elif frames == 460:
		# Lluvia del comandante: alcanza a quien se queda quieto.
		var boss = run.boss
		p.global_position = boss.global_position + Vector3(0, 0, 5)
		p.hp = p.max_hp
		hp_before = p.hp
		boss.brain_off = false
		boss.awake = true
		boss._begin("lluvia")
		_check(boss.mark != null and boss.mark.get_child_count() == 4, "la lluvia no marca el suelo")
		boss.special_cd = 99.0
	elif frames == 600:
		_check(p.hp < hp_before, "la lluvia no hiere")
		_check(run.boss.special == "", "la lluvia no termina")
		# Morir deja la brasa; en el siguiente asalto se recupera.
		p.rebirth = 0
		p.die(null)
		_check(chronicle.data.has("brasa_caida"), "al morir no queda la brasa")
		run.free()
		chronicle.load_file()
		_check(chronicle.data.has("brasa_caida"), "la brasa no se guarda")
		_start()
	elif frames == 605:
		p.brain = func(_u): pass
		_quiet()
		_check(run.ember != null, "la brasa no aparece")
		p.global_position = run.ember.position
	elif frames == 612:
		_check(run.ember == null and not chronicle.data.has("brasa_caida") and p.offer.size() == 3, "la brasa no se recupera")
		run.free()
		DirAccess.remove_absolute(chronicle.path)
		print("novedades: %d errores" % errors)
		quit(1 if errors else 0)
	return false
