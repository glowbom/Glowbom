extends RefCounted
## The directory and the photographed sign use the same original marks.
const Config := preload("res://custom_config.gd")

static func draw_badge(mark: Control, id: int, color: Color) -> void:
	var picture := Config.image(Config.section("presentation").badges.get(str(id),""))
	if picture:
		var extent := picture.get_size()
		extent *= 38./maxf(extent.x,extent.y)
		mark.draw_texture_rect(picture,Rect2(-extent*.5,extent),false)
		return
	match id%4:
		0:
			for i in 3:
				mark.draw_line(Vector2(-16+i*10,14),Vector2(-10+i*10,-2-i*6),color,6,true)
		1:
			for side: int in [-1,1]:
				mark.draw_polyline(PackedVector2Array([Vector2(5*side,-13),Vector2(17*side,0),Vector2(5*side,13)]),color,5,true)
		2:
			for i in 3:
				mark.draw_arc(Vector2.ZERO,7+i*5,i*PI*.5,PI*1.45+i*PI*.5,30,color,3,true)
		3:
			mark.draw_circle(Vector2.ZERO,15,color,false,3,true)
			mark.draw_rect(Rect2(-3,-8,6,16),color)
