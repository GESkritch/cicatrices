## Menús, pausa y paso de una pantalla a otra.
extends Node

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Model = preload("res://src/actors/model.gd")
const Music = preload("res://src/ui/music.gd")
const Updater = preload("res://src/ui/updater.gd")

const HELP := """Asalta la fortaleza, llega a la sala del comandante y derrótalo.
Los enemigos recuerdan: quién te venció, a quién heriste y quién huyó.
Si mueres, quien te mató toma el mando y la fortaleza cambia.

[b]Controles[/b]
W A S D  moverte        Shift  correr
Ratón  mirar            Tab o botón central  fijar enemigo
Clic izquierdo  atacar (repite para combinar)
Clic derecho  bloquear. Justo antes del golpe = desvío
Espacio  esquivar (no recibes daño)
1 2 3  espada, martillo, lanza
C  copiar la semilla    Esc  pausa    M  música

[b]Habilidades[/b] (gastan Furia, que se llena peleando y desviando)
Q  Rompefilas: onda que daña y aturde a tu alrededor
E  Remate: ejecuta a un enemigo muy herido o aturdido
R  Carga del cuervo: te lanzas sobre el enemigo
F  Saeta espectral: disparo a distancia que aturde

[b]Armas[/b]
Espada: rápida, tres golpes seguidos, buen bloqueo.
Martillo: lento y brutal; rompe guardias y no se interrumpe.
Lanza: muy larga y estrecha; floja si el enemigo está encima.

[b]Consejos[/b]
El enemigo brilla en rojo antes de atacar.
Las marcas rojas del suelo no se bloquean: sal o esquiva."""

var chronicle := Chronicle.new()
var run
var screen := ""
var ui: CanvasLayer
var backdrop: Node3D
var statue: Node3D
var seed_field: LineEdit
var music
var updater


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not chronicle.load_file():
		chronicle.new_world(SeedUtil.random_seed_text())
		chronicle.save()
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	music = Music.new()
	add_child(music)
	updater = Updater.new()
	add_child(updater)
	updater.changed.connect(_on_update_changed)
	show_main()


## Fondo del menú: el comandante actual, girando despacio.
func _show_backdrop() -> void:
	_hide_backdrop()
	backdrop = Node3D.new()
	add_child(backdrop)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.05, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.38, 0.55)
	e.glow_enabled = true
	env.environment = e
	backdrop.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -40, 0)
	light.light_color = Color(1.0, 0.75, 0.5)
	backdrop.add_child(light)
	var cam := Camera3D.new()
	cam.position = Vector3(-2.0, 1.8, 8.0)
	cam.fov = 45.0
	backdrop.add_child(cam)
	cam.current = true
	statue = Model.new()
	backdrop.add_child(statue)
	var c: Dictionary = chronicle.commander()
	statue.setup({"cuerpo": c["cuerpo"], "color": Color(EnemyGen.COLORS[c["color"]]), "cicatrices": c["heridas"],
		"capitan": true, "comandante": true})
	statue.equip(c["arma"], false)
	statue.rotation.y = PI
	statue.play("2H_Melee_Idle")


func _hide_backdrop() -> void:
	if backdrop:
		backdrop.free()
		backdrop = null


func _process(delta: float) -> void:
	if backdrop and statue:
		statue.rotation.y += delta * 0.25


func _clear() -> void:
	for n in ui.get_children():
		n.free()


## Panel con título, texto opcional y botones [texto, acción].
func _panel(title: String, text: String, buttons: Array, with_seed := false, centered := false) -> void:
	_clear()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55 if run else 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(shade)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	ui.add_child(box)
	var wide := 760 if text.length() > 200 else 520
	box.set_anchors_preset(Control.PRESET_CENTER if centered else Control.PRESET_CENTER_LEFT)
	box.offset_left = -wide / 2 if centered else 60
	box.offset_right = box.offset_left + wide
	box.offset_top = -330
	box.offset_bottom = 330
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 44)
	head.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	box.add_child(head)
	if text != "":
		var body := RichTextLabel.new()
		body.bbcode_enabled = true
		body.text = text
		body.fit_content = text.length() < 500
		body.custom_minimum_size = Vector2(wide, 0 if text.length() < 500 else 430)
		box.add_child(body)
	if with_seed:
		seed_field = LineEdit.new()
		seed_field.placeholder_text = "Semilla (vacía = al azar)"
		box.add_child(seed_field)
	for b in buttons:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(320, 36)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.pressed.connect(b[1], CONNECT_DEFERRED)
		box.add_child(button)


func show_main() -> void:
	screen = "menu"
	_end_run()
	_show_backdrop()
	music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fort: Dictionary = chronicle.data["fortaleza"]
	var text := "%s, nivel %d. Manda [color=#ffcc55]%s[/color].\nVictorias: %d · Muertes: %d" % [fort["nombre"], fort["nivel"],
		chronicle.commander()["nombre"], chronicle.data["victorias"], chronicle.data["muertes"]]
	var buttons: Array = []
	if chronicle.data["asalto"]:
		buttons.append(["Continuar asalto (%s)" % chronicle.data["asalto"]["semilla"], func(): start("", true)])
	buttons.append_array([
		["Nuevo asalto", func(): start(seed_field.text, false)],
		["Los capitanes", show_enemies.bind(show_main)],
		["Historial", show_history.bind(show_main)],
		["Cómo jugar", func(): _panel("Cómo jugar", HELP, [["Volver", show_main]])],
		[_music_label(), func():
			music.toggle()
			show_main()],
		["Borrar crónica", confirm_wipe],
		["Salir", func(): get_tree().quit()],
	])
	match updater.state:
		"hay_nueva":
			buttons.push_front(["Actualizar a " + updater.latest, updater.download])
		"sin_acceso", "fallo":
			buttons.insert(buttons.size() - 1, ["Abrir página de descargas", func(): OS.shell_open(Updater.PAGE)])
	if updater.state != "descargando":
		buttons.insert(buttons.size() - 1, ["Buscar actualizaciones", updater.check])
	else:
		buttons.clear()
	_panel("CICATRICES", text + "\n" + updater.text(), buttons, updater.state != "descargando")


