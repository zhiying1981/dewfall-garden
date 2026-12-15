extends RefCounted
## Six orchard companions. Each face has a neutral and an active expression.
## The atlas is rendered from the vector art below, which also draws large portraits.
const A := preload("res://art/creatures.gd")
const INK := "342639"
const LEAF := "214739"
const CREAM := "fff9d6"
const SHEET := "res://art/harvest.png"
const LEAN := [-0.125,0.018,0.055,-0.035,0.072,-0.127]
const REACH := [-0.055,0.045,0.042,0.035,-0.11,0.062]
static var _atlas: Texture2D
static var _checked := false


static func plant(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var i := kind-6
	if i < 0 or i >= 6:
		return
	var power := clampf(action,0,1)
	var sway := sin(t*(2.6+0.15*i))
	var active := power>0.32 or fposmod(t+i*0.23,4.93)>4.81
	var tilt := sway*0.027 + float(LEAN[i])*power
	var stretch := 1.0 + sway*0.012 + float(REACH[i])*power
	A._pose(c,pos,scale_factor)
	if not A._tile(c,0,4,scale_factor):
		A._shadow(c,false)
	A._pose(c,pos,scale_factor,0,0,tilt,stretch)
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET,"Texture2D"):
			_atlas = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var image := Image.load_from_file(SHEET)
			if image and not image.is_empty():
				image.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(image)
	if _atlas and scale_factor < 3.2:
		var xy := Vector2(i%3,2*int(i>=3)+int(active)) * 288
		c.draw_texture_rect_region(_atlas,Rect2(-48,-88,96,96),Rect2(xy,Vector2(288,288)))
	else:
		_panel(c,i,active)
	match i:
		0:
			if power>0.1:
				A._sparkle(c,36,-48,4.5*power)
		1:
			A._sparkle(c,25,-65,2.7+sway+2*power)
			A._sparkle(c,-27,-28,1.7+0.6*sway+power)
		2:
			A._sparkle(c,-34,-70,2+sin(t*8)+power*3)
			if power>0.25:
				A._stroke(c,"24 -65 34 -56 29 -54 39 -46","fff6a5",2.3)
		3:
			A._sparkle(c,33,-59,3+sway+power)
			if power>0.2:
				A._sparkle(c,-32,-60+power*11,4.8*power)
		4:
			A._dot(c,31,-60+3*sway,1.55+power,"ffbb46")
			A._dot(c,-33,-53+3*sin(3.6*t),1.65+power,"fff493")
		5:
			A._sparkle(c,22,-66,2.8+sway+power*2)
			A._sparkle(c,-34,-35,2.1+sin(4*t)+power*1.6)
	c.draw_set_transform(Vector2.ZERO)


static func _panel(c: CanvasItem, i: int, active: bool) -> void:
	match i:
		0: _pods(c,active)
		1: _peach(c,active)
		2: _thunder(c,active)
		3: _cotton(c,active)
		4: _magma(c,active)
		5: _orchid(c,active)


static func _smile(c: CanvasItem, x: float, y: float, active: bool, r: float = 3.15) -> void:
	var w := r*2.55
	if active:
		for offset in [-w,w]:
			c.draw_arc(Vector2(x+offset,y+1),r,PI+0.13,TAU-0.13,10,Color(INK),2.35,true)
		A._oval(c,x,y+r*1.6,r*0.85,r,INK)
		A._dot(c,x,y+r*1.99,r*0.42,"ff8988")
	else:
		A._eye(c,x-w,y,0,r)
		A._eye(c,x+w,y-0.5,0,r)
		c.draw_arc(Vector2(x,y+r*0.64),r,0.15,PI-0.15,10,Color(INK),2,true)


