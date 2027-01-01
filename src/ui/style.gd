## Aspecto común de los menús y piezas de adorno. Solo dibuja.
extends RefCounted

const BONE := Color(0.86, 0.8, 0.68)
const GOLD := Color(0.83, 0.64, 0.3)
const DIM := Color(0.56, 0.52, 0.47)


static func serif() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Cambria", "Constantia", "serif"])
	return font


static func _box(bg: Color, edge: Color, left: int, margin := 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.border_width_left = left
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	box.set_corner_radius_all(6)
	return box


static func theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", _box(Color(0.07, 0.06, 0.06, 0.55), Color(0.83, 0.64, 0.3, 0.25), 2))
	t.set_stylebox("hover", "Button", _box(Color(0.2, 0.13, 0.08, 0.92), GOLD, 5, 20))
	t.set_stylebox("pressed", "Button", _box(Color(0.3, 0.1, 0.06, 0.95), GOLD, 5, 20))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.66))
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_font_size("font_size", "Button", 17)
	t.set_stylebox("normal", "LineEdit", _box(Color(0.03, 0.03, 0.035, 0.75), Color(0.83, 0.64, 0.3, 0.25), 2))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), GOLD, 2))
	t.set_color("font_color", "LineEdit", BONE)
	t.set_color("font_placeholder_color", "LineEdit", DIM)
	var track := _box(Color(0.03, 0.03, 0.035, 0.85), GOLD, 0, 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var filled := track.duplicate()
	filled.bg_color = Color(GOLD, 0.85)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_color("font_color", "Label", BONE)
	t.set_color("default_color", "RichTextLabel", Color(0.82, 0.79, 0.73))
	return t


static func label(text: String, size: int, color: Color, fancy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_y", 3)
	if fancy:
		l.add_theme_font_override("font", serif())
	return l


## Los botones crecen un poco al pasar el ratón.
static func lively(button: Control, grow := 1.035) -> void:
	var move := func(to: float):
		if button.is_inside_tree():
			button.pivot_offset = Vector2(0.0 if grow < 1.05 else button.size.x / 2.0, button.size.y / 2.0)
			button.create_tween().tween_property(button, "scale", Vector2.ONE * to, 0.09)
	button.mouse_entered.connect(move.bind(grow))
	button.mouse_exited.connect(move.bind(1.0))


## Aparición suave de una pantalla.
static func fade_in(node: CanvasItem, time := 0.22) -> void:
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, time)


## Línea dorada con un rombo en el centro, que se desvanece en las puntas.
class Ornament extends Control:
	func _draw() -> void:
		var mid := size / 2.0
		for side in [-1.0, 1.0]:
			draw_polyline_colors(PackedVector2Array([mid + Vector2(side * 12, 0), mid + Vector2(side * size.x / 2.0, 0)]),
				PackedColorArray([GOLD, Color(GOLD, 0.0)]), 1.5, true)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -6), mid + Vector2(7, 0), mid + Vector2(0, 6), mid + Vector2(-7, 0)]), GOLD)


static func ornament(width: float) -> Control:
	var line := Ornament.new()
	line.custom_minimum_size = Vector2(width, 18)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return line


## Sombra que oscurece el lado izquierdo para que se lea el menú.
static func shade() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.65])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0.92), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
