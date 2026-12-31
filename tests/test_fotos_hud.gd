## Captura de las mejoras, las pistas y el aviso de poca vida. Sin "-- foto" no hace nada.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Settings = preload("res://src/core/settings.gd")

var run
var frames := 0


func _initialize() -> void:
	if not "foto" in OS.get_cmdline_user_args():
		print("omitido (sin ventana)")
		quit(0)
		return
	Settings.loaded = true  # no tocar los ajustes reales más que las pistas
	run = Run.new()
	root.add_child(run)


func _physics_process(_delta: float) -> bool:
	if not run or not run.ready_done:
		return false
	frames += 1
	if frames == 20:
		var p = run.player
		p.brain = func(_u): pass
		p.offer = ["filo", "reflejos", "alforja"]
		p.hp = p.max_hp * 0.18
		run.hud.hint("Poca vida: pulsa H para beber un frasco.")
	if frames == 40:
		root.get_texture().get_image().save_png("res://capturas/mejoras.png")
		quit(0)
	return false