static func _pods(c: CanvasItem, active: bool) -> void:
	# The two seed siblings share a curling husk.
	A._stroke(c,"-4 -9 Q 8 -22 -4 -36",LEAF,11)
	A._stroke(c,"-4 -9 Q 8 -22 -4 -36","8dbd42",6)
	A._root(c)
	A._shape(c,"-18 -37 Q -40 -43 -33 -65 Q -30 -77 -15 -78 Q 0 -79 5 -66 4 -43","3e9e63",LEAF,2.8)
	A._mark(c,"-31 -54 Q -32 -77 -14 -75 Q -24 -67 -25 -52","9fe461")
	A._shape(c,"-15 -63 Q -19 -83 -3 -81 Q 3 -75 -11 -66 Q -2 -71 6 -64 -3 -57","9ad048",LEAF,2.3)
	A._oval(c,-13,-55,18.7,17.6,"57b446",LEAF,2.8)
	A._oval(c,-12,-57,16.4,14.4,"b3e348")
	A._mark(c,"-27 -57 Q -23 -76 -2 -67 Q -16 -67 -23 -55","d9f787")
	A._stroke(c,"-24 -62 -21 -65",CREAM,2.9)
	A._oval(c,-23,-51,2.8,1.65,"f2a856")
	_smile(c,-10,-56,active,2.6)
	A._shape(c,"-10 -30 Q -4 -46 5 -49 Q 16 -63 33 -62 Q 41 -41 24 -28 4 -21","388c52",LEAF,2.6)
	A._mark(c,"21 -55 Q 26 -60 32 -60 Q 35 -56 33 -52","b0e451")
	A._oval(c,14,-39,18.4,17.6,"62c659",LEAF,2.9)
	A._oval(c,15,-41,15.8,14.1,"adf070")
	A._stroke(c,"3 -47 Q 6 -52 12 -52","f7ffb5",3)
	_smile(c,17,-41,active,2.75)
	A._oval(c,5,-36,2.8,1.7,"f8aa72")
	A._shape(c,"-33 -49 Q -25 -36 -9 -40 Q -9 -25 10 -26 Q 28 -26 36 -40 Q 35 -17 10 -16 Q -23 -12 -33 -45","309658",LEAF,2.7)
	A._mark(c,"-29 -41 Q -26 -35 -12 -37 Q -10 -22 16 -24 Q -14 -11 -28 -38","87dc59")
	A._stroke(c,"-7 -24 Q 1 -20 10 -22","caf26e",1.9)


static func _peach(c: CanvasItem, active: bool) -> void:
	A._root(c)
	A._shape(c,"-1 -52 Q -21 -49 -31 -72 Q -15 -78 -3 -67 0 -59 Q 2 -82 19 -80 Q 25 -64 3 -53","53ae71",LEAF,2.8)
	A._mark(c,"-27 -70 Q -11 -74 -4 -58 Q -19 -65 -27 -70","adf278")
	A._mark(c,"4 -65 Q 8 -78 18 -78 Q 15 -69 4 -65","baf476")
	A._stroke(c,"-1 -50 Q -5 -62 -2 -69",LEAF,4.2)
	A._shape(c,"-2 -11 Q -32 -18 -34 -40 Q -36 -57 -18 -61 Q -6 -64 1 -58 Q 17 -68 30 -51 Q 44 -29 10 -15 Q 4 -11 0 -8","e15779",INK,3.0)
	A._mark(c,"-1 -14 Q -32 -24 -32 -42 Q -32 -57 -16 -59 Q -4 -60 1 -54 Q 16 -65 28 -49 Q 39 -31 6 -17","ff90a0")
	A._mark(c,"-29 -41 Q -29 -59 -10 -57 Q -1 -55 -4 -49 Q 12 -66 26 -48 Q 33 -36 21 -26 Q -12 -10 -29 -41","ffb0ac" if not active else "ffd2bc")
	A._stroke(c,"1 -56 Q -3 -51 -3 -46","d7657b",2.4)
	A._stroke(c,"-25 -45 Q -23 -53 -15 -53","fff3db",4.1)
	A._dot(c,-25,-39,1.7,CREAM)
	A._oval(c,-10,-31,4.4,2.6,"fa7685")
	A._oval(c,22,-32,4.1,2.5,"fa7685")
	_smile(c,6,-37,active,3.55)
	A._shape(c,"-27 -40 Q -25 -34 -20 -29 Q -13 -18 -27 -15 Q -40 -17 -34 -29","3fb8d0",INK,2.4)
	A._oval(c,-27,-23,6.3,5.5,"87eff6")
	A._mark(c,"-31 -27 -27 -36 -23 -27","87eff6")
	A._dot(c,-29,-25,2.6,CREAM)
	A._shape(c,"24 -76 Q 26 -70 30 -66 Q 34 -57 24 -56 Q 15 -57 18 -66","70dfed",INK,2.2)
	A._dot(c,22,-63,2.15,CREAM)


