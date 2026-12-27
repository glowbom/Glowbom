extends Control
## Frame the presenter beside the rehearsal panel, or above it on phones.
const Stage := preload("res://presentation_set.gd")
const Scene := preload("res://scene_pack.gd")

func open(sim, panel_right: float, gap: float) -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var settings: Dictionary = Stage.Config.section("presentation").demo
	var strip := gap>0.
	var frame: Dictionary = settings.strip if strip else settings.wide
	var program: Dictionary = sim.program_info().current
	var accent := Color(program.color)
	var area := Vector2(size.x,gap if strip else size.y)
	var viewport := Stage.new()
	viewport.name = "DemoRoof"
	add_child(viewport)
	var image := Stage.Config.image(settings.background)
	if not image:
		image = Scene.sky_texture()
	var resolution := Vector2i((area*minf(1600./area.x,1000./area.y)).round())
	var camera := viewport.prepare(settings,frame,resolution,true)
	if not strip and size.x-panel_right>=156.:
		# Shift the projection instead of turning the presenter away from
		# the lens. A narrow window needs room for the sign as well.
		var span := maxf(2.*tan(deg_to_rad(camera.fov)*.5),1.5*size.y/((size.x-panel_right)*camera.position.z))
		camera.set_frustum(span*camera.near,Vector2(-span*.5*panel_right/size.y*camera.near,0),camera.near,camera.far)
	viewport.backdrop(image)
	viewport.founder(sim.founder,frame)
	var center := Stage.Kit._vec(frame.sign)
	var w: float = frame.size[0]
	var h: float = frame.size[1]
	if settings.supports:
		for side in [-1,1]:
			viewport.block(center+Vector3(w*.38*side,h*.5+2.,0),Vector3(.009,4.,.009),Color(settings.supports))
	viewport.plaque(center,Vector2(w,h),settings,accent)
	viewport.emblem(program.get("badge",0),accent,center+Vector3(-w*.347,0,0),minf(w*.195,h*.56))
	var data := {"program":program.name,"company":sim.name,"founder":sim.founder,"day":"%02d"%sim.week}
	var ink := Color(settings.lettering)
	viewport.lettering(Stage.filled(settings.title,data),center+Vector3(w*.113,h*.083,0),Vector2(w*.654,h*.53),ink)
	viewport.lettering(Stage.filled(settings.subtitle,data),center+Vector3(w*.113,-h*.237,0),Vector2(w*.654,h*.225),ink,false)
	viewport.grade()
	var shade := ColorRect.new()
	shade.color = Color("060a11e8")
	shade.size = size
	add_child(shade)
	var result := TextureRect.new()
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.texture = viewport.get_texture()
	result.size = area
	add_child(result)
