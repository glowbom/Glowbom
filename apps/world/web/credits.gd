extends SceneTree

func _initialize() -> void:
	var output := FileAccess.open("res://dist/licenses.txt", FileAccess.WRITE)
	output.store_line(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		output.store_line("\n" + entry.name)
		for part in entry.parts:
			output.store_line("\n".join(part.copyright))
			output.store_line(part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		output.store_line("\n" + key + "\n" + licenses[key])
	output.close()
	quit()
