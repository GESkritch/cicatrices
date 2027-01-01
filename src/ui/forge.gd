## La Forja: gastas la ceniza en mejoras que duran y eliges qué armas y habilidades llevas.
extends Control

const Luxury = preload("res://src/core/luxury.gd")
const Style = preload("res://src/ui/style.gd")
const Icons = preload("res://src/ui/icons.gd")
const Bar = preload("res://src/ui/bar.gd")
const Profile = preload("res://src/core/profile.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Moves = preload("res://src/core/moves.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Levels = preload("res://src/core/levels.gd")
const Keys = preload("res://src/core/keys.gd")

signal closed

var profile  # Profile
var tab := "mejoras"
var picked := {"armas": 0, "habilidades": 0}  # ranura donde caerá lo que elijas
var inspected_weapon := ""
var body: VBoxContainer
var ash_label: Label
var info: Label
var tabs := {}
var cards := {}  # id -> Card, para las pruebas
var tiles := {}  # "armas/espada" -> Tile
var slot_tiles := {}  # "armas" -> [Tile]
var weapon_panel: Dictionary = {}  # nodos del visor de arma


static func _draw_star(on: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		var rad := r if i % 2 == 0 else r * 0.42
		pts.append(center + Vector2(cos(a), sin(a)) * rad)
	on.draw_colored_polygon(pts, color)


static func _mastery_progress(kills: int, rank: int) -> float:
	if rank >= Weapons.MASTERY.size():
		return 1.0
	var prev: int = 0 if rank == 0 else Weapons.MASTERY[rank - 1]
	var next_need: int = Weapons.MASTERY[rank]
	return clampf(float(kills - prev) / float(maxi(1, next_need - prev)), 0.0, 1.0)


func _weapon_keys() -> Array:
	return [Keys.label("arma1"), Keys.label("arma2"), Keys.label("arma3")]


func _ability_keys() -> Array:
	var out: Array = []
	for i in Abilities.KEYS.size():
		out.append(Keys.label("hab%d" % (i + 1)))
	return out


## Una mejora permanente de la tienda.
class Card extends Button:
	const Icons = preload("res://src/ui/icons.gd")
	const Style = preload("res://src/ui/style.gd")
	const Profile = preload("res://src/core/profile.gd")
	var icon_id := ""
	var title := ""
	var text_line := ""
	var rank := 0
	var ranks := 0
	var price := 0
	var affordable := false
	var status := ""  # si no está vacío, sale en vez del precio
	var pips := true

	func _draw() -> void:
		var font := get_theme_default_font()
		var maxed := rank >= ranks
		Icons.draw(self, icon_id, Rect2(14, 18, 46, 46), Style.GOLD if maxed or affordable else Style.DIM)
		draw_string(font, Vector2(76, 28), title, HORIZONTAL_ALIGNMENT_LEFT, 280, 19, Style.BONE)
		draw_string(font, Vector2(76, 50), text_line, HORIZONTAL_ALIGNMENT_LEFT, 348, 13, Style.DIM)
		if ranks > 20:  # sin límite: no caben las marcas
			draw_string(font, Vector2(76, 70), "Rango %d · +%.1f%%" % [rank, Profile.temple_bonus(rank) * 100.0], HORIZONTAL_ALIGNMENT_LEFT, 200, 14, Style.GOLD)
		for i in (ranks if ranks <= 20 and pips else 0):
			var pip := Rect2(76 + i * 24, 62, 18, 7)
			draw_rect(pip, Style.GOLD if i < rank else Color(0.3, 0.26, 0.22))
		if status != "":
			draw_string(font, Vector2(size.x - 144, 45), status, HORIZONTAL_ALIGNMENT_RIGHT, 128, 15, Style.GOLD)
		elif maxed:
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
	var selected := false  # arma mostrada en el visor
	var equipped := ""  # tecla si ya la llevas puesta
	var show_mastery := false
	var mastery_rank := 0
	var mastery_total := 5
	var mastery_ratio := 0.0

	func _draw() -> void:
		var font := get_theme_default_font()
		var color := Color(0.45, 0.4, 0.36) if locked > 0 else Color(1.0, 0.84, 0.5)
		var art_y := 22.0 if show_mastery else (10.0 if badge != "" else 14.0)
		var art_sz := 38.0 if show_mastery else (34.0 if badge != "" else 42.0)
		var art := Rect2(size.x / 2.0 - art_sz / 2.0, art_y, art_sz, art_sz)
		Icons.draw(self, "candado" if locked > 0 else icon_id, art, color)
		var text := "Nivel %d" % locked if locked > 0 else title
		var text_y := size.y - 34.0 if show_mastery else (size.y - 28.0 if badge != "" else size.y - 26.0)
		draw_multiline_string(font, Vector2(4, text_y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, 2,
			Style.DIM if locked > 0 else Style.BONE)
		var mark := badge if badge != "" else equipped
		if mark != "":
			var box := Rect2(4, 4, 20, 18)
			draw_rect(box, Color(Style.GOLD, 0.92))
			draw_string(font, Vector2(box.position.x, box.position.y + 14), mark, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12, Color(0.1, 0.06, 0.02))
		if show_mastery and locked == 0:
			var star_x := size.x - 56.0
			for i in mastery_total:
				var scol := Style.GOLD if i < mastery_rank else Color(0.28, 0.25, 0.22)
				ForgeStars.draw_star(self, Vector2(star_x + i * 11.0, 13.0), 4.5, scol)
			var bar := Rect2(10, size.y - 9, size.x - 20, 4)
			draw_rect(bar, Color(0.16, 0.14, 0.13, 0.95))
			if mastery_ratio > 0.0:
				var fill_col := Color(1.0, 0.86, 0.42) if mastery_rank >= mastery_total else Style.GOLD
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * mastery_ratio, bar.size.y)), fill_col)
		if chosen:
			draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), Style.GOLD, false, 3.0)
		elif selected:
			draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), Color(Style.GOLD, 0.55), false, 1.5)


