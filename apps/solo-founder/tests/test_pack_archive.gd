extends SceneTree

const Archive := preload("res://pack_archive.gd")
# Python zipfile.writestr fixtures: a seekable ZIP_STORED file and a streaming
# ZIP_DEFLATED file whose local lengths follow the data in descriptors.
const STORED := "UEsDBBQAAAAAAFx+ml1Dv6ajAgAAAAIAAAANAAAAbWFuaWZlc3QuanNvbnt9UEsDBBQAAAAAAFx+ml3cKGkLDQAAAA0AAAAJAAAAU0NFTkUudHh0UXVpZXQgbW9ybmluZ1BLAQIUAxQAAAAAAFx+ml1Dv6ajAgAAAAIAAAANAAAAAAAAAAAAAACAAQAAAABtYW5pZmVzdC5qc29uUEsBAhQDFAAAAAAAXH6aXdwoaQsNAAAADQAAAAkAAAAAAAAAAAAAAIABLQAAAFNDRU5FLnR4dFBLBQYAAAAAAgACAHIAAABhAAAAAAA="
const STREAM := "UEsDBBQACAAIAFx+ml0AAAAAAAAAAAAAAAANAAAAbWFuaWZlc3QuanNvbquuBQBQSwcIQ7+mowQAAAACAAAAUEsDBBQACAAIAFx+ml0AAAAAAAAAAAAAAAAJAAAAU0NFTkUudHh0CyzNTC1RyM0vysvMSwcAUEsHCNwoaQsPAAAADQAAAFBLAQIUAxQACAAIAFx+ml1Dv6ajBAAAAAIAAAANAAAAAAAAAAAAAACAAQAAAABtYW5pZmVzdC5qc29uUEsBAhQDFAAIAAgAXH6aXdwoaQsPAAAADQAAAAkAAAAAAAAAAAAAAIABPwAAAFNDRU5FLnR4dFBLBQYAAAAAAgACAHIAAACFAAAAAAA="
var failures := 0
var png: PackedByteArray
var jpg: PackedByteArray


func _initialize() -> void:
	var tile := Image.create(32, 18, false, Image.FORMAT_RGB8)
	tile.fill(Color("e78c40"))
	png = tile.save_png_to_buffer()
	jpg = tile.save_jpg_to_buffer()
	_test_round_trip()
	_test_names()
	_test_sizes()
	_test_index()
	_test_images()
	if not failures:
		print("Passed archive round trips, wrappers, Python ZIP files, path checks, size caps and image validation.")
	quit(1 if failures else 0)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _reject(bytes: PackedByteArray, why: String) -> void:
	var result := Archive.decode(bytes)
	_expect(not result.error.is_empty() and result.files.is_empty() and result.images.is_empty(), why)


# Write raw entries independently so the encoder's input checks cannot mask a
# missing import check. No entry is ever unpacked onto the filesystem.
func _zip(entries: Array) -> PackedByteArray:
	var temp := FileAccess.create_temp(FileAccess.WRITE, "pack-fixture", "zip")
	var path := temp.get_path_absolute()
	temp.close()
	var zip := ZIPPacker.new()
	_expect(zip.open(path) == OK, "Create fixture")
	for pair in entries:
		if pair[0].ends_with("/"):
			_expect(zip.add_directory(pair[0]) == OK, "Write directory")
		else:
			_expect(zip.start_file(pair[0]) == OK, "Write file")
			var bytes: PackedByteArray = pair[1] if pair[1] is PackedByteArray else pair[1].to_utf8_buffer()
			_expect(zip.write_file(bytes) == OK and zip.close_file() == OK, "Store data")
	_expect(zip.close() == OK, "Finish fixture")
	return FileAccess.get_file_as_bytes(path)


func _test_round_trip() -> void:
	var files := {"images/Team-Mate_1.png": png, "images/view.jpeg": jpg, "images/v2.jpg": jpg}
	for name in Archive.DOCUMENTS:
		files[name] = "{}" if name.ends_with(".json") else "Meet Sofía at the café."
	var bytes := Archive.encode(files)
	_expect(not bytes.is_empty(), "Create ZIP")
	var result := Archive.decode(bytes)
	_expect(result.error == "", "Read ZIP " + result.error)
	if result.error:
		return
	_expect(result.files.size() == files.size() and result.images.size() == 3, "Keep all original paths")
	for path in files:
		if path.begins_with("images/"):
			_expect(result.files[path] == files[path], "Keep source image bytes")
			_expect(result.images[path] is Texture2D and result.images[path].get_size() == Vector2(32, 18), "Create texture")
		else:
			_expect(result.files[path].get_string_from_utf8() == files[path], "Keep UTF-8 text")
	_expect(Archive.encode({"manifest.json": 5}).is_empty(), "Only strings or byte arrays")
	_expect(Archive.encode({"manifest.json": "{}", "main.gd": "code"}).is_empty(), "Export only approved files")
	var folder := {"My Pack/": "", "My Pack/manifest.json": "{}", "My Pack/images/": "", "My Pack/images/sky.jpg": jpg}
	result = Archive.decode(Archive.encode(folder))
	_expect(not result.error and result.images.has("images/sky.jpg"), "Export explicit directories")
	for source in [STORED, STREAM]:
		result = Archive.decode(Marshalls.base64_to_raw(source))
		_expect(not result.error and result.files["SCENE.txt"].get_string_from_utf8() == "Quiet morning", "Python ZIP")
	var wrapped := _zip([
		["My Pack/"], ["My Pack/images/"], ["My Pack/images/Scene.png", png],
		["My Pack/.DS_Store", "unused"], ["__MACOSX/"], ["__MACOSX/My Pack/._manifest.json", "unused"],
		["My Pack/manifest.json", "{}"],
	])
	result = Archive.decode(wrapped)
	_expect(not result.error and result.files.size() == 2 and result.images.has("images/Scene.png"), "Strip wrapper and Finder metadata " + result.error)


