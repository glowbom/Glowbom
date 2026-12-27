extends Node3D
## This node sits inside the placement anchor. Game logic can still move a
## chair or carry a meal while a model animates around its own local origin.
const Motion := preload("res://motion.gd")
const REGISTRY := &"solo_founder_moving_parts"
var _channels := {}

# The whole model moves with this node. Only named groups with tracks need
# another transform. Each instance owns these nodes, even for shared meshes.
func setup(tracks: Array) -> Dictionary:
	var groups := {}
	for track: Dictionary in tracks:
		var label: String = track.get("group","")
		var target: Node3D = self
		if label:
			if not groups.has(label):
				var part := Node3D.new()
				part.name = label
				add_child(part)
				groups[label] = part
			target = groups[label]
		if not _channels.has(target):
			_channels[target] = []
		var p: Array = track.get("pivot",[0,0,0])
		_channels[target].append({"track":track,"pivot":Vector3(p[0],p[1],p[2])})
	return groups

func _enter_tree() -> void:
	var viewport := get_viewport()
	if not viewport.has_meta(REGISTRY):
		viewport.set_meta(REGISTRY,[])
	viewport.get_meta(REGISTRY).append(self)

func _exit_tree() -> void:
	var viewport := get_viewport()
	var nodes: Array = viewport.get_meta(REGISTRY)
	nodes.erase(self)
	if nodes.is_empty():
		viewport.remove_meta(REGISTRY)

static func update(root: Node, seconds: float, event: String, progress: float) -> void:
	if not root.is_inside_tree():
		return
	var viewport := root.get_viewport()
	if not viewport.has_meta(REGISTRY):
		return
	for node in viewport.get_meta(REGISTRY):
		if root.is_ancestor_of(node):
			node._sample(seconds,event,progress)

func _sample(seconds: float, event: String, progress: float) -> void:
	for target: Node3D in _channels:
		# Recompute from rest every time, including the frame an event ends.
		var local := Transform3D.IDENTITY
		for binding: Dictionary in _channels[target]:
			var pose := Motion.object_pose(binding.track,seconds,event,progress)
			if pose.is_empty():
				continue
			var degrees: Vector3 = pose.get("rotation",Vector3.ZERO)
			var offset: Vector3 = pose.get("position",Vector3.ZERO)
			var pivot: Vector3 = binding.pivot
			var axes := Basis.from_euler(degrees * (PI/180.))
			local = Transform3D(axes,offset + pivot - axes*pivot) * local
		if target.transform != local:
			target.transform = local
