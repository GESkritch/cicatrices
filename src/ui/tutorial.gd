## Minitutorial: un paso cada vez, que se cumple haciéndolo. Se salta con F1.
extends CanvasLayer

const Style = preload("res://src/ui/style.gd")
const Keys = preload("res://src/core/keys.gd")
const Settings = preload("res://src/core/settings.gd")

var player
var step := 0
var held := 0.0  # cuánto lleva cumplido el paso actual
var waiting := 0.0  # pausa entre un paso cumplido y el siguiente
var from := Vector3.ZERO
var panel: PanelContainer
var title: Label
var body: Label
var steps: Array = []


func _ready() -> void:
	layer = 4
	steps = [
		["Moverte", "Camina con %s %s %s %s y mira con el ratón." % [Keys.label("adelante"), Keys.label("izquierda"),
			Keys.label("atras"), Keys.label("derecha")], func(): return player.global_position.distance_to(from) > 4.0],
		["Atacar", "Pega con %s. Con %s das un golpe fuerte." % [Keys.label("atacar"), Keys.label("fuerte")],
			func(): return player.state == "ataque"],
		["Esquivar", "Pulsa %s para rodar fuera de un golpe. Gasta resistencia (la barra verde)." % Keys.label("esquivar"),
			func(): return player.state == "esquiva"],
		["Bloquear", "Mantén %s para cubrirte. Justo antes del golpe, lo desvías." % Keys.label("bloquear"),
			func(): return player.blocking],
		["Habilidades", "Pegar llena tu Furia. Úsala con %s, %s, %s y %s." % [Keys.label("hab1"), Keys.label("hab2"),
			Keys.label("hab3"), Keys.label("hab4")], func(): return player.state == "especial"],
		["Los enemigos", "Brillan en rojo antes de pegar: esquiva o bloquea. En violeta no se bloquea. %s bebe un frasco." % Keys.label("frasco"), null],
		["Tu meta", "Vence al comandante. Después se abre un portal: crúzalo con %s cuando quieras. Lo que hagas, lo recuerdan." % Keys.label("usar"), null],
	]
	panel = PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.04, 0.035, 0.045, 0.92)
	look.border_color = Color(Style.GOLD, 0.8)
	look.border_width_left = 4
	look.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", look)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_left = -360
	panel.offset_right = -20
	panel.offset_top = -80
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	title = Style.label("", 18, Style.GOLD, true)
	rows.add_child(title)
	body = Style.label("", 14, Style.BONE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 316
	rows.add_child(body)
	rows.add_child(Style.label("F1 para saltar el tutorial", 11, Style.DIM))
	if player:
		from = player.global_position
	_show_step()


func _show_step() -> void:
	held = 0.0
	title.text = "%d/%d  ·  %s" % [step + 1, steps.size(), steps[step][0]]
	title.add_theme_color_override("font_color", Style.GOLD)
	body.text = steps[step][1]
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.35)


func finish() -> void:
	Settings.put("tutorial_visto", true)
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_F1:
		finish()


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		# El invitado recibe su personaje un poco después de entrar.
		player = get_parent().get("player")
		if is_instance_valid(player):
			from = player.global_position
		return
	if waiting > 0.0:
		waiting -= delta
		if waiting <= 0.0:
			step += 1
			if step >= steps.size():
				finish()
			else:
				_show_step()
		return
	held += delta
	var check = steps[step][2]
	# Los pasos de lectura avanzan solos; los demás, al hacerlo (tras poder leerlos un momento).
	if (check == null and held > 7.0) or (check != null and held > 0.8 and check.call()):
		waiting = 0.7
		title.text = "✔  " + steps[step][0]
		title.add_theme_color_override("font_color", Color(0.5, 1.0, 0.55))
