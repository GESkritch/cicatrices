## Cuida los fotogramas: si el equipo no llega a 60, baja detalles de a poco hasta que llegue.
extends Node

const STEPS := 4

static var level := 0  # lo aprendido vale para los siguientes asaltos

var sun: DirectionalLight3D
var _slow := 0.0
var _wait := 4.0  # al entrar hay tirones de carga que no cuentan


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	if get_tree().paused or not get_window().has_focus():
		_wait = maxf(_wait, 1.5)
		return
	_wait -= delta
	if _wait > 0.0 or level >= STEPS:
		return
	var screen := DisplayServer.screen_get_refresh_rate()
	var goal := minf(60.0, screen) if screen > 0.0 else 60.0
	if Engine.max_fps > 0:
		goal = minf(goal, Engine.max_fps)
	_slow = _slow + delta if Engine.get_frames_per_second() < goal - 2.0 else 0.0
	if _slow > 2.0:
		level += 1
		_slow = 0.0
		_wait = 2.0
		_apply()


## Cada paso quita lo que más cuesta y menos se nota de lo que queda.
func _apply() -> void:
	var view := get_viewport()
	if level >= 1:
		view.msaa_3d = Viewport.MSAA_DISABLED
	view.scaling_3d_scale = 0.7 if level >= 4 else (0.85 if level >= 3 else 1.0)
	if level >= 2 and sun:  # las sombras cuestan más que la nitidez
		sun.shadow_enabled = false
