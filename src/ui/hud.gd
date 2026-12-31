## Información en pantalla durante el asalto: barra de armas y habilidades abajo,
## tu nivel y compañeros arriba a la izquierda, mapa a la derecha y el enemigo al centro.
extends CanvasLayer

const Bar = preload("res://src/ui/bar.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Slot = preload("res://src/ui/slot.gd")
const Icons = preload("res://src/ui/icons.gd")
const Style = preload("res://src/ui/style.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const Boons = preload("res://src/core/boons.gd")
const Levels = preload("res://src/core/levels.gd")

const SLOT := 54.0
const WIDTH := 512.0  # ancho de la barra inferior

var hp_bar
var st_bar
var fury_bar
var hp_text: Label
var weapon_name: Label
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
var shown_boons := ""
var shown_team := ""


## Iconos de las mejoras elegidas, en fila.
class Chips extends Control:
	const Icons = preload("res://src/ui/icons.gd")
	var ids: Array = []

	func _draw() -> void:
		for i in ids.size():
			var box := Rect2(Vector2((i % 9) * 30, (i / 9) * 30), Vector2(26, 26))
			draw_rect(box, Color(0.05, 0.045, 0.05, 0.85))
			draw_rect(box, Color(0.45, 0.85, 0.55, 0.6), false, 1.0)
			Icons.draw(self, ids[i], box.grow(-4), Color(0.75, 1.0, 0.8))


## Tarjeta de una mejora por elegir.
class BoonCard extends Control:
	const Icons = preload("res://src/ui/icons.gd")
	const Style = preload("res://src/ui/style.gd")
	var id := ""
	var key := ""

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(box, Color(0.045, 0.04, 0.05, 0.93))
		draw_rect(box, Color(Style.GOLD, 0.8), false, 2.0)
		draw_rect(box.grow(-5), Color(Style.GOLD, 0.2), false, 1.0)
		Icons.draw(self, id, Rect2(size.x / 2 - 24, 18, 48, 48), Color(1.0, 0.85, 0.5))
		var badge := Rect2(size.x / 2 - 15, size.y - 34, 30, 24)
		draw_rect(badge, Color(Style.GOLD, 0.9))
		draw_string(get_theme_default_font(), Vector2(badge.position.x, badge.position.y + 18), key,
			HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 17, Color(0.1, 0.06, 0.02))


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
	add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_belt()
	_build_corner()
	_build_center()


## Abajo al centro: vida, resistencia, Furia y las casillas.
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
	flask_slot.key = "H"
	hp_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 50, WIDTH, 18), Color(0.74, 0.13, 0.11))
	st_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 29, WIDTH, 7), Color(0.36, 0.7, 0.34))
	fury_bar = _bar(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 19, WIDTH, 7), Color(0.95, 0.55, 0.1))
	hp_text = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 52, WIDTH, 20), 14, HORIZONTAL_ALIGNMENT_CENTER)
	weapon_name = _label(Control.PRESET_CENTER_BOTTOM, Rect2(left, row - 74, 300, 20), 15)
	weapon_name.add_theme_color_override("font_color", Style.GOLD)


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
	_place(boon_row, Control.PRESET_TOP_LEFT, Rect2(20, 78, 280, 60))
	team = VBoxContainer.new()
	team.add_theme_constant_override("separation", 3)
	_place(team, Control.PRESET_TOP_LEFT, Rect2(20, 146, 220, 200))
	ping_label = _label(Control.PRESET_TOP_LEFT, Rect2(20, 322, 220, 20), 12)
	place_label = _label(Control.PRESET_TOP_RIGHT, Rect2(-520, 12, 500, 44), 15, HORIZONTAL_ALIGNMENT_RIGHT)
	minimap = Minimap.new()
	_place(minimap, Control.PRESET_TOP_RIGHT, Rect2(-190, 60, 170, 150))
	minimap.clip_contents = true
	feed = _label(Control.PRESET_BOTTOM_LEFT, Rect2(20, -190, 350, 176), 14)
	feed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feed.clip_text = true