class ForgeStars extends Control:
	var rank := 0
	var total := 5

	static func draw_star(on: CanvasItem, center: Vector2, r: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + TAU * i / 10.0
			var rad := r if i % 2 == 0 else r * 0.42
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		on.draw_colored_polygon(pts, color)

	func _draw() -> void:
		for i in total:
			var scol := Style.GOLD if i < rank else Color(0.28, 0.25, 0.22)
			draw_star(self, Vector2(10.0 + i * 18.0, size.y / 2.0), 7.0, scol)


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
	head.add_child(Style.label("LA FORJA", 44, Style.BONE, true))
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
	for pair in [["mejoras", "Mejoras"], ["armas", "Armas"], ["habilidades", "Habilidades"], ["vitrina", "Bendiciones y lujos"]]:
		var button := _button(pair[1], show_tab.bind(pair[0]))
		button.custom_minimum_size = Vector2(210, 38)
		tabs[pair[0]] = button
		bar.add_child(button)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	info = Style.label("", 15, Color(0.9, 0.86, 0.75))
	info.custom_minimum_size = Vector2(1112, 40)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	box.add_child(foot)
	var back := _button("Volver", func(): closed.emit())
	back.custom_minimum_size = Vector2(200, 38)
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
	if which == "equipo":
		which = "armas"
	# Al elegir algo la pestaña se vuelve a pintar: que la lista no salte arriba.
	var kept: Array = _scrolls(body).map(func(s): return s.scroll_vertical) if which == tab else []
	tab = which
	for id in tabs:
		tabs[id].modulate = Color(1.0, 0.92, 0.72) if id == tab else Color(0.62, 0.59, 0.57)
	for child in body.get_children():
		child.free()
	cards = {}
	tiles = {}
	slot_tiles = {}
	weapon_panel = {}
	ash_label.text = "%d de ceniza" % profile.ash()
	match tab:
		"mejoras":
			_upgrades()
		"armas":
			_weapons_tab()
		"habilidades":
			_abilities_tab()
		"vitrina":
			_showcase()
	_restore_scroll(kept)


func _scrolls(node: Node) -> Array:
	return node.find_children("*", "ScrollContainer", true, false)


## La lista recién hecha aún no mide nada: se recoloca cuando ya está ordenada.
func _restore_scroll(kept: Array) -> void:
	if kept.is_empty() or not is_inside_tree():
		return
	for i in 2:
		await get_tree().process_frame
	var now := _scrolls(body)
	for i in mini(kept.size(), now.size()):
		now[i].scroll_vertical = kept[i]


func _upgrades() -> void:
	info.text = "La ceniza se gana matando enemigos y abriendo cofres. Lo que compras aquí se queda para siempre."
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id in Profile.UPGRADES:
		var data: Array = Profile.UPGRADES[id]
		var card := Card.new()
		card.custom_minimum_size = Vector2(540, 82)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.icon_id = data[4]
		card.title = data[0]
		card.text_line = data[1] + ("" if id == "temple" else " por rango")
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


func _showcase() -> void:
	info.text = "Las bendiciones se gastan en tu próximo asalto u Oleadas (no en el Reto diario ni en PvP). Los lujos son para siempre y tus amigos los ven."
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	var grid := _section(list, "Bendiciones (se gastan)")
	for id in Luxury.BLESSINGS:
		var item: Array = Luxury.BLESSINGS[id]
		var armed: bool = id in profile.data["bendiciones"]
		_offer(grid, id, item[3], item[0], item[1], item[2], armed or profile.ash() >= item[2], "LISTA" if armed else "", pray)
	for slot in Luxury.SLOTS:
		if not Luxury.ITEMS.values().any(func(item): return item[0] == slot and item[2] > 0):
			continue
		grid = _section(list, Luxury.SLOTS[slot])
		for id in Luxury.ITEMS:
			var item: Array = Luxury.ITEMS[id]
			if item[0] != slot or item[2] <= 0:
				continue
			var owned: bool = id in profile.data["lujos"]
			var on: bool = profile.data["puesto"].get(slot, "") == id
			var icon: String = {"aura": "ira", "estela": "filo", "mascota": "memoria", "titulo": "copa"}[slot]
			_offer(grid, id, icon, item[1], ("Púlsalo para quitarlo" if on else "Púlsalo para ponértelo") if owned else "Púlsalo para comprarlo",
				item[2], owned or profile.ash() >= item[2], ("PUESTO" if on else "TUYO") if owned else "", wear)


func _section(into: Control, title: String) -> GridContainer:
	into.add_child(Style.label(title.to_upper(), 16, Style.GOLD, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	into.add_child(grid)
	return grid


func _offer(into: Control, id: String, icon: String, title: String, line: String, price: int, affordable: bool, status: String, action: Callable) -> void:
	var card := Card.new()
	card.custom_minimum_size = Vector2(540, 74)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.icon_id = icon
	card.title = title
	card.text_line = line
	card.ranks = 1  # así, sin estado, sale el precio
	card.pips = false
	card.price = price
	card.affordable = affordable
	card.status = status
	card.pressed.connect(action.bind(id), CONNECT_DEFERRED)
	cards[id] = card
	into.add_child(card)


func pray(id: String) -> void:
	var item: Array = Luxury.BLESSINGS[id]
	var done: bool = profile.pray(id)
	if done:
		show_tab("vitrina")
	info.text = "%s: lista para tu próximo asalto." % item[0] if done or id in profile.data["bendiciones"] \
		else "Te faltan %d de ceniza." % (item[2] - profile.ash())


func wear(id: String) -> void:
	if profile.wear(id):
		show_tab("vitrina")
	else:
		info.text = "Te faltan %d de ceniza." % (Luxury.ITEMS[id][2] - profile.ash())


func _weapons_tab() -> void:
	var keys := _weapon_keys()
	info.text = "Pulsa una ranura y luego un arma para equiparla. Pasa el ratón por un arma para ver su maestría y sus combos."
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	var cap := Style.label("EQUIPADAS\n" + " · ".join(keys), 15, Style.GOLD)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(120, 82)
	top.add_child(cap)
	_slots(top, "armas", keys, Vector2(124, 86))

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(grid)

	if inspected_weapon == "" or not Weapons.DATA.has(inspected_weapon):
		var armed: Array = profile.data["armas"]
		inspected_weapon = armed[picked["armas"]] if picked["armas"] < armed.size() else "espada"

	for id in Weapons.ORDER:
		_catalog(grid, "armas", id, Weapons.DATA[id], Vector2(134, 110), keys, true)

	_build_weapon_panel(split)
	_inspect_weapon(inspected_weapon)


func _build_weapon_panel(into: Control) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.055, 0.9)
	style.border_color = Color(Style.GOLD, 0.45)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	into.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(44, 44)
	head.add_child(icon_box)
	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 2)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_col)
	var name_lbl := Style.label("", 22, Style.GOLD, true)
	title_col.add_child(name_lbl)
	var sub_lbl := Style.label("", 13, Style.DIM)
	title_col.add_child(sub_lbl)

	var desc_lbl := Style.label("", 14, Style.BONE)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc_lbl)

	var mastery_row := HBoxContainer.new()
	mastery_row.add_theme_constant_override("separation", 8)
	col.add_child(mastery_row)
	var stars := ForgeStars.new()
	stars.total = Weapons.MASTERY.size()
	stars.custom_minimum_size = Vector2(96, 18)
	mastery_row.add_child(stars)
	var rank_lbl := Style.label("", 13, Style.GOLD)
	rank_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mastery_row.add_child(rank_lbl)

	var bar := Bar.new()
	bar.custom_minimum_size = Vector2(0, 9)
	bar.color = Style.GOLD
	col.add_child(bar)
	var kills_lbl := Style.label("", 12, Style.DIM)
	col.add_child(kills_lbl)

	col.add_child(Style.label("COMBOS Y GOLPES FUERTES", 13, Style.GOLD))
	var moves_box := VBoxContainer.new()
	moves_box.add_theme_constant_override("separation", 4)
	col.add_child(moves_box)

	var icon_state := {"id": ""}
	icon_box.draw.connect(func():
		if icon_state["id"] != "":
			Icons.draw(icon_box, icon_state["id"], Rect2(0, 0, 44, 44), Color(1.0, 0.85, 0.5)))

	weapon_panel = {
		"icon": icon_box,
		"icon_state": icon_state,
		"name": name_lbl,
		"sub": sub_lbl,
		"desc": desc_lbl,
		"stars": stars,
		"rank": rank_lbl,
		"bar": bar,
		"kills": kills_lbl,
		"moves": moves_box,
	}


