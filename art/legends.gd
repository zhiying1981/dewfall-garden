extends RefCounted
## New orchard plants and the wandering zombie troupe.
const A := preload("res://art/creatures.gd")
const H := preload("res://art/harvest.gd")
const U := preload("res://art/undead.gd")
const S := preload("res://art/special.gd")
const I := "33273b"
const L := "284738"
const W := "fffbe3"
const Y := "ffdb57"
const SHEET := "res://art/legends.png"
const STRETCH := [-0.055,-0.08,0.04,0.05,-0.055,0.05,0.035,-0.05]
const TILT := [-0.1,-0.028,0.12,0.01,-0.06,-0.09,0.08,-0.068]
static var _atlas: Texture2D
static var _checked := false


static func _draw_panel(c: CanvasItem, index: int, active: bool, size: float) -> void:
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET,"Texture2D"):
			_atlas = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var img := Image.load_from_file(SHEET)
			if img and not img.is_empty():
				img.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(img)
	if _atlas and size <= 2.8:
		var n := index + (18 if active else 0)
		var rect := Rect2(-64,-112,128,120) if index>=16 else Rect2(-48,-88,96,96)
		var start := Vector2(n%6*128,floori(n/6.0)*120)+rect.position+Vector2(64,112)
		c.draw_texture_rect_region(_atlas,rect,Rect2(start*2.5,rect.size*2.5))
	else:
		_panel(c,index,active)


