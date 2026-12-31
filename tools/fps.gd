## Mide los fotogramas por segundo en la entrada y en la sala del jefe (abre una ventana).
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Fortress = preload("res://src/world/fortress.gd")

var run
var frames := 0
var mark := 0
var results: Array = []


func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	run = Run.new()
	root.add_child(run)


func _process(_delta: float) -> bool:
	if not run.ready_done:
		return false
	frames += 1
	var p = run.player
	p.max_hp = 100000.0
	p.hp = 100000.0
	if frames == 60 or frames == 460:
		mark = Time.get_ticks_usec()
	if frames == 360 or frames == 760:
		results.append(300.0 / ((Time.get_ticks_usec() - mark) / 1000000.0))
		results.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if frames == 370:
		p.global_position = Fortress.center(run.map["boss"]) + Vector3(0, 0, 5)
	if frames > 760:
		print("entrada: %.0f fps (%d dibujos) · jefe: %.0f fps (%d dibujos) a %s" % [results[0], results[1], results[2], results[3], DisplayServer.window_get_size()])
		quit()
	return false
