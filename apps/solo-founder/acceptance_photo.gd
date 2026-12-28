extends "res://controls.gd"
## A keepsake players can revisit without advancing time or editing a save.
const Shot := preload("res://acceptance_shot.gd")
var _shot := Shot.new()
var _filename: String
var _status: Label

func open(album: Array, index := 0, motion := true, can_announce := false) -> void:
	var photo: Dictionary = album[index]
	_filename = "Solo Founder - Venture %02d Day %02d.png"%[photo.venture,photo.day]
	var shade := block(self,Rect2(Vector2.ZERO,size),Color("05080ee6"))
	shade.mouse_filter = MOUSE_FILTER_STOP
	add_child(_shot)
	_shot.expose(photo)
	var stacked := can_announce and (size.x<700. or size.y<590.)
	var extra := 56. if stacked else 0.
	var width := minf(size.x-36.,minf((size.y-180.-extra)*1.6,1000.))
	var height := width/1.6
	var x := (size.x-width)*.5
	var y := (size.y-height-extra)*.5-8.
	var paper := block(self,Rect2(x-6,y-6,width+12,height+12),Color(_shot.style.paper))
	var print_view := TextureRect.new()
	print_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_view.texture = _shot.get_texture()
	print_view.size = Vector2(width,height)
	print_view.position = Vector2(6,6)
	print_view.mouse_filter = MOUSE_FILTER_IGNORE
	paper.add_child(print_view)
	if motion:
		paper.pivot_offset = paper.size*.5
		paper.scale = Vector2(.94,.94)
		paper.modulate.a = 0.
		var develop := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		develop.tween_property(paper,"scale",Vector2.ONE,.42)
		develop.tween_property(paper,"modulate:a",1.,.36)
	var top := y-64.
	icon_button(self,"back",x+width-46,top,"close","Close album")
	label(self,_shot.style.caption.title,Rect2(x-4,top,width-136,46),30,AMBER,true)
	var row := y+height+18.
	if size.x<650 and size.y-row-extra>160:
		label(self,photo.program,Rect2(x,row,width,30),20,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		label(self,"%s   /   Day %d"%[photo.company,photo.day],Rect2(x,row+30,width,25),17,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		row += 70.
	if album.size()>1:
		icon_button(self,"photo_previous",x-4,row,"back","Previous photograph")
		icon_button(self,"photo_next",x+width-42,row,"next","Next photograph")
		label(self,"%d / %d"%[index+1,album.size()],Rect2(x+width-136,top,72,46),17,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var save_x := size.x*.5-86 if stacked or not can_announce else size.x*.5-213
	var save := button(self,"photo_save",Rect2(save_x,row,172,46),_shot.style.caption.save,"download",not can_announce,true)
	save.disabled = DisplayServer.get_name()=="headless"
	if can_announce:
		row += extra
		var share_x := size.x*.5-122 if stacked else save_x+182
		button(self,"compose_acceptance",Rect2(share_x,row,244,46),"Announce acceptance","talk",true,true)
	_status = label(self,"",Rect2(x,row+46,width,24),16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)

func _pressed(b: Button) -> void:
	if b.name!="photo_save":
		super._pressed(b)
		return
	var image := _shot.get_texture().get_image()
	if not image or image.is_empty():
		_status.text = "Photo unavailable. Try again."
	elif OS.has_feature("web"):
		JavaScriptBridge.download_buffer(image.save_png_to_buffer(),_filename,"image/png")
	else:
		var picker := FileDialog.new()
		picker.access = FileDialog.ACCESS_FILESYSTEM
		picker.use_native_dialog = true
		picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		picker.title = "Save acceptance photo"
		picker.add_filter("*.png","PNG image")
		add_child(picker)
		picker.current_file = _filename
		picker.canceled.connect(picker.queue_free)
		picker.file_selected.connect(func(target: String):
			if not target.to_lower().ends_with(".png"):
				target += ".png"
			_status.text = "Photo saved" if image.save_png(target)==OK else "Unable to save photo"
			picker.queue_free())
		picker.popup_centered_ratio(.7)
