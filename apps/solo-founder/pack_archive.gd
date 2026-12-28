extends RefCounted
## Data-only customization archives. An entry name is never a filesystem path.
## ZIPReader allocates its output from the directory's declared sizes, so audit
## those records before asking it to open or decompress anything.
const MAX_BYTES := 3 * 1024 * 1024
const MAX_EXPANDED := 6 * 1024 * 1024
const MAX_DOCUMENT := 256 * 1024
const MAX_ENTRIES := 144
const MAX_IMAGES := 48
const MAX_PIXELS := 16 * 1024 * 1024
const PackFonts := preload("res://pack_fonts.gd")
const DOCUMENTS := [
	"PUBLICITY.txt", "publicity.json", "APPEARANCES.txt", "appearances.json",
	"LOCATIONS.txt", "CAREER.txt", "UI.txt", "ui.json", "WORKPLACE.txt", "workplace.json",
	"PROGRAMS.txt", "programs.json", "GAMEPLAY.txt", "gameplay.json",
	"OFFICE.txt", "office.json", "PRESENTATION.txt", "presentation.json",
	"manifest.json", "profile.json", "team.json", "scene.json", "story.json", "locations.json", "career.json",
	"campaigns.json", "CAMPAIGNS.txt", "startups.json", "ventures.json", "business.json", "scenarios.json", "SCENARIOS.txt", "requests.json", "VENTURES.txt", "REQUESTS.txt", "animations.json", "ANIMATIONS.txt", "START_HERE.md", "SCENE.txt", "STORY.txt", "MODELS.txt", "CHARACTERS.txt", "FURNITURE.txt",
]


static func _error(message: String) -> Dictionary:
	return {"error": message, "files": {}, "images": {}, "fonts": {}}


static func encode(files: Dictionary) -> PackedByteArray:
	if files.size() > MAX_ENTRIES:
		return PackedByteArray()
	var contents := {}
	var sizes := {}
	for path in files:
		if not path is String:
			return PackedByteArray()
		var value: Variant = files[path]
		if value is String:
			value = value.to_utf8_buffer()
		if not value is PackedByteArray:
			return PackedByteArray()
		contents[path] = value
		sizes[path] = value.size()
	if _layout(sizes).error:
		return PackedByteArray()
	# create_temp removes the file when the last reference leaves scope,
	# including all failure paths. Close the handle before opening it as a ZIP.
	var temp := FileAccess.create_temp(FileAccess.WRITE, "solo-founder-pack", "zip")
	if temp == null:
		return PackedByteArray()
	var name := temp.get_path_absolute()
	temp.close()
	var writer := ZIPPacker.new()
	if writer.open(name) != OK:
		return PackedByteArray()
	var valid := true
	for path: String in contents:
		if path.ends_with("/"):
			if writer.add_directory(path) != OK:
				valid = false
				break
			continue
		if writer.start_file(path) != OK:
			valid = false
			break
		var written := writer.write_file(contents[path])
		if writer.close_file() != OK or written != OK:
			valid = false
			break
	if writer.close() != OK or not valid:
		return PackedByteArray()
	var data := FileAccess.get_file_as_bytes(name)
	return data if data.size() <= MAX_BYTES else PackedByteArray()


static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > MAX_BYTES:
		return _error("Use a ZIP file no larger than 3 MiB.")
	var sizes := _index(bytes)
	if sizes.is_empty():
		return _error("Invalid archive. Use a standard ZIP with stored or deflated files.")
	var layout := _layout(sizes)
	if layout.error:
		return _error(layout.error)
	var temp := FileAccess.create_temp(FileAccess.WRITE, "solo-founder-pack", "zip")
	if temp == null:
		return _error("Could not create a temporary ZIP file.")
	var name := temp.get_path_absolute()
	var written := temp.store_buffer(bytes)
	temp.close()
	var reader := ZIPReader.new()
	if not written or reader.open(name) != OK:
		return _error("Could not open this ZIP file.")
	var files := {}
	var valid := reader.get_files() == PackedStringArray(sizes.keys())
	if valid:
		for path in layout.paths:
			var data := reader.read_file(path)
			if data.size() != sizes[path]:
				valid = false
				break
			files[layout.paths[path]] = data
	if reader.close() != OK or not valid:
		return _error("The ZIP contents do not match its directory.")
	return _load_assets(files)


