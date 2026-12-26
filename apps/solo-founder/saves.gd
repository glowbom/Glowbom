extends RefCounted

const Company := preload("res://company.gd")
const STORAGE_KEY := "solo-founder.companies.v1"
var file_path := "user://companies.json"


func new_id() -> String:
	# A save slot only needs a unique local label, including on plain HTTP.
	return "%d-%d-%d-%d" % [randi(), randi(), randi(), randi()]


func _read_text() -> String:
	if OS.has_feature("web"):
		# Access itself can throw in a browser that blocks local storage.
		var result: Variant = JavaScriptBridge.eval(
			"try { localStorage.getItem('%s') } catch (_) { null }" % STORAGE_KEY
		)
		return result if result is String else ""
	if not FileAccess.file_exists(file_path):
		return ""
	var file := FileAccess.open(file_path, FileAccess.READ)
	return file.get_as_text() if file else ""


func read_saves() -> Array:
	var parser := JSON.new()
	var text := _read_text()
	if text.is_empty() or parser.parse(text) != OK or not parser.data is Array:
		return []
	var saves := []
	var sim := Company.new()
	for save in parser.data:
		if not save is Dictionary or not save.get("id") is String:
			continue
		if save.get("company") is Dictionary and sim.restore(save.company):
			saves.append({"id": save.id, "company": sim.to_dict()})
	return saves


func write_save(id: String, company: Dictionary) -> bool:
	var sim := Company.new()
	if not sim.restore(company):
		return false
	var saves := [{"id": id, "company": sim.to_dict()}]
	for save in read_saves():
		if save.id != id:
			saves.append(save)
	var text := JSON.stringify(saves)
	if OS.has_feature("web"):
		# Quote the complete JSON document as a JS string, including names and history.
		return bool(JavaScriptBridge.eval(
			"try { localStorage.setItem('%s', %s); true } catch (_) { false }"
			% [STORAGE_KEY, JSON.stringify(text)]
		))

	# Replace the existing file only after the complete new one is on disk.
	var path := ProjectSettings.globalize_path(file_path)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.flush()
	var success := file.get_error() == OK
	file.close()
	if success and DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false
