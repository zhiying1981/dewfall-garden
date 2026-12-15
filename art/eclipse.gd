extends RefCounted
## The second orchard. Plant, fusion and enemy IDs are global, as in the battle model.
const A := preload("res://art/creatures.gd")
const H := preload("res://art/harvest.gd")
const G := preload("res://art/legends.gd")
const S := preload("res://art/special.gd")
const F := preload("res://art/finery.gd")
const I := "32253b"
const LEAF := "24493d"
const Y := "ffda4e"
const W := "ffffe6"
const ICE := "c8ffff"
const SHEET := "res://art/eclipse.png"
const TILT := [-0.08,0.08,-0.03,0.025,-0.05,-0.12,0.13,-0.03,-0.09,0.03]
const REACH := [-0.05,0.06,-0.08,0.035,0.04,0.02,0.05,-0.09,0.045,0.055]
static var _sheet: Texture2D
static var _loaded := false


# Rows 0–5 are pairs of idle/action frames for each palette. Rows 6–7 are
# the hybrids. Larger frames for bosses and their moving hands are stored below.
static func _tile(c: CanvasItem, n: int) -> bool:
	if not _loaded:
		_loaded = true
		if ResourceLoader.exists(SHEET,"Texture2D"):
			_sheet = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var image := Image.load_from_file(SHEET)
			if image and not image.is_empty():
				image.generate_mipmaps()
				_sheet = ImageTexture.create_from_image(image)
	if not _sheet:
		return false
	var dst := Rect2(-48,-88,96,96)
	var start := Vector2(n%10*96,floori(n/10.0)*96)
	if n>=80:
		dst = Rect2(-64,-112,128,120)
		start = Vector2((n-80)%6*128,768+floori((n-80)/6.0)*120)
		if n>=86:
			dst = Rect2(-36,-56,88,60)
			start += Vector2(28,56)
	c.draw_texture_rect_region(_sheet,dst,Rect2(start*2.5,dst.size*2.5))
	return true


static func plant(c: CanvasItem, k: int, p: Vector2, zoom: float, t: float, power: float=0.0, style: int=0) -> void:
	if k<20 or k>29:
		return
	var i := k-20
	var s := clampi(style,0,2)
	var action := clampf(power,0,1)
	var sway := sin(t*(2.7+i*0.08))
	var active := action>0.28 or fposmod(t+i*0.21,4.92)>4.78
	F._shadow(c,p,zoom)
	var tilt := 0.026*sway+float(TILT[i])*action
	var stretch := 1+0.014*sway+float(REACH[i])*action
	A._pose(c,p,zoom,0,0,tilt,stretch)
	if not _tile(c,i+10*int(active)+20*s):
		_body(c,i,active)
		if s:
			F.brooch(c,s)
	if s:
		var at := p+Vector2(-29+2.2*cos(t*2.3),-65+2.6*sin(t*3.65))*zoom
		A._pose(c,at,zoom,0,0,0.16*sin(t*2.3))
		if not F._tile(c,87+s,Rect2(-16,-16,32,24)):
			F.companion(c,s)
		A._pose(c,p,zoom)
	if i==6:
		var f := fposmod(t*1.9,1.0)
		c.draw_arc(Vector2(22,-42),11+9*f,-0.72,0.72,10,Color(0.88,1,0.75,1-f),2.2,true)
	elif i==1:
		A._dot(c,30,-63+4*sway,1.75+action,"ffb332")
		A._dot(c,-23,-72+2*cos(5*t),1.5,"ffed85")
	elif i==5:
		if action>0.05:
			A._stroke(c,"17 -46 30 -55 27 -47 41 -50","edfaff",2.5)
	else:
		A._sparkle(c,31,-57+8*sin(3*t),2.5+0.8*sway+1.4*action)
		if i in [0,3,8,9]:
			A._sparkle(c,-32,-32+4*cos(4*t),2.2+0.7*cos(t*4)+action)
	c.draw_set_transform(Vector2.ZERO)


