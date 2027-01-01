## Pantalla "Mi personaje": opciones por pestañas y vista previa que se gira con el ratón.
extends Control

const Hero = preload("res://src/core/hero.gd")
const Luxury = preload("res://src/core/luxury.gd")
const Levels = preload("res://src/core/levels.gd")
const CATEGORIES := ["Estilos", "Cara", "Pelo", "Ropa", "Extras", "Trofeos"]

signal changed(hero: Dictionary)
signal done

var hero: Dictionary
var profile  # para los trofeos que ya son tuyos
var campaign := 1
var trophy_list: VBoxContainer
var rng := RandomNumberGenerator.new()
var values := {}  # clave -> Label


func _ready() -> void:
	rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.position = Vector2(28, 16)
	panel.size = Vector2(450, 688)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Mi personaje"
	title.add_theme_font_size_override("font_size", 32)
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

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	var pages := {}
	for category in CATEGORIES:
		var scroll := ScrollContainer.new()
		scroll.name = category
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 5)
		scroll.add_child(page)
		tabs.add_child(scroll)
		pages[category] = page

	var intro := Label.new()
	intro.text = "Elige uno y cámbiale lo que quieras en las otras pestañas."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 14)
	pages["Estilos"].add_child(intro)
	var grid := GridContainer.new()
	grid.columns = 2
	pages["Estilos"].add_child(grid)
	for id in Hero.PRESETS:
		var pick := _button(id, func():
			hero = Hero.preset(id, hero["nombre"])
			_refresh(), 190)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(pick)

	trophy_list = VBoxContainer.new()
	pages["Trofeos"].add_child(trophy_list)
	_trophies()

	for option in Hero.OPTIONS:
		var row := HBoxContainer.new()
		var caption := Label.new()
		caption.text = option[1]
		caption.custom_minimum_size = Vector2(160, 0)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		row.add_child(_button("<", _step.bind(option, -1), 36))
		var value := Label.new()
		value.custom_minimum_size = Vector2(150, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		values[option[0]] = value
		row.add_child(value)
		row.add_child(_button(">", _step.bind(option, 1), 36))
		pages[_category(option[0])].add_child(row)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.add_child(_button("Al azar", func():
		var name: String = hero["nombre"]
		hero = Hero.random(rng)
		hero["nombre"] = name
		_refresh(), 140))
	buttons.add_child(_button("Guardar y volver", func(): done.emit(), 250))
	box.add_child(buttons)
	var hint := Label.new()
	hint.text = "Arrastra con el ratón para girar tu personaje."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.6, 0.56, 0.5))
	box.add_child(hint)
	_refresh()


## Lo que han soltado los jefes (y los lujos comprados): un toque para ponerlo o quitarlo.
func _trophies() -> void:
	for child in trophy_list.get_children():
		child.queue_free()
	if not profile:
		return
	var all: Array = Luxury.trophies()
	var mine: Array = profile.data["lujos"]
	var intro := Label.new()
	var counts: Array = []
	for rank in Luxury.RARITY:
		var of_rank: Array = all.filter(func(id): return Luxury.rarity(id) == rank)
		counts.append("%s: %d de %d" % [Luxury.RARITY[rank][0], of_rank.filter(func(id): return id in mine).size(), of_rank.size()])
	intro.text = "%s\nNormales: los sueltan los enemigos comunes. Épicos: capitanes, élites y lugartenientes. Legendarios: comandantes.\n\nEl comandante del nivel %d suelta: %s." % [
		"  ·  ".join(counts), campaign, Luxury.ITEMS[Luxury.boss_drop(campaign)][1]]
	var next_sub := campaign if Levels.has_sub(campaign) else campaign + 3 - campaign % 3
	next_sub = maxi(next_sub, 3)
	if Luxury.sub_drop(next_sub) != "":
		intro.text += "\nEl lugarteniente del nivel %d suelta: %s." % [next_sub, Luxury.ITEMS[Luxury.sub_drop(next_sub)][1]]
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 14)
	trophy_list.add_child(intro)
	for slot in Luxury.SLOTS:
		var owned: Array = Luxury.ITEMS.keys().filter(func(id): return Luxury.ITEMS[id][0] == slot and id in mine)
		if owned.is_empty():
			continue
		var head := Label.new()
		head.text = Luxury.SLOTS[slot]
		head.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
		trophy_list.add_child(head)
		for id in owned:
			var on: bool = profile.data["puesto"].get(slot, "") == id
			var pick := _button(("✔ " if on else "") + Luxury.ITEMS[id][1], func():
				profile.wear(id)
				_trophies()
				changed.emit(hero), 380)
			var rank := Luxury.rarity(id)
			if rank != "":
				pick.add_theme_color_override("font_color", Luxury.RARITY[rank][1])
			trophy_list.add_child(pick)


func _category(key: String) -> String:
	if key in ["cabeza", "marca", "ojos"]:
		return "Cara"
	if key in ["pelo", "color_pelo", "barba", "casco"]:
		return "Pelo"
	if key in ["torso", "brazos", "piernas", "hombreras", "guantes", "fajin", "emblema", "capa",
			"color_armadura", "color_capa", "color_botas", "color_detalles", "talla", "altura", "anchura"]:
		return "Ropa"
	return "Extras"


func _button(text: String, action: Callable, width: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 28)
	b.pressed.connect(action, CONNECT_DEFERRED)
	return b


func _step(option: Array, direction: int) -> void:
	var list: Array = option[2]
	hero[option[0]] = list[posmod(list.find(hero[option[0]]) + direction, list.size())]
	# El yelmo tapa el pelo y el tocado: al elegirlos se quita para que se vea el cambio.
	var covered: bool = option[0] == "tocado" and hero["casco"] != "ninguno"
	covered = covered or (option[0] in ["pelo", "color_pelo"] and hero["casco"] == "yelmo")
	if covered:
		hero["casco"] = "ninguno"
	# Elegir el color de algo que no llevas lo pone, para que se vea.
	if option[0] == "color_capa" and hero["capa"] == "ninguna":
		hero["capa"] = "caballero"
	if option[0] == "color_escudo" and hero["escudo"] == "ninguno":
		hero["escudo"] = "redondo"
	_refresh()


func _refresh() -> void:
	for key in values:
		values[key].text = "Natural" if key == "pelo" and hero[key] == "ninguno" else Hero.label(hero[key])
	changed.emit(hero)