static func plant(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var i := kind-12
	if i<0 or i>=8:
		return
	var p := clampf(action,0,1)
	var s := sin(t*(2.5+i*0.11))
	A._pose(c,pos,scale_factor)
	if not A._tile(c,0,4,scale_factor):
		A._shadow(c,false)
	A._pose(c,pos,scale_factor,0,0,0.027*s+p*float(TILT[i]),1+0.017*s+p*float(STRETCH[i]))
	_draw_panel(c,i,p>0.28 or fposmod(t+i*0.7,5.2)>5.06,scale_factor)
	match i:
		0:
			if p>0.2:
				A._sparkle(c,39,-40,p*4)
		1:
			if p>0.15:
				A._sparkle(c,24,-53-p*13,4.5*p)
		2:
			if p>0.18:
				A._stroke(c,"17 -42 Q 42 -48 39 -36 Q 37 -32 33 -36","d6ffde",2.2)
		3,4,6,7:
			A._sparkle(c,32,-67+3*s,2.6+sin(4*t)+p*2)
			A._sparkle(c,-31,-28+5*s,2+0.85*cos(4*t)+p)
		5:
			A._dot(c,27,-64+3*s,2+p,"ffdb53")
			A._dot(c,-26,-68+4*cos(5*t),1.6+p,"ff9832")
	c.draw_set_transform(Vector2.ZERO)


static func draw_enemy(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	if kind<5 or kind>14:
		return
	var p := clampf(action,0,1)
	var boss := kind>=13
	var step := t * (5.4 if boss else (14.0 if kind==9 else 7.6))
	var hop := -pow(maxf(0.0,sin(step)),2)*10 if kind==5 else 0.0
	var bob := -absf(sin(step))*2+hop
	var lean := -0.096 if kind==9 else 0.0
	var tilt := 0.028*sin(step)+lean-p*0.06
	var shadow := scale_factor * (1.33 if boss else 1.0)
	A._pose(c,pos,shadow)
	if not A._tile(c,1,4,shadow):
		A._shadow(c,true)
	for n in 2:
		var dx := (-1 if n==0 else 1)*(12 if boss else 7)
		var span := 8.0 if kind==9 else 5.3
		var lift := -maxf(0,sin(step+n*PI))*span*0.8
		A._pose(c,pos,scale_factor,dx+cos(step+n*PI)*span,lift+hop)
		if boss:
			S._tile(c,1,2,scale_factor)
		else:
			U._tile(c,kind%3,2,scale_factor)
	A._pose(c,pos,scale_factor,-4*p,bob+p*2,tilt,1.0+0.012*sin(3*t)-0.036*p)
	_draw_panel(c,kind+3,p>0.3 or (kind==11 and sin(t*8)>0),scale_factor)
	if boss:
		A._sparkle(c,-44,-62+2*sin(t*3.2),3+sin(t*5))
		A._sparkle(c,24,-82,2.6+sin(t*4))
	if kind==6 and p>0.15:
		A._sparkle(c,25,-47-12*p,5*p)
	c.draw_set_transform(Vector2.ZERO)


static func _star(c: CanvasItem, center: Vector2, radius: float, points: int, inner: float, fill: String, stroke: String = I, width: float = 2.2, angle: float = 0) -> void:
	var ring := PackedVector2Array()
	for i in points*2:
		var r := radius if i%2==0 else radius*inner
		ring.append(center+Vector2.UP.rotated(angle+i*PI/points)*r)
	A._paint(c,ring,fill,stroke,width)


static func _panel(c: CanvasItem, index: int, act: bool) -> void:
	if index>=16:
		_boss(c,index==16,act)
	elif index>=8:
		_zombie(c,index-3,act)
	else:
		if index!=1 and index!=7:
			A._stroke(c,"-2 -8 Q 8 -21 -1 -39",L,10.5)
			A._stroke(c,"-2 -8 Q 8 -21 -1 -39","73bd50",5.6)
		A._root(c,index in [2,4,6,7])
		match index:
			0: _bee(c,act)
			1: _yam(c,act)
			2: _bamboo(c,act)
			3: _sun(c,act)
			4: _snow(c,act)
			5: _candle(c,act)
			6: _rainbow(c,act)
			7: _meteor(c,act)


static func _bee(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-18 -47 Q -44 -55 -35 -69 Q -22 -77 -9 -51","adf1ed",I)
	A._stroke(c,"-29 -65 -17 -51","f7fff6",2.9)
	A._shape(c,"-21 -39 Q -44 -40 -40 -51 Q -36 -61 -16 -46","9de4ed",I)
	A._shape(c,"-31 -36 Q -26 -58 -7 -57 10 -51 26 -48 40 -39 22 -31 Q 14 -17 -8 -20 Q -26 -20 -31 -35","ffc333",I,3)
	A._mark(c,"-28 -37 Q -25 -57 -5 -54 12 -44 4 -27 Q -18 -22 -28 -34","ffe97b")
	A._shape(c,"-16 -53 -7 -57 Q -17 -38 -6 -21 -16 -23 Q -30 -39 -16 -52","514051",I,2)
	A._shape(c,"11 -44 25 -46 39 -39 18 -37","6f5471",I,2)
	A._stroke(c,"2 -54 Q 5 -69 -4 -72",I,3)
	A._stroke(c,"17 -54 Q 27 -66 21 -72",I,3)
	A._oval(c,-4,-73,4.8,4.5,Y,I,2.1)
	A._oval(c,21,-72,4.4,4.3,Y,I,2.1)
	A._oval(c,8,-42,20,19,"534054",I,2.7)
	A._oval(c,9,-41,17.3,15.5,"ffba33")
	A._oval(c,10,-43,15.8,12.4,"ffe276")
	A._stroke(c,"-4 -50 0 -53",W,2.5)
	H._smile(c,11,-43,act,2.85)
	A._stroke(c,"-1 -51 5 -48",I,2.1)
	A._stroke(c,"16 -49 21 -52",I,2.1)
	A._shape(c,"20 -31 36 -27 17 -24","ffe484",I,2)


static func _yam(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-1 -51 Q -27 -53 -25 -74 Q -7 -76 -1 -60 Q 6 -83 25 -78 Q 25 -59 3 -52","60ae44",L)
	A._mark(c,"4 -58 Q 11 -77 22 -76 Q 17 -62 5 -58","b5ec68")
	A._stroke(c,"-19 -69 -9 -62","b7e469",2)
	A._shape(c,"-32 -37 Q -29 -62 2 -62 Q 33 -61 35 -34 Q 37 -7 4 -7 Q -34 -7 -32 -35","935534",I,3)
	A._oval(c,4,-33,26,22,"e19556")
	A._oval(c,4,-36,23,18,"ffc775" if not act else "ffde92")
	A._shape(c,"-35 -42 -32 -57 -18 -63 -5 -62 5 -67 20 -63 31 -56 35 -46 28 -40 14 -48 3 -45 -10 -50 -24 -40","8b7771",I,2.8)
	A._mark(c,"-31 -47 -30 -55 -19 -60 -6 -59 -10 -53 -21 -51","c9bca8")
	A._mark(c,"-4 -58 5 -64 19 -60 23 -53 10 -55 4 -50","dec9af")
	A._stroke(c,"-6 -60 -10 -52",I,2.1)
	A._shape(c,"-36 -36 -25 -43 -17 -36 -16 -22 -23 -13 -34 -16 -39 -25","9d8574",I)
	A._mark(c,"-35 -34 -25 -40 -19 -35 -23 -27 -34 -30","dac5ab")
	A._shape(c,"24 -35 31 -42 38 -34 38 -23 31 -14 23 -19","96847d",I)
	A._mark(c,"26 -34 31 -39 36 -33 34 -27 28 -28","d6bd9f")
	H._smile(c,6,-33,act,3.3)
	A._stroke(c,"-9 -42 -1 -39",I,2.5)
	A._stroke(c,"13 -39 20 -43",I,2.5)
	A._dot(c,-9,-28,2.2,"ba7846")
	A._dot(c,-5,-24,1.4,"ba7846")


static func _bamboo(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-24 -13 -29 -56 -13 -57 -7 -20","348f72",L)
	A._mark(c,"-25 -54 -20 -54 -13 -21 -19 -21","84d984")
	A._stroke(c,"-27 -40 -13 -43",L,2.6)
	A._shape(c,"-10 -16 -14 -65 10 -67 14 -17 Q 3 -12 -8 -15","41ae75",L,2.8)
	A._mark(c,"-11 -61 5 -62 9 -20 -6 -19","87d87d")
	A._stroke(c,"-7 -54 -5 -26","bcf49e",3.1)
	A._oval(c,-2,-65,13,4.6,"b7ee99",L,2.3)
	A._oval(c,-2,-65,8,2.1,"377556")
	for y in [-52,-27]:
		A._oval(c,0,y,15.6,3.2,"7ccc58",L,2.1)
	A._shape(c,"-4 -60 Q -19 -83 -39 -72 Q -24 -59 -7 -59 Q -32 -65 -36 -47 Q -11 -46 -4 -60","4ab878",L,2.2)
	A._mark(c,"-35 -72 Q -20 -77 -10 -65 Q -20 -70 -35 -72","b9ee73")
	A._shape(c,"3 -65 Q 16 -86 37 -72 Q 25 -61 7 -61","56c88c",L,2.5)
	A._stroke(c,"8 -65 29 -72","b1ef88",2.2)
	A._stroke(c,"25 -67 23 -53",I,2.1)
	A._shape(c,"17 -40 Q 15 -58 24 -58 Q 34 -57 33 -40","ffc043",I,2.4)
	A._oval(c,25,-40,9.5,3.4,"b46636",I,2)
	A._shape(c,"24 -41 26 -35 33 -24 26 -21 23 -34","ff8e60",I,1.7)
	A._stroke(c,"20 -47 21 -51",W,2)
	H._smile(c,2,-41,act,2.57)


static func _sun(c: CanvasItem, act: bool) -> void:
	var center := Vector2(0,-44)
	_star(c,center,37,12,0.71,"f18c28",I,2.7,0.16)
	_star(c,center,33,12,0.68,Y,"",1,0.16)
	_star(c,center,33,5,0.56,"ffb93d","8b4229",2.1,-0.04)
	_star(c,center,29,5,0.56,"ffed70" if not act else W,"",1,-0.04)
	A._oval(c,1,-44,16.4,15.1,"fff293")
	A._dot(c,-11,-52,2.5,W)
	A._dot(c,-6,-56,1.45,W)
	H._smile(c,3,-45,act,3.1)
	A._oval(c,-10,-40,3.4,1.9,"ff9c66")
	A._oval(c,16,-41,3.4,1.9,"ff9c66")
	A._shape(c,"-9 -21 0 -29 9 -21 0 -14","f8a841",I,1.9)
	A._mark(c,"-6 -21 0 -27 1 -18","fff8a2")


static func _snow(c: CanvasItem, act: bool) -> void:
	var center := Vector2(0,-44)
	_star(c,center,39,8,0.64,"7ac9ed",I,2.6)
	_star(c,center,35,8,0.59,"d2ffff","",1)
	for n in 8:
		var p := center+Vector2.UP.rotated(PI*n/4+PI/8)*20
		A._oval(c,p.x,p.y,13,12,"d6f5ff","3d587a",2.3)
	A._oval(c,0,-44,29,29,"daefff")
	A._oval(c,1,-48,28,23,"f5fffc")
	A._oval(c,2,-43,20,16,"74bedf","517199",2)
	A._oval(c,3,-45,18.2,13.1,"aceefc")
	A._stroke(c,"-10 -51 -5 -54",W,2.5)
	H._smile(c,5,-44,act,3.2)
	A._oval(c,-9,-40,3.4,2,"df94b4")
	A._oval(c,18,-41,3.4,2,"df94b4")
	_star(c,Vector2(-11,-66),10,6,0.52,"80ccf2",I,1.8)
	A._dot(c,-11,-66,2.6,W)
	A._shape(c,"-21 -27 Q 0 -17 21 -28 23 -21 Q 18 -16 12 -16 18 -11 10 -8 5 -15 Q -20 -15 -21 -26","548ad9",I,2.4)
	A._stroke(c,"-16 -23 -7 -21","9acff8",2)


static func _candle(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-15 -46 Q -11 -30 -19 -20 Q -21 -9 1 -9 Q 23 -9 19 -20 13 -46","da7450",I,2.9)
	A._mark(c,"-10 -38 10 -38 17 -20 Q 18 -10 -2 -12 Q -19 -11 -16 -20","ffd18a")
	H._smile(c,3,-27,act,3.0)
	A._oval(c,0,-40,33,8,"bc472d",I,2.7)
	A._shape(c,"-36 -41 Q -26 -67 -3 -67 Q 24 -69 36 -42 Q 32 -35 18 -40 Q 12 -31 1 -39 Q -14 -32 -20 -40 Q -34 -36 -36 -41","d83d33",I,2.8)
	A._mark(c,"-32 -43 Q -20 -64 -2 -64 Q 21 -68 32 -43 17 -47 Q 10 -38 1 -44 Q -11 -38 -21 -45","ff6737")
	A._oval(c,-20,-50,5.8,3.7,"ffce79")
	A._oval(c,21,-49,4.7,3.7,"ffbd56")
	A._oval(c,6,-49,3.2,2.35,W)
	A._shape(c,"-10 -57 Q -14 -67 -6 -73 -5 -68 Q 2 -74 -1 -82 Q 16 -76 10 -59 Q 6 -52 -9 -56","ff9231",I,2.7)
	A._mark(c,"-6 -57 Q -7 -63 -3 -67 0 -63 4 -74 Q 12 -58 2 -56","ffe354")
	A._dot(c,1,-60,3.8,W)


static func _rainbow(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-14 -35 Q -31 -51 -28 -69 Q -13 -66 0 -52 Q 18 -70 27 -69 Q 32 -53 16 -36","966bda",I)
	A._mark(c,"-26 -66 Q -10 -60 -6 -46 Q -21 -49 -26 -66","ef9ee6")
	A._mark(c,"24 -65 Q 12 -62 8 -45 Q 21 -46 24 -65","80d8ff")
	A._shape(c,"-13 -49 Q -13 -71 0 -81 Q 14 -72 15 -46","f579a9",I,2.6)
	A._mark(c,"-10 -51 Q -11 -67 0 -78 2 -53","ffc9dc")
	A._shape(c,"-12 -29 Q -36 -28 -39 -54 Q -22 -56 -10 -46","58c98c",I)
	A._mark(c,"-35 -51 -17 -44 -15 -35","b9f174")
	A._shape(c,"12 -29 Q 36 -28 39 -54 Q 22 -56 10 -46","49c6d5",I)
	A._mark(c,"35 -51 18 -44 17 -35","95f8ec")
	A._oval(c,1,-42,20.5,16.6,"ea863e",I,2.5)
	A._oval(c,2,-44,18.6,13.8,"ffdf78")
	H._smile(c,4,-45,act)
	A._shape(c,"-32 -36 Q -16 -35 -6 -30 0 -33 8 -29 Q 19 -35 32 -36 Q 30 -14 0 -14 Q -28 -14 -32 -35","d666b2",I,2.5)
	A._mark(c,"-29 -33 -7 -27 -5 -18 Q -20 -18 -29 -33","fa8c64")
	A._mark(c,"29 -33 9 -27 6 -18 Q 21 -18 29 -33","9285f2")
	A._shape(c,"-10 -24 0 -33 10 -24 0 -13","faa9d1",I,1.9)
	A._mark(c,"-6 -24 0 -30 2 -19","fff1a9")


static func _meteor(c: CanvasItem, act: bool) -> void:
	A._shape(c,"-23 -10 Q -7 -16 -13 -34 -28 -45 -24 -50 -6 -39 4 -58 7 -42 26 -54 30 -48 10 -30 Q 7 -16 21 -10 Q 9 -6 3 -9 -5 -5 -8 -10","754563",I,2.6)
	A._stroke(c,"-8 -31 -5 -17 -11 -12","b77d77",2.8)
	A._shape(c,"-29 -36 Q -42 -40 -37 -55 Q -34 -65 -24 -63 Q -21 -77 -9 -73 Q 0 -84 12 -72 Q 31 -74 29 -59 Q 43 -54 37 -41 Q 34 -31 20 -33 Q 12 -24 -1 -28 Q -18 -22 -29 -36","66499e",I,2.8)
	A._mark(c,"-34 -49 Q -34 -63 -21 -60 Q -16 -73 -7 -70 Q 2 -80 10 -68 Q 28 -70 26 -56 Q 39 -52 33 -42 Q 15 -35 -1 -44","a770d9")
	A._oval(c,2,-44,19.4,14.9,"ba88e2",I,2.25)
	A._oval(c,3,-45,17.9,12.2,"d6b0ff")
	H._smile(c,4,-45,act,3.1)
	_star(c,Vector2(-16,-62),13,5,0.55,Y,I,2,-0.23)
	A._dot(c,-18,-64,2.4,W)
	_star(c,Vector2(23,-56),9,5,0.53,"ffb957",I,1.9,0.22)
	_star(c,Vector2(2,-21),7.1,4,0.46,Y,I,1.6)
	A._dot(c,6,-67,2.6,W)
	A._dot(c,-28,-44,2.4,"eda0dd")


const SUIT := ["4faa71","e2f1db","b459ab","484062","e34739","4a7aaf","b03352","4d98c7"]
const LINING := ["286858","56aa99","712b7f","25233e","982f40","364671","722a52","305c99"]


static func _zombie(c: CanvasItem, k: int, bite: bool) -> void:
	var suit: String = SUIT[k-5]
	var dark: String = LINING[k-5]
	# Different gear, one troupe of little green orchard zombies.
	if k==5:
		A._shape(c,"-19 -54 Q -38 -78 -20 -81 Q -11 -83 -9 -57","85da5a",L)
		A._shape(c,"-3 -55 Q -4 -85 17 -81 Q 27 -74 5 -53","85da5a",L)
		A._stroke(c,"-21 -74 -17 -63","f8eaa2",3.4)
		A._stroke(c,"12 -73 3 -63","f8eaa2",3.4)
		A._stroke(c,"16 -16 30 -18 22 -12 34 -12 25 -6 38 -7",I,5.7)
		A._stroke(c,"16 -16 30 -18 22 -12 34 -12 25 -6 38 -7","e8c079",2.2)
		A._oval(c,36,-5,6,4,"ff9e42",I,2)
	if k==8 or k==12:
		A._oval(c,-6,-47,32,28,"4b456d" if k==8 else "fbf4e7",I,3)
	if k==9:
		A._shape(c,"0 -50 Q 18 -81 38 -76 24 -64 39 -64 17 -46","ffb642",I,2.5)
		A._mark(c,"4 -52 Q 20 -75 33 -73 20 -60 32 -62 16 -48","ff7339")
		A._shape(c,"8 -44 38 -55 32 -46 43 -43 11 -35","ef423d",I,2.2)
	A._shape(c,"-18 -14 -14 -36 6 -46 24 -36 27 -22 33 -15 20 -13 14 -8 7 -12 0 -8 -6 -13",suit,I,2.7)
	A._mark(c,"-3 -31 18 -38 26 -19 15 -20 11 -12 6 -18 -2 -15",dark)
	A._stroke(c,"-14 -24 -27 -25 -32 -30",I,10)
	A._stroke(c,"-14 -24 -27 -25 -32 -30","69baa0",5)
	A._oval(c,-34,-28,6.2,6.4,"87d5a1",I,2)
	A._stroke(c,"-38 -28 -36 -28","49806c",1.5)
	if k==6:
		A._shape(c,"11 -36 18 -43 33 -42 37 -29 35 -18 18 -19","389a87",I,2.5)
		A._stroke(c,"21 -39 20 -46 29 -47 29 -39",I,2.6)
		A._oval(c,28,-32,7.5,7.5,"efffee",I,1.8)
		A._stroke(c,"24 -32 32 -32","40b89d",3)
		A._stroke(c,"28 -36 28 -28","40b89d",3)
	elif k==8:
		A._shape(c,"15 -36 11 -47 30 -48 26 -40 Q 42 -33 38 -21 Q 34 -13 20 -16 11 -20","c58045",I,2.6)
		A._stroke(c,"15 -39 27 -41",I,3)
		A._shape(c,"28 -35 Q 31 -29 33 -26 Q 32 -20 27 -21 Q 20 -21 22 -27","74e4f0",I,1.7)
		A._dot(c,26,-27,1.6,W)
	elif k==9:
		A._shape(c,"8 -37 21 -45 17 -36 34 -39 24 -30 38 -29 20 -20 12 -19","ffcb41",I,2.2)
		A._mark(c,"24 -35 17 -27 29 -29 20 -23 14 -26","fff2a1")
	elif k==12:
		A._shape(c,"4 -34 27 -42 38 -35 29 -33 36 -26 12 -28","e2555d",I,2.5)
		A._stroke(c,"26 -38 30 -32","ffd985",2.4)
		A._stroke(c,"21 -35 26 -29","ffd985",2.1)
	U._face(c,bite,2 if k in [8,9,10] else 0)
	match k:
		5: _jump(c)
		6: _doctor(c)
		7: _split(c,bite)
		8: _thief(c)
		9: _sprinter(c)
		10: _guard(c)
		11: _drummer(c,bite)
		12: _winter(c)
	if k not in [10,11]:
		if bite:
			A._shape(c,"7 -25 -13 -26 -22 -23 -31 -25 -31 -18 -24 -15 -15 -17 4 -15","7cc69b",I,2.4)
			A._stroke(c,"-29 -21 -25 -20","bee8aa",1.8)
		else:
			A._shape(c,"7 -25 -9 -20 Q -20 -26 -23 -21 -27 -20 Q -29 -14 -23 -12 -18 -11 -10 -13 3 -13","67ac8c",I,2.4)
			A._mark(c,"0 -22 -11 -18 Q -20 -23 -22 -19 -26 -18 -24 -15 -15 -15 1 -17","9ce2ac")
		A._shape(c,"0 -24 Q 9 -32 16 -23 14 -14 1 -12",suit,I,2.3)
		A._stroke(c,"3 -22 4 -15","ffcf62" if k!=12 else W,2.5)
		A._dot(c,10,-20,1.8,"ffd977")
		if k==12:
			A._oval(c,-19,-18,9,6.7,"e75563",I,2.0)
			A._stroke(c,"-12 -23 -10 -13",W,2.9)


static func _jump(c: CanvasItem) -> void:
	A._shape(c,"-33 -49 Q -29 -69 -9 -69 Q 16 -70 21 -51 27 -42 12 -36 8 -51 Q -12 -55 -32 -48","46ad6f",I,2.7)
	A._mark(c,"-29 -53 Q -22 -71 -4 -66 Q 14 -67 18 -52 9 -57 -8 -58","8fdf5b")
	A._shape(c,"-31 -57 Q -13 -65 11 -59 13 -51 Q -12 -57 -35 -48","ffac3a",I,2.4)
	A._stroke(c,"-27 -55 -17 -57","fff19f",2.1)
	A._oval(c,16,-47,8,8.3,"f6c249",I,2.3)
	A._stroke(c,"12 -46 16 -50 20 -46","99523a",2.2)
	A._stroke(c,"16 -50 16 -43","99523a",2.1)


static func _doctor(c: CanvasItem) -> void:
	A._shape(c,"-26 -52 -31 -67 Q -16 -82 10 -74 20 -70 14 -53 Q 0 -48 -25 -51","eef9e6",I,2.6)
	A._mark(c,"-28 -66 Q -11 -80 13 -70 11 -67 Q -10 -70 -26 -62","ffffff")
	A._stroke(c,"-12 -67 -4 -67","288f70",4)
	A._stroke(c,"-8 -71 -8 -63","288f70",4)
	A._shape(c,"-30 -57 Q -14 -61 13 -58 20 -50 11 -47 Q 0 -55 -29 -51","49aaa2",I,2.2)
	A._oval(c,-19,-56,9.5,9.5,"d3fbf3",I,2.2)
	A._oval(c,-19,-56,5,5,"8dcacb","477e89",1.4)
	A._dot(c,-20,-57,2.2,I)
	A._dot(c,-15,-61,2.1,W)
	A._stroke(c,"6 -43 16 -47",I,1.8)
	A._oval(c,-4,-42,9,8.8,"b9fcff18","28605d",2.1)
	A._oval(c,-21,-42,7.9,7.8,"b9fcff18","28605d",2)


static func _split(c: CanvasItem, bite: bool) -> void:
	# A smaller twin sprouts from the split in the berry armour.
	A._shape(c,"-32 -48 Q -31 -72 -14 -71 Q 2 -77 14 -60 10 -48 -4 -55 -13 -50 -18 -54","a5439d",I,2.6)
	A._mark(c,"-29 -54 Q -26 -70 -14 -68 Q 2 -73 10 -59 -8 -64 -20 -58","e079c6")
	A._stroke(c,"-11 -71 -12 -65 -17 -63 -13 -56",I,2.1)
	A._dot(c,-23,-61,2.5,"ffdfc4")
	A._shape(c,"6 -64 Q 7 -81 21 -79 Q 26 -70 15 -64 Q 29 -79 37 -67 Q 35 -59 14 -59","80be53",L,2.3)
	A._oval(c,22,-48,17.5,18.6,"893d95",I,2.6)
	A._oval(c,22,-46,15,13.3,"8bd7a3",I,2.1)
	A._oval(c,23,-47,12.7,9.8,"a7eaaa")
	A._oval(c,16,-47,4.35,5.2,"fff4bd",I,1.6)
	A._oval(c,27,-47,5.3,5.4,"fff4bd",I,1.6)
	A._dot(c,15,-47,2.1,I)
	A._dot(c,26,-47,2.45,I)
	A._oval(c,21,-39,3,2.3 if bite else 1.25,I)
	A._dot(c,30,-59,2,"ffb9da")
	A._dot(c,23,-62,2.6,"e585c8")


static func _thief(c: CanvasItem) -> void:
	A._shape(c,"-35 -45 Q -39 -65 -15 -73 Q 8 -83 29 -69 16 -67 Q 34 -61 23 -38 9 -35 5 -48 -6 -50 -13 -45 -21 -50 -31 -45","3f3d5b",I,2.7)
	A._mark(c,"-31 -52 Q -28 -70 -8 -72 Q 2 -78 22 -70 Q 6 -72 -1 -65 8 -61 -13 -57","686087")
	A._shape(c,"-32 -56 -25 -60 -10 -54 -1 -61 14 -61 19 -54 5 -47 -3 -51 -11 -46 -23 -51","974475",I,2.1)
	A._stroke(c,"-28 -56 -24 -57","eb888f",1.9)
	A._shape(c,"-28 -34 Q -13 -38 4 -35 16 -41 19 -28 Q -8 -21 -25 -26","403653",I,2.3)
	A._stroke(c,"-21 -31 -10 -29","80618b",1.8)
	A._oval(c,15,-43,3.6,4.2,Y,I,1.6)


static func _sprinter(c: CanvasItem) -> void:
	A._shape(c,"-27 -51 Q -18 -69 10 -72 6 -65 29 -69 18 -58 33 -59 16 -46","ac3039",I,2.6)
	A._mark(c,"-21 -55 Q -12 -63 4 -68 -3 -61 20 -65 12 -58 23 -56 4 -50","ffbe38")
	A._shape(c,"-32 -56 Q -9 -63 17 -55 19 -44 6 -48 Q -13 -53 -31 -49","e73936",I,2.3)
	A._stroke(c,"-28 -54 Q -16 -58 -9 -56","ffd993",2.3)
	A._shape(c,"7 -55 24 -51 15 -46 22 -44 7 -34 11 -43 5 -45","ffe161",I,1.9)
	A._stroke(c,"-25 -47 -18 -45",I,2.2)


static func _guard(c: CanvasItem) -> void:
	A._shape(c,"-28 -53 Q -27 -70 -8 -74 Q 14 -76 19 -59 25 -54 19 -39 8 -37 8 -50","516997",I,2.8)
	A._mark(c,"-24 -57 Q -17 -80 9 -67 15 -58 -1 -63","8bb9e7")
	A._shape(c,"-4 -72 3 -80 12 -78 5 -69 6 -54 -4 -55","efab40",I,2.1)
	A._shape(c,"-33 -57 15 -58 14 -50 -12 -46 -34 -51","7099c3",I,2.4)
	A._stroke(c,"-29 -54 -15 -53","d8f6ff",2.2)
	A._shape(c,"-36 -32 -23 -34 -11 -42 4 -34 9 -32 Q 10 -13 -11 -5 Q -36 -9 -36 -30","e7ac4f",I,2.6)
	A._shape(c,"-32 -29 -22 -30 -11 -37 2 -30 6 -29 Q 3 -13 -11 -10 Q -30 -14 -32 -27","47679f",I,1.9)
	A._mark(c,"-29 -27 -20 -29 -11 -34 -11 -12 Q -27 -18 -29 -25","6fa7d7")
	_star(c,Vector2(-12,-24),9.8,4,0.54,"ffda70",I,1.6)
	A._dot(c,-12,-25,2.2,W)
	A._oval(c,15,-24,8,7.5,"6785aa",I,2.2)
	A._dot(c,14,-26,2.6,"a4d2f1")


static func _drummer(c: CanvasItem, bite: bool) -> void:
	A._shape(c,"-25 -53 -30 -73 Q -8 -80 13 -74 16 -53","b43350",I,2.6)
	A._mark(c,"-27 -71 Q -14 -77 10 -72 11 -63 -22 -61","e55151")
	A._shape(c,"-33 -57 Q -8 -62 18 -58 18 -50 -5 -52 -32 -48","f6b443",I,2.1)
	_star(c,Vector2(-8,-65),9,5,0.58,Y,I,1.55)
	A._stroke(c,"-27 -72 -19 -73","ffefa5",2.2)
	A._shape(c,"-36 -26 -7 -27 -6 -10 Q -18 -2 -33 -9","d64043",I,2.4)
	A._stroke(c,"-33 -23 -28 -12 -22 -21 -15 -12 -10 -22",Y,2.1)
	A._oval(c,-21,-26,15.8,5.7,"ffdfa1",I,2)
	A._oval(c,7,-20,8,7,"79c79b",I,2.3)
	if bite:
		A._stroke(c,"5 -20 -15 -26",I,4.8)
		A._stroke(c,"5 -20 -15 -26",Y,2)
		A._oval(c,-15,-26,4,4,W,I,1.7)
	else:
		A._stroke(c,"5 -20 13 -39",I,4.8)
		A._stroke(c,"5 -20 13 -39",Y,2.1)
		A._oval(c,13,-39,4.8,4.8,W,I,1.8)


static func _winter(c: CanvasItem) -> void:
	A._shape(c,"-30 -55 Q -27 -73 -12 -74 Q 3 -82 24 -69 32 -61 20 -53 9 -49","3787b6",I,2.5)
	A._mark(c,"-25 -61 Q -21 -73 -8 -71 Q 6 -78 25 -64 15 -56","65c9e2")
	A._stroke(c,"-13 -69 -8 -62 -2 -69 6 -63 12 -69","f5ffff",2.4)
	A._oval(c,30,-62,9.4,9,W,I,2.4)
	A._shape(c,"-32 -48 Q -39 -61 -24 -61 Q -18 -69 -8 -62 Q 5 -65 12 -60 Q 25 -61 20 -49 7 -49 Q -1 -53 -10 -50 Q -16 -54 -30 -48","fffddd",I,2.5)
	A._oval(c,16,-44,9.5,10.6,"66b8d9",I,2.3)
	_star(c,Vector2(16,-44),6.8,6,0.49,"e4feff","")
	A._shape(c,"-22 -27 Q -2 -21 18 -34 20 -26 Q 6 -16 -16 -21","cc4050",I,2)


static func _boss(c: CanvasItem, ice: bool, bite: bool) -> void:
	var robe := "4987be" if ice else "573277"
	var glint := "b1f8ff" if ice else "ffd671"
	if ice:
		# A long snow mantle fringed in stalactites.
		A._shape(c,"-27 -40 -39 -76 -27 -70 -18 -86 14 -86 29 -74 36 -85 37 -68 49 -76 45 -56 54 -60 45 -38 56 -35 44 -25 49 -12 31 -20 26 -8 12 -19 5 -9 -14 -15","598cc8",I,3.1)
		A._mark(c,"17 -69 27 -70 33 -78 33 -59 46 -71 39 -46 49 -55 43 -33 50 -34 43 -29 28 -31","a3ddf6")
		A._mark(c,"32 -65 36 -60 46 -71 38 -49 29 -43","e8ffff")
		A._mark(c,"37 -46 49 -54 42 -34","dcffff")
		A._shape(c,"8 -65 Q 39 -64 33 -41 Q 24 -17 42 -20 Q 33 -5 19 -23 Q 11 -29 14 -45","abddf4",I,2.5)
		A._stroke(c,"20 -56 Q 28 -46 22 -35 Q 20 -27 29 -22","f2ffff",3.5)
	else:
		# Starry velvet coat, a long midnight beard and a moon-tipped staff.
		A._shape(c,"-29 -39 -43 -70 -15 -57 20 -64 47 -82 41 -58 52 -47 43 -41 Q 38 -25 56 -19 39 -14 30 -19 14 -10 1 -20 -17 -12","442860",I,3)
		A._mark(c,"21 -58 42 -76 36 -55 46 -48 36 -46 Q 29 -28 48 -21 34 -19 21 -25","7544b1")
		A._stroke(c,"31 -58 40 -73 35 -53 45 -47",Y,2.4)
		_star(c,Vector2(36,-43),7,5,0.44,Y,I,1.5)
		A._dot(c,39,-27,2.1,W)
		A._dot(c,28,-34,1.6,Y)
	A._shape(c,"-31 -13 -24 -46 12 -56 23 -27 30 -17 14 -11 2 -17 -9 -10 -21 -16",robe,I,2.8)
	A._mark(c,"-20 -30 5 -45 12 -20 -8 -14 -18 -20","61bfe2" if ice else "8740ad")
	A._stroke(c,"-26 -17 -9 -12 3 -19 14 -14 24 -17",glint,2.7)
	A._shape(c,"-33 -62 Q -33 -79 -6 -80 Q 22 -80 22 -59 32 -62 25 -46 15 -46 Q 11 -29 -10 -31 Q -33 -30 -33 -55","398485" if ice else "35755f",I,3)
	A._mark(c,"-30 -61 Q -28 -78 -5 -76 Q 10 -76 17 -61 Q 16 -44 2 -37 Q -10 -32 -24 -39 Q -32 -45 -30 -60","83dad0" if ice else "7cd299")
	A._mark(c,"-27 -64 Q -21 -74 -7 -74 3 -69 -15 -65 -28 -55","bcf6e9" if ice else "b1e8a9")
	if ice:
		A._shape(c,"-34 -62 -14 -56 Q -13 -45 -25 -47 Q -31 -47 -34 -61","fbfff5",I,2.1)
		A._shape(c,"-10 -56 13 -65 Q 14 -48 1 -46 Q -9 -45 -10 -55","fbfff5",I,2.4)
		A._stroke(c,"-10 -56 14 -65 18 -69",I,2.6)
		A._stroke(c,"9 -62 11 -67",I,2.2)
		A._stroke(c,"-35 -65 -30 -59",I,2.1)
		for x in [-23,-2]:
			A._oval(c,x,-53,4.2,5.2,"3c8ac7",I,1.65)
			A._oval(c,x-1,-53,2.3,3.5,I)
			A._dot(c,x-1.4,-54.5,1.5,W)
		A._oval(c,9,-44,4.1,2,"ca99c6")
	else:
		A._oval(c,-22,-54,9.4,9.2,"ffec93",I,2.4)
		A._oval(c,0,-54,11.2,10.2,"ffec93",I,2.7)
		A._stroke(c,"-31 -63 -16 -59",I,3.2)
		A._stroke(c,"-8 -60 12 -65",I,3.2)
		_star(c,Vector2(-23,-53),6.5,4,0.56,"752e86",I,1.5)
		_star(c,Vector2(-2,-53),7.2,4,0.56,"752e86",I,1.6)
		A._dot(c,-2,-54,1.4,W)
		A._shape(c,"-33 -51 Q -30 -36 -14 -36 Q 4 -36 16 -53 Q 30 -40 17 -31 23 -31 Q 20 -12 7 -10 1 -19 -5 -13 -12 -20 -20 -17 -19 -24 -31 -26","5d3a83",I,2.5)
		A._mark(c,"-23 -34 Q -3 -28 11 -42 Q 21 -37 11 -30 17 -29 Q 14 -19 9 -16 3 -24 -3 -18 -9 -26 -18 -23","9060b3")
		A._stroke(c,"6 -30 9 -23","d48bda",2.1)
	S._mouth(c,bite,false)
	if ice:
		_ice_crown(c)
	else:
		_starlight_hat(c)
	# Grip and gem move with the attack pose.
	A._stroke(c,"-24 -32 -43 -35",I,13.3)
	A._stroke(c,"-24 -32 -43 -35",robe,8.2)
	A._stroke(c,"-44 -16 -45 -59",I,7.9)
	A._stroke(c,"-44 -16 -45 -59",glint,4.1)
	if ice:
		_star(c,Vector2(-45,-61),14.5,6,0.51,"9cddff",I,2.3)
		_star(c,Vector2(-45,-61),10.4,6,0.46,"ecffff","")
		A._oval(c,-45,-61,4.6,4.6,"61a9f3",I,1.6)
	else:
		A._shape(c,"-42 -47 Q -63 -55 -52 -73 Q -54 -58 -42 -56 Q -34 -56 -31 -62 Q -30 -50 -42 -47","e8b14f",I,2.5)
		_star(c,Vector2(-42,-68),11.5,5,0.58,Y,I,2,-0.12)
		_star(c,Vector2(-42,-68),6,5,0.6,"fff6c6","")
	A._oval(c,-45,-34,8.5,7.2,"83dcbe",I,2.1)
	A._stroke(c,"-51 -35 -45 -35","357567",1.7)
	# Pauldron and foreground arm.
	A._shape(c,"17 -46 29 -49 39 -34 33 -20 11 -16 3 -23 7 -35",robe,I,2.7)
	A._mark(c,"16 -44 28 -46 36 -34 29 -35 21 -31 9 -35","8ad7ed" if ice else "9c5ecd")
	A._stroke(c,"10 -33 20 -29 34 -34",glint,2.4)
	A._shape(c,"6 -24 -9 -26 Q -18 -32 -21 -27 Q -30 -26 -26 -22 Q -28 -15 -16 -15 7 -17","5eb89a",I,2.5)
	A._mark(c,"-22 -24 Q -18 -30 -12 -24 6 -22 2 -19 -20 -19","a2edc8")
	A._shape(c,"0 -30 13 -32 18 -24 11 -14 2 -15",glint,I,2.4)
	_star(c,Vector2(8,-23),6.2,4,0.55,"558cde" if ice else "b747ac",I,1.5)


static func _ice_crown(c: CanvasItem) -> void:
	A._shape(c,"-36 -67 Q -34 -86 -11 -89 Q 11 -93 25 -78 35 -72 27 -65 Q 38 -50 18 -41 11 -49 19 -55 11 -66 1 -64 -11 -69 -22 -63","a1cbe9",I,2.7)
	A._mark(c,"-32 -70 Q -25 -92 -2 -85 19 -78 30 -73 20 -70 Q 36 -54 18 -46 Q 30 -58 9 -70 1 -68 -8 -73 -21 -66","f1ffff")
	A._shape(c,"-33 -75 -39 -94 -22 -84 -20 -100 -11 -90 -3 -108 6 -91 18 -100 16 -84 30 -91 22 -74 10 -78 -4 -70 -17 -77","5a9de0",I,2.6)
	A._mark(c,"-31 -78 -36 -90 -19 -80 -18 -96 -9 -85 -3 -104 5 -86 16 -96 14 -81 26 -88 20 -77 8 -81 -4 -75 -17 -80","bcf7fd")
	A._mark(c,"-3 -104 -3 -81 4 -85","f7ffff")
	A._shape(c,"-12 -83 -4 -95 5 -83 -4 -69","6086d9",I,2.25)
	A._mark(c,"-10 -83 -4 -92 -4 -75","e2ffff")
	A._dot(c,-4,-82,2.4,W)
	A._shape(c,"18 -58 24 -51 19 -40 13 -50","95dffb",I,1.9)
	A._dot(c,18,-51,2.5,W)


static func _starlight_hat(c: CanvasItem) -> void:
	A._shape(c,"-27 -73 Q -17 -99 12 -104 Q 33 -112 48 -93 30 -94 24 -88 27 -70","5b357e",I,2.9)
	A._mark(c,"-22 -78 Q -11 -100 14 -101 Q 31 -109 42 -96 Q 16 -101 18 -81","9964cc")
	A._shape(c,"-23 -82 23 -88 25 -77 -27 -72","df9645",I,2)
	A._mark(c,"-19 -81 21 -86 22 -82 -22 -76",Y)
	A._shape(c,"-41 -67 Q -36 -78 -6 -80 Q 23 -84 42 -74 Q 39 -64 22 -64 4 -67 -10 -65 -23 -68 Q -34 -64 -41 -67","7852a9",I,2.8)
	A._stroke(c,"-35 -70 Q -5 -80 36 -72","e59fdb",2.2)
	_star(c,Vector2(-5,-80),14,5,0.55,Y,I,2.2,-0.05)
	_star(c,Vector2(-5,-80),7,5,0.56,"fff7a5","")
	A._dot(c,18,-95,2.4,Y)
	A._stroke(c,"44 -94 45 -83",I,2)
	_star(c,Vector2(45,-82),7.3,5,0.55,Y,I,1.8)
