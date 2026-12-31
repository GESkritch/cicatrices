## Sala de amigos: crear, encontrar y preparar el próximo asalto.
extends Control

const Style = preload("res://src/ui/style.gd")
const Invite = preload("res://src/net/invite.gd")
const Updater = preload("res://src/ui/updater.gd")

signal closed
signal start_requested(resume: bool)

var net
var can_resume := false
var page := "inicio"
var _outer: VBoxContainer
var _status_label: RichTextLabel
var _invite_label: Label
var _ping_label: Label
var _roster_grid: GridContainer
var _room_list: VBoxContainer
var _room_stamp := ""
var _refresh_t := 0.0
var _manual_box: VBoxContainer
var _manual_open := false
var mode := "cooperativo"
var mode_label: Label
var start_button: Button
var resume_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	if net:
		net.status.connect(_on_status)
		net.lobby_changed.connect(_on_lobby_changed)
		net.invite_ready.connect(_on_invite_ready)
	if net and net.role == "anfitrion":
		mode = net.room_mode
		show_host()
	elif net and net.role == "invitado":
		mode = net.room_mode
		show_wait()
	else:
		show_home()


func show_home() -> void:
	if net and net.role == "":
		net.stop_discovery()
	page = "inicio"
	_invite_label = null
	_roster_grid = null
	_room_list = null
	var body := _build_base("Jugar con amigos", "Asalta fortalezas en equipo. Una sala admite hasta cuatro jugadores.")
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 28)
	body.add_child(cards)
	var create := _large_button("CREAR SALA\n\nInvita hasta tres amigos", 28, Vector2(360, 220))
	create.pressed.connect(_create_room)
	cards.add_child(create)
	var join_button := _large_button("UNIRME\n\nUsa una invitación o busca en tu red", 28, Vector2(360, 220))
	join_button.pressed.connect(show_join)
	cards.add_child(join_button)
	_add_footer(body, "Volver", _leave)


func show_host() -> void:
	page = "anfitrion"
	var body := _build_base("Tu sala", "Comparte la invitación y espera a tu equipo. El anfitrión elige el modo.")
	var invitation_card := _card()
	var invite_stack := VBoxContainer.new()
	invite_stack.add_theme_constant_override("separation", 8)
	invitation_card.add_child(invite_stack)
	_invite_label = Style.label("Preparando invitación…", 25, Style.BONE, true)
	_invite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invite_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invite_stack.add_child(_invite_label)
	var copy_button := _button("Copiar invitación", _copy_invite)
	copy_button.custom_minimum_size = Vector2(250, 48)
	copy_button.size_flags_horizontal = SIZE_SHRINK_CENTER
	invite_stack.add_child(copy_button)
	var note := Style.label("En tu misma wifi te verán en la lista sin escribir nada; desde otra casa, mándales la invitación.", 15, Style.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	invite_stack.add_child(note)
	body.add_child(invitation_card)
	_roster_grid = GridContainer.new()
	_roster_grid.columns = 4
	_roster_grid.add_theme_constant_override("h_separation", 12)
	_roster_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(_roster_grid)
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	mode_label = Style.label("Modo:", 18, Style.BONE, true)
	mode_row.add_child(mode_label)
	var mode_picker := OptionButton.new()
	mode_picker.add_item("Cooperativo", 0)
	mode_picker.add_item("PvP · todos contra todos", 1)
	mode_picker.select(1 if mode == "pvp" else 0)
	mode_picker.item_selected.connect(_set_mode)
	mode_picker.disabled = not net or net.role != "anfitrion"
	mode_row.add_child(mode_picker)
	body.add_child(mode_row)
	_ping_label = Style.label("Ping: —", 14, Style.DIM)
	_ping_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_ping_label)
	var firewall := Style.label("Si Windows pregunta por el cortafuegos, permite el acceso a Cicatrices.", 14, Style.DIM)
	firewall.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(firewall)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	start_button = _button("Empezar PvP" if mode == "pvp" else "Empezar asalto", func(): _request_start(false))
	start_button.custom_minimum_size = Vector2(220, 50)
	actions.add_child(start_button)
	if can_resume and mode != "pvp":
		resume_button = _button("Continuar asalto guardado", func(): _request_start(true))
		resume_button.custom_minimum_size = Vector2(280, 50)
		actions.add_child(resume_button)
	var close_button := _button("Cerrar sala", _leave)
	close_button.custom_minimum_size = Vector2(160, 50)
	actions.add_child(close_button)
	body.add_child(actions)
	_refresh_roster()
	_refresh_invite()


