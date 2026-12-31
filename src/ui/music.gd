## Música de fondo: cambia de pista con un fundido. Las pistas salen de tools/musica.py.
extends Node

const DIR := "res://assets/musica/"
const LOOPED := ["menu", "asalto", "jefe"]
const VOLUME := -12.0
const SETTINGS := "user://ajustes.cfg"

var current := ""
var enabled := true
var player: AudioStreamPlayer
var fading: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(SETTINGS) == OK:
		enabled = bool(config.get_value("sonido", "musica", true))
	player = AudioStreamPlayer.new()
	add_child(player)


func play(track: String) -> void:
	if track == current:
		return
	current = track
	_start(true)


func toggle() -> void:
	enabled = not enabled
	var config := ConfigFile.new()
	config.set_value("sonido", "musica", enabled)
	config.save(SETTINGS)
	_start(false)


func _start(fade: bool) -> void:
	if fading:
		fading.kill()
		fading = null
	if not enabled or current == "":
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
		fading.tween_property(player, "volume_db", VOLUME, 0.8)
	else:
		_swap(stream)
		player.volume_db = VOLUME


func _swap(stream: AudioStreamWAV) -> void:
	player.stream = stream
	player.play()
