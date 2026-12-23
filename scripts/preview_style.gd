class_name PreviewStyle
extends RefCounted
## Patterns for placement previews, so they can be told apart without seeing red and green:
## plain = it can go here, stripes = it can't, dots = only a plan.
## The patterns are drawn in world space, so they line up across tiles and building parts.

enum Pattern { PLAIN, STRIPES, DOTS }

const TEXTURE_SIZE := 32
## World units one repeat of the pattern covers.
const PERIOD := 1.0
## How dark the stripes and dots are, compared with the tint around them.
const DARK := Color(0.2, 0.2, 0.2, 1.0)

static var _textures: Dictionary[Pattern, Texture2D] = {}


static func set_pattern(material: StandardMaterial3D, pattern: Pattern) -> void:
	if pattern == Pattern.PLAIN:
		material.albedo_texture = null
		material.uv1_triplanar = false
		return
	material.albedo_texture = _texture(pattern)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / PERIOD


## Which pattern a material shows. Used by tests.
static func pattern_of(material: StandardMaterial3D) -> Pattern:
	for pattern: Pattern in _textures:
		if material.albedo_texture == _textures[pattern]:
			return pattern
	return Pattern.PLAIN


static func _texture(pattern: Pattern) -> Texture2D:
	if not _textures.has(pattern):
		var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
		for y in TEXTURE_SIZE:
			for x in TEXTURE_SIZE:
				image.set_pixel(x, y, DARK if _is_dark(pattern, x, y) else Color.WHITE)
		image.generate_mipmaps()
		_textures[pattern] = ImageTexture.create_from_image(image)
	return _textures[pattern]


static func _is_dark(pattern: Pattern, x: int, y: int) -> bool:
	var half := int(TEXTURE_SIZE / 2.0)
	if pattern == Pattern.STRIPES:
		return (x + y) % half < int(half / 2.0)
	var centre := Vector2(half, half) / 2.0
	var in_square := Vector2(x % half, y % half) + Vector2(0.5, 0.5)
	return in_square.distance_to(centre) < TEXTURE_SIZE * 0.14