static func _layout(sizes: Dictionary) -> Dictionary:
	var seen := {}
	var root := ""
	var found := false
	var total := 0
	var component := RegEx.create_from_string("^[A-Za-z0-9_(). -]+$")
	var model_name := RegEx.create_from_string("^[A-Za-z0-9_-]{1,64}[.]json$")
	var image_name := RegEx.create_from_string("^[A-Za-z0-9_-][A-Za-z0-9_.-]{0,94}[.](png|jpe?g)$")
	var font_name := RegEx.create_from_string("^[A-Za-z0-9_-][A-Za-z0-9_.-]{0,94}[.](ttf|otf)$")
	var notice := RegEx.create_from_string("^([A-Za-z0-9_-][A-Za-z0-9_.-]{0,94}-)?(ofl|license)[.]txt$")
	for path: String in sizes:
		var clean := path.trim_suffix("/")
		if path.length() > 220 or clean.is_empty() or seen.has(clean.to_lower()):
			return _error("Remove duplicate or invalid filenames.")
		seen[clean.to_lower()] = true
		var parts := clean.split("/")
		for part in parts:
			if part.is_empty() or not component.search(part) or part.ends_with(".") or part.strip_edges() != part:
				return _error("Use simple filenames and relative paths inside the ZIP.")
		total += sizes[path]
		if sizes[path] > MAX_BYTES or total > MAX_EXPANDED:
			return _error("The unpacked files are too large. Keep them under 6 MiB in total.")
		if parts[-1] == "manifest.json" and not path.ends_with("/"):
			if found or parts.size() > 2 or sizes[path] == 0 or parts[0] == "__MACOSX":
				return _error("Use one manifest.json at the root of the pack.")
			root = parts[0] + "/" if parts.size() == 2 else ""
			found = true
	if not found:
		return _error("Add manifest.json at the root of the pack.")
	var paths := {}
	var images := 0
	var fonts := 0
	for path: String in sizes:
		if path.ends_with("/"):
			if sizes[path] or (path not in [root,root+"images/",root+"models/",root+"fonts/"] and not path.begins_with("__MACOSX/")):
				return _error("Only images/, models/ and fonts/ folders are allowed.")
			continue
		var basename := path.get_file()
		if basename == ".DS_Store" or basename.begins_with("._"):
			if sizes[path] > MAX_DOCUMENT:
				return _error("Remove large Finder metadata files.")
			continue
		if not path.begins_with(root):
			return _error("Place all files together with manifest.json.")
		var relative := path.trim_prefix(root)
		if relative in DOCUMENTS or (relative == "models/"+basename and model_name.search(basename)) \
				or (relative == "fonts/"+basename and notice.search(basename.to_lower())):
			if sizes[path] > MAX_DOCUMENT:
				return _error("Keep each text file under 256 KiB.")
		elif relative == "images/" + basename and image_name.search(basename.to_lower()):
			images += 1
			if images > MAX_IMAGES:
				return _error("Use at most %d images."%MAX_IMAGES)
		elif relative == "fonts/" + basename and font_name.search(basename.to_lower()):
			fonts += 1
			if fonts > PackFonts.MAX_FONTS or sizes[path] > PackFonts.MAX_BYTES:
				return _error("Use up to two fonts of 1 MiB each.")
		else:
			return _error("Use pack documents, JSON in models/, PNG or JPEG in images/ and TTF or OTF in fonts/.")
		paths[path] = relative
	return {"error": "", "paths": paths}


