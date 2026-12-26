extends RefCounted
## Shared joint layout for editable characters. The owner drives the torso,
## gaze, hands and two-bone chains. Secondary motion is sampled in local time.
const Kit := preload("res://model_kit.gd")
var limbs: Array[Node3D] = []
var palms: Array[Node3D] = []
var eyes: Node3D
var ears: Array[Node3D] = []
var wings: Array[Node3D] = []
var tail: Node3D

func _init(slot: String, base: Node3D, spine: Node3D, head: Node3D, pelvis := Vector3.ZERO) -> void:
	Kit.mount(spine,slot,"root").position = pelvis
	Kit.mount(spine,slot,"body").position = pelvis
	Kit.mount(head,slot,"head")
	eyes = Kit.mount(head,slot,"eyes")
	eyes.position.y = .032
	tail = Kit.mount(spine,slot,"tail")
	tail.position = pelvis+Vector3(0,.105,.085)
	for i in 2:
		var suffix := "_l" if i==0 else "_r"
		var side := 2.*i-1.
		for bone in ["thigh","shin","foot","arm","forearm"]:
			limbs.append(Kit.mount(base,slot,bone+suffix))
		palms.append(Kit.mount(base,slot,"hand"+suffix))
		var ear := Kit.mount(head,slot,"ear"+suffix)
		ear.position = Vector3(.084*side,.108,0.)
		ears.append(ear)
		var wing := Kit.mount(spine,slot,"wing"+suffix)
		wing.position = pelvis+Vector3(.126*side,.414,.047)
		wings.append(wing)

func express(time: float, energy := 0., rest := 0.) -> void:
	var blink := smoothstep(.987,1.,sin(1.89*time+.53*sin(2.34*time)))
	eyes.scale.y = maxf(.035,(1.-blink)*(1.-rest))
	var awake := 1.-rest
	var beat := sin(3.17*time)
	tail.rotation = Vector3(.12*beat*awake,.22*sin(1.92*time)*awake,rest*.68+.08*beat)
	for i in 2:
		var side := i*2.-1.
		var twitch := smoothstep(.87,1.,sin(time*2.92+side*1.14))
		ears[i].rotation.z = side*(.071*beat+.155*twitch-.32*rest)
		ears[i].rotation.x = -.12*twitch*awake
		var flap := (.053+.25*energy)*sin((time+.037*side)*5.47)
		wings[i].rotation.y = side*(flap*awake+.43*rest)
		wings[i].rotation.z = side*(.027*beat+.29*energy-.18*rest)
