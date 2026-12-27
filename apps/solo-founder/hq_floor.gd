extends "res://work_floor.gd"
## A dedicated company floor. The desk and lunch coordinates still come
## from office.json so that the same routes work during walks and meetings.

const GOLD := Color("daa466")
const OAK := Color("72432f")

func _replace(slot: String, anchor := Vector3.ZERO) -> bool:
	# Keep the center window bay clear of the shared office's tall tree.
	if slot=="office_plant" and absf(anchor.x)<2. and (settings.show_decor or settings.show_sign):
		return true
	return super._replace(slot,anchor)

func _fit_out() -> void:
	var panel := Color(settings.panel_color)
	var accent := Color(settings.accent)
	if settings.show_decor:
		# A fluted walnut core and a low planter in the window bay.
		_box(Vector3(0,2.54,-4.85),Vector3(5.42,5.08,.27),INK)
		for i in 45:
			var tint := OAK.lightened(.12*_rng.randf())
			_box(Vector3((i-22)*.12,2.54,-4.65),Vector3(.083,5.08,.142),tint)
		for side in [-1.,1.]:
			_box(Vector3(2.72*side,2.54,-4.664),Vector3(.04,5.08,.27),GOLD)
			_strip(Vector3(2.65*side,2.54,-4.57),Vector3(.015,5.08,.018))
			_planter(Vector3(side*3.19,0,-2.79))
		_garden(panel)
		# Inlaid border and a woven rug below the meeting area.
		_box(meeting,Vector3(3.84,.018,1.89),panel)
		for side in [-1.,1.]:
			for x in [1.76,1.815]:
				_box(meeting+Vector3(x*side,.012,0),Vector3(.021,.003,1.89),accent)
	if settings.show_sign:
		_sign(Kit._vec(settings.sign),panel,accent)

func _sign(at: Vector3, panel: Color, accent: Color) -> void:
	_box(at,Vector3(5.12,1.29,.18),GOLD)
	_box(at+Vector3(0,0,.079),Vector3(5.08,1.25,.084),panel)
	for side in [-1.,1.]:
		_strip(at+Vector3(0,.651*side,-.063),Vector3(4.98,.016,.034))
		_glow(at+Vector3(1.66*side,-.707,.245))
		# Concealed accent wash along the upper edge of the walnut wall.
		var wash := OmniLight3D.new()
		wash.position = at+Vector3(1.31*side,.718,.271)
		wash.light_color = accent
		wash.light_energy = 1.46
		wash.omni_range = 1.91
		add_child(wash)
	_box(at+Vector3(-1.236,0,.137),Vector3(.011,.864,.019),GOLD)
	var point := at+Vector3(-1.868,0,.157)
	if logo:
		var icon := Sprite3D.new()
		icon.name = "CompanyLogo"
		icon.texture = logo
		icon.pixel_size = 1.012/maxi(logo.get_width(),logo.get_height())
		icon.position = point
		add_child(icon)
	else:
		caption(self,brand.left(1).to_upper(),point,.98,1.,accent)
	caption(self,brand,at+Vector3(.62,.127,.158),.73,3.39,Color(settings.sign_color))
	caption(self,"H E A D Q U A R T E R S",at+Vector3(.62,-.341,.158),.187,3.23,accent)

func _garden(panel: Color) -> void:
	var base := Vector3(0,0,-4.055)
	shade(self,base,7.,1.53)
	_box(base+Vector3.UP*.274,Vector3(5.16,.54,.72),panel)
	_box(base+Vector3.UP*.548,Vector3(5.19,.025,.74),GOLD)
	_box(base+Vector3.UP*.566,Vector3(5.07,.022,.61),INK)
	_strip(base+Vector3(0,.1,.363),Vector3(5.,.019,.019))
	if _path("office_plant")=="none":
		return
	for i in 112:
		var tilt := _rng.randf_range(.18,1.)
		var basis := Basis(Vector3.UP,i*2.4)*Basis(Vector3.RIGHT,tilt)
		var tint := Color("164437").lerp(Color("a4cb66"),_rng.randf()*.83)
		var stem := base+Vector3(_rng.randf_range(-2.42,2.42),.55,_rng.randf_range(-.17,.18))
		var rise := _rng.randf_range(.37,.88)
		_part("leaf",stem+basis.y*rise*.5,Vector3(.145,rise,.048),tint,basis)

func _lamp(pos: Vector3) -> void:
	# Keep replacement pendants at the two sides of the central wall.
	var at := Vector3(signf(pos.x)*4.33,0,-3.79)
	if _path("office_lamp")!="none":
		_glow(at+Vector3.UP*2.17)
	if _replace("office_lamp",at):
		return
	for i in 3:
		var p := at+Vector3(.46*(i-1),2.48+.325*sin(i*2.4),-.22 if i==1 else 0.)
		_round(p+Vector3.UP*1.82,.012,3.43,INK)
		_round(p+Vector3.UP*.185,.075,.177,GOLD)
		_part("shade",p,Vector3(.318,.257,.318),Color("ffefd1"))
		_round(p+Vector3.UP*.104,.178,.069,BRASS)

func _lounge() -> void:
	# A short banquette beneath the panorama leaves the walkway clear.
	var center := Vector3(4.18,0,-4.35)
	shade(self,center,3.51,1.75)
	shade(self,center+Vector3.BACK*1.06,1.26,1.16)
	var velvet := Color("226761")
	_box(center+Vector3.UP*.236,Vector3(2.56,.335,.944),Color("143338"))
	_box(center+Vector3.UP*.159,Vector3(2.58,.022,.966),GOLD)
	for i in 3:
		var p := center+Vector3((i-1)*.846,0,0)
		_part("cushion",p+Vector3.UP*.447,Vector3(.85,.174,.94),velvet)
		_part("cushion",p+Vector3(0,.778,-.339),Vector3(.85,.677,.295),velvet,Basis(Vector3.RIGHT,-.16))
	_round(center+Vector3(0,.245,1.06),.195,.48,BRASS)
	_round(center+Vector3(0,.503,1.06),.482,.046,Color("f8d6b7"))
	_box(center+Vector3(-.06,.553,1.),Vector3(.23,.047,.32),INK,.29)

func _stacks() -> void:
	# Recessed oak display shelves with a pair of brass sculptures.
	var base := Vector3(-4.127,0,-4.687)
	shade(self,base,3.3,1.59)
	_box(base+Vector3.UP*.426,Vector3(2.51,.85,.581),INK)
	for i in 4:
		var center := base+Vector3(.615*(i-1.5),.462,.309)
		_box(center,Vector3(.588,.729,.049),OAK)
		_box(center+Vector3(.146,.248,.042),Vector3(.045,.041,.042),GOLD)
	_box(base+Vector3.UP*.854,Vector3(2.55,.054,.697),GOLD)
	for i in 2:
		var point := base+Vector3(.712*(2*i-1),.918,0)
		_box(point,Vector3(.497,.075,.38),INK)
		for j in 11:
			_box(point+Vector3(0,.06+j*.053,0),Vector3(.365,.048,.195),GOLD,(2*i-1)*.21*j)
	for i in 3:
		_box(base+Vector3(0,.921+.068*i,0),Vector3(.385,.067,.281),OAK if i==1 else Color("e9c999"),.16*i)
