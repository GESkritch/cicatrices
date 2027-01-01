## Información en pantalla durante el asalto: barra de armas y habilidades abajo,
## tu nivel y compañeros arriba a la izquierda, mapa a la derecha y el enemigo al centro.
extends CanvasLayer

const Looks = preload("res://src/world/looks.gd")
const Bar = preload("res://src/ui/bar.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Slot = preload("res://src/ui/slot.gd")
const Icons = preload("res://src/ui/icons.gd")
const Style = preload("res://src/ui/style.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")
const Levels = preload("res://src/core/levels.gd")
const Keys = preload("res://src/core/keys.gd")
const Shop = preload("res://src/core/shop.gd")

const SLOT := 54.0
const WIDTH := 512.0  # ancho de la barra inferior

var hp_bar
var st_bar
var fury_bar
var charge_bar
var hp_text: Label
var weapon_name: Label
var element_label: Label
var move_name: Label
var weapon_slots: Array = []
var skill_slots: Array = []
var flask_slot
var level_label: Label
var ash_label: Label
var boon_row: Control
var team: VBoxContainer
var ping_label: Label
var minimap
var place_label: Label
var feed: Label
var speech: Label
var card: PanelContainer
var card_name: Label
var card_rank: Label
var card_bar
var card_traits: Label
var card_notes: Label
var lines: Array = []
var speech_t := 0.0
var relay: Callable
var offer_box: Control
var offer_title: Label
var combo_label: Label
var combo_shown := 0
var offer_mini: Label  # en plena pelea: una sola línea, sin tapar la vista
var _calm_at := 0
var offer_cards: Array = []
var shown_offer: Array = []
var hint_label: Label
var hint_t := 0.0
var vignette: TextureRect
var prompt_label: Label
var boss_box: VBoxContainer
var boss_name: Label
var boss_bar
var boss_lore: Label
var banner_label: Label
var banner_t := 0.0
var toast_box: PanelContainer
var toast_title: Label
var toast_text: Label
var toast_queue: Array = []
var toast_busy := false
var shown_boons := ""
var shown_team := ""


## Iconos de las mejoras elegidas, compactos y agrupando las repetidas.
class Chips extends Control:
	const Icons = preload("res://src/ui/icons.gd")
	const COLS := 12
	const STEP := 24.0
	const BOX := 21.0
	var order: Array = []
	var counts := {}

	func set_boons(boons: Array) -> void:
		order = []
		counts = {}
		for id in boons:
			if not counts.has(id):
				order.append(id)
				counts[id] = 1
			else:
				counts[id] += 1
		queue_redraw()

	func rows() -> int:
		return ceili(float(order.size()) / float(COLS))

	func _draw() -> void:
		var font := get_theme_default_font()
		for i in order.size():
			var id: String = order[i]
			var box := Rect2(Vector2((i % COLS) * STEP, (i / COLS) * STEP), Vector2(BOX, BOX))
			draw_rect(box, Color(0.05, 0.045, 0.05, 0.85))
			draw_rect(box, Color(0.45, 0.85, 0.55, 0.6), false, 1.0)
			Icons.draw(self, id, box.grow(-3), Color(0.75, 1.0, 0.8))
			var count: int = counts.get(id, 1)
			if count > 1:
				var label := "%d" % count
				draw_string_outline(font, Vector2(box.position.x, box.end.y - 2), label,
					HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 1, 10, 4, Color.BLACK)
				draw_string(font, Vector2(box.position.x, box.end.y - 2), label,
					HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 1, 10, Color(1.0, 0.9, 0.55))


## Tarjeta de una mejora o artículo del mercader por elegir.
class BoonCard extends Control:
	const Icons = preload("res://src/ui/icons.gd")
	const Style = preload("res://src/ui/style.gd")
	var id := ""
	var key := ""
	var price := -1  # < 0 = mejora gratuita
	var affordable := true

	func _draw() -> void:
		var font := get_theme_default_font()
		var box := Rect2(Vector2.ZERO, size)
		var accent := Style.GOLD if affordable else Color(0.46, 0.44, 0.42)
		var icon_color := Color(1.0, 0.85, 0.5) if affordable else Color(0.48, 0.46, 0.44)
		draw_rect(box, Color(0.045, 0.04, 0.05, 0.93))
		draw_rect(box, Color(accent, 0.82 if affordable else 0.5), false, 2.0)
		draw_rect(box.grow(-4), Color(accent, 0.2 if affordable else 0.1), false, 1.0)
		Icons.draw(self, id, Rect2(size.x / 2.0 - 18, 10, 36, 36), icon_color)
		if price >= 0:
			var price_text := str(price)
			var pw := font.get_string_size(price_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var total_w := pw + 18.0
			var px := size.x / 2.0 - total_w / 2.0
			var pcol := Color(1.0, 0.72, 0.38) if affordable else Color(0.5, 0.47, 0.45)
			draw_string(font, Vector2(px, size.y - 33), price_text, HORIZONTAL_ALIGNMENT_LEFT, pw + 4, 14, pcol)
			Icons.draw(self, "ceniza", Rect2(px + pw + 3, size.y - 45, 14, 14), pcol)
		var tw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var bw := maxf(28.0, tw + 14.0)
		var badge := Rect2(size.x / 2.0 - bw / 2.0, size.y - 25, bw, 20)
		draw_rect(badge, Color(accent, 0.92 if affordable else 0.45))
		draw_string(font, Vector2(badge.position.x, badge.position.y + 15), key,
			HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 14, Color(0.1, 0.06, 0.02) if affordable else Color(0.18, 0.17, 0.17))


func _ready() -> void:
	# Borde rojo al recibir daño o con poca vida (se añade primero: queda detrás del texto).
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.45, 1.0])
	gradient.colors = PackedColorArray([Color(0.8, 0, 0, 0), Color(0.8, 0, 0, 0.85)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.05, 0.5)
	vignette = TextureRect.new()
	vignette.texture = texture
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.modulate.a = 0.0
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := Looks.frame()
	add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_belt()
	_build_corner()
	_build_center()


## Abajo al centro: vida, resistencia, Furia, carga y las casillas.
func _build_belt() -> void:
	var left := -WIDTH / 2.0
	var row := -SLOT - 14.0
	var x := left + 4.0
	for i in 3:
		weapon_slots.append(_slot(Vector2(x, row)))
		x += SLOT + 6.0
	x += 16.0
	for i in 4:
		skill_slots.append(_slot(Vector2(x, row)))
		x += SLOT + 6.0
	x += 16.0
	flask_slot = _slot(Vector2(x, row))
	flask_slot.icon = "frasco"
	flask_slot.key = Keys.label("frasco")
	hp_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 50, WIDTH, 18), Color(0.74, 0.13, 0.11))
	st_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 29, WIDTH, 7), Color(0.36, 0.7, 0.34))
	fury_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 19, WIDTH, 7), Color(0.95, 0.55, 0.1))
	hp_text = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 52, WIDTH, 20), 14, HORIZONTAL_ALIGNMENT_CENTER)
	weapon_name = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 76, 164, 22), 15)
	weapon_name.add_theme_color_override("font_color", Style.GOLD)
	element_label = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left + 164, row - 76, 66, 22), 13, HORIZONTAL_ALIGNMENT_RIGHT)
	element_label.visible = false
	move_name = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left + 230, row - 76, WIDTH - 230, 22), 15, HORIZONTAL_ALIGNMENT_RIGHT)
	move_name.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	move_name.visible = false
	charge_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(-120, row - 94, 240, 9), Color(0.95, 0.55, 0.15))
	charge_bar.visible = false


