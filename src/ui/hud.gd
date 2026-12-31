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


func _ready() -> void:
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


func _process(delta: float) -> void:
	speech_t -= delta
	if speech_t <= 0.0:
		speech.text = ""
