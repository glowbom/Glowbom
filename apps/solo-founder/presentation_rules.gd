extends RefCounted
## The presentation uses the same joint and inert part vocabulary as the loft.
const Models := preload("res://model_rules.gd")
const Motion := preload("res://motion_rules.gd")
const Scene := preload("res://scene_pack.gd")

static func _line(text: Variant, limit: int) -> bool:
	return text is String and not text.is_empty() and text.length()<=limit and text==text.strip_escapes()

static func _lighting(light: Variant) -> bool:
	if not light is Dictionary:
		return false
	for field in ["ambient","key","rim"]:
		if not Scene._color(light.get(field)):
			return false
	for field in ["energy","fill","rim_energy"]:
		if not Models._num(light.get(field),0,3):
			return false
	for field in ["direction","rim_direction"]:
		var v: Variant = light.get(field)
		if not Models._vec(v,-12,12) or (absf(v[0])+absf(v[2]))<.01:
			return false
	return true

static func _view(view: Variant, path: String) -> String:
	if not view is Dictionary or not Models._vec(view.get("camera"),-10,10) \
			or view.camera[2]<2.5 or not Models._num(view.get("fov"),15,65):
		return path+" needs a camera [x,y,z] within ±10 m, z of at least 2.5 m and a 15–65° field of view."
	if not Models._vec(view.get("sign"),-6,6) or view.sign[2]>0 or not Models._vec(view.get("size"),.15,6,2):
		return path+" needs sign [x,y,z] within ±6 m behind the founder (z ≤ 0) and size [width,height] from 0.15 to 6 m."
	if not Models._vec(view.get("founder"),-2,2) or not Models._num(view.get("yaw"),-360,360):
		return path+" needs founder [x,y,z] within ±2 m and yaw in degrees from -360 to 360."
	if not view.get("pose") is Dictionary:
		return path+" needs a pose object."
	for joint in view.pose:
		var v: Variant = view.pose[joint]
		var degrees: bool = joint in ["body","head"] or str(joint).ends_with("_rotation")
		var limit := 1440 if degrees else 3
		if joint not in Motion.BONES or not v is Array or (not v.is_empty() and not Models._vec(v,-limit,limit)):
			return path+".pose needs a known joint and [] or [x,y,z] within ±%d. See PRESENTATION.txt."%limit
	return ""

static func validate(data: Dictionary, images: Dictionary) -> String:
	if not data.get("badges") is Dictionary:
		return "Use a badges object in presentation.json."
	for id in data.badges:
		var file: Variant = data.badges[id]
		if not id is String or str(int(id))!=id or int(id)<0 or int(id)>15 or \
				not file is String or (file!="" and not images.get(file) is Texture2D):
			return "Use badge IDs 0–15 and an included image path or an empty string in presentation.badges."
	for scene in ["photo","demo"]:
		var part: Variant = data.get(scene)
		var path := "presentation."+str(scene)
		if not part is Dictionary or not part.get("background") is String or \
				(part.background!="" and not images.get(part.background) is Texture2D):
			return path+".background must be empty or name an included PNG or JPEG."
		if not _lighting(part.get("lighting")):
			return path+".lighting needs #RRGGBB colors, energies from 0 to 3 and directions with a horizontal component."
		for field in ["sign","trim","lettering"]:
			if not Scene._color(part.get(field)):
				return path+"."+field+" needs a #RRGGBB color."
		if not part.get("props") is Array or part.props.size()>128:
			return path+".props allows up to 128 parts."
		if part.props:
			var error := Models._file({"parts":part.props},images)
			if error:
				return path+".props "+error
			for prop in part.props:
				if prop.get("joint","root")!="root":
					return path+".props uses static geometry. Omit joint or choose root."
		for key in (["solo","group"] if scene=="photo" else ["wide","strip"]):
			var error := _view(part.get(key),path+"."+key)
			if error:
				return error
	if not _line(data.demo.get("title"),50) or not _line(data.demo.get("subtitle"),64):
		return "Use a Demo Day title up to 50 characters and subtitle up to 64."
	if not data.demo.get("supports") is String or (data.demo.supports!="" and not Scene._color(data.demo.supports)):
		return "Use a #RRGGBB color for demo.supports or leave it empty to hide the cables."
	var photo: Dictionary = data.photo
	for key in ["wall","strip","paper","ink"]:
		if not Scene._color(photo.get(key)):
			return "presentation.photo."+key+" needs a #RRGGBB color."
	if not photo.get("wood") is Array or photo.wood.size()>8:
		return "presentation.photo.wood needs zero to eight #RRGGBB colors."
	for color in photo.wood:
		if not Scene._color(color):
			return "Check presentation.photo.wood colors."
	if not Models._num(photo.get("spacing"),.35,1.5):
		return "Use team spacing between 0.35 and 1.5 m."
	if not photo.get("caption") is Dictionary:
		return "Use a photo caption object."
	for key in ["title","save","company","people","day","venture","separator"]:
		var limit := 12 if key in ["save","separator"] else (20 if key=="title" else 80)
		if not _line(photo.caption.get(key),limit):
			return "presentation.photo.caption.%s needs a single line up to %d characters."%[key,limit]
	return ""