func _build_corner() -> void:
	level_label = _label(Control.PRESET_TOP_LEFT, Rect2(20, 14, 420, 30), 22)
	level_label.add_theme_font_override("font", Style.serif())
	level_label.add_theme_color_override("font_color", Style.BONE)
	ash_label = _label(Control.PRESET_TOP_LEFT, Rect2(46, 46, 300, 24), 18)
	ash_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.38))
	var flame := Control.new()
	_place(flame, Control.PRESET_TOP_LEFT, Rect2(20, 47, 20, 22))
	flame.draw.connect(func(): Icons.draw(flame, "ceniza", Rect2(0, 0, 20, 20), Color(1.0, 0.55, 0.18)))
	boon_row = Chips.new()
	_place(boon_row, Control.PRESET_TOP_LEFT, Rect2(20, 76, 290, 130))
	team = VBoxContainer.new()
	team.add_theme_constant_override("separation", 3)
	_place(team, Control.PRESET_TOP_LEFT, Rect2(20, 82, 220, 200))
	ping_label = _label(Control.PRESET_TOP_LEFT, Rect2(20, 86, 220, 20), 12)
	place_label = _label(Control.PRESET_TOP_RIGHT, Rect2(-520, 14, 500, 26), 15, HORIZONTAL_ALIGNMENT_RIGHT)
	minimap = Minimap.new()
	_place(minimap, Control.PRESET_TOP_RIGHT, Rect2(-190, 44, 170, 150))
	minimap.clip_contents = true
	combo_label = _label(Control.PRESET_TOP_RIGHT, Rect2(-260, 204, 240, 44), 28, HORIZONTAL_ALIGNMENT_RIGHT)
	feed = _label(Control.PRESET_BOTTOM_LEFT, Rect2(20, -190, 350, 176), 14)
	feed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feed.clip_text = true


