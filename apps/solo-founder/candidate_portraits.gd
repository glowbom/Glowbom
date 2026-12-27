extends RefCounted
## Each face uses the full UV range expected by the circular avatar shader.
const Config := preload("res://custom_config.gd")
const SHEET := preload("res://art/candidates.png")
const REGIONAL := preload("res://art/regional_candidates.png")

static func texture(person: Dictionary) -> Texture2D:
	var portrait := Config.image(person.get("portrait",""))
	if portrait:
		return portrait
	var tree := Engine.get_main_loop()
	var faces: Array = tree.get_meta(&"solo_founder_candidates",[])
	if faces.is_empty():
		tree.set_meta(&"solo_founder_candidates",faces)
		var sheet := SHEET.get_image()
		var size := sheet.get_size()/2
		for i in 4:
			var origin := Vector2i(i%2,i>>1)*size
			var face := sheet.get_region(Rect2i(origin,size))
			face.generate_mipmaps()
			faces.append(ImageTexture.create_from_image(face))
		var regional := REGIONAL.get_image()
		size = regional.get_size()/Vector2i(4,2)
		for i in 8:
			var face := regional.get_region(Rect2i(Vector2i(i%4,i>>2)*size,size))
			face.generate_mipmaps()
			faces.append(ImageTexture.create_from_image(face))
	var row: int = {"drama":1,"brazil":2}.get(person.get("city","sf"),0)
	return faces[row*4+int(person.get("look",0))%4]
