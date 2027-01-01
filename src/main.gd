## Menús, pausa y paso de una pantalla a otra.
extends Node

const LuxFx = preload("res://src/actors/luxfx.gd")
const Costumes = preload("res://src/actors/boss_costumes.gd")
const Hitch = preload("res://src/core/hitch.gd")
const Looks = preload("res://src/world/looks.gd")
const Reactions = preload("res://src/core/reactions.gd")
const Run = preload("res://src/world/run.gd")
const Portal = preload("res://src/world/portal.gd")
const Tutorial = preload("res://src/ui/tutorial.gd")
const Duel = preload("res://src/world/duel.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")
const Relations = preload("res://src/core/relations.gd")
const SeedUtil = preload("res://src/core/seed_util.gd")
const Model = preload("res://src/actors/model.gd")
const Music = preload("res://src/ui/music.gd")
const Updater = preload("res://src/ui/updater.gd")
const Creator = preload("res://src/ui/creator.gd")
const Net = preload("res://src/net/net.gd")
const Lobby = preload("res://src/ui/lobby.gd")
const Forge = preload("res://src/ui/forge.gd")
const Profile = preload("res://src/core/profile.gd")
const Habits = preload("res://src/core/habits.gd")
const Levels = preload("res://src/core/levels.gd")
const Foes = preload("res://src/core/foes.gd")
const Hero = preload("res://src/core/hero.gd")
const Settings = preload("res://src/core/settings.gd")
const Keys = preload("res://src/core/keys.gd")
const Logros = preload("res://src/core/logros.gd")
const Pacts = preload("res://src/core/pacts.gd")
const Moves = preload("res://src/core/moves.gd")
const Boons = preload("res://src/core/boons.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Body = preload("res://src/actors/body.gd")
const Style = preload("res://src/ui/style.gd")

var chronicle := Chronicle.new()
var run
var horde := false  # el próximo asalto es de Oleadas
var replay_level := 0  # nivel anterior que se está repitiendo (0 = campaña)
var screen := ""
var ui: CanvasLayer
var ghost: TextureRect  # la pantalla anterior, que se desvanece encima de la nueva
var camera_goal := Vector3.ZERO  # la cámara del menú se desliza hasta aquí
var curtain: ColorRect  # el telón que acompaña cada cambio de pantalla
var _shown_screen := ""
var _curtain_tween: Tween
var backdrop: Node3D
var statue: Node3D
var backdrop_camera: Camera3D
var binding_action := ""
var binding_back: Callable
var net
var lobby  # la sala de amigos, mientras está en pantalla
var forge  # La Forja, mientras está en pantalla
var profile := Profile.new()  # lo que conservas entre asaltos (las pruebas le cambian la ruta)
var hero: Dictionary
var hero_path := Hero.PATH
var final_screen: Array = []  # título, texto y botones, para repetirla con un aviso
var update_bar: ProgressBar
var music
var updater
var braziers: Array = []  # luces que titilan en el menú
var clock := 0.0
var practice := false


func _ready() -> void:
	name = "Main"
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not chronicle.load_file():
		chronicle.new_world(SeedUtil.random_seed_text())
		chronicle.save()
	Settings.load_file()
	Settings.apply_window()
	hero = Hero.load_hero(hero_path)
	profile.load_file()
	profile.claim_past(chronicle.level())
	ui = CanvasLayer.new()
	var look := Style.theme()
	ui.child_entered_tree.connect(func(n):
		if n is Control:
			n.theme = look)
	ui.layer = 5
	add_child(ui)
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	curtain = ColorRect.new()
	curtain.color = Color(0, 0, 0, 0)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(curtain)
	ghost = TextureRect.new()
	ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.visible = false
	top.add_child(ghost)
	get_tree().node_added.connect(_liven)
	music = Music.new()
	add_child(music)
	net = Net.new()
	net.name = "Net"
	add_child(net)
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
	camera_goal = Vector3(-2.0, 1.8, 8.0)
	cam.position = camera_goal + Vector3(0.0, 0.35, 1.3)  # entra acercándose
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
	statue.play("2H_Melee_Idle")
	statue.rotation.y = PI  # después de play(), que recoloca el modelo
	_decorate()


## Pedestal, dos braseros y brasas que suben: el escenario detrás del menú.
func _decorate() -> void:
	braziers = []
	var stone := Body.material(Color(0.13, 0.12, 0.13))
	for step in [[1.7, 0.16, -0.08], [2.1, 0.16, -0.24]]:
		var disc := CylinderMesh.new()
		disc.top_radius = step[0]
		disc.bottom_radius = step[0]
		disc.height = step[1]
		disc.material = stone
		var slab := MeshInstance3D.new()
		slab.mesh = disc
		slab.position.y = step[2]
		backdrop.add_child(slab)
	for side in [-2.3, 2.3]:
		Body.box(backdrop, Vector3(0.3, 1.1, 0.3), Vector3(side, 0.25, -0.6), stone)
		Body.box(backdrop, Vector3(0.6, 0.18, 0.6), Vector3(side, 0.88, -0.6), stone)
		backdrop.add_child(_sparks(Vector3(side, 1.05, -0.6), 0.16, 26, 0.9))
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.45, 0.15)
		fire.omni_range = 5.0
		fire.position = Vector3(side, 1.5, -0.4)
		backdrop.add_child(fire)
		braziers.append(fire)
		Looks.flame(backdrop, Vector3(side, 1.2, -0.6), Color(1.0, 0.55, 0.15), 100.0)
	backdrop.add_child(_sparks(Vector3(0, 0.0, 0), 4.0, 40, 0.5))


