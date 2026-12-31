## Información en pantalla durante el asalto.
extends CanvasLayer

const Bar = preload("res://src/ui/bar.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Abilities = preload("res://src/actors/abilities.gd")

var hp_bar
var st_bar
var fury_bar
var skills: Array = []
var minimap
var weapon_label: Label
var place_label: Label
var feed: Label
var speech: Label
var target_label: Label
var target_bar
var lines: Array = []
var speech_t := 0.0
var relay: Callable
var offer_label: Label
var hint_label: Label
var hint_t := 0.0
var vignette: TextureRect
var prompt_label: Label
var boss_name: Label
var boss_bar
var banner_label: Label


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
	hp_bar = _bar(Vector2(20, 20), Vector2(300, 22), Color(0.85, 0.15, 0.15))
	st_bar = _bar(Vector2(20, 48), Vector2(240, 16), Color(0.3, 0.75, 0.3))
	weapon_label = _label(Control.PRESET_TOP_LEFT, Rect2(20, 90, 600, 60), 16)
	fury_bar = _bar(Vector2(20, 70), Vector2(240, 14), Color(0.95, 0.55, 0.1))
	for i in Abilities.ORDER.size() + 1:
		skills.append(_label(Control.PRESET_BOTTOM_RIGHT, Rect2(-330, -142 + i * 24, 310, 22), 16, HORIZONTAL_ALIGNMENT_RIGHT))
	place_label = _label(Control.PRESET_TOP_RIGHT, Rect2(-520, 12, 500, 50), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	minimap = Minimap.new()
	_place(minimap, Control.PRESET_TOP_RIGHT, Rect2(-180, 66, 160, 140))
	minimap.clip_contents = true
	feed = _label(Control.PRESET_BOTTOM_LEFT, Rect2(20, -150, 700, 140), 15)
	feed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	speech = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -190, 900, 40), 22, HORIZONTAL_ALIGNMENT_CENTER)
	speech.modulate = Color(1.0, 0.9, 0.6)
	target_label = _label(Control.PRESET_CENTER_TOP, Rect2(-300, 14, 600, 90), 16, HORIZONTAL_ALIGNMENT_CENTER)
	offer_label = _label(Control.PRESET_CENTER_TOP, Rect2(-330, 150, 660, 120), 19, HORIZONTAL_ALIGNMENT_CENTER)
	offer_label.modulate = Color(0.6, 1.0, 0.7)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.02, 0.02, 0.05, 0.82)
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(8)
	offer_label.add_theme_stylebox_override("normal", panel)
	offer_label.visible = false
	hint_label = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-450, -250, 900, 40), 20, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.modulate = Color(0.6, 0.9, 1.0)
	prompt_label = _label(Control.PRESET_CENTER, Rect2(-450, 55, 900, 40), 20, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.modulate = Color(1.0, 0.6, 0.7)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Cambria", "Constantia", "serif"])
	boss_name = _label(Control.PRESET_CENTER_BOTTOM, Rect2(-300, -128, 600, 26), 20, HORIZONTAL_ALIGNMENT_LEFT)
	boss_name.add_theme_font_override("font", serif)
	boss_bar = _bar(Vector2.ZERO, Vector2.ZERO, Color(0.62, 0.08, 0.08))
	_place(boss_bar, Control.PRESET_CENTER_BOTTOM, Rect2(-300, -100, 600, 14))
	boss_bar.visible = false
	banner_label = _label(Control.PRESET_CENTER, Rect2(-640, -90, 1280, 120), 76, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.add_theme_font_override("font", serif)
	banner_label.add_theme_constant_override("outline_size", 14)
	banner_label.modulate.a = 0.0
	target_bar = _bar(Vector2.ZERO, Vector2.ZERO, Color(0.85, 0.4, 0.15))
	_place(target_bar, Control.PRESET_CENTER_TOP, Rect2(-170, 104, 340, 14))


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


func _bar(pos: Vector2, s: Vector2, color: Color) -> Control:
	var b = Bar.new()
	b.position = pos
	b.size = s
	b.color = color
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if s != Vector2.ZERO:
		add_child(b)
	return b


func show_abilities(player) -> void:
	var a = player.abilities
	_show_flask(a)
	fury_bar.ratio = a.fury / Abilities.MAX_FURY
	for i in Abilities.ORDER.size():
		var id: String = Abilities.ORDER[i]
		var info: Dictionary = Abilities.DATA[id]
		var usable: bool = a.ready_to(id)
		var wait: float = a.cooldowns.get(id, 0.0)
		var extra := " (%d)" % ceili(wait) if wait > 0.0 else " · %d" % int(info["coste"])
		skills[i].text = "[%s] %s%s" % [info["tecla"], info["nombre"], extra]
		skills[i].modulate = Color(1.0, 0.85, 0.45) if usable else Color(0.6, 0.6, 0.65)
		if id == "remate" and usable and a.pick(player, id):
			skills[i].text = "[E] ¡REMÁTALO!"
			skills[i].modulate = Color(1.0, 0.35, 0.2)


func _show_flask(a) -> void:
	skills[-1].text = "[H] Frasco de cura × %d" % a.flasks
	skills[-1].modulate = Color(0.55, 1.0, 0.6) if a.flasks > 0 else Color(0.6, 0.6, 0.65)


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


func show_target(text: String, ratio: float) -> void:
	target_label.text = text
	target_bar.visible = text != ""
	target_bar.ratio = ratio


func show_offer(offer: Array, data: Dictionary) -> void:
	offer_label.visible = not offer.is_empty()
	if offer.is_empty():
		return
	var text := "ELIGE UNA MEJORA"
	for i in offer.size():
		text += "\n[%d]  %s — %s" % [i + 4, data[offer[i]][0], data[offer[i]][1]]
	offer_label.text = text


func show_health(player) -> void:
	var low: float = clampf(1.0 - player.hp / (player.max_hp * 0.35), 0.0, 1.0)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
	var hit := 0.55 if player.flash_t > 0.0 else 0.0
	vignette.modulate.a = maxf(hit, low * pulse)


## Barra grande del comandante, solo mientras dura su combate.
func show_boss(name: String, ratio: float) -> void:
	boss_name.text = name
	boss_bar.visible = name != ""
	boss_bar.ratio = ratio
	# Los mensajes de la izquierda se estrechan para no pisar la barra.
	feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if name != "" else TextServer.AUTOWRAP_OFF
	feed.offset_right = feed.offset_left + (310.0 if name != "" else 700.0)


## Letrero grande en el centro: aparece despacio y se queda.
func banner(text: String, color: Color) -> void:
	if relay.is_valid():
		relay.call("letrero", [text, color])
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", color)
	create_tween().tween_property(banner_label, "modulate:a", 1.0, 0.9)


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