func _build_center() -> void:
	prompt_label = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -192, 900, 30), 20, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))
	speech = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -224, 900, 30), 21, HORIZONTAL_ALIGNMENT_CENTER)
	speech.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
	hint_label = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -256, 900, 30), 19, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))

	card = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.035, 0.03, 0.035, 0.8)
	back.border_color = Color(Style.GOLD, 0.55)
	back.border_width_bottom = 2
	back.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", back)
	_place(card, Control.PRESET_CENTER_TOP, Rect2(-210, 10, 420, 0))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	card.add_child(rows)
	card_name = _row(rows, 19, Style.BONE, true)
	card_rank = _row(rows, 13, Style.DIM)
	card_bar = Bar.new()
	card_bar.custom_minimum_size = Vector2(400, 11)
	card_bar.color = Color(0.82, 0.36, 0.12)
	rows.add_child(card_bar)
	card_traits = _row(rows, 13, Color(0.9, 0.86, 0.75))
	card_notes = _row(rows, 12, Color(0.75, 0.66, 0.9))
	card.visible = false

	boss_box = VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 3)
	_place(boss_box, Control.PRESET_CENTER_TOP, Rect2(-320, 14, 640, 80))
	boss_name = _row(boss_box, 24, Style.BONE, true)
	boss_bar = Bar.new()
	boss_bar.custom_minimum_size = Vector2(640, 15)
	boss_bar.color = Color(0.62, 0.07, 0.07)
	boss_box.add_child(boss_bar)
	boss_lore = _row(boss_box, 13, Color(0.82, 0.62, 1.0))
	boss_box.visible = false

	offer_box = Control.new()
	_place(offer_box, Control.PRESET_CENTER_TOP, Rect2(-344, 38, 688, 166))
	offer_title = Style.label("ELIGE UNA MEJORA", 18, Style.GOLD, true)
	offer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offer_title.position = Vector2(0, -26)
	offer_title.size = Vector2(688, 24)
	offer_box.add_child(offer_title)
	for i in 3:
		var item := BoonCard.new()
		item.position = Vector2(i * 234, 0)
		item.size = Vector2(220, 162)
		item.key = Keys.label("mejora%d" % (i + 1))
		offer_box.add_child(item)
		var text := Style.label("", 13, Style.BONE)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.position = Vector2(10, 48)
		text.size = Vector2(200, 66)
		item.add_child(text)
		offer_cards.append([item, text])
	offer_box.visible = false

	offer_mini = Style.label("", 14, Style.GOLD, true)
	_place(offer_mini, Control.PRESET_CENTER_LEFT, Rect2(20, -40, 300, 90))
	offer_mini.visible = false

	toast_box = PanelContainer.new()
	toast_box.custom_minimum_size = Vector2(420, 62)
	var t_style := StyleBoxFlat.new()
	t_style.bg_color = Color(0.04, 0.035, 0.045, 0.94)
	t_style.border_color = Color(Style.GOLD, 0.85)
	t_style.set_border_width_all(1)
	t_style.border_width_left = 4
	t_style.set_content_margin_all(10)
	toast_box.add_theme_stylebox_override("panel", t_style)
	_place(toast_box, Control.PRESET_CENTER_TOP, Rect2(-210, -76, 420, 62))
	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 10)
	t_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_child(t_row)
	var t_icon := Control.new()
	t_icon.custom_minimum_size = Vector2(32, 32)
	t_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_icon.draw.connect(func(): Icons.draw(t_icon, "copa", Rect2(0, 2, 32, 32), Style.GOLD))
	t_row.add_child(t_icon)
	var t_col := VBoxContainer.new()
	t_col.add_theme_constant_override("separation", 2)
	t_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_row.add_child(t_col)
	toast_title = Style.label("", 15, Style.GOLD, true)
	toast_title.custom_minimum_size.x = 340
	toast_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_col.add_child(toast_title)
	toast_text = Style.label("", 13, Style.BONE)
	toast_text.custom_minimum_size.x = 340
	toast_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_col.add_child(toast_text)
	toast_box.modulate.a = 0.0
	toast_box.visible = false

	banner_label = _label(Control.PRESET_CENTER, Rect2(-640, -215, 1280, 100), 46, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.add_theme_font_override("font", Style.serif())
	banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # los consejos largos, en dos líneas
	banner_label.add_theme_constant_override("outline_size", 14)
	banner_label.modulate.a = 0.0


func _row(into: Control, size: int, color: Color, fancy := false) -> Label:
	var l := Style.label("", size, color, fancy)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 400
	into.add_child(l)
	return l


func _place(c: Control, preset: int, rect: Rect2) -> void:
	add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.end.x
	c.offset_bottom = rect.end.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(preset: int, rect: Rect2, font: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	_place(l, preset, rect)
	return l


func _bar(preset: int, rect: Rect2, color: Color) -> Control:
	var b = Bar.new()
	b.color = color
	_place(b, preset, rect)
	return b


func _slot(at: Vector2) -> Control:
	var s = Slot.new()
	_place(s, Control.PRESET_CENTER_BOTTOM, Rect2(at, Vector2(SLOT, SLOT)))
	return s


## Pone al día las barras, las casillas, los compañeros y lo elegido.
func flash() -> void:
	var light := ColorRect.new()
	light.color = Color(1.0, 0.93, 0.8, 0.13)
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(light)
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := light.create_tween()
	tween.tween_property(light, "color:a", 0.0, 0.18)
	tween.tween_callback(light.queue_free)


## La racha, cada vez más grande y de otro color.
func _show_combo(count: int) -> void:
	if count == combo_shown:
		return
	var grew := count > combo_shown
	combo_shown = count
	combo_label.visible = count >= 3
	var rank: Array = ["", Color.WHITE]
	for step in [[5, "BIEN", Color(0.5, 0.95, 1.0)], [10, "BRUTAL", Color(0.45, 1.0, 0.45)], [20, "FEROZ", Color(1.0, 0.85, 0.25)],
			[35, "IMPARABLE", Color(1.0, 0.5, 0.15)], [50, "LEYENDA", Color(1.0, 0.35, 0.85)]]:
		if count >= step[0]:
			rank = [step[1], step[2]]
	combo_label.text = "x%d %s" % [count, rank[0]]
	combo_label.add_theme_color_override("font_color", rank[1])
	if grew and combo_label.visible:
		combo_label.pivot_offset = Vector2(combo_label.size.x, combo_label.size.y / 2.0)
		combo_label.scale = Vector2.ONE * 1.35
		combo_label.create_tween().tween_property(combo_label, "scale", Vector2.ONE, 0.18)


func refresh(run, player, place: String) -> void:
	_show_combo(player.combo if "combo" in player else 0)
	hp_bar.ratio = player.hp / player.max_hp
	st_bar.ratio = player.st / player.max_st
	var a = player.abilities
	fury_bar.ratio = a.fury / Abilities.MAX_FURY
	var shown_hp := "%d / %d" % [ceili(player.hp), roundi(player.max_hp)]
	if player.shield > 0.0:
		shown_hp += "   (+%d de escudo)" % ceili(player.shield)
	hp_text.text = shown_hp
	weapon_name.text = player.weapon["nombre"]
	var element: String = str(player.element)
	element_label.text = element.to_upper()
	element_label.visible = not element.is_empty()
	element_label.add_theme_color_override("font_color", {
		"fuego": Color(1.0, 0.42, 0.16),
		"hielo": Color(0.52, 0.82, 1.0),
		"rayo": Color(1.0, 0.88, 0.32),
		"veneno": Color(0.52, 0.9, 0.35),
	}.get(element, Style.GOLD))
	var move_data = player.get("move")
	if move_data is Dictionary and not move_data.is_empty():
		move_name.text = str(move_data.get("nombre", ""))
		move_name.visible = move_name.text != ""
	else:
		move_name.visible = false
	var charge: float = player.charge_ratio() if player.has_method("charge_ratio") else 0.0
	charge_bar.visible = charge > 0.0
	if charge_bar.visible:
		charge_bar.ratio = charge
		charge_bar.color = Color(1.0, 0.86, 0.28) if charge >= 1.0 else Color(0.95, 0.55, 0.15)
	for i in weapon_slots.size():
		var s = weapon_slots[i]
		var id: String = player.weapons[i] if i < player.weapons.size() else ""
		s.icon = id
		s.key = Keys.label("arma%d" % (i + 1))
		s.active = id == player.weapon_id
		s.refresh()
	for i in skill_slots.size():
		_skill(skill_slots[i], player, player.slots[i] if i < player.slots.size() else "", Keys.label("hab%d" % (i + 1)))
	flask_slot.key = Keys.label("frasco")
	flask_slot.corner = "x%d" % a.flasks
	flask_slot.usable = a.flasks > 0
	flask_slot.active = a.current == "frasco"
	flask_slot.tint = Color(0.55, 1.0, 0.62)
	flask_slot.urgent = a.flasks > 0 and player.hp < player.max_hp * 0.3
	flask_slot.refresh()
	level_label.text = "Nivel %d · %s" % [run.level, Levels.theme(run.level)["nombre"]]
	ash_label.text = "%d de ceniza" % player.ash
	place_label.text = place
	var chosen := ",".join(player.boons)
	if chosen != shown_boons:
		shown_boons = chosen
		boon_row.set_boons(player.boons)
	_team(run, player)
	_offer(run, player)
	_vignette(player)


func _skill(s, player, id: String, key: String) -> void:
	var a = player.abilities
	s.key = key
	if not Abilities.DATA.has(id):
		s.icon = ""
		s.refresh()
		return
	var info: Dictionary = Abilities.DATA[id]
	var wait: float = a.cooldowns.get(id, 0.0)
	s.icon = id
	s.wait = wait
	s.charge = clampf(wait / (float(info["espera"]) * a.cooldown_mult), 0.0, 1.0)
	s.usable = a.ready_to(id)
	s.corner = str(int(info["coste"]))
	s.active = a.current == id
	s.tint = Color(1.0, 0.78, 0.4)
	s.urgent = id == "remate" and s.usable and a.pick(player, id) != null
	s.refresh()


func _team(run, player) -> void:
	var boon_rows: int = boon_row.rows()
	var top := 76.0 + (boon_rows * 24.0 + 6.0 if boon_rows > 0 else 0.0)
	team.offset_top = top
	var others: Array = run.players.filter(func(p): return p != player)
	var names := ",".join(others.map(func(p): return p.display_name))
	if names != shown_team:
		shown_team = names
		for child in team.get_children():
			child.free()
		for p in others:
			var label := Style.label("", 14, Style.BONE)
			team.add_child(label)
			var bar = Bar.new()
			bar.custom_minimum_size = Vector2(200, 9)
			bar.color = Color(0.3, 0.62, 0.85)
			team.add_child(bar)
	for i in others.size():
		var p = others[i]
		var label: Label = team.get_child(i * 2)
		label.text = p.display_name + ("" if p.is_alive() else "  — ¡caído!")
		label.modulate = Color.WHITE if p.is_alive() else Color(1.0, 0.45, 0.4)
		team.get_child(i * 2 + 1).ratio = p.hp / p.max_hp
	ping_label.offset_top = top + (others.size() * 32.0 + 4.0 if not others.is_empty() else 0.0)
	var ping: int = run.net.ping_ms() if run.net else -1
	ping_label.text = "Conexión: %d ms" % ping if ping >= 0 else ""
	var dots: Array = others.map(func(p): return p.global_position)
	if dots != minimap.allies:
		minimap.allies = dots
		minimap.queue_redraw()


func _offer(run, player) -> void:
	var offer: Array = player.offer
	var y_top := 112.0 if boss_box.visible or card.visible else 38.0
	offer_box.offset_top = y_top
	offer_box.offset_bottom = y_top + 166.0
	var fresh := offer != shown_offer
	if fresh:
		shown_offer = offer.duplicate()
	if offer.is_empty():
		offer_box.visible = false
		offer_mini.visible = false
		return
	var is_shop := false
	for raw in offer:
		if str(raw).begins_with(Shop.PREFIX):
			is_shop = true
			break
	# En plena pelea las tarjetas se guardan y queda una línea; las teclas siguen sirviendo.
	if _fighting(run, player):
		_calm_at = Time.get_ticks_msec() + 1500
	var compact := not is_shop and Time.get_ticks_msec() < _calm_at
	offer_box.visible = not compact
	# Con un comandante delante, las cartas bajan para no tapar sus barras.
	offer_box.offset_top = 150.0 if boss_box.visible else 38.0
	offer_box.offset_bottom = offer_box.offset_top + 166.0
	offer_mini.visible = compact
	if compact:
		var parts: Array = []
		for i in offer.size():
			var id := str(offer[i])
			parts.append("[%s] %s" % [Keys.label("mejora%d" % (i + 1)), Boons.title(id) if Boons.valid(id) else id])
		offer_mini.text = "Mejora lista\n" + "\n".join(parts)
	offer_title.text = "MERCADER · ELIGE UN ARTÍCULO" if is_shop else "ELIGE UNA MEJORA"
	for i in offer_cards.size():
		var item: BoonCard = offer_cards[i][0]
		var text: Label = offer_cards[i][1]
		item.visible = i < offer.size()
		if not item.visible:
			continue
		var raw: String = str(offer[i])
		var key_text := Keys.label("mejora%d" % (i + 1))
		var dirty := fresh or item.key != key_text
		item.key = key_text
		if raw.begins_with(Shop.PREFIX):
			var sid := raw.substr(Shop.PREFIX.length())
			var info: Array = Shop.DATA.get(sid, ["?", "", 0, 0, "ceniza"])
			var price: int = run.price_of(player, sid) if run.has_method("price_of") else Shop.price(sid, run.level)
			var can: bool = player.ash >= price
			if dirty or item.price != price or item.affordable != can or item.id != info[4]:
				item.id = info[4]
				item.price = price
				item.affordable = can
				text.text = "%s\n%s" % [info[0], info[1]]
				text.add_theme_color_override("font_color", Style.BONE if can else Color(0.55, 0.53, 0.5))
				item.queue_redraw()
		elif Boons.valid(raw):
			var shown_id: String = text.get_meta("raw", "")
			text.set_meta("raw", raw)
			if dirty or item.price != -1 or not item.affordable or shown_id != raw:
				item.id = Boons.base(raw)
				if item.id.begins_with("hab_"):  # el dibujo de su habilidad
					item.id = item.id.trim_prefix("hab_").trim_suffix("_poder").trim_suffix("_prisa")
				item.price = -1
				item.affordable = true
				text.text = "%s\n%s" % [Boons.title(raw), Boons.text(raw)]
				text.add_theme_color_override("font_color", Style.BONE if Boons.rank(raw) == 0 else Boons.RARITY[Boons.rank(raw)][2])
				item.queue_redraw()
		if fresh:
			# Las tarjetas suben una tras otra.
			item.modulate.a = 0.0
			item.position.y = 22.0
			var tween := item.create_tween().set_parallel()
			tween.tween_property(item, "modulate:a", 1.0, 0.25).set_delay(i * 0.08)
			tween.tween_property(item, "position:y", 0.0, 0.3).set_delay(i * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Hay un enemigo despierto cerca.
func _fighting(run, player) -> bool:
	# El invitado solo tiene marionetas, que no saben si están despiertas: le basta con tenerlas encima.
	var reach := 10.0 if run.client else 14.0
	for f in run.fighters:
		if f.team != 0 and f.is_alive() and (run.client or f.get("awake") == true) \
				and f.global_position.distance_to(player.global_position) < reach:
			return true
	return false


func _vignette(player) -> void:
	var low: float = clampf(1.0 - player.hp / (player.max_hp * 0.35), 0.0, 1.0)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	var hit := 0.55 if player.flash_t > 0.0 else 0.0
	vignette.modulate.a = maxf(hit, low * pulse)


## Aviso animado arriba a la entrada de un logro o premio.
func toast(title: String, text: String) -> void:
	toast_queue.append([title, text])
	if not toast_busy:
		_next_toast()


func _next_toast() -> void:
	if toast_queue.is_empty():
		toast_busy = false
		toast_box.visible = false
		return
	toast_busy = true
	var next: Array = toast_queue.pop_front()
	toast_title.text = str(next[0])
	toast_text.text = str(next[1])
	var h := maxf(62.0, toast_box.get_combined_minimum_size().y)
	toast_box.size = Vector2(420.0, h)
	var target_y := 12.0
	if offer_box.visible:
		target_y = offer_box.offset_bottom + 8.0
	elif boss_box.visible or card.visible:
		target_y = 104.0
	toast_box.offset_left = -210.0
	toast_box.offset_right = 210.0
	toast_box.offset_top = -h - 14.0
	toast_box.offset_bottom = -14.0
	toast_box.modulate.a = 0.0
	toast_box.visible = true
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(toast_box, "modulate:a", 1.0, 0.25)
	tween.tween_property(toast_box, "offset_top", target_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(toast_box, "offset_bottom", target_y + h, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_interval(3.0)
	tween.set_parallel(true)
	tween.tween_property(toast_box, "modulate:a", 0.0, 0.35)
	tween.tween_property(toast_box, "offset_top", target_y - 24.0, 0.35)
	tween.tween_property(toast_box, "offset_bottom", target_y - 24.0 + h, 0.35)
	tween.set_parallel(false)
	tween.tween_callback(_next_toast)


func message(text: String) -> void:
	if relay.is_valid():
		relay.call("mensaje", [text])
	message_local(text)


func message_local(text: String) -> void:
	lines.append(text)
	if lines.size() > 5:
		lines.pop_front()
	feed.text = "\n".join(lines)


func say(who: String, text: String) -> void:
	if relay.is_valid():
		relay.call("habla", [who, text])
	say_local(who, text)


func say_local(who: String, text: String) -> void:
	speech.text = "%s: «%s»" % [who, text]
	speech_t = 4.5


## La ficha del enemigo al que miras; vacía para esconderla.
func show_target(info: Dictionary) -> void:
	card.visible = not info.is_empty()
	if info.is_empty():
		return
	card_name.text = ("◆ %s ◆" if info["fijado"] else "%s") % info["nombre"]
	card_rank.text = info["rango"]
	card_bar.ratio = info["vida"]
	card_traits.text = "Fuerte: %s   ·   Débil: %s" % [info["fuerte"], info["debil"]]
	card_notes.text = " · ".join(info["notas"])
	card_notes.visible = not info["notas"].is_empty()
	card.reset_size()


## Barra grande del comandante, solo mientras dura su combate.
func show_boss(name: String, ratio: float, known := "") -> void:
	boss_box.visible = name != ""
	boss_name.text = name
	boss_bar.ratio = ratio
	boss_lore.text = "Te ha leído: " + known if known != "" else ""
	boss_lore.visible = known != ""


## Letrero grande en el centro: aparece, se queda un momento y se va.
func banner(text: String, color: Color) -> void:
	if relay.is_valid():
		relay.call("letrero", [text, color])
	banner_local(text, color)


func banner_local(text: String, color: Color) -> void:
	banner_label.text = text
	banner_label.add_theme_font_size_override("font_size", 46 if text.length() < 34 else 28)
	banner_label.add_theme_color_override("font_color", color)
	banner_t = 3.4
	create_tween().tween_property(banner_label, "modulate:a", 1.0, 0.6)


func show_prompt(text: String) -> void:
	prompt_label.text = text


func hint(text: String) -> void:
	hint_label.text = text
	hint_t = 6.0


func hint_busy() -> bool:
	return hint_t > 0.0


func _process(delta: float) -> void:
	hint_t -= delta
	if hint_t <= 0.0:
		hint_label.text = ""
	speech_t -= delta
	if speech_t <= 0.0:
		speech.text = ""
	if banner_t > 0.0:
		banner_t -= delta
		if banner_t <= 0.0:
			create_tween().tween_property(banner_label, "modulate:a", 0.0, 0.8)