func _inspect_weapon(id: String) -> void:
	if not Weapons.DATA.has(id):
		return
	inspected_weapon = id
	for wid in Weapons.ORDER:
		var key := "armas/%s" % wid
		if tiles.has(key):
			tiles[key].selected = wid == id
			tiles[key].queue_redraw()
	if weapon_panel.is_empty():
		return
	var data: Dictionary = Weapons.DATA[id]
	var unlocked: bool = int(data["nivel"]) <= profile.level()
	weapon_panel["icon_state"]["id"] = id if unlocked else "candado"
	weapon_panel["icon"].queue_redraw()
	weapon_panel["name"].text = data["nombre"]
	weapon_panel["sub"].text = "Desbloqueada" if unlocked else "Se desbloquea al llegar al nivel %d" % data["nivel"]
	weapon_panel["sub"].add_theme_color_override("font_color", Color(0.55, 0.85, 0.62) if unlocked else Color(0.85, 0.55, 0.38))
	weapon_panel["desc"].text = data["desc"]

	var kills: int = profile.mastery(id)
	var m_rank: int = profile.mastery_rank(id)
	weapon_panel["stars"].rank = m_rank
	weapon_panel["stars"].queue_redraw()
	weapon_panel["rank"].text = "Maestría %d/%d (+%d%% daño)" % [m_rank, Weapons.MASTERY.size(), m_rank * 4]
	weapon_panel["bar"].ratio = _mastery_progress(kills, m_rank)
	if m_rank >= Weapons.MASTERY.size():
		weapon_panel["bar"].color = Color(1.0, 0.86, 0.42)
		weapon_panel["kills"].text = "Maestría máxima alcanzada (%d bajas)" % kills
	else:
		weapon_panel["bar"].color = Style.GOLD
		weapon_panel["kills"].text = "%d / %d bajas para el siguiente rango" % [kills, Weapons.MASTERY[m_rank]]

	var moves_box: VBoxContainer = weapon_panel["moves"]
	for child in moves_box.get_children():
		child.free()
	for line in Moves.describe(id):
		var lbl := Style.label(line, 13, Color(0.92, 0.88, 0.78))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		moves_box.add_child(lbl)


