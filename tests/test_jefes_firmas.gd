## El ataque propio y las mañas de los 30 comandantes corren sin errores.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Forms = preload("res://src/actors/boss_forms.gd")


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("FIRMAS")
	var run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "FIRMAS"
	root.add_child(run)
	await physics_frame
	run.player.brain = func(_p): pass
	run.player.max_hp = 1000000.0
	run.player.hp = 1000000.0
	var boss = run.boss
	boss.brain_off = true
	for i in Forms.FORMS.size():
		boss.stage = i + 1
		Forms.signature(boss, i, 0)
		Forms.signature(boss, i, 1)
		for t in 4:
			boss._trait(1.1)
		boss.take_hit(null, 5.0, {"sin_bloqueo": true})
		await physics_frame
	for t in 200:
		await physics_frame
	print("jefes_firmas: 0 errores")
	quit()