# Accept standard single-volume ZIP32 only. Reject alternate path and size
# fields so the reader cannot reinterpret a name or allocate a ZIP64 length.
static func _extras_ok(data: PackedByteArray, at: int, length: int) -> bool:
	var end := at + length
	while at < end:
		if at + 4 > end or data.decode_u16(at) in [1, 0x7075, 0x9901]:
			return false
		at += 4 + data.decode_u16(at + 2)
	return at == end


static func _index(data: PackedByteArray) -> Dictionary:
	var end := data.size() - 22
	if end < 0 or data.decode_u32(end) != 0x06054b50 or data.decode_u16(end + 20) != 0:
		return {}
	var count := data.decode_u16(end + 10)
	var directory := data.decode_u32(end + 16)
	if count < 1 or count > MAX_ENTRIES or directory + data.decode_u32(end + 12) != end:
		return {}
	if data.decode_u32(end + 4) != 0 or data.decode_u16(end + 8) != count:
		return {}
	# Minizip also searches backwards for a ZIP64 locator before reading EOCD.
	var scan := data.find(0x50, maxi(0, end - 65536))
	while scan >= 0 and scan < end:
		if data.decode_u32(scan) == 0x07064b50:
			return {}
		scan = data.find(0x50, scan + 1)
	var at := directory
	var sizes := {}
	var spans := {}
	for i in count:
		if at + 46 > end or data.decode_u32(at) != 0x02014b50 or data.decode_u16(at + 34) != 0:
			return {}
		var flags := data.decode_u16(at + 8)
		var method := data.decode_u16(at + 10)
		# UTF-8, data descriptor and deflate options only.
		if (flags & ~0x080e) or method not in [0, 8] or data.decode_u16(at + 6) > 20:
			return {}
		var compressed := data.decode_u32(at + 20)
		var expanded := data.decode_u32(at + 24)
		if expanded > MAX_BYTES or compressed > MAX_BYTES or (method == 0 and compressed != expanded):
			return {}
		var length := data.decode_u16(at + 28)
		var extra := data.decode_u16(at + 30)
		var next := at + 46 + length + extra + data.decode_u16(at + 32)
		if length < 1 or length > 220 or next > end or not _extras_ok(data, at + 46 + length, extra):
			return {}
		var raw := data.slice(at + 46, at + 46 + length)
		for byte in raw:
			if byte < 32 or byte > 126:
				return {}
		var path := raw.get_string_from_ascii()
		if sizes.has(path):
			return {}
		# Reject links, device nodes and files marked executable.
		var mode := data.decode_u16(at + 40)
		if path.ends_with("/"):
			if (mode & 0xf000) not in [0, 0x4000]:
				return {}
		elif (mode & 0xf000) not in [0, 0x8000] or (mode & 0x49):
			return {}
		var local := data.decode_u32(at + 42)
		if local + 30 > directory or spans.has(local) or data.decode_u32(local) != 0x04034b50:
			return {}
		if data.decode_u16(local + 4) != data.decode_u16(at + 6) or data.decode_u16(local + 26) != length:
			return {}
		if data.decode_u32(local + 6) != data.decode_u32(at + 8):
			return {}
		var local_extra := data.decode_u16(local + 28)
		var body := local + 30 + length
		var stop := body + local_extra + compressed
		if stop > directory or not _extras_ok(data, body, local_extra) or data.slice(local + 30, body) != raw:
			return {}
		var metadata := data.slice(at + 16, at + 28)
		if flags & 8:
			if stop + 12 > directory:
				return {}
			if data.decode_u32(stop) == 0x08074b50:
				stop += 4
			if stop + 12 > directory or data.slice(stop, stop + 12) != metadata:
				return {}
			stop += 12
		elif data.slice(local + 14, local + 26) != metadata:
			return {}
		sizes[path] = expanded
		spans[local] = stop
		at = next
	if at != end:
		return {}
	# Each payload must fill exactly its own interval, with no overlap,
	# hidden local entries or prefixed executable.
	var cursor := 0
	for i in count:
		if not spans.has(cursor):
			return {}
		cursor = spans[cursor]
	return sizes if cursor == directory else {}


static func _be16(data: PackedByteArray, at: int) -> int:
	return (data[at] << 8) | data[at + 1]