func _on_update_changed() -> void:
	if screen == "menu":
		var typed: String = seed_field.text if is_instance_valid(seed_field) else ""
		show_main()
		if typed != "" and is_instance_valid(seed_field):
			seed_field.text = typed


func confirm_wipe() -> void:
	_panel("¿Borrar la crónica?", "Se pierden los capitanes, sus recuerdos y el historial.", [
		["No, volver", show_main],
		["Sí, empezar de cero", func():
			chronicle.new_world(SeedUtil.random_seed_text())
			chronicle.save()
			show_main()],
	])


func show_history(back: Callable) -> void:
	var lines: Array = chronicle.data["historia"].duplicate()
	lines.reverse()
	_panel("Historial", "• " + "\n• ".join(lines), [["Volver", back]])


func show_enemies(back: Callable) -> void:
	var text := ""
	var list: Array = chronicle.data["enemigos"].values()
	list.sort_custom(func(a, b):
		if a["vivo"] != b["vivo"]:
			return a["vivo"]
		return a["id"] == chronicle.data["comandante"])
	for e in list:
		var title: String = "COMANDANTE " if e["id"] == chronicle.data["comandante"] else ""
		text += "[color=#%s][b]%s%s[/b][/color]%s\n" % [EnemyGen.COLORS[e["color"]], title, e["nombre"], "" if e["vivo"] else "  (caído)"]
		text += "  %s · %s · %s · nivel %d\n" % [e["cuerpo"], e["arma"], e["personalidad"], e["nivel"]]
		text += "  Fuerte: %s\n" % (EnemyGen.STRENGTHS[e["fortaleza"]] if e["sabe_fortaleza"] else "sin descubrir")
		text += "  Débil: %s\n" % (EnemyGen.WEAKNESSES[e["debilidad"]] if e["sabe_debilidad"] else "sin descubrir")
		var memory: Array = []
		if int(e["victorias"]) > 0:
			memory.append("te venció %d vez/veces" % e["victorias"])
		if not e["heridas"].is_empty():
			memory.append("lo heriste con: " + ", ".join(e["heridas"]))
		if int(e["huidas"]) > 0:
			memory.append("huyó %d vez/veces" % e["huidas"])
		if not memory.is_empty():
			text += "  Recuerdos: %s\n" % "; ".join(memory)
		for type in ["aliado", "rival"]:
			var names: Array = Relations.of(chronicle.data["relaciones"], e["id"], type).map(func(id): return chronicle.enemy(id)["nombre"])
			if not names.is_empty():
				text += "  %s de: %s\n" % [type.capitalize(), ", ".join(names)]
		text += "\n"
	_panel("Los capitanes", text, [["Volver", back]])


func start(seed_text: String, resume: bool) -> void:
	_end_run()
	_hide_backdrop()
	_clear()
	screen = "juego"
	run = Run.new()
	run.chronicle = chronicle
	run.resume = resume
	var clean := seed_text.strip_edges().to_upper().left(24)
	run.seed_text = clean if clean != "" else SeedUtil.random_seed_text()
	run.ended.connect(_on_run_ended, CONNECT_DEFERRED)
	run.boss_fight.connect(music.play.bind("jefe"))
	music.play("asalto")
	add_child(run)
	if not resume:
		chronicle.log_event("Asaltas %s (semilla %s)." % [chronicle.data["fortaleza"]["nombre"], run.seed_text])
		run.store()
	_capture()


func _capture() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _end_run() -> void:
	get_tree().paused = false
	if run:
		run.free()
		run = null


func _on_run_ended(won: bool, summary: String) -> void:
	var seed_text: String = run.seed_text
	screen = "final"
	_end_run()
	_show_backdrop()
	music.play("victoria" if won else "derrota")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel("VICTORIA" if won else "HAS CAÍDO", summary + "\n\nSemilla del asalto: " + seed_text, [
		["Nuevo asalto", func(): start("", false)],
		["Repetir la misma semilla", func(): start(seed_text, false)],
		["Menú principal", show_main],
	])


func pause() -> void:
	screen = "pausa"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel("Pausa", "Semilla: " + run.seed_text, [
		["Seguir", unpause],
		["Copiar semilla", func(): DisplayServer.clipboard_set(run.seed_text)],
		["Cómo jugar", func(): _panel("Cómo jugar", HELP, [["Volver", pause]], false, true)],
		["Los capitanes", show_enemies.bind(pause)],
		["Historial", show_history.bind(pause)],
		[_music_label(), func():
			music.toggle()
			pause()],
		["Guardar y salir al menú", func():
			run.store()
			show_main()],
	], false, true)


func unpause() -> void:
	screen = "juego"
	_clear()
	get_tree().paused = false
	_capture()


func _music_label() -> String:
	return "Música: sí (M)" if music.enabled else "Música: no (M)"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M \
			and not get_viewport().gui_get_focus_owner() is LineEdit:
		music.toggle()
		if screen == "menu":
			show_main()
		elif screen == "pausa":
			pause()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if screen == "juego" and run and not run.over:
			pause()
		elif screen == "pausa":
			unpause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and run:
		run.store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "juego" and run and not run.over:
		pause()
