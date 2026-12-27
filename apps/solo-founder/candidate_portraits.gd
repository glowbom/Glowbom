extends RefCounted
## Each face uses the full UV range expected by the circular avatar shader.
const Config := preload("res://custom_config.gd")
const SHEET := preload("res://art/candidates.png")
const REGIONAL := preload("res://art/regional_candidates.png")
const GLOBAL := preload("res://art/global_candidates.png")
const REGIONAL_ROWS := ["drama","brazil"]
const GLOBAL_ROWS := ["nyc","london","stockholm","tokyo","singapore","sydney"]

static func texture(person: Dictionary) -> Texture2D:
	var portrait := Config.image(person.get("portrait",""))
	if portrait:
		return portrait
	var tree := Engine.get_main_loop()
	var faces: Dictionary = tree.get_meta(&"solo_founder_candidates",{})
	if faces.is_empty():
		tree.set_meta(&"solo_founder_candidates",faces)
	var city: String = person.get("city","sf")
	# Only extract the four faces needed for the selected team.
	if not faces.has(city):
		if city in GLOBAL_ROWS:
			faces[city] = _faces(GLOBAL,Vector2i(4,GLOBAL_ROWS.size()),GLOBAL_ROWS.find(city)*4)
		elif city in REGIONAL_ROWS:
			faces[city] = _faces(REGIONAL,Vector2i(4,REGIONAL_ROWS.size()),REGIONAL_ROWS.find(city)*4)
		else:
			faces[city] = _faces(SHEET,Vector2i(2,2),0)
	return faces[city][int(person.get("look",0))%4]

static func _faces(texture_sheet: Texture2D, grid: Vector2i, start: int) -> Array[Texture2D]:
	var sheet := texture_sheet.get_image()
	var size := sheet.get_size()/grid
	var portraits: Array[Texture2D] = []
	for i in range(start,start+4):
		@warning_ignore("integer_division")
		var origin := Vector2i(i%grid.x,i/grid.x)*size
		var face := sheet.get_region(Rect2i(origin,size))
		face.generate_mipmaps()
		portraits.append(ImageTexture.create_from_image(face))
	return portraits