static func _be32(data: PackedByteArray, at: int) -> int:
	return (_be16(data, at) << 16) | _be16(data, at + 2)


static func _png(data: PackedByteArray) -> Dictionary:
	if data.size() < 45 or data.decode_u32(0) != 0x474e5089 or data.decode_u32(4) != 0x0a1a0a0d:
		return {}
	var at := 8
	var pixels := false
	var clean := data.slice(0, 8)
	# Give the PNG decoder only image data, palette and transparency. Compressed
	# profiles and text have independent expansion costs. Keep original bytes
	# in the files dictionary so re-exporting a pack preserves the artwork.
	for i in 1024:
		if at + 12 > data.size():
			return {}
		var length := _be32(data, at)
		var next := at + 12 + length
		if next > data.size():
			return {}
		var kind := data.slice(at + 4, at + 8).get_string_from_ascii()
		if i == 0 and (kind != "IHDR" or length != 13):
			return {}
		if kind in ["IHDR", "PLTE", "tRNS", "IDAT", "IEND"]:
			if i and kind == "IHDR":
				return {}
			clean.append_array(data.slice(at, next))
		elif not (data[at + 4] & 32) or kind in ["acTL", "fcTL", "fdAT"]:
			return {}
		if kind == "IDAT":
			pixels = true
		if kind == "IEND":
			if next != data.size() or length or not pixels:
				return {}
			return {"width": _be32(data, 16), "height": _be32(data, 20), "buffer": clean}
		at = next
	return {}


static func _jpeg(data: PackedByteArray) -> Dictionary:
	if data.size() < 16 or _be16(data, 0) != 0xffd8 or _be16(data, data.size() - 2) != 0xffd9:
		return {}
	var at := 2
	var frame := {}
	for i in 512:
		if at + 4 > data.size() or data[at] != 0xff:
			return {}
		while at < data.size() and data[at] == 0xff:
			at += 1
		if at + 3 > data.size():
			return {}
		var marker := data[at]
		at += 1
		var length := _be16(data, at)
		if length < 2 or at + length > data.size():
			return {}
		if marker in [0xc0, 0xc1, 0xc2]:
			if frame or length < 11 or data[at + 2] != 8:
				return {}
			frame = {"height": _be16(data, at + 3), "width": _be16(data, at + 5), "buffer": data}
		elif marker == 0xda:
			return frame
		elif marker not in [0xc4, 0xdb, 0xdd, 0xfe] and (marker < 0xe0 or marker > 0xef):
			return {}
		at += length
	return {}


static func _load_assets(files: Dictionary) -> Dictionary:
	var headers := {}
	var pixels := 0
	var fonts := {}
	for path: String in files:
		if path.begins_with("fonts/") and path.get_extension().to_lower()!="txt":
			var font := PackFonts.decode(files[path])
			if font == null:
				return _error("Check %s. Use a single outline TTF or OTF font."%path)
			fonts[path] = font
			continue
		if not path.begins_with("images/"):
			continue
		var png := path.get_extension().to_lower() == "png"
		var header := _png(files[path]) if png else _jpeg(files[path])
		if not header or header.width < 1 or header.height < 1 or header.width > 4096 or header.height > 2048:
			return _error("Use static PNG or JPEG pictures up to 4096 × 2048 pixels.")
		pixels += header.width * header.height
		if pixels > MAX_PIXELS:
			return _error("Use fewer or smaller images. The pack exceeds 16 megapixels.")
		header.png = png
		headers[path] = header
	var textures := {}
	for path in headers:
		var header: Dictionary = headers[path]
		var image := Image.new()
		var err := image.load_png_from_buffer(header.buffer) if header.png else image.load_jpg_from_buffer(header.buffer)
		if err != OK or image.get_size() != Vector2i(header.width, header.height):
			return _error("Could not read an image. Save it again as PNG or JPEG.")
		textures[path] = ImageTexture.create_from_image(image)
	return {"error": "", "files": files, "images": textures, "fonts": fonts}