static func fusion(c: CanvasItem, id: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if id<4 or id>11:
		return
	var f := clampf(power,0,1)
	var active := f>0.29 or fposmod(t+id*0.38,5.05)>4.92
	F._shadow(c,p,zoom)
	var sway := sin(t*2.9)
	A._pose(c,p,zoom,0,0,0.025*sway+(-0.08 if id%2==0 else 0.07)*f,1+0.016*sway+0.046*f)
	if not _tile(c,60+id-4+int(active)*10):
		_hybrid(c,id,active)
	A._sparkle(c,34,-57+6*sway,3.2+f*2+sin(t*4))
	A._sparkle(c,-33,-22-6*sway,2.4+cos(3*t)+f)
	c.draw_set_transform(Vector2.ZERO)


static func draw_enemy(c: CanvasItem, k: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if k<15 or k>17:
		return
	var i := k-15
	var f := clampf(power,0,1)
	var beat := t*(4.7+0.4*i)
	var tilt := 0.017*sin(beat)-0.07*f
	var bob := -absf(sin(beat))*2.8 if i!=1 else -4.3+2.5*sin(t*3)
	A._pose(c,p,zoom*1.39)
	if not A._tile(c,1,4,zoom):
		A._shadow(c,true)
	for n in 2:
		var dx := (-13.0 if n==0 else 13.0)+6.0*cos(beat+n*PI)
		var dy := -maxf(0,sin(beat+n*PI))*5.0 if i!=1 else bob
		A._pose(c,p,zoom,dx,dy)
		S._tile(c,0 if i==0 else 1,2,zoom)
	A._pose(c,p,zoom,-3*f,bob+1.2*f,tilt,1+0.011*sin(t*3))
	if not _tile(c,80+i+3*int(f>0.3)):
		_monarch(c,i,f>0.3)
	if i==0:
		A._dot(c,-38,-83+sin(beat)*6,2.8,Y)
		A._dot(c,34,-96+cos(beat)*5,2.3,"ff9134")
	elif i==1:
		A._sparkle(c,-46,-64,3.5+1.7*sin(t*7))
	else:
		A._sparkle(c,-7,-85,3.2+sin(t*4))
		A._sparkle(c,37,-59,2.6+1.5*cos(t*5))
	A._pose(c,p,zoom,-11*f,bob-3*f,tilt-0.125*f+0.055*cos(beat))
	if not _tile(c,86+i):
		_arm(c,i)
	c.draw_set_transform(Vector2.ZERO)


static func _base(c: CanvasItem, frost: bool) -> void:
	A._stroke(c,"-2 -10 Q 8 -18 -2 -33",LEAF,11.5)
	A._stroke(c,"-2 -10 Q 8 -18 -2 -33","43ad9c" if frost else "8abf53",6.2)
	A._root(c,frost)


static func _body(c: CanvasItem, i: int, act: bool) -> void:
	_base(c,i in [0,3,5,8])
	match i:
		0: _kelp(c,act,false)
		1: _maple(c,act,false)
		2: _amber(c,act)
		3: _moon(c,act)
		4: _cactus(c,act,false)
		5: _magnet(c,act)
		6: _echo(c,act)
		7: _sand(c,act)
		8: _aurora(c,act)
		9: _corona(c,act,false)


static func _hybrid(c: CanvasItem, id: int, act: bool) -> void:
	_base(c,id in [5,7,8,9,11])
	match id:
		4: _twins(c,act)
		5: _chime(c,act)
		6: _cloud(c,act)
		7: _fire_moon(c,act)
		8: _kelp(c,act,true)
		9: _maple(c,act,true)
		10: _cactus(c,act,true)
		11: _corona(c,act,true)


static func _orb(c: CanvasItem, x: float, y: float, r: float, tint: String="52dcf7") -> void:
	A._oval(c,x,y,r,r,tint,"224969",2.1)
	A._oval(c,x,y-0.12*r,r*0.83,r*0.74,"d6fffeb4")
	A._dot(c,x-r*0.31,y-r*0.36,r*0.26,"ffffff")


static func _kelp(c: CanvasItem, act: bool, charge: bool) -> void:
	A._shape(c,"-14 -16 Q -38 -20 -35 -42 Q -42 -63 -27 -70 Q -26 -58 -14 -52 10 -41 Q 17 -56 35 -55 Q 27 -44 34 -31 Q 31 -15 15 -13","248e89",LEAF,2.6)
	A._mark(c,"-32 -34 Q -34 -55 -29 -65 Q -25 -49 -19 -47 -17 -35","54eac2")
	A._mark(c,"16 -25 Q 19 -47 30 -51 Q 26 -41 31 -32 26 -26","61d8bb")
	if charge:
		A._shape(c,"-25 -49 -39 -69 -28 -65 -30 -81 -13 -63 -21 -62 -8 -49",Y,I,2.4)
		A._shape(c,"14 -53 26 -73 25 -64 37 -81 33 -66 40 -69 26 -47",Y,I,2.4)
	else:
		_orb(c,-14,-69,8)
		_orb(c,4,-77,5)
		_orb(c,23,-65,7)
	A._oval(c,0,-42,26.5,25.5,"378fd0",I,2.8)
	A._oval(c,0,-44,23.9,21.8,"77d5ff" if not charge else "65a2ff")
	A._oval(c,1,-41,19.7,17.9,"a7fff0" if not charge else "a5f3fa")
	A._stroke(c,"-21 -48 Q -18 -59 -7 -61",W,3.7)
	A._dot(c,1,-62,1.9,W)
	H._smile(c,4,-41,act)
	A._oval(c,-10,-36,3.6,2.1,"fa96ad")
	A._oval(c,18,-37,3.3,1.9,"fa96ad")
	A._shape(c,"-29 -28 Q -13 -28 -3 -20 Q 7 -27 30 -28 Q 21 -13 5 -14 0 -9 -6 -14 Q -23 -13 -29 -27","3cb3a3",LEAF,2.3)
	A._mark(c,"-25 -26 -7 -21 -14 -17","bcf58a")
	if charge:
		A._shape(c,"-2 -73 -11 -55 -3 -56 -7 -46 11 -62 3 -61 9 -73",Y,I,2.1)
		G._star(c,Vector2(0,-18),7,4,0.57,Y,I,1.9)
	else:
		_orb(c,-28,-28,7)
		_orb(c,29,-33,8)
		_orb(c,3,-20,5)


static func _maple(c: CanvasItem, act: bool, frost: bool) -> void:
	A._shape(c,"-4 -22 -28 -18 -24 -29 -42 -39 -34 -44 -39 -62 -20 -57 -17 -67 -10 -59 0 -82 10 -60 17 -68 19 -58 39 -63 32 -45 41 -40 25 -30 29 -18 8 -21 0 -13","c13939",I,2.8)
	A._mark(c,"-6 -26 -23 -22 -18 -30 -38 -39 -30 -42 -36 -59 -17 -53 -16 -63 -9 -55 0 -78 7 -52 2 -31","4bbde4" if frost else "ff7946")
	A._mark(c,"-33 -56 -13 -50 -17 -45","d4ffff" if frost else "ffc763")
	A._mark(c,"0 -78 7 -59 1 -48","dfffff" if frost else "ffdd7c")
	A._mark(c,"4 -42 15 -62 16 -52 35 -59 28 -43 36 -40 20 -31 24 -22 7 -24","ff7637")
	A._mark(c,"17 -50 35 -59 23 -47","ffdc7f")
	A._shape(c,"-21 -35 Q -18 -54 -6 -55 0 -62 7 -54 Q 25 -52 23 -34 Q 21 -19 2 -20 Q -17 -18 -21 -34","ec853d",I,2.5)
	A._oval(c,2,-39,18.8,15,"ffcf6b")
	A._mark(c,"-15 -42 Q -8 -53 1 -53 4 -47 Q -7 -49 -15 -42","fff4ad")
	H._smile(c,4,-38,act)
	A._stroke(c,"-10 -46 -3 -43",I,2.1)
	A._stroke(c,"11 -44 17 -47",I,2.2)
	if frost:
		A._shape(c,"-28 -18 -35 -36 -22 -31 -24 -42 -11 -28 -10 -17","60c3fa",I,2.2)
		G._star(c,Vector2(-19,-29),9,6,0.48,"ebffff","266a97",1.5)
		A._shape(c,"20 -14 Q 11 -19 20 -31 22 -24 29 -37 Q 38 -18 24 -14","fb6138",I,2.2)
		A._mark(c,"20 -16 Q 18 -19 21 -24 24 -21 28 -29 Q 32 -17 22 -16",Y)
	else:
		A._shape(c,"-14 -23 -4 -28 0 -24 5 -30 14 -24 5 -19 0 -12 -5 -18","e85432",I,2.2)
		A._dot(c,0,-21,3.5,"ffe653")


static func _amber(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-1 -55 Q -19 -58 -24 -73 Q -6 -78 0 -61 Q 4 -79 25 -78 Q 25 -60 3 -57","54ad62",LEAF)
	A._mark(c,"5 -62 Q 10 -75 22 -76 14 -65","b8eb6e")
	A._stroke(c,"-15 -69 -6 -63","bde875",2)
	A._shape(c,"-28 -15 -38 -34 -33 -51 -20 -60 -8 -58 1 -64 14 -59 24 -59 36 -47 39 -30 29 -15 16 -10 4 -12 -6 -8 -20 -11","b0502a",I,3)
	A._mark(c,"-26 -18 -35 -34 -30 -50 -20 -57 -10 -53 -17 -38 -12 -17","ffad38")
	A._mark(c,"-31 -39 -28 -51 -17 -55 -22 -40","ffe579")
	A._mark(c,"15 -55 24 -56 34 -44 36 -31 27 -19 20 -21 21 -41","fba43b")
	A._mark(c,"20 -54 25 -53 31 -44 26 -36","ffdf75")
	A._shape(c,"-19 -33 -12 -53 2 -60 17 -52 23 -32 13 -15 0 -10 -12 -17","f58a2c","8f462a",2.5)
	A._mark(c,"-16 -35 -10 -51 2 -58 15 -50 20 -34 11 -23 1 -19 -10 -22","ffc144")
	A._mark(c,"-10 -51 2 -57 14 -49 -3 -45","fff18d")
	H._smile(c,4,-36,act)
	A._stroke(c,"-9 -43 -3 -41",I,2)
	A._stroke(c,"10 -42 16 -45",I,2)
	A._shape(c,"-9 -19 1 -26 11 -18 1 -8","8dece1",I,2.1)
	A._mark(c,"-6 -19 1 -24 1 -12",W)


static func _moon(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-3 -12 Q -38 -9 -38 -43 Q -15 -43 -8 -30 Q -6 -21 1 -23 Q 9 -38 36 -39 Q 31 -16 5 -10","2a9580",LEAF,2.7)
	A._mark(c,"-33 -40 Q -13 -34 -10 -22 -25 -30","93e5b3")
	A._mark(c,"11 -22 Q 18 -34 32 -36 26 -28","9bdff5")
	A._shape(c,"19 -24 Q -18 -4 -29 -42 Q -33 -69 -6 -80 Q -22 -53 -4 -39 Q 10 -29 28 -45 Q 28 -32 19 -25","e99d42",I,2.8)
	A._mark(c,"-11 -75 Q -21 -55 -10 -40 Q 6 -24 25 -41 Q 15 -18 -7 -25 Q -39 -38 -11 -75","ffe66c")
	A._stroke(c,"-24 -53 Q -23 -63 -18 -66",W,2.9)
	A._shape(c,"10 -72 Q 15 -64 27 -49 Q 38 -29 13 -21 Q -13 -20 -12 -40 Q -12 -48 2 -61","5286d2",I,2.7)
	A._oval(c,10,-41,19,16,"acdbfa")
	A._mark(c,"-6 -47 10 -68 24 -47","94cef6")
	A._stroke(c,"-4 -49 5 -59",W,3.1)
	H._smile(c,12,-41,act,2.8)
	A._oval(c,-1,-37,3.2,1.9,"c38ce4")
	G._star(c,Vector2(20,-65),8.3,4,0.52,Y,I,1.8)
	_orb(c,-18,-21,6)
	_orb(c,19,-19,5)

static func _cactus(c: CanvasItem, act: bool, venom: bool) -> void:
	var dark := "514273" if venom else "278255"
	var mid := "9758b6" if venom else "55bd69"
	var light := "e3a5fa" if venom else "a8e86c"
	if venom:
		A._shape(c,"-13 -44 Q -48 -49 -38 -65 Q -23 -78 -11 -48","b4f5f5",I,2.5)
		A._shape(c,"9 -43 Q 29 -76 38 -60 Q 47 -44 19 -39","b4f5f5",I,2.5)
		A._stroke(c,"-32 -61 -23 -54",W,2)
		A._stroke(c,"32 -56 23 -48",W,2)
	A._shape(c,"-14 -16 Q -35 -11 -39 -34 Q -43 -53 -32 -52 Q -24 -51 -25 -36 -15 -38",mid,I)
	A._shape(c,"15 -34 24 -37 Q 23 -55 33 -53 Q 44 -50 38 -32 Q 35 -14 16 -18",mid,I)
	A._stroke(c,"-35 -44 -34 -36",light,2.7)
	A._stroke(c,"29 -46 30 -38",light,2.6)
	A._shape(c,"-20 -20 Q -30 -41 -18 -56 Q -9 -70 7 -66 Q 27 -62 26 -37 Q 24 -9 2 -9 Q -11 -9 -20 -20",dark,I,2.8)
	A._oval(c,2,-39,20.8,24.4,mid)
	A._oval(c,4,-41,16.4,20.5,light)
	A._stroke(c,"-15 -49 Q -11 -58 -7 -58","e2f8ab",2.6)
	if venom:
		A._shape(c,"-18 -52 Q -2 -46 21 -54 20 -45 Q -5 -40 -20 -47",Y,I,1.8)
		A._shape(c,"-17 -27 Q 2 -20 23 -27 18 -18 Q 0 -13 -12 -20",Y,I,1.8)
		A._shape(c,"23 -31 42 -22 21 -22","eeed70",I,2)
	H._smile(c,5,-38,act,2.9)
	for at in [Vector2(-27,-25),Vector2(33,-33),Vector2(-12,-30),Vector2(17,-20)]:
		G._star(c,at,4.0,4,0.33,"fff7bf",I,1.1)
	A._shape(c,"-14 -63 Q -24 -74 -9 -72 Q -5 -85 4 -76 Q 16 -82 16 -71 Q 27 -64 12 -60 0 -55 -10 -59","f46ba9" if not venom else "db4eb9",I,2.5)
	A._mark(c,"-13 -69 Q -4 -68 0 -60 -10 -62","ffbae7")
	A._oval(c,2,-67,6.1,5.7,Y,I,1.8)
	A._dot(c,0,-68,2,W)


static func _magnet(c: CanvasItem, act: bool) -> void:
	# An iron cap and two open poles leave the face on the pale stem visible.
	A._shape(c,"-14 -44 -21 -18 Q -21 -8 0 -8 Q 25 -8 21 -20 14 -43","a981b1",I,2.8)
	A._mark(c,"-11 -42 -17 -19 Q -14 -10 1 -11 Q 21 -10 18 -19 13 -42","f0d5f3")
	H._smile(c,4,-26,act,3)
	A._shape(c,"-34 -43 Q -28 -68 -2 -70 Q 28 -68 35 -43 Q 26 -34 2 -37 Q -30 -34 -34 -42","454576",I,3)
	A._mark(c,"-30 -46 Q -21 -68 1 -67 Q 19 -65 30 -47 Q 10 -54 -2 -48","878bd3")
	A._stroke(c,"-17 -57 -11 -61","bebeff",3)
	A._shape(c,"-24 -79 -10 -79 -10 -58 Q -10 -47 0 -47 Q 12 -48 12 -59 12 -79 26 -79 26 -57 Q 25 -33 2 -32 Q -25 -32 -24 -57","e24f59",I,2.8)
	A._mark(c,"1 -44 Q 15 -46 15 -57 14 -76 23 -76 23 -57 Q 21 -34 1 -35","47b6f1" if not act else "aaf8ff")
	A._shape(c,"-25 -81 -10 -81 -10 -70 -25 -70","c0ddec",I,2.1)
	A._shape(c,"12 -81 26 -81 26 -70 12 -70","c0ddec",I,2.1)
	A._stroke(c,"-21 -61 -13 -61",W,2.3)
	A._stroke(c,"-17 -65 -17 -57",W,2.3)
	A._stroke(c,"15 -61 23 -61",W,2.3)
	A._shape(c,"1 -73 -5 -63 -1 -63 -3 -54 6 -66 2 -66 5 -73",Y,I,1.5)
	A._dot(c,-25,-46,2.4,"fff2ad")


static func _echo(c: CanvasItem, act: bool) -> void:
	# A miniature bamboo pipe organ.
	A._shape(c,"-28 -17 -36 -60 -20 -63 -11 -22","45986f",LEAF,2.7)
	A._mark(c,"-32 -58 -26 -59 -18 -24 -26 -22","b5e765")
	A._oval(c,-28,-61,8.8,4.8,"cbf5a2",LEAF,2.1)
	A._oval(c,-28,-61,5,2.3,"346044")
	A._stroke(c,"-32 -43 -20 -45",LEAF,2.4)
	A._shape(c,"9 -21 21 -70 36 -67 28 -23","3ba390",LEAF,2.8)
	A._mark(c,"14 -26 23 -67 29 -66 23 -23","8ced96")
	A._oval(c,29,-68,8.7,4.8,"d3ef96",LEAF,2)
	A._oval(c,29,-68,5,2.3,"326351")
	A._stroke(c,"17 -49 33 -46",LEAF,2.2)
	A._shape(c,"-20 -19 -16 -71 12 -71 20 -19 Q 0 -9 -19 -18","439d67",LEAF,2.9)
	A._mark(c,"-17 -26 -13 -69 5 -68 13 -25","91db70")
	A._stroke(c,"-10 -60 -10 -47","d1ef96",3.1)
	A._oval(c,-2,-70,14.1,6.5,"d1ef99",LEAF,2.4)
	A._oval(c,-2,-70,9.3,3.2,"396d4e")
	A._oval(c,0,-52,17.8,3.7,"c7e574",LEAF,2.3)
	H._smile(c,1,-39,act,3.0)
	A._shape(c,"-29 -25 Q -9 -20 27 -26 26 -17 Q -1 -10 -29 -17","f4b357","673a2e",2.2)
	A._dot(c,1,-19,5.2,"f6714d")
	A._stroke(c,"-8 -56 Q 3 -81 20 -81",LEAF,3.8)
	A._shape(c,"0 -59 Q 4 -81 23 -82 Q 20 -66 3 -60","71d762",LEAF,2.2)
	A._mark(c,"4 -65 19 -79 15 -70","bef481")


static func _sand(c: CanvasItem, act: bool) -> void:
	A._stroke(c,"2 -58 Q -1 -71 12 -79",I,6)
	A._stroke(c,"2 -58 Q -1 -71 12 -79","9a5837",2.9)
	A._shape(c,"1 -65 Q -14 -60 -24 -74 Q -10 -85 2 -68","50ab7a",LEAF,2.3)
	A._mark(c,"-21 -74 Q -10 -80 -2 -67","b7ed7c")
	A._shape(c,"-33 -33 Q -29 -43 -16 -50 Q -17 -65 -3 -66 Q 13 -69 18 -53 23 -46 Q 39 -37 31 -20 Q 13 -6 -11 -11 Q -37 -13 -33 -33","db843e",I,2.8)
	A._mark(c,"-30 -31 Q -28 -40 -13 -48 Q -15 -64 -1 -63 Q 12 -66 14 -51 21 -44 Q 36 -33 27 -22 Q 0 -4 -26 -20","ffd065")
	A._mark(c,"-22 -34 Q -13 -58 -2 -60 Q 11 -63 16 -43 Q 1 -47 -17 -30","ffec98")
	A._shape(c,"-15 -55 Q 2 -60 18 -54 21 -48 Q 0 -53 -17 -48","5db6b1",I,2.1)
	A._shape(c,"-3 -54 3 -62 9 -55 2 -48","4c98eb",I,1.9)
	H._smile(c,3,-36,act,3.4)
	A._oval(c,-11,-30,3.2,1.9,"ec8457")
	A._oval(c,18,-31,3.1,1.9,"ec8457")
	A._shape(c,"-28 -40 Q -50 -18 -7 -20 Q 27 -22 35 -37 Q 51 -17 9 -11 Q -24 -3 -38 -17 Q -48 -29 -28 -40","eba844","763c27",2.2)
	A._mark(c,"-35 -29 Q -36 -13 2 -18 Q 29 -20 37 -31 Q 30 -13 0 -12 Q -36 -8 -36 -27","ffef93")
	A._dot(c,-36,-39,2.6,Y)
	A._dot(c,33,-43,2.5,"f9a554")


static func _aurora(c: CanvasItem, act: bool) -> void:
	# Layered petals curl around a blue-violet centre.
	A._shape(c,"-28 -27 -41 -57 -21 -50 -28 -77 -8 -64 1 -83 13 -65 29 -76 22 -52 41 -62 32 -31 Q 1 -9 -28 -26","5d66c2",I,2.7)
	A._mark(c,"-30 -33 -38 -54 -22 -47 -15 -32","59f3de")
	A._mark(c,"-20 -55 -25 -73 -6 -61 -4 -45","8bc4ff")
	A._mark(c,"-18 -55 -24 -71 -13 -61","d6fffc")
	A._mark(c,"-7 -60 1 -80 11 -61 3 -49","bf88fc")
	A._mark(c,"1 -80 1 -61 -7 -58","ffd6ff")
	A._mark(c,"12 -59 26 -73 20 -51 12 -42","6bf2cd")
	A._mark(c,"21 -45 38 -58 29 -33 16 -31","e795f8")
	A._oval(c,1,-42,25,19.7,"5b5ca6",I,2.7)
	A._oval(c,1,-44,22.6,16.4,"b3bafe")
	A._mark(c,"-21 -44 Q -17 -64 6 -59 Q 21 -58 23 -43 Q 6 -52 -6 -48","82e8fb")
	A._stroke(c,"-16 -51 -11 -55",W,2.8)
	H._smile(c,4,-42,act,3.3)
	A._shape(c,"-34 -29 Q -28 -38 -11 -30 Q 15 -19 38 -41 Q 37 -20 5 -17 Q -32 -23 -36 -10","36c3c7",I,2.5)
	A._mark(c,"-31 -26 Q -25 -35 -6 -27 Q 16 -19 35 -36 Q 23 -19 6 -21 Q -21 -29 -31 -26","baffed")
	G._star(c,Vector2(2,-58),9.2,4,0.48,"fff47e",I,1.9)
	G._star(c,Vector2(-7,-21),7.2,4,0.46,"f8c3fd",I,1.7)


static func _corona(c: CanvasItem, act: bool, prism: bool) -> void:
	var center := Vector2(0,-45)
	G._star(c,center,38.5,13,0.8,"f59533" if not prism else "a85cbb",I,2.5,-0.1)
	A._oval(c,0,-45,30,30,Y if not prism else "ffce7a",I,2.1)
	A._oval(c,0,-45,24,24,"ff9b43" if not prism else "f497c1")
	A._shape(c,"-15 -39 Q -19 -62 0 -77 Q 18 -63 15 -40","f55135" if not prism else "f578bd",I)
	A._mark(c,"-11 -46 Q -10 -65 0 -73 1 -50","ffb275" if not prism else "ffd0e6")
	A._shape(c,"-21 -31 Q -38 -40 -34 -62 Q -15 -59 -8 -42","ff8d2e" if not prism else "6785f4",I)
	A._mark(c,"-27 -42 -32 -59 Q -16 -54 -13 -46",Y if not prism else "a1d7ff")
	A._shape(c,"19 -32 Q 38 -42 34 -64 Q 9 -57 8 -42","fb8229" if not prism else "cf62de",I)
	A._mark(c,"24 -42 32 -61 Q 18 -54 13 -46",Y if not prism else "fdc5ff")
	A._oval(c,1,-42,21.8,17.3,"df6433" if not prism else "9f5ac4",I,2.7)
	A._oval(c,2,-44,19.3,14.8,"ffdc6b" if not prism else "ffeaa5")
	H._smile(c,5,-44,act,3.15)
	A._oval(c,-9,-40,3.2,1.8,"ff9283")
	A._oval(c,18,-41,3,1.8,"ff9283")
	A._shape(c,"-3 -16 Q -30 -12 -40 -43 Q -18 -43 -3 -28","ed5030" if not prism else "3aba9d",I,2.7)
	A._mark(c,"-35 -40 Q -21 -38 -7 -26 -21 -29","ffb049" if not prism else "82f7ca")
	A._shape(c,"1 -16 Q 31 -13 41 -43 Q 15 -44 4 -26","f1722b" if not prism else "f26454",I,2.7)
	A._mark(c,"6 -22 Q 22 -42 37 -40 Q 22 -23 6 -22","ffcb54" if not prism else "ffa954")
	A._shape(c,"-12 -22 1 -35 15 -22 1 -9",Y if not prism else "83d7ff",I,2.4)
	G._star(c,Vector2(1,-22),8.2,5,0.55,"ff8436" if not prism else Y,I,1.5)

static func _twins(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-21 -34 Q -39 -58 -31 -74 Q -15 -70 -7 -58 Q -4 -91 14 -80 Q 18 -64 6 -57 Q 28 -71 36 -54 15 -30","69b954",LEAF,2.8)
	A._mark(c,"-2 -59 Q -3 -80 12 -79 Q 8 -64 -2 -59","c8fa79")
	A._mark(c,"18 -55 Q 23 -61 32 -55 22 -51","abdf54")
	G._star(c,Vector2(-15,-51),27,5,0.59,"eb7061",I,2.5,-0.24)
	G._star(c,Vector2(16,-36),26,5,0.64,"ffc55e",I,2.4,0.31)
	A._oval(c,-14,-50,18.4,17.5,"d23752",I,2.5)
	A._oval(c,-14,-52,16.2,14.8,"ff7773")
	A._stroke(c,"-25 -58 -20 -62","ffc6a5",2.7)
	H._smile(c,-12,-52,act,2.6)
	A._oval(c,15,-36,18.5,17.8,"ae2b4e",I,2.6)
	A._oval(c,16,-38,16.2,15.1,"f15373")
	A._stroke(c,"5 -43 9 -47","ffd497",3)
	H._smile(c,18,-38,act,2.6)
	A._shape(c,"-36 -39 Q -20 -30 -9 -35 Q 3 -18 18 -22 Q 29 -21 39 -34 Q 29 -11 -1 -12 Q -28 -13 -36 -37","368d59",LEAF,2.3)
	A._mark(c,"-31 -35 Q -16 -29 -11 -32 Q -5 -23 9 -18 Q -16 -17 -31 -35","a0e879")
	G._star(c,Vector2(-5,-23),9.4,5,0.6,Y,I,1.9)
	A._dot(c,-8,-25,1.6,W)


static func _chime(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-26 -13 -35 -68 -20 -71 -9 -15","42b6a1",LEAF,2.3)
	A._mark(c,"-27 -22 -32 -66 -26 -68 -17 -28","8bf1bf")
	A._stroke(c,"-30 -49 -18 -51",LEAF,2)
	A._stroke(c,"-32 -65 Q -4 -85 27 -65",LEAF,6.4)
	A._stroke(c,"-32 -65 Q -4 -85 27 -65","7de6a6",3.2)
	A._shape(c,"-22 -70 Q -25 -86 -9 -79 Q -2 -73 -22 -70","adf574",LEAF,2)
	A._shape(c,"4 -70 Q 22 -84 39 -75 Q 30 -62 18 -66 12 -59","68c8de",LEAF,2.5)
	A._mark(c,"12 -70 Q 27 -79 36 -75 23 -70",ICE)
	A._stroke(c,"9 -73 9 -62",I,3.3)
	A._oval(c,7,-31,27,7,"4d7abb",I,2.6)
	A._shape(c,"5 -34 Q 19 -24 14 -14 8 -9 1 -14 Q -5 -21 5 -34","5ca8eb",I,2.3)
	A._mark(c,"6 -30 12 -20 7 -12 2 -18","cffdff")
	A._shape(c,"-20 -33 Q -13 -40 -13 -51 Q -11 -67 7 -67 Q 25 -68 27 -48 Q 30 -37 36 -34 Q 37 -26 26 -29 17 -25 7 -30 -3 -25 -10 -30 Q -21 -26 -20 -33","448ccc",I,2.7)
	A._mark(c,"-17 -33 Q -9 -43 -10 -53 Q -6 -65 6 -64 Q 22 -65 25 -48 Q 28 -36 32 -33 18 -31 7 -35 -2 -30","9cedfc")
	A._stroke(c,"-6 -52 -2 -57",W,2.8)
	H._smile(c,11,-43,act,2.75)
	G._star(c,Vector2(8,-61),9.3,6,0.57,ICE,I,1.8)
	A._shape(c,"-39 -38 -34 -27 -37 -16 -41 -28","7cedfa",I,1.8)


static func _cloud(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-7 -57 Q -29 -60 -27 -76 Q -8 -79 -2 -66 Q 8 -83 24 -80 Q 22 -61 3 -58","64c778",LEAF,2.5)
	A._mark(c,"3 -64 Q 9 -79 21 -77 10 -68","b4ec71")
	A._shape(c,"-29 -27 Q -44 -37 -32 -50 Q -23 -75 0 -59 Q 23 -72 34 -51 Q 46 -30 11 -16 1 -11","e75b89",I,2.9)
	A._mark(c,"-31 -45 Q -28 -69 -1 -56 Q 23 -69 32 -48 Q 40 -34 4 -22 Q -26 -20 -31 -45","ffb3bb")
	A._stroke(c,"-25 -47 Q -20 -56 -14 -55",W,3.1)
	A._stroke(c,"1 -57 -2 -50","da6483",2)
	H._smile(c,6,-42,act,3.4)
	A._oval(c,-9,-37,3.5,2.1,"f27184")
	A._oval(c,20,-38,3.5,2.1,"f27184")
	A._shape(c,"-35 -27 Q -41 -38 -32 -42 Q -18 -45 -17 -34 Q -10 -38 -4 -30 16 -28 Q 24 -45 34 -39 Q 40 -36 38 -28 Q 45 -12 27 -12 Q 17 -6 8 -12 Q -4 -6 -13 -12 Q -40 -8 -35 -25","b7e6fb",I,2.7)
	A._mark(c,"-32 -26 Q -38 -36 -31 -39 Q -18 -42 -18 -31 Q -9 -36 -6 -27 17 -25 Q 27 -43 34 -35 Q 39 -21 30 -19 Q 20 -12 3 -17 Q -31 -11 -32 -23","fffdf3")
	A._shape(c,"1 -15 Q -15 -22 -11 -29 Q -7 -35 1 -30 Q 8 -37 13 -29 Q 18 -22 2 -15","ff6683",I,2.1)
	A._dot(c,-5,-28,2.5,"ffe4b5")
	_orb(c,-28,-16,5)
	_orb(c,29,-16,5)


static func _fire_moon(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-31 -37 Q -43 -68 -8 -81 Q -22 -64 -12 -45 Q -5 -26 23 -37 Q 20 -16 -3 -16 Q -26 -18 -31 -37","e65c37",I,2.8)
	A._mark(c,"-28 -37 Q -40 -65 -12 -78 Q -24 -56 -13 -39 Q -4 -24 19 -33 Q 0 -8 -28 -37","ffa12d")
	A._mark(c,"-29 -50 Q -33 -63 -15 -74 Q -22 -66 -29 -50","ffef7e")
	A._shape(c,"-12 -48 Q -8 -73 9 -76 Q 19 -68 17 -55 Q 28 -64 39 -58 Q 37 -46 23 -36","996dad",I,2.4)
	A._mark(c,"-9 -50 Q -4 -68 7 -73 -1 -50","f9aae4")
	A._mark(c,"18 -54 Q 29 -60 35 -57 20 -44","ff88a2")
	A._oval(c,4,-43,21.9,17.8,"9b55a7",I,2.5)
	A._oval(c,5,-44,19.4,15,"f9b5cb")
	H._smile(c,7,-43,act)
	A._shape(c,"-4 -55 Q -15 -65 -2 -73 0 -68 Q 8 -74 5 -82 Q 21 -76 14 -60 Q 9 -52 0 -54","f26132",I,2.5)
	A._mark(c,"0 -57 -5 -64 2 -62 8 -74 Q 15 -63 5 -56",Y)
	A._shape(c,"-23 -32 Q -13 -35 -3 -26 5 -32 12 -26 Q 32 -30 37 -43 Q 44 -20 21 -17 8 -18 4 -10 -2 -18 Q -20 -21 -23 -31","944aab",I,2.6)
	A._mark(c,"17 -25 Q 32 -30 36 -38 Q 34 -22 17 -20","fc8648")
	G._star(c,Vector2(4,-24),8,4,0.55,Y,I,1.9)

const ARMOUR := ["654050","497eba","4e3668"]
const EDGE := ["ff8032","86ecff","d675fa"]
const GEM := ["fa6330","6cdeff","f34390"]


static func _monarch(c: CanvasItem, i: int, bite: bool) -> void:
	var armor: String = ARMOUR[i]
	var edge: String = EDGE[i]
	# Cloaks and shoulder silhouettes stay visible behind the moving fists.
	match i:
		0:
			A._shape(c,"-34 -20 -47 -53 -42 -69 -30 -67 -18 -81 7 -82 29 -69 43 -72 41 -56 53 -59 54 -40 45 -36 54 -13 31 -11 12 -17","743f42",I,3.2)
			A._mark(c,"25 -68 39 -69 34 -51 51 -56 51 -43 43 -38 32 -47","e95a2c")
			A._mark(c,"29 -62 36 -65 33 -54","ffbc4b")
			A._shape(c,"-31 -42 -47 -48 -56 -42 -57 -24 -49 -18 -28 -21","684454",I,2.7)
			A._stroke(c,"-51 -40 -44 -33 -49 -26","ff8734",3.0)
			A._stroke(c,"-40 -41 -41 -34 -34 -30","ffb438",2.5)
		1:
			A._shape(c,"-30 -23 Q -47 -26 -38 -51 -47 -75 -28 -68 2 -82 23 -71 45 -88 37 -65 56 -74 39 -42 Q 32 -19 54 -29 Q 44 -6 28 -13 17 -7 7 -16","4967a9",I,3.2)
			A._mark(c,"21 -67 40 -82 30 -59 50 -69 37 -45 Q 31 -23 47 -25 Q 32 -11 24 -26","7bc7f4")
			A._mark(c,"26 -48 46 -64 37 -49 41 -51 30 -34","fff69b")
			A._shape(c,"16 -56 Q 29 -76 43 -58 Q 60 -56 51 -42 Q 41 -32 33 -40 Q 13 -35 16 -53","86b5e9",I,2.4)
			A._mark(c,"18 -54 Q 30 -71 41 -55 Q 54 -56 49 -44 Q 36 -50 28 -43","d0fcff")
		2:
			A._shape(c,"-37 -31 -54 -64 -35 -59 -38 -83 -12 -77 24 -79 40 -94 37 -72 56 -79 46 -54 57 -57 46 -32 57 -15 39 -18 23 -9 8 -18","352948",I,3.2)
			A._mark(c,"27 -71 38 -89 35 -66 52 -75 42 -53 52 -54 37 -38","8758ad")
			A._mark(c,"37 -66 53 -75 42 -56 42 -65","df91ff")
			A._mark(c,"30 -66 37 -83 34 -65 30 -55","bb79f3")
			A._mark(c,"-50 -61 -34 -56 -39 -43","c882dc")
	A._shape(c,"-29 -12 -24 -44 -9 -52 19 -54 32 -32 40 -14 14 -10 -2 -12 -10 -7 -21 -15",armor,I,3)
	A._mark(c,"-22 -29 -10 -38 14 -37 22 -20 6 -24 -8 -14","414067" if i!=0 else "9d5643")
	A._stroke(c,"-25 -18 -11 -12 0 -19 14 -14 27 -19",edge,2.6)
	A._shape(c,"-35 -61 Q -35 -81 -10 -82 Q 11 -86 23 -66 32 -65 25 -49 18 -48 Q 10 -28 -9 -31 -23 -32 Q -37 -33 -35 -59","387c72",I,3)
	A._mark(c,"-33 -59 Q -29 -82 -7 -78 Q 15 -80 16 -56 Q 13 -37 -12 -33 Q -36 -33 -33 -58","7cc78e" if i==0 else ("8edfe0" if i==1 else "69c9ad"))
	A._mark(c,"-29 -65 Q -22 -74 -4 -72 -12 -64 -30 -55","b6eed1")
	var eyes := "ffde67" if i!=1 else "e7fcff"
	A._shape(c,"-34 -65 -15 -58 Q -16 -43 -28 -48 Q -34 -50 -34 -63",eyes,I,2.5)
	A._shape(c,"-11 -57 12 -65 Q 11 -42 -5 -47 Q -11 -49 -11 -56",eyes,I,2.6)
	for x in [-26,-3]:
		if i==2:
			G._star(c,Vector2(x,-54),6.3,4,0.53,"c83d8b",I,1.65)
		else:
			A._oval(c,x,-54,3.9,4.7,"ad3e30" if i==0 else "3584cd",I,1.75)
		A._dot(c,x-1,-55,1.5,W)
	A._stroke(c,"8 -47 15 -43","265757",2.1)
	A._stroke(c,"13 -48 11 -43","265757",1.6)
	S._mouth(c,bite,i!=1)
	match i:
		0: _lava(c)
		1: _priest(c)
		2: _emperor(c)
	if i!=0:
		A._stroke(c,"-25 -32 -43 -37",I,12.1)
		A._stroke(c,"-25 -32 -43 -37",armor,7.3)
		A._stroke(c,"-47 -15 -46 -58",I,7.8)
		A._stroke(c,"-47 -15 -46 -58",Y,3.6)
		if i==1:
			A._shape(c,"-46 -84 -59 -62 -49 -63 -55 -46 -33 -70 -43 -68 -38 -84",Y,I,2.6)
			A._mark(c,"-43 -81 -54 -65 -47 -66 -50 -56 -40 -68 -46 -66","fff6c9")
		else:
			A._shape(c,"-46 -78 -34 -64 -39 -52 -46 -47 -55 -55 -58 -66","9047b4",I,2.4)
			A._shape(c,"-46 -73 -39 -64 -46 -54 -53 -64","ed4696",I,1.6)
			A._mark(c,"-46 -70 -46 -57 -51 -63","ffcaec")
		A._oval(c,-46,-35,8.1,7.4,"79d5b0",I,2.2)
		A._stroke(c,"-51 -35 -45 -35",LEAF,1.8)


static func _lava(c: CanvasItem) -> void:
	A._shape(c,"-35 -71 Q -52 -78 -43 -100 -34 -88 -29 -92 -20 -73 6 -75 15 -85 22 -81 Q 33 -90 30 -104 Q 50 -84 27 -67 21 -58 8 -67 -10 -63 -25 -70","eb652c",I,3.1)
	A._mark(c,"-40 -91 Q -45 -78 -30 -73 -33 -83 -36 -81","ffcd54")
	A._mark(c,"24 -76 Q 35 -79 33 -97 Q 42 -85 24 -72","ffd469")
	A._shape(c,"-28 -76 Q -39 -91 -22 -103 -18 -90 Q -4 -95 -5 -109 Q 9 -105 8 -96 17 -102 Q 30 -86 12 -72", "f7502d",I,2.7)
	A._mark(c,"-21 -80 Q -30 -85 -23 -97 -17 -86 -4 -101 0 -91 13 -96 Q 18 -82 5 -78",Y)
	A._mark(c,"-13 -80 -6 -92 5 -81",W)
	A._shape(c,"-38 -72 -29 -82 -15 -84 -10 -90 7 -83 17 -84 27 -73 21 -60 9 -62 -12 -58 -27 -65","4e3c4e",I,3.0)
	A._mark(c,"-33 -73 -26 -79 -15 -80 -22 -74 -16 -65","895b60")
	A._mark(c,"3 -82 16 -81 23 -72 19 -67 12 -73","8c6266")
	A._stroke(c,"-29 -80 -23 -75 -28 -70 -14 -67","ff7840",2.4)
	A._stroke(c,"14 -83 10 -75 18 -70 13 -65","ff9536",2.3)
	A._shape(c,"-21 -75 -10 -86 2 -75 -10 -59","f98b2c",I,2.3)
	A._mark(c,"-17 -75 -9 -83 -10 -63","ffeb82")
	A._dot(c,-10,-75,2.8,W)


static func _priest(c: CanvasItem) -> void:
	A._shape(c,"-35 -68 Q -49 -81 -35 -90 Q -36 -104 -18 -101 Q -1 -112 10 -101 Q 29 -103 28 -88 Q 49 -82 32 -64 Q 30 -48 18 -46 11 -66 -10 -69 -23 -63","688ed0",I,2.9)
	A._mark(c,"-34 -74 Q -45 -84 -30 -88 Q -33 -100 -16 -97 Q -4 -108 7 -97 Q 29 -99 24 -85 Q 42 -83 29 -70 17 -78 1 -76 -15 -80","d8ffff")
	A._shape(c,"-35 -74 -22 -81 7 -79 23 -73 20 -63 10 -67 -12 -62 -32 -68","384f92",I,2.5)
	A._stroke(c,"-30 -71 -13 -68 3 -73 16 -69","80e3ff",2.6)
	A._shape(c,"-4 -103 -25 -78 -13 -78 -20 -59 2 -85 -6 -84 3 -103",Y,I,2.3)
	A._mark(c,"-3 -101 -20 -81 -11 -81 -17 -69 -3 -85 -9 -82","ffffc1")
	A._shape(c,"13 -62 23 -65 28 -53 19 -39 12 -50","f5c556",I,2)
	A._shape(c,"19 -60 24 -53 19 -45 15 -53","45d9fc",I,1.4)
	A._shape(c,"-34 -37 -20 -35 -11 -31 6 -37 2 -24 -9 -18 -10 -24 -20 -19 -29 -26","9cc2ee",I,2.2)
	A._mark(c,"-30 -34 -14 -29 0 -34 -10 -25 -18 -29 -20 -23","f1ffff")


static func _emperor(c: CanvasItem) -> void:
	A._shape(c,"-35 -66 -44 -95 -29 -86 -23 -103 -13 -89 -2 -108 8 -91 26 -104 21 -83 36 -89 23 -66 12 -61 1 -66 -13 -62 -30 -68","443359",I,3.1)
	A._mark(c,"-39 -89 -28 -81 -23 -96 -15 -83 -3 -103 6 -84 22 -99 16 -78 31 -85 19 -69 2 -75 -9 -69 -26 -74","744293")
	A._mark(c,"-5 -85 -2 -104 3 -88 -1 -81","ca82e6")
	A._mark(c,"-26 -82 -23 -97 -20 -84","df91fd")
	A._mark(c,"11 -84 21 -98 15 -81","de98fc")
	A._stroke(c,"-34 -75 -22 -71 -11 -73 5 -76 20 -70","ffb953",3.1)
	A._shape(c,"-22 -81 -9 -95 4 -82 -9 -65",Y,I,2.2)
	A._shape(c,"-17 -81 -9 -91 -1 -82 -9 -70","ee458f",I,1.8)
	A._mark(c,"-15 -81 -9 -88 -10 -74","ffcbe6")
	A._shape(c,"9 -67 23 -71 31 -57 27 -43 14 -37 17 -51","553571",I,2.8)
	A._stroke(c,"15 -63 23 -54 20 -44","d588f5",2.4)


static func _arm(c: CanvasItem, i: int) -> void:
	var armor: String=ARMOUR[i]
	var edge: String=EDGE[i]
	if i==0:
		A._shape(c,"-31 -24 -25 -35 -10 -32 -3 -37 13 -34 26 -46 40 -46 47 -36 42 -18 24 -14 10 -11 -7 -13 -23 -10 -32 -15","6f4450",I,3)
		A._mark(c,"-28 -23 -23 -32 -10 -29 -8 -22 0 -27 -3 -17 -17 -14 -26 -16","99585b")
		A._mark(c,"20 -34 28 -43 40 -43 44 -37 36 -30","925c61")
		A._stroke(c,"-28 -20 -18 -23 -20 -32","ff9340",2.6)
		A._stroke(c,"-17 -22 -11 -17 -5 -19","ff7625",2.5)
		A._stroke(c,"39 -43 33 -35 39 -30 29 -24","ffb343",2.7)
	else:
		A._shape(c,"-22 -26 Q -26 -32 -18 -32 -11 -28 0 -29 12 -25 13 -16 -7 -14 -11 -11 -18 -14 -23 -12 -28 -17 -26 -21 -32 -25 Q -31 -31 -22 -26","438376",I,2.6)
		A._mark(c,"-22 -23 -24 -29 -18 -30 -12 -26 3 -27 4 -20 -15 -17 -23 -19 -28 -26","83d5ae")
		A._shape(c,"5 -30 19 -45 37 -47 32 -37 44 -35 34 -26 41 -20 16 -14 8 -11",armor,I,2.7)
		A._mark(c,"12 -30 20 -41 34 -44 28 -34 39 -34 25 -26",edge)
		A._stroke(c,"24 -23 34 -21",Y,2.7)
	A._shape(c,"-4 -32 12 -40 26 -32 28 -18 13 -9 -2 -14","cb733a" if i==0 else ("e3a642" if i==1 else "9063a9"),I,2.7)
	A._mark(c,"-1 -31 11 -37 23 -30 19 -23 0 -21","ffb644" if i==0 else ("ffdc76" if i==1 else "dc85fd"))
	A._shape(c,"2 -25 11 -35 22 -26 12 -15",GEM[i],I,2.2)
	A._mark(c,"5 -25 11 -32 11 -19","ffea8f" if i==0 else W)