static func _thunder(c: CanvasItem, active: bool) -> void:
	A._stroke(c,"-4 -9 Q -25 -27 4 -34",INK,13)
	A._stroke(c,"-4 -9 Q -25 -27 4 -34","458ac1",7.2)
	A._stroke(c,"7 -11 Q 25 -19 2 -29",INK,10)
	A._stroke(c,"7 -11 Q 25 -19 2 -29","78cdc7",5.6)
	A._root(c,true)
	A._shape(c,"-21 -29 Q -39 -29 -37 -45 -20 -43 -30 -53 Q -10 -54 4 -46 26 -54 22 -47 36 -49 Q 38 -31 22 -28 0 -20","4763a5",INK,2.8)
	A._mark(c,"-34 -42 -22 -39 -17 -32 Q -32 -33 -34 -42","87ccff")
	A._mark(c,"24 -42 33 -46 30 -39 23 -36","9edfff")
	A._shape(c,"-21 -47 -36 -64 -27 -63 -30 -78 -10 -64 -18 -63 -8 -47","f7af34",INK,2.7)
	A._mark(c,"-15 -54 -31 -62 -22 -61 -27 -74 -15 -66 -21 -65","ffef73")
	A._shape(c,"17 -52 25 -65 19 -64 35 -79 32 -66 39 -67 26 -48","e5a031",INK,2.7)
	A._mark(c,"21 -53 28 -66 24 -65 33 -75 30 -63 36 -65","fff378")
	A._shape(c,"-24 -43 Q -27 -61 -10 -61 -4 -71 0 -64 9 -72 12 -62 Q 29 -61 28 -43 Q 26 -23 0 -23 Q -23 -24 -24 -41","37699f",INK,2.8)
	A._mark(c,"-22 -43 Q -23 -57 -9 -59 -4 -66 0 -60 8 -68 10 -59 Q 26 -59 25 -44 Q 22 -31 4 -29 Q -18 -29 -22 -43","4fa8df")
	A._mark(c,"-18 -42 Q -9 -52 2 -45 Q 15 -54 23 -42 Q 22 -29 5 -28 Q -17 -29 -18 -42","9ce5ef" if not active else "e1fff3")
	A._stroke(c,"-18 -51 Q -15 -56 -10 -55","defff7",3.1)
	A._shape(c,"2 -63 -5 -51 2 -52 0 -43 12 -56 6 -55 9 -63","ffdf46",INK,1.8)
	_smile(c,5,-39,active,2.85)
	A._stroke(c,"-10 -47 -3 -44",INK,2)
	A._stroke(c,"11 -44 19 -48",INK,2)
	A._mark(c,"-19 -39 -13 -42 -14 -38 -10 -39 -17 -32 -16 -37","ffeb5f")