func _test_names() -> void:
	_reject(_zip([["profile.json", "{}"]]), "Missing manifest")
	_reject(_zip([["manifest.json", "{}"], ["manifest.json", "{}"]]), "Duplicate manifest")
	_reject(_zip([["a/manifest.json", "{}"], ["b/profile.json", "{}"]]), "Mixed roots")
	_reject(_zip([["a/b/manifest.json", "{}"]]), "Two wrappers")
	_reject(_zip([["manifest.json", "{}"], ["images/s.png", png], ["images/S.png", png]]), "Case collision")
	for bad in ["../scene.json", "/story.json", "a//story.json", "C:/team.json", "images/../manifest.json",
			"images/dir/face.png", "images/evil.svg", "images\\face.png", "images/a b.png", "script.gd",
			"scene.tscn", "__MACOSX/code.gd", "res://story.json", "manifest.json/"]:
		_reject(_zip([["manifest.json", "{}"], [bad, png]]), "Reject " + bad)


func _test_sizes() -> void:
	var big := PackedByteArray()
	big.resize(Archive.MAX_BYTES + 1)
	_reject(big, "Input limit")
	_reject(_zip([["manifest.json", "{}"], ["STORY.txt", "x".repeat(Archive.MAX_DOCUMENT + 1)]]), "Expanded document limit")
	big.resize(Archive.MAX_BYTES)
	_reject(_zip([["manifest.json", "{}"], ["images/a.png", big], ["images/b.png", big]]), "Expanded pack limit")
	var entries := [["manifest.json", "{}"]]
	for i in Archive.MAX_ENTRIES:
		entries.append(["__MACOSX/._a%d" % i, "metadata"])
	_reject(_zip(entries), "Count metadata toward entry limit")
	entries = [["manifest.json", "{}"]]
	for i in Archive.MAX_IMAGES + 1:
		entries.append(["images/image%d.png" % i, png])
	_reject(_zip(entries), "Image count limit")


func _test_index() -> void:
	var original := Marshalls.base64_to_raw(STORED)
	var directory := original.decode_u32(original.size() - 6)
	for n in [0, 4, 21, 22, original.size() - 1]:
		_reject(original.slice(0, n), "Truncation")
	for pos in [0, 4, 14, 30, directory, directory + 28, directory + 42, original.size() - 10, original.size() - 6]:
		var bad := original.duplicate()
		bad[pos] ^= 1
		_reject(bad, "Header mismatch")
	var altered := original.duplicate()
	altered.encode_u16(directory + 8, 1)
	altered.encode_u16(6, 1)
	_reject(altered, "Encrypted")
	altered = original.duplicate()
	altered.encode_u16(directory + 40, 0xa1ff)
	_reject(altered, "Symlink")
	altered.encode_u16(directory + 40, 0x81ed)
	_reject(altered, "Executable")
	altered = original.duplicate()
	altered.encode_u32(directory + 24, 0xffffffff)
	altered.encode_u32(22, 0xffffffff)
	_reject(altered, "Unbounded size")
	altered = Marshalls.base64_to_raw(STREAM)
	altered[51] ^= 1
	_reject(altered, "Descriptor mismatch")


func _test_images() -> void:
	for bad in [jpg, png.slice(0, 28), "not an image".to_ascii_buffer()]:
		_reject(_zip([["manifest.json", "{}"], ["images/test.png", bad]]), "Bad PNG")
	_reject(_zip([["manifest.json", "{}"], ["images/test.jpg", png]]), "Bad JPEG")
	var large := png.duplicate()
	large[18] = 16
	large[19] = 1
	_reject(_zip([["manifest.json", "{}"], ["images/test.png", large]]), "Wide PNG")
	var jpeg := jpg.duplicate()
	for i in jpeg.size() - 8:
		if jpeg[i] == 255 and jpeg[i + 1] in [192, 193, 194]:
			jpeg[i + 5] = 9
			break
	_reject(_zip([["manifest.json", "{}"], ["images/test.jpg", jpeg]]), "Tall JPEG")
	large[19] = 0
	large[22] = 8
	large[23] = 0
	var pack := _zip([["manifest.json", "{}"], ["images/a.png", large], ["images/b.png", large], ["images/c.png", png]])
	var result := Archive.decode(pack)
	_expect(result.error.contains("megapixels"), "Validate total pixels before allocating textures")
