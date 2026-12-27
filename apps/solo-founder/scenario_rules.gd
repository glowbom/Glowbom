extends RefCounted
## Validate simulator inputs before installing a pack. Bounds reflect the
## actual layout, including ten test cells, eight seats and thirteen trees.
const Config := preload("res://custom_config.gd")
# Each tuple contains the exact dimensions, inclusive minimum and maximum.
const INPUTS := {
	"model":{"tests":[[3],1,10],"passes":[[3,2,3],0,10]},
	"voice":{"seconds":[[3,2],.5,6.],"pace":[[3],.5,2.]},
	"cinema":{"seconds":[[3],1,15]},
	"sketch":{"requests":[[3],1,99],"seats":[[3],1,8]},
	"service":{"refunds":[[3],1,9999],"limits":[[3],1,9999]},
	"replay":{"retry_ms":[[3],100,60000],"delay_ms":[[3],100,60000]},
	"dex":{"required_grip":[[3],0,2]},
	"earth":{"canopy_loss":[[3,3],0,13]},
}

static func _numbers(value: Variant, dimensions: Array, low: float, high: float, whole: bool) -> bool:
	if dimensions.is_empty():
		return (value is int or value is float) and value>=low and value<=high and (not whole or int(value)==value)
	if not value is Array or value.size()!=dimensions[0]:
		return false
	for item in value:
		if not _numbers(item,dimensions.slice(1),low,high,whole):
			return false
	return true

static func _line(value: Variant, limit: int) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length()<=limit and value.strip_escapes()==value

static func validate(data: Dictionary) -> String:
	if data.size()!=INPUTS.size():
		return "Provide all eight startup simulations in scenarios.json."
	var defaults := Config.defaults("scenarios")
	for id in INPUTS:
		var path := "scenarios."+str(id)+"."
		if not data.get(id) is Dictionary:
			return "Missing "+path.trim_suffix(".")+"."
		var item: Dictionary = data[id]
		for field in INPUTS[id]:
			var rule: Array = INPUTS[id][field]
			if not _numbers(item.get(field),rule[0],rule[1],rule[2],id!="voice"):
				return "Keep the original array shape for %s%s and use %s from %s to %s."%[path,field,"numbers" if id=="voice" else "whole numbers",rule[1],rule[2]]
		if not item.get("labels") is Dictionary:
			return "Include "+path+"labels."
		for field in defaults[id].labels:
			var limit := 40 if field=="tip" else (12 if field=="metric" else 24)
			if not _line(item.labels.get(field),limit):
				return "Use 1–%d characters on one line for %slabels.%s."%[limit,path,field]
		for field in ["lines","takes","reasons"]:
			if not defaults[id].has(field):
				continue
			var count: int = defaults[id][field].size()
			var limit := 12 if field=="takes" else 32
			if not item.get(field) is Array or item[field].size()!=count:
				return "Include %d entries for %s%s."%[count,path,field]
			for line in item[field]:
				if not _line(line,limit):
					return "Use 1–%d characters on one line for each %s%s entry."%[limit,path,field]
	for builds in data.model.passes:
		for run in builds:
			for i in 3:
				if run[i]>data.model.tests[i]:
					return "scenarios.model.passes cannot exceed the test count for that budget."
	var shoe: Variant = data.cinema.get("shoe")
	if not shoe is String or shoe.length()!=7 or not shoe.begins_with("#") or not Color.html_is_valid(shoe):
		return "Set scenarios.cinema.shoe to a #RRGGBB color."
	var clouds: Variant = data.earth.get("clouds")
	if not clouds is Array or clouds.size()!=3 or not clouds.all(func(v): return v is bool):
		return "Use three true or false values for scenarios.earth.clouds."
	for row in data.earth.canopy_loss:
		if row[0]!=0:
			return "Start each scenarios.earth.canopy_loss row with zero for the baseline image."
	return ""
