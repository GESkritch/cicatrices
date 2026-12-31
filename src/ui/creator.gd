## Pantalla "Mi personaje": opciones con flechas y vista previa que se gira con el ratón.
extends Control

const Hero = preload("res://src/core/hero.gd")

signal changed(hero: Dictionary)
signal done

var hero: Dictionary
var rng := RandomNumberGenerator.new()
var values := {}  # clave -> Label


func _ready() -> void:
	rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.position = Vector2(50, 18)
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	var title := Label.new()
	title.text = "Mi personaje"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	box.add_child(title)
	var name_field := LineEdit.new()
	name_field.text = hero["nombre"]
	name_field.placeholder_text = "Nombre"
	name_field.max_length = 18
	name_field.text_changed.connect(func(text):
		hero["nombre"] = text
		changed.emit(hero))
	box.add_child(name_field)
	for option in Hero.OPTIONS:
		var row := HBoxContainer.new()
		var caption := Label.new()
		caption.text = option[1]
		caption.custom_minimum_size = Vector2(180, 0)
		row.add_child(caption)
		row.add_child(_button("<", _step.bind(option, -1), 40))
		var value := Label.new()
		value.custom_minimum_size = Vector2(170, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		values[option[0]] = value
		row.add_child(value)
		row.add_child(_button(">", _step.bind(option, 1), 40))
		box.add_child(row)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.add_child(_button("Al azar", func():
		var name: String = hero["nombre"]
		hero = Hero.random(rng)
		hero["nombre"] = name
		_refresh(), 140))
	buttons.add_child(_button("Guardar y volver", func(): done.emit(), 260))
	box.add_child(buttons)
	var hint := Label.new()
	hint.text = "Arrastra con el ratón para girar tu personaje."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.6, 0.56, 0.5))
	box.add_child(hint)
	_refresh()


func _button(text: String, action: Callable, width: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 28)
	b.pressed.connect(action, CONNECT_DEFERRED)
	return b


func _step(option: Array, direction: int) -> void:
	var list: Array = option[2]
	hero[option[0]] = list[posmod(list.find(hero[option[0]]) + direction, list.size())]
	_refresh()


func _refresh() -> void:
	for key in values:
		values[key].text = Hero.label(hero[key])
	changed.emit(hero)