func show_join() -> void:
	page = "unirme"
	if net:
		net.start_discovery()
	_manual_open = false
	var body := _build_base("Unirme a una sala", "Busca una partida o pega la invitación que te mandaron.")
	var clipboard_text := DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else ""
	var clipboard := Invite.decode(clipboard_text)
	if not clipboard.is_empty():
		var invite_button := _large_button("ENTRAR CON LA INVITACIÓN QUE COPIASTE", 22, Vector2(620, 76))
		invite_button.pressed.connect(func(): _join_invite(clipboard))
		invite_button.size_flags_horizontal = SIZE_SHRINK_CENTER
		body.add_child(invite_button)
	var lan_title := Style.label("Partidas en tu red", 22, Style.BONE, true)
	lan_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(lan_title)
	_room_list = VBoxContainer.new()
	_room_list.add_theme_constant_override("separation", 8)
	_room_list.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(_room_list)
	var typed := LineEdit.new()
	typed.name = "Invite"
	typed.placeholder_text = "Escribe o pega el código (XXXX-XXXX)"
	typed.custom_minimum_size = Vector2(420, 44)
	typed.size_flags_horizontal = SIZE_SHRINK_CENTER
	typed.text_submitted.connect(_join_text)
	body.add_child(typed)
	var go := _button("Entrar con ese código", func(): _join_text(typed.text))
	go.custom_minimum_size = Vector2(260, 44)
	go.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(go)
	var paste := _button("Pegar invitación", _paste_invite)
	paste.custom_minimum_size = Vector2(230, 46)
	paste.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(paste)
	var toggle := _button("Escribir dirección y código a mano", _toggle_manual)
	toggle.custom_minimum_size = Vector2(330, 42)
	toggle.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(toggle)
	_manual_box = VBoxContainer.new()
	_manual_box.visible = false
	_manual_box.add_theme_constant_override("separation", 8)
	var address := LineEdit.new()
	address.name = "Address"
	address.placeholder_text = "Dirección IPv4"
	address.custom_minimum_size = Vector2(360, 42)
	address.size_flags_horizontal = SIZE_SHRINK_CENTER
	_manual_box.add_child(address)
	var room_code := LineEdit.new()
	room_code.name = "Code"
	room_code.placeholder_text = "Código de cuatro cifras"
	room_code.max_length = 4
	room_code.custom_minimum_size = Vector2(360, 42)
	room_code.size_flags_horizontal = SIZE_SHRINK_CENTER
	_manual_box.add_child(room_code)
	var manual_join := _button("Conectar", func(): _join_manual(address.text, room_code.text))
	manual_join.custom_minimum_size = Vector2(180, 44)
	manual_join.size_flags_horizontal = SIZE_SHRINK_CENTER
	_manual_box.add_child(manual_join)
	body.add_child(_manual_box)
	_add_footer(body, "Volver", show_home)
	_refresh_rooms()


func show_wait() -> void:
	page = "espera"
	mode = net.room_mode if net else "cooperativo"
	var body := _build_base("Sala de espera", "Modo: %s. El anfitrión decide cuándo empezar." % ("PvP" if mode == "pvp" else "Cooperativo"))
	_roster_grid = GridContainer.new()
	_roster_grid.columns = 4
	_roster_grid.add_theme_constant_override("h_separation", 12)
	_roster_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(_roster_grid)
	var message := Style.label("Está en un asalto: entrarás en el siguiente" if net and net.in_run() else "El anfitrión empieza cuando quiera", 20, Style.BONE, true)
	message.name = "WaitMessage"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_label = message
	body.add_child(message)
	_ping_label = Style.label("Ping: —", 14, Style.DIM)
	_ping_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_ping_label)
	_add_footer(body, "Salir", _leave)
	_refresh_roster()
	_refresh_ping()


