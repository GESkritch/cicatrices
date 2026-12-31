## Capturas para revisar el aspecto (necesita ventana). Sin "-- foto" no hace nada.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Fortress = preload("res://src/world/fortress.gd")

var run
var frames := 0
var shot := 0
var targets: Array = []


func _initialize() -> void:
	if not "foto" in OS.get_cmdline_user_args():
		print("omitido (sin ventana)")
		quit(0)
		return
	run = Run.new()
	run.seed_text = "PRUEBA"
	root.add_child(run)


func _physics_process(_delta: float) -> bool:
	if not run:
		return false
	frames += 1
	if frames == 2:
		targets = [run.map["path"][0], run.map["path"][1], run.map["path"][2], run.map["boss"]]
		run.player.brain = func(_p): pass
		run.player.max_hp = 100000.0
		run.player.hp = 100000.0
	if frames % 60 == 10:
		run.player.global_position = Fortress.center(targets[shot]) + Vector3(0, 0, 5)
	if frames % 60 == 0:
		DirAccess.make_dir_recursive_absolute("res://capturas")
		root.get_texture().get_image().save_png("res://capturas/foto%d.png" % shot)
		shot += 1
		return shot >= targets.size()
	return false
