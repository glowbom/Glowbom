extends RefCounted
## Check a single OpenType outline face in memory before passing its bytes
## to Godot. Imported paths never become file or resource lookups.
const MAX_FONTS := 2
const MAX_BYTES := 1024 * 1024
const BODY := preload("res://fonts/Barlow-SemiBold.ttf")
const TRUETYPE := 0x00010000
const OPENTYPE_CFF := 0x4f54544f

static func _u32(data: PackedByteArray, offset: int) -> int:
	return (data[offset]<<24) | (data[offset+1]<<16) | (data[offset+2]<<8) | data[offset+3]

static func _outline(data: PackedByteArray) -> bool:
	if data.size()<12 or data.size()>MAX_BYTES:
		return false
	var kind := _u32(data,0)
	var count := (data[4]<<8) | data[5]
	var end := 12+16*count
	if kind not in [TRUETYPE,OPENTYPE_CFF] or count>96 or end>data.size():
		return false
	# Reject conflicting tables and embedded images with independent
	# decompression costs. Collections and web font containers fail above.
	var tables := {}
	var spans: Array[Vector2i] = []
	for i in count:
		var at := 12+i*16
		var tag := data.slice(at,at+4).get_string_from_ascii()
		var start := _u32(data,at+8)
		var length := _u32(data,at+12)
		if tag.length()!=4 or tag in tables or tag in ["SVG ","sbix","CBDT","CBLC","EBDT","EBLC","COLR"]:
			return false
		if start<end or start+length>data.size():
			return false
		for span in spans:
			if start<span.y and start+length>span.x:
				return false
		tables[tag] = length
		spans.append(Vector2i(start,start+length))
	if tables.get("head",0)<54 or tables.get("maxp",0)<6 or tables.get("hhea",0)<36:
		return false
	if not tables.get("cmap",0) or not tables.get("hmtx",0):
		return false
	if kind==TRUETYPE:
		return tables.get("loca",0)>0 and tables.get("glyf",0)>0
	return tables.get("CFF ",0)>0 or tables.get("CFF2",0)>0

static func decode(data: PackedByteArray) -> FontFile:
	if not _outline(data):
		return null
	var font := FontFile.new()
	font.disable_embedded_bitmaps = true
	font.hinting = TextServer.HINTING_NONE
	font.data = data
	if font.get_face_count()!=1 or font.get_height(20)<=0.0:
		return null
	font.fallbacks = [BODY]
	return font
