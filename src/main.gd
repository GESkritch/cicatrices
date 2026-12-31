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
const Creator = preload("res://src/ui/creator.gd")
const Net = preload("res://src/net/net.gd")
const Check = preload("res://src/net/check.gd")
const Hero = preload("res://src/core/hero.gd")
const Settings = preload("res://src/core/settings.gd")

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
4 5 6  elegir mejora (aparecen al limpiar salas)
C  copiar la semilla    Esc  pausa    M  música

[b]Habilidades[/b] (gastan Furia, que se llena peleando y desviando)
Q  Rompefilas: onda que daña y aturde a tu alrededor
E  Remate: ejecuta a un enemigo muy herido o aturdido
H  Frasco de cura (2; se rellenan en las fuentes)
R  Carga del cuervo: te lanzas sobre el enemigo
F  Saeta espectral: disparo a distancia que aturde

[b]Armas[/b]
Espada: rápida, tres golpes seguidos, buen bloqueo.
Martillo: lento y brutal; rompe guardias y no se interrumpe.
Lanza: muy larga y estrecha; floja si el enemigo está encima.

[b]Con un amigo[/b]
Si uno cae, el otro lo levanta quedándose a su lado.

[b]Consejos[/b]
El enemigo brilla en rojo antes de atacar.
Las marcas rojas del suelo no se bloquean: sal o esquiva."""

var chronicle := Chronicle.new()
var run
var screen := ""
var ui: CanvasLayer
var backdrop: Node3D
var statue: Node3D
var backdrop_camera: Camera3D
var seed_field: LineEdit
var net
var hero: Dictionary
var hero_path := Hero.PATH
var lobby_text := ""
var final_screen: Array = []  # título, texto y botones, para repetirla con un aviso
var update_bar: ProgressBar
var music
var updater


func _ready() -> void:
	name = "Main"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not chronicle.load_file():
		chronicle.new_world(SeedUtil.random_seed_text())
		chronicle.save()
	Settings.load_file()
	Settings.apply_window()
	hero = Hero.load_hero(hero_path)
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	music = Music.new()
	add_child(music)
	net = Net.new()
	net.name = "Net"
	add_child(net)
	net.status.connect(_on_net_status)
	net.guest_joined.connect(_on_guest_joined)
	net.guest_left.connect(_on_guest_left)
	net.host_left.connect(_on_host_left)
	net.world_received.connect(_on_world)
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
	backdrop_camera = cam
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
		statue.rotation.y += delta * (0.6 if screen == "personaje" else 0.25)
	if screen == "actualizar" and updater.state == "descargando" and is_instance_valid(update_bar):
		update_bar.value = updater.progress() * 100.0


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
	box.add_theme_constant_override("separation", 6)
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
	head.add_theme_font_size_override("font_size", 40)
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
		box.add_child(_menu_button(b[0], b[1]))


func _menu_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 34)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(action, CONNECT_DEFERRED)
	return button


func show_main() -> void:
	screen = "menu"
	_end_run()
	net.close()
	_show_backdrop()
	music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fort: Dictionary = chronicle.data["fortaleza"]
	var text := "%s, nivel %d. Manda [color=#ffcc55]%s[/color].\nVictorias: %d · Muertes: %d · Versión %s" % [fort["nombre"], fort["nivel"],
		chronicle.commander()["nombre"], chronicle.data["victorias"], chronicle.data["muertes"], Updater.current()]
	if updater.state == "hay_nueva":
		text += "\n[color=#7dff8a]Hay una versión nueva: %s[/color]" % updater.latest
	var buttons: Array = []
	if chronicle.data["asalto"]:
		buttons.append(["Continuar asalto (%s)" % chronicle.data["asalto"]["semilla"], func(): start("", true)])
	buttons.append_array([
		["Nuevo asalto", func(): start(seed_field.text, false)],
		["Jugar con un amigo", show_coop],
		["Mi personaje", show_creator],
		["Los capitanes", show_enemies.bind(show_main)],
		["Historial", show_history.bind(show_main)],
		["Cómo jugar", func(): _panel("Cómo jugar", HELP, [["Volver", show_main]])],
		["Opciones", show_options.bind(show_main)],
		["Buscar actualizaciones" + (" (¡nueva!)" if updater.state == "hay_nueva" else ""), show_update],
		["Salir", func(): get_tree().quit()],
	])
	_panel("CICATRICES", text, buttons, true)


# --- actualizaciones ---

func show_update() -> void:
	screen = "actualizar"
	updater.check()
	_update_screen()


func _update_screen() -> void:
	var mine := "Tienes la versión %s." % Updater.current()
	var back := ["Volver al menú", show_main]
	update_bar = null
	match updater.state:
		"buscando", "sin_comprobar":
			_panel("Actualizaciones", mine + "\nBuscando...", [back])
		"hay_nueva":
			_panel("Hay una versión nueva: " + updater.latest, mine + "\n\n[b]Notas del parche[/b]\n" + updater.notes.replace("[", "[lb]"),
				[["Actualizar juego", updater.download], ["Ahora no", show_main]])
		"descargando":
			_panel("Actualizando a " + updater.latest, "Descargando. El juego se cerrará y volverá a abrirse solo.", [])
			update_bar = ProgressBar.new()
			update_bar.custom_minimum_size = Vector2(520, 28)
			ui.get_child(ui.get_child_count() - 1).add_child(update_bar)
		"al_dia":
			_panel("Actualizaciones", mine + "\nNo hay ninguna versión nueva: estás al día.", [back])
		"fallo":
			_panel("No se pudo actualizar", mine + "\nPuedes descargarla a mano.",
				[["Abrir página de descargas", func(): OS.shell_open(Updater.PAGE)], back])
		_:
			_panel("Actualizaciones", mine + "\nNo se pudo comprobar. ¿Hay internet?", [["Reintentar", show_update], back])


func _on_update_changed() -> void:
	if screen == "actualizar":
		_update_screen()
	elif screen == "menu":
		var typed: String = seed_field.text if is_instance_valid(seed_field) else ""
		show_main()
		if typed != "":
			seed_field.text = typed


# --- personaje ---

func show_creator() -> void:
	screen = "personaje"
	_clear()
	var creator = Creator.new()
	creator.hero = hero.duplicate()
	backdrop_camera.position = Vector3(-1.3, 1.5, 5.0)  # más cerca para ver los detalles
	statue.rotation.y = PI
	creator.changed.connect(func(look):
		hero = look.duplicate()
		_dress_statue())
	creator.done.connect(func():
		hero = Hero.clean(hero)
		Hero.save_hero(hero, hero_path)
		show_main(), CONNECT_DEFERRED)
	ui.add_child(creator)


func _dress_statue() -> void:
	if not backdrop:
		return
	var turn := statue.rotation.y if statue else PI
	if statue:
		statue.free()
	statue = Model.new()
	backdrop.add_child(statue)
	statue.setup({"heroe": hero})
	statue.equip("espada", true)
	statue.rotation.y = turn
	statue.play("Idle")


# --- con un amigo ---

func show_coop() -> void:
	screen = "amigo"
	net.close()
	lobby_text = ""
	_panel("Jugar con un amigo", "Los dos necesitan la misma versión. Uno crea la sala y el otro se une con la dirección y el código.\nJuegan en la fortaleza del que crea la sala.",
		[["Crear sala", _host_room], ["Unirme a una sala", _show_join], ["Volver", show_main]])


func _host_room() -> void:
	net.hero = hero
	if not net.host():
		_panel("No se pudo", "No se pudo abrir la sala.", [["Volver", show_coop]])
		return
	screen = "sala"
	_room_screen()


func _room_screen() -> void:
	var text := "Código: [b][color=#ffcc55]%s[/color][/b]\n\nEn la misma casa (mismo wifi): [b]%s[/b]" % [net.code, "  o  ".join(Net.local_addresses())]
	if lobby_text != "":
		text += "\n" + lobby_text
	text += "\n\n" + ("[color=#7dff8a]%s está en la sala.[/color]" % net.guest_hero.get("nombre", "Tu amigo") if net.connected() else "Esperando a tu amigo...")
	text += "\nSi Windows pregunta por el cortafuegos, pulsa Permitir."
	var buttons: Array = []
	if net.connected():
		buttons.append(["Empezar asalto", func(): start(seed_field.text, false, true)])
	buttons.append(["Cerrar la sala", show_coop])
	_panel("Tu sala", text, buttons, true)


func _show_join() -> void:
	screen = "unirse"
	lobby_text = ""
	_join_screen("", "")


func _join_screen(address: String, code: String) -> void:
	_clear()
	_panel("Unirme a una sala", lobby_text if lobby_text != "" else "Pídele a tu amigo la dirección y el código.", [])
	var box: VBoxContainer = ui.get_child(ui.get_child_count() - 1)
	var fields: Array = []
	for info in [["Dirección (ej. 192.168.1.20)", address], ["Código de 4 cifras", code]]:
		var field := LineEdit.new()
		field.placeholder_text = info[0]
		field.text = info[1]
		box.add_child(field)
		fields.append(field)
	box.add_child(_menu_button("Conectar", func():
		net.hero = hero
		lobby_text = "Conectando..."
		if not net.join(fields[0].text, fields[1].text):
			lobby_text = "Esa dirección no es válida."
		_join_screen(fields[0].text, fields[1].text)))
	box.add_child(_menu_button("Volver", show_coop))


func _on_net_status(text: String) -> void:
	if screen == "sala":
		lobby_text = text
		var typed: String = seed_field.text if is_instance_valid(seed_field) else ""
		_room_screen()
		seed_field.text = typed


func _on_guest_joined(_look: Dictionary) -> void:
	if screen == "sala":
		_room_screen()


func _on_guest_left() -> void:
	if run:
		run.remove_guest()
	elif screen == "sala":
		_room_screen()


func _on_host_left(reason: String) -> void:
	if screen == "final":
		_panel(final_screen[0], final_screen[1] + "\n\n" + reason, [["Menú principal", show_main]])
		return
	_end_run()
	_show_backdrop()
	music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	screen = "aviso"
	_panel("Partida con un amigo", reason, [["Volver al menú", show_main]])


## En el PC del invitado: el anfitrión empezó el asalto.
func _on_world(received: Dictionary) -> void:
	var world := Check.world(received)
	if world.is_empty():
		net.close()
		_on_host_left("El anfitrión envió datos que no se entienden. Actualicen los dos a la misma versión.")
		return
	_end_run()
	_hide_backdrop()
	_clear()
	screen = "juego"
	run = Run.new()
	run.client = true
	run.net = net
	run.world_data = world
	run.ended.connect(_on_run_ended, CONNECT_DEFERRED)
	run.boss_fight.connect(music.play.bind("jefe"))
	music.play("asalto")
	add_child(run)
	net.run = run
	_capture()


# --- opciones ---

func show_options(back: Callable) -> void:
	var again := show_options.bind(back)
	var on_off := func(value: bool) -> String: return "sí" if value else "no"
	var cycle := func(key: String, step: int, top: int, low: int):
		var next: int = Settings.get_value(key) + step
		Settings.put(key, low if next > top else next)
		music.refresh()
		again.call()
	var flip := func(key: String):
		Settings.put(key, not Settings.get_value(key))
		Settings.apply_window()
		again.call()
	var levels: Array = Settings.DIFFICULTY.keys()
	var buttons: Array = [
		["Dificultad: %s" % Settings.get_value("dificultad"), func():
			Settings.put("dificultad", levels[(levels.find(Settings.get_value("dificultad")) + 1) % levels.size()])
			again.call()],
		["Música: %s (M)" % on_off.call(music.enabled()), func():
			music.toggle()
			again.call()],
		["Volumen de música: %d" % Settings.get_value("vol_musica"), cycle.bind("vol_musica", 1, 10, 0)],
		["Volumen de efectos: %d" % Settings.get_value("vol_efectos"), cycle.bind("vol_efectos", 1, 10, 0)],
		["Sensibilidad del ratón: %d" % Settings.get_value("sensibilidad"), cycle.bind("sensibilidad", 1, 10, 1)],
		["Temblor de cámara: %s" % on_off.call(Settings.get_value("temblor")), flip.bind("temblor")],
		["Calidad gráfica: %s" % Settings.get_value("calidad"), func():
			Settings.put("calidad", "baja" if Settings.get_value("calidad") == "alta" else "alta")
			again.call()],
		["Volver a ver las pistas", func():
			Settings.put("pistas_vistas", "")
			again.call()],
		["Pantalla completa: %s" % on_off.call(Settings.get_value("pantalla_completa")), flip.bind("pantalla_completa")],
	]
	if not run:
		buttons.append(["Borrar crónica", confirm_wipe])
	buttons.append(["Volver", back])
	_panel("Opciones", "La dificultad y la calidad cuentan desde el próximo asalto.", buttons, false, run != null)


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


func start(seed_text: String, resume: bool, together := false) -> void:
	_end_run()
	_hide_backdrop()
	_clear()
	screen = "juego"
	run = Run.new()
	run.chronicle = chronicle
	run.resume = resume
	run.hero = hero
	if together and net.connected():
		run.net = net
		run.guest_hero = net.guest_hero
	var clean := seed_text.strip_edges().to_upper().left(24)
	run.seed_text = clean if clean != "" else SeedUtil.random_seed_text()
	run.ended.connect(_on_run_ended, CONNECT_DEFERRED)
	run.boss_fight.connect(music.play.bind("jefe"))
	music.play("asalto")
	add_child(run)
	if run.net:
		net.run = run
	if not resume:
		chronicle.log_event("Asaltas %s (semilla %s)." % [chronicle.data["fortaleza"]["nombre"], run.seed_text])
		run.store()
	_capture()


func _capture() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _end_run() -> void:
	get_tree().paused = false
	net.run = null
	if run:
		run.free()
		run = null


func _on_run_ended(won: bool, summary: String) -> void:
	var seed_text: String = run.seed_text
	var together: bool = run.net != null
	var guest: bool = run.client
	screen = "final"
	_end_run()
	_show_backdrop()
	music.play("victoria" if won else "derrota")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var buttons: Array = []
	if together and guest:
		summary += "\n\nEl anfitrión puede empezar otro asalto."
	elif together:
		buttons.append(["Otro asalto juntos", func():
			if net.connected():
				start("", false, true)
			else:
				show_main()])
	else:
		buttons.append_array([["Nuevo asalto", func(): start("", false)],
			["Repetir la misma semilla", func(): start(seed_text, false)]])
	buttons.append(["Menú principal", show_main])
	final_screen = ["VICTORIA" if won else "HAS CAÍDO", summary + "\n\nSemilla del asalto: " + seed_text]
	_panel(final_screen[0], final_screen[1], buttons)


func pause() -> void:
	screen = "pausa"
	# Con un amigo el juego sigue: solo se abre el menú y tu personaje se queda quieto.
	if run.net:
		run.player.frozen = true
	else:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var buttons: Array = [
		["Seguir", unpause],
		["Copiar semilla", func(): DisplayServer.clipboard_set(run.seed_text)],
		["Cómo jugar", func(): _panel("Cómo jugar", HELP, [["Volver", pause]], false, true)],
		["Los capitanes", show_enemies.bind(pause)],
		["Historial", show_history.bind(pause)],
		["Opciones", show_options.bind(pause)],
		["Salir de la partida" if run.net else "Guardar y salir al menú", func():
			if not run.net:
				run.store()
			show_main()],
	]
	_panel("Menú (la partida sigue)" if run.net else "Pausa", "Semilla: " + run.seed_text, buttons, false, true)


func unpause() -> void:
	screen = "juego"
	_clear()
	get_tree().paused = false
	if run:
		run.player.frozen = false
	_capture()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_M and not get_viewport().gui_get_focus_owner() is LineEdit:
		music.toggle()
	elif event.physical_keycode == KEY_ESCAPE:
		if screen == "juego" and run and not run.over:
			pause()
		elif screen == "pausa":
			unpause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and run and not run.client:
		run.store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "juego" and run and not run.over:
		pause()
