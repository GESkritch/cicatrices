## La barrita de vida sobre la cabeza de un enemigo. Siempre mira a la cámara.
extends Node3D

const WIDTH := 100

var back: Sprite3D
var fill: Sprite3D
var shown := -1.0


static func _white() -> ImageTexture:
	var image := Image.create(WIDTH, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


func _init() -> void:
	var texture := _white()
	back = _strip(texture, Color(0.02, 0.02, 0.03, 0.85), 0, Vector2(1.06, 1.6))
	fill = _strip(texture, Color(0.9, 0.18, 0.14), 1, Vector2.ONE)
	fill.region_enabled = true


func _strip(texture: Texture2D, color: Color, priority: int, stretch: Vector2) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.modulate = color
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.013
	sprite.centered = false
	sprite.offset = Vector2(-WIDTH / 2.0, -4.0)
	sprite.scale = Vector3(stretch.x, stretch.y, 1.0)
	sprite.render_priority = priority
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	return sprite


## `special`: capitán o élite, en dorado.
func set_health(ratio: float, special: bool) -> void:
	var value := clampf(ratio, 0.01, 1.0)
	if is_equal_approx(value, shown):
		return
	shown = value
	fill.region_rect = Rect2(0, 0, ceilf(WIDTH * value), 8)
	fill.modulate = Color(1.0, 0.68, 0.15) if special else Color(0.9, 0.18, 0.14)