func _build_base(title: String, subtitle: String) -> VBoxContainer:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.014, 0.018, 0.92)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 54)
	margin.add_theme_constant_override("margin_right", 54)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	_outer = VBoxContainer.new()
	_outer.add_theme_constant_override("separation", 10)
	_outer.size_flags_vertical = SIZE_SHRINK_CENTER
	_outer.size_flags_horizontal = SIZE_EXPAND_FILL
	margin.add_child(_outer)
	var heading := Style.label(title, 36, Style.BONE, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outer.add_child(heading)
	_outer.add_child(Style.ornament(500.0))
	var sub := Style.label(subtitle, 16, Style.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outer.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	_outer.add_child(spacer)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 13)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	_outer.add_child(body)
	_status_label = RichTextLabel.new()
	_status_label.bbcode_enabled = true
	_status_label.fit_content = true
	_status_label.scroll_active = false
	_status_label.custom_minimum_size = Vector2(0, 22)
	_status_label.add_theme_color_override("default_color", Style.DIM)
	_status_label.add_theme_font_size_override("normal_font_size", 14)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outer.add_child(_status_label)
	var tween := create_tween()
	modulate.a = 0.0
	tween.tween_property(self, "modulate:a", 1.0, 0.28)
	return body


func _add_footer(body: VBoxContainer, text: String, callback: Callable) -> void:
	var button := _button(text, callback)
	button.custom_minimum_size = Vector2(180, 42)
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(button)


func _large_button(text: String, font_size: int, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", font_size)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return button


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	return button


func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.061, 0.055, 0.86)
	box.border_color = Color(Style.GOLD, 0.58)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 14
	box.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", box)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	return panel


func _create_room() -> void:
	if not net:
		return
	if net.host():
		mode = net.room_mode
		show_host()


func _set_mode(index: int) -> void:
	var requested := "pvp" if index == 1 else "cooperativo"
	if not net or not net.set_room_mode(requested):
		return
	mode = requested
	if is_instance_valid(start_button):
		start_button.text = "Empezar PvP" if mode == "pvp" else "Empezar asalto"
	if is_instance_valid(resume_button):
		resume_button.visible = mode != "pvp"
	if mode == "pvp" and is_instance_valid(mode_label):
		mode_label.text = "Modo: PvP (todos contra todos)"
	elif is_instance_valid(mode_label):
		mode_label.text = "Modo: Cooperativo"
	_refresh_roster()


func _copy_invite() -> void:
	if not net:
		return
	if DisplayServer.get_name() == "headless":
		_on_status("El portapapeles no está disponible en esta pantalla.")
		return
	var text: String = net.invite()
	if text.is_empty():
		_on_status("No se encontró una dirección IPv4 para compartir todavía.")
		return
	DisplayServer.clipboard_set(text)
	_on_status("[color=#b7d58a]¡Copiada![/color]")


func _join_invite(data: Dictionary) -> void:
	if not net:
		return
	if data.has("sala"):
		net.port = data["puerto"]
		if net.join_room(data["sala"]):
			show_wait()
		return
	net.port = data["puerto"]
	var addresses: Array = []
	for room in net.discovered_rooms():  # si su sala se ve en tu red, esa dirección va primero
		if room.get("codigo") == data["codigo"]:
			addresses.append(room.get("direccion"))
	_join(addresses + data["direcciones"], data["codigo"])


func _join_text(text: String) -> void:
	var data := Invite.decode(text)
	if data.is_empty():
		_on_status("Ese código no es válido: revisa que esté completo (8 letras y números).")
		return
	_join_invite(data)


func _paste_invite() -> void:
	if DisplayServer.get_name() == "headless":
		_on_status("El portapapeles no está disponible en esta pantalla.")
		return
	var data := Invite.decode(DisplayServer.clipboard_get())
	if data.is_empty():
		_on_status("El portapapeles no tiene una invitación válida.")
		return
	_join_invite(data)


func _join_manual(address: String, room_code: String) -> void:
	if not address.strip_edges().is_empty() and room_code.length() == 4:
		_join([address.strip_edges()], room_code)
	else:
		_on_status("Escribe una dirección y el código de cuatro cifras.")


func _join(addresses: Array, room_code: String) -> void:
	if net and net.join(addresses, room_code):
		show_wait()


func _toggle_manual() -> void:
	_manual_open = not _manual_open
	if is_instance_valid(_manual_box):
		_manual_box.visible = _manual_open


func _request_start(resume: bool) -> void:
	if net and net.role == "anfitrion":
		if mode == "pvp" and net.roster().size() < 2:
			_on_status("PvP necesita al menos dos jugadores.")
			return
		start_requested.emit(resume)


func _leave() -> void:
	if net:
		net.close()
	closed.emit()


func _refresh_invite() -> void:
	if is_instance_valid(_invite_label) and net:
		var current: String = net.invite()
		_invite_label.text = current if not current.is_empty() else "La invitación aparecerá al detectar una dirección de red."


func _refresh_roster() -> void:
	if not is_instance_valid(_roster_grid) or not net:
		return
	if page == "espera" and is_instance_valid(mode_label):
		mode_label.text = "Modo: %s. El anfitrión decide cuándo empezar." % ("PvP" if net.room_mode == "pvp" else "Cooperativo")
	for child in _roster_grid.get_children():
		child.queue_free()
	for player_slot in 4:
		var found: Dictionary = {}
		for player in net.roster():
			if player.get("slot", -1) == player_slot:
				found = player
				break
		var card := _card()
		card.custom_minimum_size = Vector2(150, 112)
		_roster_grid.add_child(card)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 5)
		card.add_child(stack)
		var index := Style.label("JUGADOR %d" % (player_slot + 1), 12, Style.GOLD)
		index.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(index)
		var name := Style.label(str(found.get("nombre", "Libre")), 18, Style.BONE, true)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(name)
		if not found.is_empty() and player_slot > 0 and net.role == "anfitrion":
			var kick_button := _button("Expulsar", net.kick.bind(player_slot))
			kick_button.custom_minimum_size = Vector2(110, 30)
			stack.add_child(kick_button)
	if is_instance_valid(_ping_label):
		_refresh_ping()
	if is_instance_valid(start_button):
		start_button.disabled = mode == "pvp" and net.roster().size() < 2