func _sparks(at: Vector3, width: float, amount: int, speed: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 3.5 if width > 1.0 else 1.2
	p.preprocess = 3.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(width, 0.05, width)
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * (0.02 if width > 1.0 else 0.04)
	flake.material = Body.material(Color(1.0, 0.35, 0.05), 1.6)
	p.mesh = flake
	p.position = at
	return p


func _hide_backdrop() -> void:
	if backdrop:
		backdrop.free()
		backdrop = null


func _process(delta: float) -> void:
	if screen != _shown_screen:
		var from := _shown_screen
		_shown_screen = screen
		_transition(from)
	clock += delta
	if backdrop and is_instance_valid(backdrop_camera):
		backdrop_camera.position = backdrop_camera.position.lerp(camera_goal, 1.0 - exp(-5.0 * delta))
	if screen == "menu" and statue and is_instance_valid(statue):
		statue.rotation.y = PI - 0.3 + 0.3 * sin(clock * 0.45)
	if backdrop:
		for i in braziers.size():
			braziers[i].light_energy = 1.7 + 0.35 * sin(clock * 9.0 + i * 2.0) + 0.2 * sin(clock * 23.0 + i)
	if backdrop and statue and not screen in ["menu", "personaje"]:
		statue.rotation.y += delta * 0.25
	if screen == "actualizar" and updater.state == "descargando" and is_instance_valid(update_bar):
		update_bar.value = updater.progress() * 100.0


## Cada cambio de pantalla se funde desde un color, y los paneles entran deslizándose.
func _transition(from: String) -> void:
	var color := Color.BLACK
	var alpha := 0.85
	var seconds := 0.35
	if screen == "juego":
		if from in ["pausa", "mis_mejoras", "combos"]:
			alpha = 0.4
			seconds = 0.2
		else:  # se llega a un sitio nuevo
			alpha = 1.0
			seconds = 1.1
			if run and not run is Duel and run.player:
				Portal.burst(run, run.player.global_position)
	elif screen == "pausa":
		alpha = 0.35
		seconds = 0.2
	elif screen == "final" and from == "juego":
		color = Color(0.09, 0.05, 0.18) if final_screen[0] == "VICTORIA" else Color(0.25, 0.0, 0.0)
		alpha = 1.0
		seconds = 1.0
	if _curtain_tween:
		_curtain_tween.kill()
	curtain.color = Color(color, alpha)
	_curtain_tween = curtain.create_tween()
	_curtain_tween.tween_property(curtain, "color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	_dissolve(from)
	if screen != "juego":
		var order := 0
		for button in ui.find_children("*", "BaseButton", true, false):
			button.modulate.a = 0.0
			button.create_tween().tween_property(button, "modulate:a", 1.0, 0.22).set_delay(minf(order * 0.03, 0.4))
			order += 1
		for panel in ui.get_children():
			if panel is Container:
				var home: Vector2 = panel.position
				panel.position = home + Vector2(-46, 0)
				panel.create_tween().tween_property(panel, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Funde la imagen de la pantalla que se deja (la última dibujada) sobre la que llega: sin cortes.
func _dissolve(from: String) -> void:
	# Al salir del asalto manda el color del telón (portal o derrota).
	if DisplayServer.get_name() == "headless" or from == "" or (from == "juego" and screen == "final"):
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	ghost.texture = ImageTexture.create_from_image(image)
	ghost.visible = true
	ghost.modulate.a = 1.0
	ghost.pivot_offset = ghost.size / 2.0
	ghost.scale = Vector2.ONE
	var tween := ghost.create_tween().set_parallel()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.3)
	tween.tween_property(ghost, "scale", Vector2.ONE * 1.05, 0.3).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(ghost.hide)


## Todo botón responde: crece al pasar por encima y se hunde al pulsarlo.
func _liven(node: Node) -> void:
	if not node is BaseButton:
		return
	var button: BaseButton = node
	var grow := func(size: float, seconds: float):
		if button.is_inside_tree():
			button.pivot_offset = button.size / 2.0
			button.create_tween().tween_property(button, "scale", Vector2.ONE * size, seconds) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	button.mouse_entered.connect(grow.bind(1.04, 0.14))
	button.mouse_exited.connect(grow.bind(1.0, 0.14))
	button.focus_entered.connect(grow.bind(1.04, 0.14))
	button.focus_exited.connect(grow.bind(1.0, 0.14))
	button.button_down.connect(grow.bind(0.94, 0.07))
	button.button_up.connect(grow.bind(1.04, 0.18))


func _clear() -> void:
	for n in ui.get_children():
		n.free()


## Panel con título, texto opcional y botones [texto, acción] o barras [texto, ajuste, mínimo].
func _panel(title: String, text: String, buttons: Array, centered := false) -> void:
	# La misma pantalla repintada (opciones, pactos...) conserva por dónde ibas.
	var kept := 0
	for old in ui.find_children("*", "ScrollContainer", true, false):
		if old.get_meta("panel", "") == title:
			kept = old.scroll_vertical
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
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Cambria", "Constantia", "serif"])
	head.add_theme_font_override("font", serif)
	head.add_theme_font_size_override("font_size", 46)
	head.add_theme_color_override("font_color", Color(0.86, 0.78, 0.6))
	box.add_child(head)
	if text != "":
		var body := RichTextLabel.new()
		body.bbcode_enabled = true
		body.text = text
		body.fit_content = text.length() < 500
		body.custom_minimum_size = Vector2(wide, 0 if text.length() < 500 else 430)
		box.add_child(body)
	if buttons.size() > 10:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(wide, 420)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 5)
		scroll.add_child(list)
		scroll.set_meta("panel", title)
		box.add_child(scroll)
		for b in buttons:
			list.add_child(_menu_button(b[0], b[1]) if b.size() == 2 else _slider(b[0], b[1], b[2]))
		if kept > 0:
			_scroll_back(scroll, kept)
	else:
		for b in buttons:
			box.add_child(_menu_button(b[0], b[1]) if b.size() == 2 else _slider(b[0], b[1], b[2]))


func _help_text() -> String:
	return ("""Asalta la fortaleza, llega a la sala del comandante y derrótalo.
Cada victoria sube el nivel de campaña: enemigos más duros y distintos, y más cosas por desbloquear.
Los enemigos recuerdan quién te venció, a quién heriste, quién huyó... y cómo peleas.

[b]Controles[/b]
%s %s %s %s  moverte        %s  correr
Ratón  mirar            %s o %s  fijar enemigo
%s  atacar (repite para combinar); mantén esta entrada para un golpe cargado
      Atacar corriendo, justo al salir de una esquiva o tras bloquear hace un golpe distinto
%s  golpe fuerte (o %s durante un ataque)
%s  bloquear. Justo antes del golpe = desvío
%s  esquivar (no recibes daño)
%s %s %s  tus tres armas
%s %s %s %s  tus cuatro habilidades (gastan Furia, que se llena peleando y desviando)
%s  frasco de cura (se rellena en las fuentes)
%s %s %s  elegir mejora (aparecen al limpiar salas)
%s  abrir cofres, leer pergaminos y usar el altar de ceniza
Esc  pausa    M  música

[b]Consejos[/b]
El enemigo brilla en rojo antes de atacar. Si brilla en violeta, no se bloquea: esquiva.
Las marcas rojas del suelo no se bloquean: sal o esquiva.
Pegar mucho abre heridas. Junto a una herida, el golpe fuerte salta sobre ella: golpe certero, con premio.
Cada tres niveles ronda un lugarteniente. En Jugar tienes la sala de práctica.
El que huye les cuenta a los demás cómo peleas: cambia de estilo o remátalo.
El comandante también aprende de ti mientras peleas.
Rompe jarrones y busca cofres en los callejones sin salida. Algunos cofres son mímicos.
En «Oleadas» resistes tandas cada vez más duras, solo o con amigos.
Con amigos, si caes sigues mirando a un compañero y puedes señalarle enemigos: les hacen más daño.
A veces hay una sala oculta: rompe las runas violetas repartidas por la fortaleza y después golpea la pared que suena hueca.
Con «Volver a un nivel anterior» repites niveles superados sin mover tu campaña.
El mercader vende objetos; las salas de desafío ofrecen recompensas.
Las cacerías esperan en niveles señalados. La maestría mejora tus armas y los logros pagan ceniza.
Los pactos de ceniza aumentan el reto y la recompensa.

[b]Combinaciones[/b]
Junta dos estados en un enemigo (armas, braseros, mejoras, habilidades o tus amigos) y reaccionan:
{combos}

[b]Premios, rarezas y apuestas[/b]
Las puertas anuncian qué da cada sala al limpiarla: mejora, ceniza o cura. Las mejoras pueden salir raras (azul) o legendarias (doradas). En el pozo puedes apostar ceniza, y en el Reto diario todos juegan el mismo mapa.

[b]Entre asaltos: La Forja[/b]
La ceniza que ganas compra mejoras que se quedan para siempre.
Ahí eliges qué armas y habilidades llevas; al subir de nivel se abren más.

[b]Con amigos (hasta 4)[/b]
Uno crea la sala y copia la invitación; en la misma wifi la sala aparece sola.
La fortaleza se pone más dura cuantos más compañeros se unan.
Si vas por detrás del anfitrión, en su partida tus mejoras de combate igualan las suyas, y cada victoria te sube como mucho un nivel.
Si un compañero cae, levántalo quedándote a su lado.""" % [
		Keys.label("adelante"), Keys.label("atras"), Keys.label("izquierda"), Keys.label("derecha"),
		Keys.label("correr"), Keys.label("fijar"), Keys.label("fijar"), Keys.label("atacar"),
		Keys.label("fuerte"), Keys.label("bloquear"), Keys.label("bloquear"), Keys.label("esquivar"), Keys.label("arma1"), Keys.label("arma2"),
		Keys.label("arma3"), Keys.label("hab1"), Keys.label("hab2"), Keys.label("hab3"), Keys.label("hab4"),
		Keys.label("frasco"), Keys.label("mejora1"), Keys.label("mejora2"), Keys.label("mejora3"), Keys.label("usar")]).format({"combos": Reactions.help()})


## Barra de 0 (o 1) a 10 que se arrastra con el ratón; el número va al lado.
func _slider(text: String, key: String, low: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(320, 34)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var name_label := Label.new()
	name_label.text = text
	name_label.custom_minimum_size.x = 190
	row.add_child(name_label)
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = 10
	bar.value = Settings.get_value(key)
	bar.custom_minimum_size.x = 200
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := Label.new()
	number.text = str(int(bar.value))
	number.custom_minimum_size.x = 30
	row.add_child(number)
	bar.value_changed.connect(func(value: float):
		Settings.put(key, int(value))
		number.text = str(int(value))
		music.refresh())
	return row


func _scroll_back(scroll: ScrollContainer, to: int) -> void:
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = to


func _menu_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 34)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(action, CONNECT_DEFERRED)
	Style.lively(button)
	return button


## Una pantalla de opciones grandes: título de cada una y, debajo, para qué sirve.
func _page(screen_name: String, title: String, entries: Array, back: Callable) -> void:
	screen = screen_name
	_clear()
	var shade := Style.shade()
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	ui.add_child(box)
	box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 64
	box.offset_right = 520
	box.offset_top = 16
	box.offset_bottom = -34
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(Style.label(title, 44, Style.BONE, true))
	box.add_child(Style.ornament(440))
	for entry in entries:
		var button := _menu_button(entry[0], entry[2])
		button.custom_minimum_size = Vector2(440, 38)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(button)
		var about := Style.label("      " + entry[1], 14, Style.DIM)
		box.add_child(about)
	box.add_child(Style.ornament(440))
	var out := _main_button("Volver", back)
	out.custom_minimum_size.x = 440
	box.add_child(out)
	Style.fade_in(box, 0.2)


func show_play() -> void:
	var entries: Array = [["Nuevo asalto", "La campaña: llega hasta el comandante y véncelo.", _new_run]]
	if chronicle.level() > 1:
		entries.append(["Volver a un nivel anterior", "Repite un nivel ya superado sin mover tu campaña.", show_replay.bind(chronicle.level() - 1)])
	entries.append(["Reto diario", "El mismo mapa para todos, una vez al día.", show_daily])
	entries.append(["Oleadas", "Aguanta tandas cada vez más duras.", show_horde])
	entries.append(["Sala de práctica", "Prueba armas y combos con muñecos. No se muere.", func():
		practice = true
		start("", false)])
	if chronicle.level() >= Pacts.UNLOCK:
		var active: Array = Pacts.clean(profile.data.get("pactos", []))
		entries.append(["Pactos de ceniza  ·  %d activos" % active.size(),
			"Reglas más duras a cambio de +%d%% de ceniza." % roundi(Pacts.bonus(active) * 100.0), show_pacts.bind(show_play)])
	_page("jugar", "Jugar", entries, show_main)


func show_records() -> void:
	_page("registro", "Registro", [
		["Los capitanes", "Quién manda en la fortaleza y qué sabes de cada uno.", show_enemies.bind(show_records)],
		["Logros", "Metas que pagan ceniza.", show_achievements.bind(show_records)],
		["Historial", "Lo que ha pasado en tu campaña.", show_history.bind(show_records)]], show_main)


func show_settings() -> void:
	_page("ajustes", "Opciones y ayuda", [
		["Opciones", "Sonido, pantalla, controles y dificultad.", show_options.bind(show_settings)],
		["Cómo jugar", "Controles, combos y consejos.", func(): _panel("Cómo jugar", _help_text(), [["Repetir el tutorial en el próximo asalto", func():
			Settings.put("tutorial_visto", false)
			show_main()], ["Volver", show_settings]])],
		["Buscar actualizaciones", "Versión %s." % Updater.current(), show_update]], show_main)


func show_horde() -> void:
	var best := int(profile.data.get("oleadas", 0))
	_panel("Oleadas", "Rejas cerradas y tandas de enemigos, cada vez más duras. Cada quinta trae un campeón. Entre tanda y tanda se levanta a los caídos y se elige una mejora. Tu campaña no se mueve.\n\nTu marca: %d oleadas." % best,
		[["Solo", func():
			horde = true
			start("", false)], ["Con amigos", func():
			horde = true
			replay_level = 0
			show_lobby()], ["Volver", show_main]])


func show_main() -> void:
	horde = false
	practice = false
	replay_level = 0
	screen = "menu"
	_end_run()
	net.close()
	_show_backdrop()
	music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear()
	var shade := Style.shade()
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	ui.add_child(box)
	box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 64
	box.offset_right = 404
	box.offset_top = 16
	box.offset_bottom = -34
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(Style.label("CICATRICES", 62, Style.BONE, true))
	box.add_child(Style.label("Ellos también recuerdan", 19, Style.GOLD, true))
	box.add_child(Style.ornament(340))

	if chronicle.data["asalto"]:
		var saved_level: int = int(chronicle.data["asalto"].get("nivel", chronicle.level()))
		box.add_child(_main_button("Continuar asalto (nivel %d)" % saved_level, func(): start("", true)))
	box.add_child(_main_button("Jugar", show_play))
	box.add_child(_main_button("Jugar con amigos (hasta 4)", show_lobby))
	box.add_child(Style.ornament(340))
	box.add_child(_main_button("La Forja  ·  %d de ceniza" % profile.ash(), show_forge.bind(show_main)))
	box.add_child(_main_button("Mi personaje", show_creator))
	box.add_child(Style.ornament(340))
	box.add_child(_main_button("Registro", show_records))
	box.add_child(_main_button("Opciones y ayuda" + ("  (¡nueva versión!)" if updater.state == "hay_nueva" else ""), show_settings))
	box.add_child(_main_button("Salir", func(): get_tree().quit()))
	_commander_card()

	var version := Style.label("Versión %s" % Updater.current(), 13, Style.DIM)
	if updater.state == "hay_nueva":
		version.text += "  ·  hay una nueva: %s" % updater.latest
		version.add_theme_color_override("font_color", Color(0.5, 1.0, 0.55))
	ui.add_child(version)
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = 64
	version.offset_top = -30
	version.offset_right = 600
	version.offset_bottom = -8
	Style.fade_in(box, 0.3)


func _main_button(text: String, action: Callable) -> Button:
	var button := _menu_button(text, action)
	button.custom_minimum_size = Vector2(340, 36)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


## Abajo a la derecha: quién manda ahora y cómo va tu historia con la fortaleza.
func _commander_card() -> void:
	var fort: Dictionary = chronicle.data["fortaleza"]
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 2)
	ui.add_child(card)
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.offset_left = -500
	card.offset_right = -40
	card.offset_top = -214
	card.offset_bottom = -26
	card.alignment = BoxContainer.ALIGNMENT_END
	var lines: Array = [["AL MANDO", 14, Style.GOLD, false], [chronicle.commander()["nombre"], 34, Style.BONE, true],
		[fort["nombre"], 18, Style.BONE, true],
		["Nivel de campaña %d  ·  %s" % [chronicle.level(), Levels.theme(chronicle.level())["nombre"]], 17, Style.GOLD, true],
		["Victorias %d  ·  Muertes %d" % [chronicle.data["victorias"], chronicle.data["muertes"]], 15, Style.DIM, false]]
	if chronicle.data.has("brasa_caida"):
		lines.append(["Tu brasa sigue encendida ahí dentro.", 15, Color(1.0, 0.6, 0.25), false])
	for line in lines:
		var l := Style.label(line[0], line[1], line[2], line[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		card.add_child(l)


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
		show_main()


# --- personaje ---

func show_creator() -> void:
	screen = "personaje"
	_clear()
	var creator = Creator.new()
	creator.hero = hero.duplicate()
	creator.profile = profile
	creator.campaign = chronicle.level()
	camera_goal = Vector3(-1.3, 1.5, 5.0)  # más cerca para ver los detalles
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
	var worn: Dictionary = profile.data["puesto"]
	if not worn.is_empty():
		var lux := LuxFx.new()
		statue.add_child(lux)
		lux.setup(worn, 3.1)
		Costumes.wear_trophies(statue, worn)
	statue.equip("espada", true)
	statue.play("Idle")
	statue.rotation.y = turn  # después de play(), que recoloca el modelo


# --- con amigos ---

func show_lobby() -> void:
	screen = "amigos"
	_end_run()
	if not backdrop:
		_show_backdrop()
		music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear()
	_share_loadout()
	lobby = Lobby.new()
	lobby.net = net
	lobby.can_resume = chronicle.data["asalto"] != null and replay_level == 0 and not horde
	lobby.closed.connect(show_main, CONNECT_DEFERRED)
	lobby.start_requested.connect(func(resume: bool): start("", resume, true, lobby.mode == "pvp"), CONNECT_DEFERRED)
	ui.add_child(lobby)


## El anfitrión monta a cada uno con su aspecto y sus mejoras: hay que mandárselos al día.
func _share_loadout() -> void:
	net.hero = hero
	net.profile = profile.summary()
	net.send_loadout()


func show_forge(back: Callable) -> void:
	screen = "forja"
	_clear()
	forge = Forge.new()
	forge.profile = profile
	forge.closed.connect(func():
		_share_loadout()
		back.call(), CONNECT_DEFERRED)
	ui.add_child(forge)


func _on_guest_left(slot: int) -> void:
	if run:
		run.remove_guest(slot)


func _on_host_left(reason: String) -> void:
	if screen == "final":
		_panel(final_screen[0], final_screen[1] + "\n\n" + reason, [["Menú principal", show_main]])
		return
	_end_run()
	if not backdrop:
		_show_backdrop()
		music.play("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	screen = "aviso"
	_panel("Partida con amigos", reason, [["Volver a intentarlo", show_lobby], ["Volver al menú", show_main]])


## En el PC del invitado: el anfitrión empezó el asalto (net ya revisó los datos).
func _on_world(world: Dictionary) -> void:
	_end_run()
	_hide_backdrop()
	_clear()
	screen = "juego"
	run = Duel.new() if world.get("pvp", false) else Run.new()
	run.client = true
	run.net = net
	if not world.get("pvp", false):
		run.profile = profile
	run.world_data = world
	run.ended.connect(_on_run_ended, CONNECT_DEFERRED)
	run.boss_fight.connect(music.play.bind("jefe"))
	run.boss_rage.connect(music.rage)
	music.play("asalto")
	add_child(run)
	net.run = run
	if not run is Duel:
		_teach()
	_capture()


# --- opciones ---

func show_options(back: Callable) -> void:
	var again := show_options.bind(back)
	var on_off := func(value: bool) -> String: return "sí" if value else "no"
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
		["Volumen de música", "vol_musica", 0],
		["Volumen de efectos", "vol_efectos", 0],
		["Sensibilidad del ratón", "sensibilidad", 1],
		["Temblor de cámara: %s" % on_off.call(Settings.get_value("temblor")), flip.bind("temblor")],
		["Fotogramas: %s" % Settings.get_value("fps"), func():
			Settings.put("fps", Settings.FPS[(Settings.FPS.find(Settings.get_value("fps")) + 1) % Settings.FPS.size()])
			Settings.apply_window()
			again.call()],
		["Calidad gráfica: %s" % Settings.get_value("calidad"), func():
			Settings.put("calidad", "baja" if Settings.get_value("calidad") == "alta" else "alta")
			again.call()],
		["Estilo: %s" % Settings.get_value("estilo"), func():
			Settings.put("estilo", "colorido" if Settings.get_value("estilo") == "sombrío" else "sombrío")
			again.call()],
		["Volver a ver las pistas", func():
			Settings.put("pistas_vistas", "")
			again.call()],
		["Pantalla completa: %s" % on_off.call(Settings.get_value("pantalla_completa")), flip.bind("pantalla_completa")],
		["Controles", show_controls.bind(again)],
		["Registro de tirones", show_hitches.bind(again)],
	]
	if not run:
		buttons.append(["Borrar crónica", confirm_wipe])
	buttons.append(["Volver", back])
	_panel("Opciones", "Dificultad, calidad y estilo cuentan desde el próximo asalto.", buttons, run != null)


func show_hitches(back: Callable) -> void:
	var lines := Hitch.lines()
	var shown := lines.slice(maxi(lines.size() - 14, 0))
	_panel("Registro de tirones", "\n".join(shown) if not shown.is_empty() else "Todavía no se anotó ningún tirón.",
		[["Copiar todo", func():
			DisplayServer.clipboard_set("\n".join(lines))
			show_hitches(back)], ["Volver", back]], run != null)


func show_controls(back: Callable) -> void:
	screen = "controles"
	var buttons: Array = []
	for action in Keys.ACTIONS:
		var id: String = action[0]
		var pair: Array = Keys.bindings.get(id, [action[2], action[3]])
		var shown := Keys.label(id)
		if int(pair[1]) != 0:
			shown += " / " + Keys.label_code(int(pair[1]))
		buttons.append(["%s: %s" % [action[1], shown], _begin_binding.bind(id, back)])
	buttons.append(["Valores de fábrica", func():
		Keys.reset()
		show_controls(back)])
	buttons.append(["Volver", back])
	_panel("Controles", "Elige una acción para cambiar su tecla o botón del mouse.", buttons, run != null)


func _begin_binding(id: String, back: Callable) -> void:
	binding_action = id
	binding_back = back
	screen = "asignando"
	var action_name := ""
	for action in Keys.ACTIONS:
		if action[0] == id:
			action_name = action[1]
			break
	_panel("Controles", "Pulsa una tecla o botón del mouse para «%s» (Esc cancela)." % action_name,
		[["Cancelar", func():
			_cancel_binding()]], run != null)


func _cancel_binding() -> void:
	binding_action = ""
	show_controls(binding_back)


func show_achievements(back: Callable) -> void:
	screen = "logros"
	var owned: Array = profile.data.get("logros", [])
	var stats: Dictionary = profile.data.get("estadisticas", {})
	var lines: Array = []
	for id in Logros.DATA:
		var item: Array = Logros.DATA[id]
		var current: int = int(stats.get(item[2], 0))
		var status := "✓" if id in owned else "%d/%d" % [mini(current, int(item[3])), int(item[3])]
		lines.append("[b]%s[/b]  ·  %s  ·  %s  ·  premio: %d ceniza" %
			[item[0], item[1], status, int(item[4])])
	_panel("Logros", "\n".join(lines), [["Volver", back]], run != null)


func show_pacts(back: Callable) -> void:
	if chronicle.level() < Pacts.UNLOCK:
		back.call()
		return
	screen = "pactos"
	var active: Array = Pacts.clean(profile.data.get("pactos", []))
	var buttons: Array = []
	for id in Pacts.DATA:
		var pact: Array = Pacts.DATA[id]
		var enabled: bool = id in active
		buttons.append(["%s  ·  %s  ·  +%d%% ceniza" %
			["✓" if enabled else "○", pact[0], roundi(float(pact[2]) * 100.0)] + " — " + pact[1],
			_toggle_pact.bind(id, back)])
	buttons.append(["Volver", back])
	_panel("Pactos de ceniza", "Activos: %d  ·  +%d%% ceniza" %
		[active.size(), roundi(Pacts.bonus(active) * 100.0)], buttons, run != null)


func _toggle_pact(id: String, back: Callable) -> void:
	var active: Array = Pacts.clean(profile.data.get("pactos", []))
	if id in active:
		active.erase(id)
	else:
		active.append(id)
	profile.data["pactos"] = active
	profile.save()
	show_pacts(back)


func confirm_wipe() -> void:
	_panel("¿Borrar la crónica?", "Se pierden los capitanes, sus recuerdos, el historial y el nivel de campaña.\nLo comprado y desbloqueado en La Forja se conserva.", [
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
	var known: Array = Habits.describe(chronicle.lore())
	if not known.is_empty():
		text = "[color=#c9a0ff][b]Lo que saben de ti:[/b] %s.\nCambia de armas o de forma de pelear para descolocarlos.[/color]\n\n" % "; ".join(known)
	var list: Array = chronicle.data["enemigos"].values()
	list.sort_custom(func(a, b):
		if a["vivo"] != b["vivo"]:
			return a["vivo"]
		return a["id"] == chronicle.data["comandante"])
	for e in list:
		var title: String = "COMANDANTE " if e["id"] == chronicle.data["comandante"] else ""
		text += "[color=#%s][b]%s%s[/b][/color]%s\n" % [EnemyGen.COLORS[e["color"]], title, e["nombre"], "" if e["vivo"] else "  (caído)"]
		text += "  %s · %s · %s · nivel %d\n" % [e["cuerpo"], e["arma"], e["personalidad"], e["nivel"]]
		var job: String = e.get("tipo", "soldado")
		var extras: Array = e.get("afijos", []).map(func(id): return Foes.AFFIXES[id]["nombre"])
		if job != "soldado" or not extras.is_empty():
			text += "  Es %s %s\n" % [Foes.DATA[job]["nombre"].to_lower(), ", ".join(extras)]
		var don: String = str(e.get("don", ""))
		if EnemyGen.DONES.has(don):
			text += "  Don: %s — %s\n" % [EnemyGen.DONES[don][0], EnemyGen.DONES[don][1]]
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
	text += "[b]Tipos de enemigo[/b]\n"
	var seen_types: Array = []
	for foe in chronicle.data["enemigos"].values():
		var foe_type: String = str(foe.get("tipo", "soldado"))
		if Foes.DATA.has(foe_type) and not foe_type in seen_types:
			seen_types.append(foe_type)
	var seen_level := maxi(chronicle.level(), profile.level())
	for id in Foes.DATA:
		if id == "mimico":
			continue
		if int(Foes.DATA[id]["nivel"]) <= seen_level or id in seen_types:
			text += "[color=#d4a34d]%s[/color]: %s\n" % [Foes.DATA[id]["nombre"], Foes.DATA[id]["consejo"]]
		else:
			text += "??? — aparece en el nivel %d\n" % int(Foes.DATA[id]["nivel"])
	_panel("Los capitanes", text, [["Volver", back]])


func start(seed_text: String, resume: bool, together := false, pvp := false, daily := "") -> void:
	if pvp and (not together or resume or net.role != "anfitrion" or net.room_mode != "pvp" or net.guests().is_empty()):
		return
	_end_run()
	_hide_backdrop()
	_clear()
	screen = "juego"
	run = Duel.new() if pvp else Run.new()
	if not pvp:
		run.chronicle = chronicle
		run.resume = resume
		if daily != "":  # una crónica aparte, que no se guarda ni toca la campaña
			run.daily = daily
			run.chronicle = chronicle.get_script().new()
			run.chronicle.path = ""
			run.chronicle.new_world("DIA " + daily)
			run.chronicle.data["nivel"] = 3
			seed_text = "DIA " + daily
		elif practice and not resume:
			run.practice = true
			run.chronicle = chronicle.get_script().new()
			run.chronicle.path = ""
			run.chronicle.new_world(SeedUtil.random_seed_text())
			run.chronicle.data["nivel"] = chronicle.level()
		elif horde and not resume:
			run.horde = true
			run.chronicle = chronicle.get_script().new()
			run.chronicle.path = ""
			run.chronicle.new_world(SeedUtil.random_seed_text())
			run.chronicle.data["nivel"] = chronicle.level()
		elif replay_level > 0 and not resume:
			run.replay = true
			run.chronicle = chronicle.get_script().new()
			run.chronicle.path = ""
			run.chronicle.new_world(SeedUtil.random_seed_text())
			run.chronicle.data["nivel"] = replay_level
	run.hero = hero
	if pvp:
		run.loadout = profile.summary()
	else:
		run.profile = profile
	if together and net.role == "anfitrion":
		net.hero = hero
		net.profile = profile.summary()
		run.net = net
		run.guests = net.begin_run()
	var clean := seed_text.strip_edges().to_upper().left(24)
	run.seed_text = clean if clean != "" else SeedUtil.random_seed_text()
	run.ended.connect(_on_run_ended, CONNECT_DEFERRED)
	run.boss_fight.connect(music.play.bind("jefe"))
	run.boss_rage.connect(music.rage)
	music.play("asalto")
	add_child(run)
	if run.net:
		net.run = run
	if not resume and not pvp and daily == "" and not run.replay and not run.horde and not run.practice:
		chronicle.log_event("Asaltas %s." % chronicle.data["fortaleza"]["nombre"])
		run.store()
	if run is Run and run.practice:
		run.player.weapons = Weapons.ORDER.slice(0, 3)
		run.player.equip(run.player.weapons[0])
	elif not pvp:
		_teach()
	_capture()


## La primera vez, un minitutorial acompaña el asalto.
func _teach() -> void:
	if DisplayServer.get_name() == "headless" or Settings.get_value("tutorial_visto"):
		return
	var lesson := Tutorial.new()
	lesson.player = run.player
	run.add_child(lesson)


func _capture() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _end_run() -> void:
	if run and not run is Duel:
		run.settle()
	get_tree().paused = false
	net.run = null
	if run:
		run.free()
		run = null


func _on_run_ended(won: bool, summary: String) -> void:
	if run is Duel:
		if net.role == "anfitrion":
			net.end_run()
		_end_run()
		_show_backdrop()
		music.play("victoria")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		final_screen = ["RESULTADOS PvP", summary]
		_show_final([["Volver a la sala", show_lobby], ["Menú principal", show_main]])
		return
	var together: bool = run.net != null
	var guest: bool = run.client
	var level: int = run.level
	screen = "final"
	_end_run()
	if guest:
		# El invitado no tiene la crónica: apunta aquí lo que ganó y hasta dónde llegó.
		if won:
			profile.reach(profile.guest_reach(level))
		profile.save()
	elif together:
		net.end_run()
	_show_backdrop()
	music.play("victoria" if won else "derrota")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var buttons: Array = []
	if together and guest:
		summary += "\n\nEl anfitrión puede empezar otro asalto."
		buttons.append(["Volver a la sala", show_lobby])
	elif together:
		buttons.append_array([["Otro asalto juntos", func():
			if net.role == "anfitrion":
				start("", false, true)
			else:
				show_main()], ["Volver a la sala", show_lobby]])
	else:
		buttons.append(["Otra ronda de oleadas" if horde else ("Nuevo asalto" if replay_level == 0 else "Repetir este nivel"), func(): start("", false)])
	final_screen = ["VICTORIA" if won else "HAS CAÍDO", summary]
	buttons.append(["La Forja (gastar ceniza)", func(): show_forge(_show_final.bind(buttons))])
	buttons.append(["Menú principal", show_main])
	_show_final(buttons)


func _show_final(buttons: Array) -> void:
	screen = "final"
	_panel(final_screen[0], final_screen[1], buttons)


## Repetir un nivel ya superado, solo o con amigos, sin tocar la campaña ni el asalto guardado.
func show_replay(level: int) -> void:
	screen = "niveles"
	var top := chronicle.level() - 1
	level = clampi(level, 1, top)
	var text := "Nivel %d  ·  %s\n\nJuegas de nuevo un nivel ya superado. Tu campaña y tu asalto guardado no cambian; la ceniza, los logros y la maestría sí cuentan, al caer o al vencer." % [level, Levels.theme(level)["nombre"]]
	var buttons: Array = []
	if level > 1:
		buttons.append(["Nivel anterior", show_replay.bind(level - 1)])
	if level < top:
		buttons.append(["Nivel siguiente", show_replay.bind(level + 1)])
	if level > 5:
		buttons.append(["Bajar 5", show_replay.bind(level - 5)])
	if level + 5 <= top:
		buttons.append(["Subir 5", show_replay.bind(level + 5)])
	buttons.append(["Jugar solo", func():
		replay_level = level
		start("", false)])
	buttons.append(["Jugar con amigos", func():
		replay_level = level
		show_lobby()])
	buttons.append(["Volver", show_main])
	_panel("Volver a un nivel", text, buttons)


## El mismo mapa para todos durante el día: se comparan tiempos.
func show_daily() -> void:
	screen = "reto"
	_clear()
	var today := Time.get_date_string_from_system()
	var lines: Array = []
	var days: Array = profile.data["diario"].keys()
	days.sort()
	days.reverse()
	for day in days.slice(0, 8):
		var best: Dictionary = profile.data["diario"][day]
		var spent := "%d:%02d" % [best["tiempo"] / 60, best["tiempo"] % 60]
		lines.append("%s · %s" % [day, "VICTORIA en %s · %d bajas" % [spent, best["bajas"]] if best["gana"]
			else "caíste a los %s · %d bajas" % [spent, best["bajas"]]])
	var text := "Hoy todos juegan la misma fortaleza de nivel 3, sin pactos y en dificultad normal. Compara tu marca con la de tus amigos. No avanza tu campaña; la ceniza, los logros y la maestría sí cuentan."
	text += "\n\nTus mejores marcas:\n" + ("\n".join(lines) if not lines.is_empty() else "Todavía ninguna.")
	_panel("Reto diario · " + today, text, [["Jugar el reto de hoy", func(): start("", false, false, false, today)], ["Volver", show_main]])


## Empezar de cero abandona el asalto guardado y la ceniza que aún no cobraste: se avisa antes.
func _new_run() -> void:
	var saved = chronicle.data["asalto"]
	var pending: int = int(saved.get("ceniza", 0)) if saved else 0
	var bags = saved.get("bolsas") if saved else null
	if bags is Dictionary:  # lo de tus amigos también se perdería
		for amount in bags.values():
			pending += int(amount)
	if pending <= 0:
		start("", false)
		return
	_clear()
	_panel("¿Abandonar el asalto guardado?", "Hay %d de ceniza sin cobrar. Solo se cobra al caer o al vencer; si empiezas de nuevo, se pierde." % pending, [
		["Continuar ese asalto", func(): start("", true)], ["Empezar de nuevo", func(): start("", false)], ["Volver", show_main]])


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
		["Cómo jugar", func(): _panel("Cómo jugar", _help_text(), [["Volver", pause]], true)],
		["Combos", show_combos.bind(pause)],
		["Mis mejoras", show_boons.bind(pause)],
		["Los capitanes", show_enemies.bind(pause)],
		["Historial", show_history.bind(pause)],
		["Opciones", show_options.bind(pause)],
		["Salir de la partida" if run.net else "Guardar y salir al menú", func():
			run.store()
			show_main()],
	]
	if run is Run and run.practice:
		buttons = [["Seguir", unpause], ["Elegir arma", show_weapons],
			["Muñeco que pega: %s" % ("sí" if run.sparring.fighting else "no"), func():
				run.sparring.toggle_fight()
				pause()],
			["Combos", show_combos.bind(pause)], ["Opciones", show_options.bind(pause)],
			["Salir de la práctica", show_main]]
	_panel("Menú (la partida sigue)" if run.net else "Pausa", "", buttons, true)


## Solo en la sala de práctica: cualquier arma pasa a la tecla 1.
func show_weapons() -> void:
	screen = "armas"
	var buttons: Array = []
	for id in Weapons.ORDER:
		buttons.append([Weapons.DATA[id]["nombre"], func():
			run.player.weapons[0] = id
			run.player.equip(id)
			unpause()])
	buttons.append(["Volver", pause])
	_panel("Elegir arma", "", buttons, true)


func show_combos(back: Callable) -> void:
	screen = "combos"
	var lines: Array = []
	for id in run.player.weapons:
		var weapon_name: String = Weapons.DATA.get(id, Weapons.DATA["espada"])["nombre"]
		lines.append("[b]%s[/b]" % weapon_name)
		lines.append_array(Moves.describe(id))
		lines.append("")
	_panel("Combos", "\n".join(lines), [["Volver", back]], true)


func show_boons(back: Callable) -> void:
	screen = "mis_mejoras"
	var lines: Array = []
	for id in run.player.boons:
		if Boons.DATA.has(id):
			lines.append("[b]%s[/b] — %s" % [Boons.DATA[id][0], Boons.DATA[id][1]])
	if lines.is_empty():
		lines.append("Aún no has elegido mejoras en este asalto.")
	_panel("Mis mejoras", "\n".join(lines), [["Volver", back]], true)


func unpause() -> void:
	screen = "juego"
	_clear()
	get_tree().paused = false
	if run:
		run.player.frozen = false
	_capture()


func _unhandled_input(event: InputEvent) -> void:
	if binding_action != "":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode == KEY_ESCAPE:
				_cancel_binding()
				return
			if event.physical_keycode > 0:
				Keys.set_binding(binding_action, event.physical_keycode)
				binding_action = ""
				show_controls(binding_back)
				return
		elif event is InputEventMouseButton and event.pressed:
			Keys.set_binding(binding_action, -event.button_index)
			binding_action = ""
			show_controls(binding_back)
			return
	# En "Mi personaje" está quieto y de frente; se gira arrastrando con el ratón.
	if screen == "personaje" and statue and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		statue.rotation.y += event.relative.x * 0.012
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_M and not get_viewport().gui_get_focus_owner() is LineEdit:
		music.toggle()
	elif event.physical_keycode == KEY_ESCAPE:
		if screen in ["jugar", "registro", "ajustes"]:
			show_main()
		elif screen == "juego" and run and not run.over:
			pause()
		elif screen == "pausa":
			unpause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and run:
		run.settle()
		if run.client:
			profile.save()
		else:
			run.store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "juego" and run and not run.over:
		pause()
