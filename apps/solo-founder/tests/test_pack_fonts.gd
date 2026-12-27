extends SceneTree
## Exercise real bundled TTF data without installing fonts or changing a save.
const Archive := preload("res://pack_archive.gd")
const Config := preload("res://custom_config.gd")
const Controls := preload("res://controls.gd")
const Pack := preload("res://custom_pack.gd")
const Fonts := preload("res://pack_fonts.gd")
const MANIFEST := '{"format":"solo-founder","version":1,"name":"Type sample"}'
const PATH := "fonts/Heading-Medium.ttf"
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize() -> void:
	var data := FileAccess.get_file_as_bytes("res://fonts/Anton-Regular.ttf")
	_limits(data)
	_preview(data)
	Config.reset()
	if not failures:
		print("Passed font file bounds, decoding, preview isolation, editable export and reset.")
	quit(1 if failures else 0)

func _limits(data: PackedByteArray) -> void:
	for path in ["fonts/../a.ttf","a.ttf","fonts/sub/a.ttf","fonts/a.ttc","fonts/a.svg","fonts/a.ttf.gd"]:
		_check(Archive.encode({"manifest.json":MANIFEST,path:data}).is_empty(),"Reject "+path)
	var big := PackedByteArray()
	big.resize(Fonts.MAX_BYTES+1)
	_check(Archive.encode({"manifest.json":MANIFEST,PATH:big}).is_empty(),"Reject oversized font")
	var files := {"manifest.json":MANIFEST,PATH:data,"fonts/body.ttf":data,"fonts/third.otf":data}
	_check(Archive.encode(files).is_empty(),"Reject more than two fonts")
	var embedded := data.duplicate()
	embedded.encode_u32(12,0x20475653) # SVG table
	var overlap := data.duplicate()
	overlap.encode_u32(20,overlap.decode_u32(36))
	for broken in [data.slice(0,11),data.slice(0,380),data.slice(0,-12),embedded,overlap,"bad".to_utf8_buffer()]:
		var archive := Archive.decode(Archive.encode({"manifest.json":MANIFEST,PATH:broken}))
		_check(archive.error!="" and archive.fonts.is_empty(),"Reject malformed or non-outline font")

func _preview(data: PackedByteArray) -> void:
	var pack := Pack.new()
	var files := {
		"Wrapper/manifest.json":MANIFEST,
		"Wrapper/ui.json":JSON.stringify({"fonts":{"display":PATH,"body":"fonts/body.ttf"}}),
		"Wrapper/fonts/":"",
		"Wrapper/fonts/Anton-OFL.txt":FileAccess.get_file_as_bytes("res://fonts/Anton-OFL.txt"),
		"Wrapper/fonts/LICENSE.txt":"Font license",
		"Wrapper/"+PATH:data,
		"Wrapper/fonts/body.ttf":FileAccess.get_file_as_bytes("res://fonts/Barlow-SemiBold.ttf"),
	}
	var issue := pack.preview(Archive.encode(files))
	_check(not issue,"Import two local faces "+issue)
	if issue:
		return
	var heading := Config.font(PATH)
	_check(heading is FontFile and heading.get_font_name()=="Anton","Decode the heading")
	_check(Config.font("fonts/body.ttf").get_font_name().begins_with("Barlow"),"Decode the body")
	var controls := Controls.new()
	var box := Rect2(0,0,300,50)
	var title := controls.label(controls,"Title",box,24,Color.WHITE,true)
	var body := controls.label(controls,"Body",box,18)
	_check(title.get_theme_font("font")==heading and body.get_theme_font("font")==Config.font("fonts/body.ttf"),"Apply embedded faces to real controls")
	_check(Config.font("res://fonts/Anton-Regular.ttf")==null,"No arbitrary font lookups")
	pack.accept()
	var editable := pack.editable()
	var exported: Dictionary = Archive.decode(editable).files
	_check(exported.get(PATH)==data and exported.has("UI.txt"),"Preserve the font and add guide")
	_check(exported.get("fonts/Anton-OFL.txt")==files["Wrapper/fonts/Anton-OFL.txt"] and exported.has("fonts/LICENSE.txt"),"Preserve font notices")
	var ui: Dictionary = JSON.parse_string(exported["ui.json"].get_string_from_utf8())
	_check(ui.fonts.display==PATH and ui.has("colors"),"Follow-up includes merged UI defaults")
	_check(Pack.parse(editable).error=="","Reimport the exported pack")
	files.erase("Wrapper/"+PATH)
	_check(pack.preview(Archive.encode(files))!="","Reject missing font")
	_check(Config.font(PATH)==heading,"Rejected import retains active fonts")
	_check(pack.preview(Archive.encode({"manifest.json":MANIFEST}))=="","Legacy preview")
	_check(Config.font(PATH)==null and Config.section("ui")==Config.defaults("ui"),"Use default fonts for a legacy pack")
	_check(controls.DISPLAY!=heading,"Refresh shared controls on a different pack")
	pack.discard()
	_check(Config.font(PATH)==heading and controls.DISPLAY==heading,"Discard restores accepted font")
	pack.preview_original()
	pack.accept()
	_check(Config.font(PATH)==null,"Reset releases custom fonts")
	controls.free()