func _build_center() -> void:
	speech = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -218, 900, 30), 21, HORIZONTAL_ALIGNMENT_CENTER)
	speech.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
	hint_label = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -256, 900, 30), 19, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	prompt_label = _label(Control.PRESET_CENTER, Rect2(-450, 62, 900, 34), 20, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55))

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
	_place(offer_box, Control.PRESET_CENTER_TOP, Rect2(-378, 150, 756, 190))
	var title := Style.label("ELIGE UNA MEJORA", 20, Style.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, -30)
	title.size = Vector2(756, 26)
	offer_box.add_child(title)
	for i in 3:
		var item := BoonCard.new()
		item.position = Vector2(i * 258, 0)
		item.size = Vector2(240, 186)
		item.key = str(i + 4)
		offer_box.add_child(item)
		var text := Style.label("", 14, Style.BONE)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.position = Vector2(12, 70)
		text.size = Vector2(216, 76)
		item.add_child(text)
		offer_cards.append([item, text])
	offer_box.visible = false

	banner_label = _label(Control.PRESET_CENTER, Rect2(-640, -130, 1280, 110), 58, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.add_theme_font_override("font", Style.serif())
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
func refresh(run, player, place: String) -> void:
	hp_bar.ratio = player.hp / player.max_hp
	st_bar.ratio = player.st / player.max_st
	var a = player.abilities
	fury_bar.ratio = a.fury / Abilities.MAX_FURY
	var shown_hp := "%d / %d" % [ceili(player.hp), roundi(player.max_hp)]
	if player.shield > 0.0:
		shown_hp += "   (+%d de escudo)" % ceili(player.shield)
	hp_text.text = shown_hp
	weapon_name.text = player.weapon["nombre"]
	for i in weapon_slots.size():
		var s = weapon_slots[i]
		var id: String = player.weapons[i] if i < player.weapons.size() else ""
		s.icon = id
		s.key = str(i + 1)
		s.active = id == player.weapon_id
		s.refresh()
	for i in skill_slots.size():
		_skill(skill_slots[i], player, player.slots[i] if i < player.slots.size() else "", Abilities.KEYS[i])
	flask_slot.corner = "x%d" % a.flasks
	flask_slot.usable = a.flasks > 0
	flask_slot.active = a.current == "frasco"
	flask_slot.tint = Color(0.55, 1.0, 0.62)
	flask_slot.urgent = a.flasks > 0 and player.hp < player.max_hp * 0.3
	flask_slot.refresh()
	level_label.text = "Nivel %d · %s" % [run.level, Levels.theme(run.level)["nombre"]]
	ash_label.text = "%d de ceniza" % player.ash
	place_label.text = "%s\nSemilla: %s  (C copia)" % [place, run.seed_text]
	var chosen := ",".join(player.boons)
	if chosen != shown_boons:
		shown_boons = chosen
		boon_row.ids = player.boons.duplicate()
		boon_row.queue_redraw()
	_team(run, player)
	_offer(player.offer)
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
	var ping: int = run.net.ping_ms() if run.net else -1
	ping_label.text = "Conexión: %d ms" % ping if ping >= 0 else ""
	var dots: Array = others.map(func(p): return p.global_position)
	if dots != minimap.allies:
		minimap.allies = dots
		minimap.queue_redraw()


func _offer(offer: Array) -> void:
	if offer == shown_offer:
		return
	shown_offer = offer.duplicate()
	offer_box.visible = not offer.is_empty()
	for i in offer_cards.size():
		var item: Control = offer_cards[i][0]
		item.visible = i < offer.size()
		if not item.visible:
			continue
		item.id = offer[i]
		offer_cards[i][1].text = "%s\n%s" % [Boons.DATA[offer[i]][0], Boons.DATA[offer[i]][1]]
		item.queue_redraw()
		# Las tarjetas suben una tras otra.
		item.modulate.a = 0.0
		item.position.y = 26.0
		var tween := item.create_tween().set_parallel()
		tween.tween_property(item, "modulate:a", 1.0, 0.25).set_delay(i * 0.08)
		tween.tween_property(item, "position:y", 0.0, 0.3).set_delay(i * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _vignette(player) -> void:
	var low: float = clampf(1.0 - player.hp / (player.max_hp * 0.35), 0.0, 1.0)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	var hit := 0.55 if player.flash_t > 0.0 else 0.0
	vignette.modulate.a = maxf(hit, low * pulse)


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
func show_boss(name: String, ratio: float, known: Array = []) -> void:
	boss_box.visible = name != ""
	boss_name.text = name
	boss_bar.ratio = ratio
	boss_lore.text = "Te ha leído: " + "; ".join(known) if not known.is_empty() else ""
	boss_lore.visible = not known.is_empty()


## Letrero grande en el centro: aparece, se queda un momento y se va.
func banner(text: String, color: Color) -> void:
	if relay.is_valid():
		relay.call("letrero", [text, color])
	banner_local(text, color)


func banner_local(text: String, color: Color) -> void:
	banner_label.text = text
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
