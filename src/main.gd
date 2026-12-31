## Etapa 2: elegir semilla y explorar la fortaleza.
extends Node

const Run = preload("res://src/world/run.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")

var run
var ui: CanvasLayer
var field: LineEdit


func _ready() -> void:
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -160
	box.offset_right = 160
	ui.add_child(box)
	var title := Label.new()
	title.text = "Semilla (vacía = al azar)"
	box.add_child(title)
	field = LineEdit.new()
	box.add_child(field)
	var go := Button.new()
	go.text = "Asaltar"
	go.pressed.connect(func(): start(field.text))
	box.add_child(go)


func start(seed_text: String) -> void:
	ui.visible = false
	run = Run.new()
	run.seed_text = seed_text.strip_edges().to_upper() if seed_text.strip_edges() != "" else SeedUtil.random_seed_text()
	add_child(run)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.physical_keycode == KEY_R and run:
			get_tree().reload_current_scene()
