## La Forja: gastas la ceniza en mejoras que duran y eliges qué armas y habilidades llevas.
extends Control

const Style = preload("res://src/ui/style.gd")
const Icons = preload("res://src/ui/icons.gd")
const Profile = preload("res://src/core/profile.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Levels = preload("res://src/core/levels.gd")

signal closed

var profile  # Profile
var tab := "mejoras"
var picked := {"armas": 0, "habilidades": 0}  # ranura donde caerá lo que elijas
var body: VBoxContainer
var ash_label: Label
var info: Label
var tabs := {}
var cards := {}  # id -> Card, para las pruebas
var tiles := {}  # "armas/espada" -> Tile
var slot_tiles := {}  # "armas" -> [Tile]


## Una mejora de la tienda.
class Card extends Button:
	const Icons = preload("res://src/ui/icons.gd")
	const Style = preload("res://src/ui/style.gd")
	var icon_id := ""
	var title := ""
	var text_line := ""
	var rank := 0
	var ranks := 0
	var price := 0
	var affordable := false

	func _draw() -> void:
		var font := get_theme_default_font()
		var maxed := rank >= ranks
		Icons.draw(self, icon_id, Rect2(14, 18, 46, 46), Style.GOLD if maxed or affordable else Style.DIM)
		draw_string(font, Vector2(76, 28), title, HORIZONTAL_ALIGNMENT_LEFT, 280, 19, Style.BONE)
		draw_string(font, Vector2(76, 50), text_line, HORIZONTAL_ALIGNMENT_LEFT, 320, 14, Style.DIM)
		for i in ranks:
			var pip := Rect2(76 + i * 24, 62, 18, 7)
			draw_rect(pip, Style.GOLD if i < rank else Color(0.3, 0.26, 0.22))
		if maxed:
			draw_string(font, Vector2(size.x - 144, 45), "COMPLETA", HORIZONTAL_ALIGNMENT_RIGHT, 128, 16, Style.GOLD)
		else:
			var color := Color(1.0, 0.72, 0.38) if affordable else Color(0.55, 0.42, 0.34)
			draw_string(font, Vector2(size.x - 144, 45), str(price), HORIZONTAL_ALIGNMENT_RIGHT, 108, 22, color)
			Icons.draw(self, "ceniza", Rect2(size.x - 32, 25, 22, 22), color)


## Un arma o una habilidad: en una ranura o en el catálogo.
class Tile extends Button:
	const Icons = preload("res://src/ui/icons.gd")
	const Style = preload("res://src/ui/style.gd")
	var icon_id := ""
	var title := ""
	var badge := ""  # tecla de la ranura
	var locked := 0  # nivel que hace falta (0 = disponible)
	var chosen := false  # ranura señalada
	var equipped := ""  # tecla si ya la llevas puesta

	func _draw() -> void:
		var font := get_theme_default_font()
		var color := Color(0.45, 0.4, 0.36) if locked > 0 else Color(1.0, 0.84, 0.5)
		var art := Rect2(size.x / 2.0 - 22, 14, 44, 44)
		Icons.draw(self, "candado" if locked > 0 else icon_id, art, color)
		var text := "Nivel %d" % locked if locked > 0 else title
		draw_multiline_string(font, Vector2(4, size.y - 24), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 13, 2,
			Style.DIM if locked > 0 else Style.BONE)
		var mark := badge if badge != "" else equipped
		if mark != "":
			var box := Rect2(4, 4, 19, 18)
			draw_rect(box, Color(Style.GOLD, 0.92))
			draw_string(font, Vector2(box.position.x, box.position.y + 14), mark, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, Color(0.1, 0.06, 0.02))
		if chosen:
			draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), Style.GOLD, false, 3.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.012, 0.016, 0.82)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -556
	box.offset_right = 556
	box.offset_top = -346
	box.offset_bottom = 346

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	head.add_child(Style.label("LA FORJA", 46, Style.BONE, true))
	var level := Style.label("Nivel más alto alcanzado: %d" % profile.level(), 17, Style.DIM)
	level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(level)
	ash_label = Style.label("", 30, Color(1.0, 0.72, 0.38), true)
	ash_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(ash_label)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	box.add_child(bar)
	for pair in [["mejoras", "Mejoras permanentes"], ["equipo", "Armas y habilidades"]]:
		var button := _button(pair[1], show_tab.bind(pair[0]))
		button.custom_minimum_size = Vector2(250, 40)
		tabs[pair[0]] = button
		bar.add_child(button)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	info = Style.label("", 16, Color(0.9, 0.86, 0.75))
	info.custom_minimum_size = Vector2(1112, 44)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	box.add_child(foot)
	var back := _button("Volver", func(): closed.emit())
	back.custom_minimum_size = Vector2(200, 40)
	foot.add_child(back)
	var soon := Style.label(_next_unlocks(), 14, Color(0.55, 0.85, 0.62))
	soon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(soon)
	show_tab(tab)
	Style.fade_in(self)


func _next_unlocks() -> String:
	for level in range(profile.level() + 1, Levels.FINAL + 1):
		var news := Levels.news(level)
		if not news.is_empty():
			return "Al llegar al nivel %d: %s." % [level, ", ".join(news)]
	return "Ya has visto todo lo que guarda la fortaleza. Ahora solo se pone más difícil."


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action, CONNECT_DEFERRED)
	Style.lively(button)
	return button