static func _cotton(c: CanvasItem, active: bool) -> void:
	A._stroke(c,"0 -10 Q 9 -29 -3 -35",LEAF,12)
	A._stroke(c,"0 -10 Q 9 -29 -3 -35","80b948",6)
	A._root(c)
	A._shape(c,"0 -15 Q -23 -12 -26 -31 -7 -31 0 -36 25 -34 Q 19 -16 3 -16","61b16e",LEAF,2.5)
	A._mark(c,"-22 -28 -4 -23 -6 -18","a6d959")
	# Puffy cotton tufts, tipped with pale warm gold.
	A._shape(c,"-28 -41 Q -43 -55 -24 -63 Q -22 -78 -8 -74 Q 2 -87 14 -73 Q 30 -76 29 -59 Q 42 -53 32 -42 Q 38 -27 21 -26 Q 13 -15 2 -22 Q -12 -16 -19 -25 Q -38 -22 -34 -38","eab792",INK,2.9)
	A._mark(c,"-25 -39 Q -41 -52 -21 -61 Q -21 -75 -7 -71 Q 2 -84 12 -70 Q 29 -73 26 -57 Q 40 -54 29 -42 Q 34 -30 20 -30 Q 12 -20 3 -25 Q -9 -20 -17 -28 Q -37 -27 -30 -40","fff5d5")
	A._mark(c,"-31 -50 Q -31 -57 -20 -59 Q -21 -70 -8 -68 Q 1 -82 11 -68 Q 24 -70 24 -58 14 -49 -13 -45","fffefd")
	A._oval(c,4,-42,21,15.7,"f6b993","985c55",1.8)
	A._oval(c,5,-44,19.2,12.9,"ffdaab")
	A._oval(c,-9,-38,3.4,2.1,"fc8b7b")
	A._oval(c,19,-38,3.2,2.1,"fc8b7b")
	_smile(c,5,-43,active,3.0)
	A._shape(c,"-17 -66 Q -8 -75 10 -68 8 -56 -13 -55","79c8ba",INK,2.3)
	A._mark(c,"-14 -65 Q -8 -70 8 -67 6 -61 -12 -60","acedd6")
	A._shape(c,"-4 -58 Q -13 -62 -9 -66 Q -6 -68 -4 -65 Q 0 -69 2 -65 Q 4 -63 -4 -58","ff656b","8d3d48",1.45)
	A._shape(c,"-17 -19 Q -29 -18 -34 -26 Q -36 -31 -29 -31 Q -28 -36 -21 -33 Q -12 -30 -16 -20","fff2d6",INK,2.3)
	A._shape(c,"19 -20 Q 15 -32 26 -32 Q 31 -35 33 -29 Q 40 -28 34 -22 Q 31 -18 21 -18","fff2d6",INK,2.3)
	A._shape(c,"2 -15 Q -14 -20 -9 -27 Q -6 -32 1 -27 Q 6 -32 11 -28 Q 16 -21 2 -15","ff7570",INK,2.1)
	A._dot(c,-5,-26,1.8,CREAM)


static func _magma(c: CanvasItem, active: bool) -> void:
	A._root(c)
	A._shape(c,"-15 -59 Q -27 -68 -19 -77 -14 -70 Q -6 -73 -5 -83 Q 8 -80 9 -70 17 -76 Q 22 -67 16 -58","ea542d",INK,2.6)
	A._mark(c,"-12 -61 Q -17 -65 -17 -71 Q -9 -63 -3 -78 Q 3 -73 4 -65 12 -70 11 -60","ffba2b")
	A._mark(c,"-7 -61 0 -71 5 -61","fff179")
	A._shape(c,"-33 -42 -25 -59 -12 -63 -7 -58 4 -62 19 -60 29 -52 35 -34 28 -21 17 -13 1 -10 -16 -11 -27 -18 -34 -32","f26127",INK,3.2)
	A._mark(c,"-30 -43 -23 -56 -11 -60 -7 -54 4 -59 20 -56 29 -48 30 -31 18 -17 4 -14 -14 -16 -29 -25","ffb129" if not active else "ffed66")
	A._shape(c,"-31 -38 -32 -46 -24 -59 -12 -62 -10 -54 -16 -43","564155",INK,2.2)
	A._mark(c,"-29 -46 -23 -57 -14 -60 -18 -53","897185")
	A._shape(c,"-6 -56 6 -62 18 -59 23 -53 18 -47 12 -50 5 -45 -4 -50","624654",INK,2.1)
	A._mark(c,"-3 -55 6 -60 17 -57 11 -55 3 -52","988096")
	A._shape(c,"26 -51 33 -46 36 -36 32 -30 25 -35 24 -43","654656",INK,2.1)
	A._shape(c,"-20 -32 -11 -43 0 -46 7 -42 19 -44 24 -34 20 -25 10 -20 1 -24 -7 -19 -17 -23","523440",INK,2.2)
	A._mark(c,"-17 -32 -10 -41 -1 -44 7 -39 18 -42 21 -35 19 -30 6 -27 -9 -28","74414a")
	A._shape(c,"-13 -39 0 -34 Q -4 -25 -11 -30","ffcf4f" if not active else "fff8bd",INK,1.7)
	A._shape(c,"8 -34 21 -40 Q 21 -28 12 -30","ffcf4f" if not active else "fff8bd",INK,1.7)
	A._stroke(c,"1 -27 4 -29 8 -27","ffbf5a",1.9)
	A._shape(c,"-32 -26 -26 -34 -20 -28 -20 -19 -12 -20 -6 -12 -19 -11 -30 -19","634553",INK,2.3)
	A._mark(c,"-30 -25 -26 -31 -23 -26 -24 -20","9a7484")
	A._shape(c,"1 -16 10 -18 16 -16 21 -22 30 -25 29 -17 17 -10 6 -9","62414d",INK,2.3)
	A._mark(c,"8 -16 15 -14 23 -20 26 -19 16 -13","a87575")
	A._shape(c,"-34 -14 -39 -22 -36 -32 -29 -35 -24 -28 -23 -21 -29 -15","6b4652",INK,2.2)
	A._stroke(c,"-35 -28 -31 -24 -33 -20","ffa033",2.4)
	A._shape(c,"27 -15 25 -24 32 -31 38 -27 39 -19 34 -14","674450",INK,2.2)
	A._stroke(c,"35 -27 31 -22 34 -18","ffb133",2.3)


