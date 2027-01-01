## Música de fondo: cambia de pista con un fundido. Las pistas salen de tools/musica.py.
extends Node

const DIR := "res://assets/musica/"
const LOOPED := ["menu", "asalto", "jefe"]
const Settings = preload("res://src/core/settings.gd")
const VOLUME := -12.0

var current := ""
var player: AudioStreamPlayer
var fading: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	add_child(player)


## En la segunda fase de un comandante la pista se acelera y sube.
func rage() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(player, "pitch_scale", 1.09, 1.5)
	tween.tween_property(player, "volume_db", Settings.db("vol_musica", VOLUME) + 3.0, 1.5)


func play(track: String) -> void:
	player.pitch_scale = 1.0
	if track == current:
		return
	current = track
	_start(true)


func enabled() -> bool:
	return Settings.get_value("musica")


func toggle() -> void:
	Settings.put("musica", not enabled())
	_start(false)


## Tras cambiar el volumen en Opciones.
func refresh() -> void:
	player.volume_db = Settings.db("vol_musica", VOLUME)


func _start(fade: bool) -> void:
	if fading:
		fading.kill()
		fading = null
	if not enabled() or current == "":
		player.stop()
		return
	var stream: AudioStreamWAV = load(DIR + current + ".wav")
	if current in LOOPED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	if fade and player.playing:
		fading = create_tween()
		fading.tween_property(player, "volume_db", -40.0, 0.5)
		fading.tween_callback(_swap.bind(stream))
		fading.tween_property(player, "volume_db", Settings.db("vol_musica", VOLUME), 0.8)
	else:
		_swap(stream)
		refresh()


func _swap(stream: AudioStreamWAV) -> void:
	player.stream = stream
	player.play()
