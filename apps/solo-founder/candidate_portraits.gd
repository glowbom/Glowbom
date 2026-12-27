extends RefCounted
## Each face uses the full UV range expected by the circular avatar shader.
const Config := preload("res://custom_config.gd")
const SHEET := preload("res://art/candidates.png")
static var _photos: Array[Texture2D] = []

static func texture(person: Dictionary) -> Texture2D:
	var portrait := Config.image(person.get("portrait",""))
	if portrait:
		return portrait
	if _photos.is_empty():
		var sheet := SHEET.get_image()
		var size := sheet.get_size()/2
		for i in 4:
			var origin := Vector2i(i%2,i>>1)*size
			var face := sheet.get_region(Rect2i(origin,size))
			face.generate_mipmaps()
			_photos.append(ImageTexture.create_from_image(face))
	return _photos[int(person.get("look",0))%4]