func _abilities_tab() -> void:
	var keys := _ability_keys()
	info.text = "Pulsa una ranura y luego la habilidad que quieras llevar en ella."
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	var cap := Style.label("EQUIPADAS\n" + " · ".join(keys), 15, Style.GOLD)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(140, 86)
	top.add_child(cap)
	_slots(top, "habilidades", keys, Vector2(126, 86))

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	scroll.add_child(grid)
	for id in Abilities.ORDER:
		_catalog(grid, "habilidades", id, Abilities.DATA[id], Vector2(178, 108), keys, false)


func _data(kind: String, id: String) -> Dictionary:
	return Weapons.DATA[id] if kind == "armas" else Abilities.DATA[id]


func _describe(kind: String, id: String) -> String:
	var data := _data(kind, id)
	var out := "%s: %s" % [data["nombre"], data["desc"]]
	if kind == "habilidades":
		out += "  Cuesta %d de Furia; se recarga en %d s." % [data["coste"], data["espera"]]
	return out


func _slots(into: Control, kind: String, keys: Array, tile_size: Vector2) -> void:
	slot_tiles[kind] = []
	var list: Array = profile.data[kind]
	for i in list.size():
		var id: String = list[i]
		var tile := Tile.new()
		tile.custom_minimum_size = tile_size
		tile.icon_id = id
		tile.title = _data(kind, id)["nombre"]
		tile.badge = keys[i]
		tile.chosen = picked[kind] == i
		tile.pressed.connect(choose_slot.bind(kind, i), CONNECT_DEFERRED)
		tile.mouse_entered.connect(func():
			info.text = _describe(kind, id)
			if kind == "armas":
				_inspect_weapon(id))
		slot_tiles[kind].append(tile)
		into.add_child(tile)


