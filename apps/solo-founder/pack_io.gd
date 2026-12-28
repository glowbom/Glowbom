extends Node
## Both pickers pass bytes to the same preview. Pack content never supplies a
## path to FileAccess. The active ZIP has its own storage key beside the saves.
const Archive := preload("res://pack_archive.gd")
const STORAGE_KEY := "solo-founder.pack.v1"
var path := "user://custom-pack.zip"
var _callback: JavaScriptObject
var _portal_callback: JavaScriptObject
var _portal: JavaScriptObject
signal received(data: PackedByteArray, error: String)
signal exported(ok: bool)

func saved_pack() -> PackedByteArray:
	if OS.has_feature("web"):
		var text: Variant = JavaScriptBridge.eval("try { localStorage.getItem('%s') } catch (_) { null }" % STORAGE_KEY)
		if text is String and text.length() <= Archive.MAX_BYTES * 4 / 3:
			return Marshalls.base64_to_raw(text)
		return PackedByteArray()
	return _read(path) if FileAccess.file_exists(path) else PackedByteArray()

func remember(bytes: PackedByteArray) -> bool:
	if OS.has_feature("web"):
		var encoded := "" if bytes.is_empty() else Marshalls.raw_to_base64(bytes)
		return JavaScriptBridge.get_interface("window").soloRememberPack(STORAGE_KEY,encoded)
	var target := ProjectSettings.globalize_path(path)
	if bytes.is_empty():
		return not FileAccess.file_exists(path) or DirAccess.remove_absolute(target) == OK
	var temp := target + ".tmp"
	if _write(temp,bytes) and DirAccess.rename_absolute(temp,target) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false

func _read(source: String) -> PackedByteArray:
	var file := FileAccess.open(source,FileAccess.READ)
	if not file or file.get_length() > Archive.MAX_BYTES:
		return PackedByteArray()
	return file.get_buffer(file.get_length())

func _write(target: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(target,FileAccess.WRITE)
	if not file:
		return false
	var ok := file.store_buffer(bytes)
	file.flush()
	return ok and file.get_error() == OK

func _dialog(saving: bool) -> FileDialog:
	var picker := FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	picker.title = "Save game pack" if saving else "Choose a game pack"
	picker.add_filter("*.zip","Solo Founder pack")
	picker.canceled.connect(picker.queue_free)
	add_child(picker)
	return picker

func download(bytes: PackedByteArray, filename: String) -> void:
	if bytes.is_empty():
		exported.emit(false)
	elif OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes,filename,"application/zip")
	else:
		var picker := _dialog(true)
		picker.current_file = filename
		picker.file_selected.connect(func(target: String):
			if not target.to_lower().ends_with(".zip"):
				target += ".zip"
			exported.emit(_write(target,bytes))
			picker.queue_free())
		picker.popup_centered_ratio(.7)

func choose() -> void:
	if OS.has_feature("web"):
		_callback = JavaScriptBridge.create_callback(_web_received)
		JavaScriptBridge.get_interface("window").soloPickPack(_callback,Archive.MAX_BYTES)
	else:
		var picker := _dialog(false)
		picker.file_selected.connect(func(source: String):
			var bytes := _read(source)
			received.emit(bytes,"Choose a readable ZIP up to 3 MiB." if bytes.is_empty() else "")
			picker.queue_free())
		picker.popup_centered_ratio(.7)

func _web_received(args: Array) -> void:
	var bytes := PackedByteArray()
	if args[0] != null:
		bytes = JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])
	received.emit.call_deferred(bytes,args[1])

func connect_portal(preview: Callable) -> void:
	if not OS.has_feature("web"):
		return
	_portal_callback = JavaScriptBridge.create_callback(func(args: Array):
		preview.call_deferred(JavaScriptBridge.js_buffer_to_packed_byte_array(args[0])))
	_portal = JavaScriptBridge.get_interface("window").soloConnectPortal(_portal_callback,Archive.MAX_BYTES)

func portal_reply(status: String, message: String) -> void:
	if _portal:
		_portal.reply(status,message)