static func _orchid(c: CanvasItem, active: bool) -> void:
	A._stroke(c,"-2 -9 Q 11 -27 -3 -37",INK,10.5)
	A._stroke(c,"-2 -9 Q 11 -27 -3 -37","7882bc",5)
	A._root(c,true)
	# A crescent calyx cradles three iris petals.
	A._shape(c,"-20 -28 Q -55 -67 -5 -81 Q -25 -62 -9 -44 Q -3 -29 21 -33 Q 7 -11 -19 -27","6f62af",INK,2.8)
	A._mark(c,"-25 -39 Q -44 -68 -10 -78 Q -24 -60 -16 -41 -6 -32","9499fa")
	A._mark(c,"-30 -57 Q -26 -73 -11 -77 Q -25 -68 -26 -53","cbd9ff")
	A._shape(c,"-12 -43 Q -22 -68 5 -78 Q 16 -66 11 -54 Q 20 -63 35 -58 Q 31 -42 16 -40 1 -32","8654bd",INK,2.5)
	A._mark(c,"-10 -53 Q -17 -66 4 -75 Q -4 -66 -2 -52","c99cea")
	A._mark(c,"12 -51 Q 21 -60 32 -56 Q 28 -50 14 -45","9e8af0")
	A._shape(c,"-17 -45 Q -10 -62 9 -57 Q 24 -55 25 -42 Q 27 -27 9 -24 Q -20 -21 -17 -43","9da0ed",INK,2.7)
	A._mark(c,"-14 -46 Q -7 -57 9 -55 Q 24 -53 22 -40 Q 21 -28 4 -29 Q -12 -29 -14 -43","d5d4ff")
	A._shape(c,"-17 -49 Q -18 -55 -6 -60 3 -65 -1 -58 Q 13 -64 21 -52 Q 13 -54 8 -47 3 -53 Q -7 -54 -14 -44","8274d9",INK,2.1)
	A._shape(c,"-2 -56 4 -62 9 -56 4 -50","ffdf68",INK,1.75)
	A._dot(c,4,-56,1.8,CREAM)
	A._oval(c,-8,-38,3.45,1.9,"c68fc9")
	A._oval(c,20,-38,2.9,1.9,"c68fc9")
	_smile(c,6,-42,active,2.95)
	A._shape(c,"-29 -39 Q -16 -38 -7 -29 3 -34 9 -28 Q 29 -29 36 -46 Q 42 -26 22 -19 Q 13 -14 3 -20 -5 -16 -7 -22 Q -26 -21 -29 -39","7363bf",INK,2.6)
	A._mark(c,"-24 -35 Q -16 -34 -9 -27 -13 -26 Q -23 -30 -24 -35","c0a6fc")
	A._mark(c,"11 -26 Q 32 -30 35 -42 Q 35 -22 12 -20","87e4ff" if not active else "e3ffff")
	A._mark(c,"22 -25 Q 33 -32 35 -39 Q 33 -27 22 -25","effffc")
	A._shape(c,"-5 -25 2 -33 10 -26 5 -18","ddacff",INK,1.8)
	A._mark(c,"2 -30 2 -23 7 -26","fff3c9")