func _refresh_ping() -> void:
	if not is_instance_valid(_ping_label) or not net:
		return
	var value: int = net.ping_ms()
	_ping_label.text = "Ping: —" if value < 0 else "Ping: %d ms" % value


func _refresh_rooms() -> void:
	if not is_instance_valid(_room_list) or not net:
		return
	net.refresh_discovery()
	var rooms: Array = net.discovered_rooms()
	var stamp := JSON.stringify(rooms)
	if stamp == _room_stamp:
		return
	_room_stamp = stamp
	for child in _room_list.get_children():
		child.queue_free()
	if rooms.is_empty():
		var empty := Style.label("Buscando salas…", 15, Style.DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_room_list.add_child(empty)
		return
	for room in rooms:
		var room_mode: String = "PvP" if room.get("modo", "cooperativo") == "pvp" else "Cooperativo"
		var label := "%s  ·  %s  ·  %d/4%s" % [room["nombre"], room_mode, room["jugadores"], "  ·  En asalto" if room["en_partida"] else ""]
		var compatible: bool = room["version"] == Updater.current()
		if not compatible:
			label += "  ·  Versión distinta"
		var button := _button(label, func(): _join_discovered(room))
		button.disabled = not compatible
		button.custom_minimum_size = Vector2(520, 46)
		button.size_flags_horizontal = SIZE_SHRINK_CENTER
		_room_list.add_child(button)


func _join_discovered(room: Dictionary) -> void:
	if not net or room.get("version") != Updater.current():
		return
	net.port = room["puerto"]
	_join([room["direccion"]], room["codigo"])


func _on_status(text: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = text


func _on_lobby_changed(_players: Array) -> void:
	_refresh_roster()
	_refresh_invite()
	_refresh_ping()
	if is_instance_valid(start_button):
		start_button.disabled = mode == "pvp" and net.roster().size() < 2


func _on_invite_ready(_text: String) -> void:
	_refresh_invite()


func _process(delta: float) -> void:
	_refresh_t -= delta
	if _refresh_t > 0.0:
		return
	_refresh_t = 0.5
	if page == "anfitrion" or page == "espera":
		_refresh_roster()
		_refresh_invite()
		_refresh_ping()
	elif page == "unirme":
		_refresh_rooms()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if page == "unirme":
			if net and net.role == "invitado":
				net.close()
			show_home()
		else:
			_leave()
		get_viewport().set_input_as_handled()