func show_tab(which: String) -> void:
	tab = which
	for id in tabs:
		tabs[id].modulate = Color.WHITE if id == tab else Color(0.65, 0.62, 0.6)
	for child in body.get_children():
		child.free()
	cards = {}
	tiles = {}
	slot_tiles = {}
	ash_label.text = "%d de ceniza" % profile.ash()
	if tab == "mejoras":
		_upgrades()
	else:
		_gear()


func _upgrades() -> void:
	info.text = "La ceniza se gana matando enemigos y abriendo cofres. Lo que compras aquí se queda para siempre."
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for id in Profile.UPGRADES:
		var data: Array = Profile.UPGRADES[id]
		var card := Card.new()
		card.custom_minimum_size = Vector2(550, 82)
		card.icon_id = data[4]
		card.title = data[0]
		card.text_line = data[1] + " por rango"
		card.rank = profile.rank(id)
		card.ranks = data[2]
		card.price = Profile.cost(id, card.rank) if card.rank < card.ranks else 0
		card.affordable = profile.can_buy(id)
		card.pressed.connect(buy.bind(id), CONNECT_DEFERRED)
		if card.affordable:
			Style.lively(card, 1.02)
		cards[id] = card
		grid.add_child(card)


func buy(id: String) -> void:
	if profile.buy(id):
		show_tab("mejoras")
		info.text = "%s mejorada." % Profile.UPGRADES[id][0]
	elif profile.rank(id) < Profile.UPGRADES[id][2]:
		info.text = "Te faltan %d de ceniza para %s." % [Profile.cost(id, profile.rank(id)) - profile.ash(), Profile.UPGRADES[id][0]]


func _gear() -> void:
	info.text = "Pulsa una ranura y luego el arma o la habilidad que quieras poner en ella."
	body.add_child(Style.label("ARMAS  ·  teclas 1, 2 y 3", 17, Style.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	_slots(row, "armas", ["1", "2", "3"])
	row.add_child(Style.label("  ◀  ", 20, Style.DIM))  # de aquí se eligen
	for id in Weapons.ORDER:
		_catalog(row, "armas", id, Weapons.DATA[id], Vector2(108, 100), ["1", "2", "3"])
	body.add_child(Style.label("HABILIDADES  ·  teclas Q, E, R y F", 17, Style.GOLD))
	var chosen := HBoxContainer.new()
	chosen.add_theme_constant_override("separation", 8)
	body.add_child(chosen)
	_slots(chosen, "habilidades", Abilities.KEYS)
	var all := HBoxContainer.new()
	all.add_theme_constant_override("separation", 8)
	body.add_child(all)
	for id in Abilities.ORDER:
		_catalog(all, "habilidades", id, Abilities.DATA[id], Vector2(116, 106), Abilities.KEYS)


func _data(kind: String, id: String) -> Dictionary:
	return Weapons.DATA[id] if kind == "armas" else Abilities.DATA[id]


func _describe(kind: String, id: String) -> String:
	var data := _data(kind, id)
	var out := "%s: %s" % [data["nombre"], data["desc"]]
	if kind == "habilidades":
		out += "  Cuesta %d de Furia; se recarga en %d s." % [data["coste"], data["espera"]]
	return out


func _slots(into: Control, kind: String, keys: Array) -> void:
	slot_tiles[kind] = []
	var list: Array = profile.data[kind]
	for i in list.size():
		var tile := Tile.new()
		tile.custom_minimum_size = Vector2(100, 100)
		tile.icon_id = list[i]
		tile.title = _data(kind, list[i])["nombre"]
		tile.badge = keys[i]
		tile.chosen = picked[kind] == i
		tile.pressed.connect(choose_slot.bind(kind, i), CONNECT_DEFERRED)
		tile.mouse_entered.connect(func(): info.text = _describe(kind, list[i]))
		slot_tiles[kind].append(tile)
		into.add_child(tile)


func _catalog(into: Control, kind: String, id: String, data: Dictionary, size_wanted: Vector2, keys: Array) -> void:
	var tile := Tile.new()
	tile.custom_minimum_size = size_wanted
	tile.icon_id = id
	tile.title = data["nombre"]
	tile.locked = 0 if int(data["nivel"]) <= profile.level() else int(data["nivel"])
	var at: int = profile.data[kind].find(id)
	tile.equipped = keys[at] if at >= 0 else ""
	tile.pressed.connect(equip.bind(kind, id), CONNECT_DEFERRED)
	tile.mouse_entered.connect(func():
		info.text = _describe(kind, id) + ("" if tile.locked == 0 else "  Se desbloquea al llegar al nivel %d." % tile.locked))
	if tile.locked == 0:
		Style.lively(tile, 1.06)
	tiles["%s/%s" % [kind, id]] = tile
	into.add_child(tile)


func choose_slot(kind: String, index: int) -> void:
	picked[kind] = index
	show_tab("equipo")
	info.text = "Ahora elige qué poner en la ranura señalada."


func equip(kind: String, id: String) -> void:
	var data := _data(kind, id)
	if int(data["nivel"]) > profile.level():
		info.text = "%s se desbloquea al llegar al nivel %d." % [data["nombre"], data["nivel"]]
		return
	profile.equip(kind, picked[kind], id)
	profile.save()
	picked[kind] = (picked[kind] + 1) % profile.data[kind].size()
	show_tab("equipo")
	info.text = _describe(kind, id)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()