func _catalog(into: Control, kind: String, id: String, data: Dictionary, size_wanted: Vector2, keys: Array, mastery: bool) -> void:
	var tile := Tile.new()
	tile.custom_minimum_size = size_wanted
	tile.icon_id = id
	tile.title = data["nombre"]
	tile.locked = 0 if int(data["nivel"]) <= profile.level() else int(data["nivel"])
	var at: int = profile.data[kind].find(id)
	tile.equipped = keys[at] if at >= 0 else ""
	if mastery:
		tile.show_mastery = true
		tile.mastery_total = Weapons.MASTERY.size()
		tile.mastery_rank = profile.mastery_rank(id)
		tile.mastery_ratio = _mastery_progress(profile.mastery(id), tile.mastery_rank)
	tile.pressed.connect(equip.bind(kind, id), CONNECT_DEFERRED)
	tile.mouse_entered.connect(func():
		info.text = _describe(kind, id) + ("" if tile.locked == 0 else "  Se desbloquea al llegar al nivel %d." % tile.locked)
		if kind == "armas":
			_inspect_weapon(id))
	if tile.locked == 0:
		Style.lively(tile, 1.05)
	tiles["%s/%s" % [kind, id]] = tile
	into.add_child(tile)


func choose_slot(kind: String, index: int) -> void:
	picked[kind] = index
	if kind == "armas":
		var armed: Array = profile.data["armas"]
		if index >= 0 and index < armed.size():
			inspected_weapon = armed[index]
	show_tab(kind)
	info.text = "Ahora elige qué poner en la ranura señalada."


func equip(kind: String, id: String) -> void:
	if kind == "armas":
		_inspect_weapon(id)
	var data := _data(kind, id)
	if int(data["nivel"]) > profile.level():
		info.text = "%s se desbloquea al llegar al nivel %d." % [data["nombre"], data["nivel"]]
		return
	profile.equip(kind, picked[kind], id)
	profile.save()
	picked[kind] = (picked[kind] + 1) % profile.data[kind].size()
	show_tab(kind)
	info.text = _describe(kind, id)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()
