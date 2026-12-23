class_name SavePicture
extends RefCounted
## The small picture stored in a save: a PNG of the screen, as base64 text.

const WIDTH := 192


## The last drawn frame, shrunk. "" where nothing is drawn (headless tests).
static func capture(viewport: Viewport) -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return ""
	return encode(image)


static func encode(image: Image) -> String:
	var height := maxi(1, roundi(float(WIDTH) * image.get_height() / image.get_width()))
	image.resize(WIDTH, height, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGB8)
	return Marshalls.raw_to_base64(image.save_png_to_buffer())


## The picture as a texture, or null if there is none or the text is damaged.
static func decode(text: String) -> Texture2D:
	var bytes := Marshalls.base64_to_raw(text) if _looks_like_png(text) else PackedByteArray()
	var image := Image.new()
	if bytes.is_empty() or image.load_png_from_buffer(bytes) != OK:
		return null
	return ImageTexture.create_from_image(image)


## Every PNG starts with the same bytes, so its base64 does too (no engine errors for junk).
static func _looks_like_png(text: String) -> bool:
	return text.begins_with("iVBORw0KGgo") and text.length() % 4 == 0
