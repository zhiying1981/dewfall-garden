extends RefCounted
## The wardrobe atlas contains alternate plant palettes and the four fusion plants.
## Each frame has a 96 x 96 local canvas with the stem at (48, 88).
const A := preload("res://art/creatures.gd")
const H := preload("res://art/harvest.gd")
const G := preload("res://art/legends.gd")
const S := preload("res://art/special.gd")
const INK := "30263c"
const W := "fffce2"
const Y := "ffdc62"
const SHEET := "res://art/finery.png"
const SWAY := [-0.036,-0.125,-0.035,-0.09,0.02,-0.11,-0.12,0.02,0.055,-0.035,0.07,-0.12,-0.1,-0.03,0.12,0.01,-0.06,-0.09,0.08,-0.06]
const STRETCH := [0.05,-0.05,-0.055,0.03,0.05,0.025,-0.05,0.045,0.04,0.035,-0.1,0.06,-0.05,-0.08,0.04,0.05,-0.05,0.05,0.035,-0.05]
static var _atlas: Texture2D
static var _checked := false


static func _tile(c: CanvasItem, frame: int, local := Rect2(-48,-88,96,96)) -> bool:
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET,"Texture2D"):
			_atlas = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var img := Image.load_from_file(SHEET)
			if img and not img.is_empty():
				img.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(img)
	if not _atlas:
		return false
	var start := Vector2(frame%10, floori(frame/10.0))*96+local.position+Vector2(48,88)
	c.draw_texture_rect_region(_atlas,local,Rect2(start*2.5,local.size*2.5))
	return true


static func _shadow(c: CanvasItem, p: Vector2, size: float) -> void:
	A._pose(c,p,size)
	if not A._tile(c,0,4,size):
		A._shadow(c,false)


static func dressed(c: CanvasItem, k: int, s: int, p: Vector2, zoom: float, t: float, power: float) -> void:
	var f := clampf(power,0,1)
	var sway := sin(t*(2.5+(k%5)*0.17))
	var active := f>0.32 or fposmod(t+k*0.23,4.92)>4.78
	_shadow(c,p,zoom)
	var scale_factor := zoom*(1+0.09*f if k==4 else 1.0)
	A._pose(c,p,scale_factor,0,0,sway*0.026+float(SWAY[k])*f,1+0.015*sway+float(STRETCH[k])*f)
	if not _tile(c,(s-1)*40+k+20*int(active)):
		base(c,k,active)
		brooch(c,s)
	# The moon and bee are raised independently from the main sprite.
	var at := p+Vector2(-29+2.2*cos(t*2.3),-65+2.6*sin(t*3.65))*zoom
	A._pose(c,at,zoom,0,0,0.16*sin(t*2.3))
	if not _tile(c,87+s,Rect2(-16,-16,32,24)):
		companion(c,s)
	A._pose(c,p,zoom)
	A._sparkle(c,32+cos(t*3)*2,-50+sin(t*2.5)*15,2.3+0.65*sway+f*1.7)
	c.draw_set_transform(Vector2.ZERO)


static func fusion(c: CanvasItem, kind: int, p: Vector2, zoom: float, t: float, power: float) -> void:
	if kind<0 or kind>3:
		return
	var f := clampf(power,0,1)
	var active := f>0.32 or fposmod(t+kind,5.25)>5.12
	_shadow(c,p,zoom)
	var lean := (-0.035 if kind==1 else -0.09)*f+sin(t*2.8)*0.022
	A._pose(c,p,zoom,0,0,lean,1.0+0.016*sin(t*3.2)+(-0.06 if kind==1 else 0.026)*f)
	if not _tile(c,80+kind+4*int(active)):
		fusion_body(c,kind,active)
	A._sparkle(c,35,-62+sin(t*4)*4,2.9+f*2+sin(t*4))
	A._sparkle(c,-34,-27+cos(t*3)*6,2.4+cos(t*2))
	c.draw_set_transform(Vector2.ZERO)


static func base(c: CanvasItem, k: int, active: bool) -> void:
	var t := 4.5 if active else 0.1
	match k:
		0: A._bell(c,t)
		1: A._berry(c,t)
		2: A._chestnut(c,t)
		3: A._frost(c,t)
		4,5: S._panel(c,k-4,int(active))
		6,7,8,9,10,11: H._panel(c,k-6,active)
		_: G._panel(c,k-12,active)


static func brooch(c: CanvasItem, s: int) -> void:
	# Folded ribbon below the face leaves the firing point clear.
	if s==1:
		A._shape(c,"-17 -10 -28 -18 -23 -10 -28 -6 -17 -4 0 -8 18 -4 28 -7 24 -10 29 -18 14 -11 0 -13","605abf",INK,1.9)
		A._stroke(c,"-21 -10 -5 -9","acbaff",1.9)
		A._stroke(c,"6 -9 20 -10","aab7ff",1.9)
		G._star(c,Vector2(0,-10),9.3,5,0.56,Y,INK,1.9,-0.12)
		A._dot(c,-1,-12,2,W)
	else:
		A._shape(c,"-1 -11 Q -16 -23 -16 -12 Q -16 -3 -2 -7 3 -7 Q 14 -3 16 -10 Q 17 -20 2 -11","fa9830",INK,2)
		A._stroke(c,"-12 -13 -6 -11",Y,2.2)
		A._stroke(c,"12 -13 6 -11",Y,2.2)
		A._shape(c,"-7 -10 -3 -17 4 -17 8 -10 4 -4 -3 -4",Y,INK,1.9)
		A._dot(c,0,-11,3.8,"f68d30")
		A._dot(c,-1,-12,1.8,W)


static func companion(c: CanvasItem, s: int) -> void:
	if s==1:
		A._shape(c,"-1 -13 Q -17 -8 -9 3 Q -1 13 9 1 Q -4 5 -2 -12","f7b947",INK,2.2)
		A._mark(c,"-4 -10 Q -13 -6 -8 1 Q -2 9 4 4 Q -6 4 -4 -10","fff2a3")
		G._star(c,Vector2(5,-7),5.2,4,0.42,W,"514991",1.1)
	else:
		A._oval(c,-5,-8,5,5.9,"dbfbff",INK,1.7)
		A._oval(c,3,-8,4,5.2,"9beaef",INK,1.7)
		A._shape(c,"-11 -1 -14 0 -10 2 Q -6 9 4 6 Q 14 2 8 -5 Q 0 -11 -10 -3",Y,INK,2.1)
		A._stroke(c,"-4 -5 -5 3",INK,2.8)
		A._dot(c,5,-2,1.9,INK)
		A._dot(c,7,1,1,"ff9c61")


static func fusion_body(c: CanvasItem, kind: int, active: bool) -> void:
	A._stroke(c,"0 -9 Q -5 -15 2 -40",INK,11)
	A._stroke(c,"0 -9 Q -5 -15 2 -40","5bb7ab",6)
	A._root(c,true)
	match kind:
		0: _cryo(c,active)
		1: _turret(c,active)
		2: _twins(c,active)
		3: _storm(c,active)


static func _cryo(c: CanvasItem, active: bool) -> void:
	A._shape(c,"-22 -28 -37 -42 -40 -60 -25 -54 -29 -73 -16 -68 -6 -82 2 -67 17 -75 14 -60 29 -61 17 -41 9 -28","4494c6",INK,2.8)
	A._mark(c,"-33 -46 -38 -57 -25 -51 -19 -41","8cfcff")
	A._mark(c,"-21 -54 -26 -71 -14 -64 -11 -49","6ce8ff")
	A._mark(c,"-25 -69 -16 -66 -18 -61","ebfffe")
	A._mark(c,"-14 -63 -6 -80 0 -65 -6 -57","7beafd")
	A._mark(c,"-6 -79 -7 -63 -13 -64","edffff")
	A._mark(c,"2 -65 15 -72 11 -55 5 -51","abfff6")
	A._shape(c,"-28 -37 Q -36 -59 -15 -60 Q 0 -65 12 -55 Q 23 -38 7 -27 Q -4 -15 -14 -23 Q -25 -28 -28 -37","c33772",INK,2.8)
	A._mark(c,"-27 -42 Q -28 -56 -12 -58 Q 9 -60 13 -45 Q 10 -26 -6 -24 Q -22 -27 -27 -42","fa637c")
	A._mark(c,"-26 -46 Q -23 -59 -8 -57 Q 5 -57 12 -47 Q 2 -53 -6 -48 Q -15 -53 -26 -46","ffe4f5")
	A._stroke(c,"-21 -44 -20 -41","ffcac3",2.4)
	H._smile(c,-5,-41,active,3)
	A._stroke(c,"-17 -48 -11 -46",INK,2.1)
	A._stroke(c,"2 -47 7 -50",INK,2.1)
	A._shape(c,"-29 -29 -16 -24 -10 -28 0 -23 12 -30 7 -18 -4 -14 -11 -16 -22 -17","9bf7ff",INK,2.4)
	A._stroke(c,"9 -9 21 -25 14 -48",INK,8)
	A._stroke(c,"21 -25 36 -46",INK,8)
	A._stroke(c,"9 -9 21 -25 14 -48","6bdde2",4.1)
	A._stroke(c,"21 -25 36 -46","9af7f5",4.1)
	A._shape(c,"16 -39 21 -50 32 -50 37 -39 31 -30 21 -30","7bdcf7",INK,2.3)
	A._oval(c,26,-40,6.9,7.2,"eb3965","387198",1.8)
	A._dot(c,24,-43,2.3,W)


static func _turret(c: CanvasItem, active: bool) -> void:
	A._shape(c,"-33 -11 -39 -33 -35 -45 -40 -60 -28 -54 -24 -68 -12 -59 0 -78 13 -60 25 -67 27 -53 39 -58 35 -45 39 -31 33 -12","985538",INK,2.8)
	A._mark(c,"-34 -34 -36 -56 -27 -51 -23 -65 -13 -55 -4 -60 2 -68 14 -56 24 -64 28 -49 36 -55 30 -33","d9944f")
	A._shape(c,"-27 -32 Q -29 -51 -11 -55 Q 10 -66 25 -48 Q 42 -8 4 -7 Q -29 -6 -27 -30","e89642",INK,2.8)
	A._oval(c,4,-32,23.2,18.9,"ffce6a")
	H._smile(c,5,-33,active,3.3)
	A._stroke(c,"-9 -42 -2 -39",INK,2.7)
	A._stroke(c,"12 -39 20 -43",INK,2.7)
	A._shape(c,"-29 -49 Q -20 -67 -6 -67 Q 19 -70 28 -50 Q 22 -47 11 -52 Q 1 -47 -8 -52 Q -22 -46 -29 -49",Y,INK,2.6)
	A._stroke(c,"-19 -55 -12 -59",W,3)
	A._shape(c,"0 -82 Q 5 -73 10 -66 Q 16 -53 0 -51 Q -17 -55 -10 -67","4dcfe9",INK,2.7)
	A._mark(c,"0 -78 Q 15 -59 2 -56 Q -10 -56 -8 -65","a3feff")
	A._dot(c,-4,-63,3,W)
	A._shape(c,"-37 -32 -27 -23 -18 -38 -10 -19 -2 -23 5 -15 14 -22 18 -16 26 -37 32 -24 38 -31 36 -13 16 -8 4 -4 -21 -8 -34 -14","955630",INK,2.6)
	A._mark(c,"-33 -27 -27 -20 -18 -34 -15 -22 -7 -12 -18 -13 -29 -14","f4a74c")
	A._mark(c,"16 -13 26 -32 29 -19 35 -26 34 -14 25 -11","ef9b46")
	A._shape(c,"-8 -15 2 -24 12 -15 2 -6","59d8f1",INK,2.2)
	A._mark(c,"-5 -15 2 -21 2 -10","d8fffa")


static func _twins(c: CanvasItem, active: bool) -> void:
	G._star(c,Vector2(-10,-52),32,5,0.62,"c34dab",INK,2.6,-0.2)
	G._star(c,Vector2(-10,-52),28,5,0.61,"ffa9d7","",1,-0.2)
	G._star(c,Vector2(14,-37),29,5,0.62,"9c52ba",INK,2.6,0.14)
	G._star(c,Vector2(14,-37),25,5,0.65,"ec93dc","",1,0.14)
	A._oval(c,-12,-53,17.4,17.2,"81bf55",INK,2.4)
	A._oval(c,-12,-55,15.1,13.8,"b5ef6e")
	A._stroke(c,"-23 -59 -19 -63",W,2.6)
	H._smile(c,-9,-55,active,2.6)
	A._oval(c,13,-39,17.5,17.2,"efb54b",INK,2.6)
	A._oval(c,14,-41,15.1,14.1,"ffea7e")
	A._stroke(c,"3 -46 7 -50",W,2.6)
	H._smile(c,16,-41,active,2.7)
	A._shape(c,"-34 -46 Q -25 -32 -8 -35 Q 5 -18 23 -25 36 -35 Q 29 -11 7 -13 Q -30 -13 -34 -43","3fb485",INK,2.7)
	A._mark(c,"-30 -39 -12 -31 Q 0 -20 16 -20 Q -15 -14 -30 -39","9cec71")
	G._star(c,Vector2(-6,-23),9,5,0.58,Y,INK,1.8)
	A._dot(c,-17,-77,2.3,W)
	A._dot(c,35,-43,2.3,W)


static func _storm(c: CanvasItem, active: bool) -> void:
	G._star(c,Vector2(0,-43),40,8,0.63,"4da9e0",INK,2.8)
	G._star(c,Vector2(0,-43),36,8,0.62,"b2f6ff","")
	A._shape(c,"-27 -43 -39 -63 -29 -61 -32 -81 -13 -65 -18 -63 -8 -45","f3ae36",INK,2.7)
	A._mark(c,"-24 -52 -35 -60 -25 -58 -30 -77 -17 -66 -23 -64","fff386")
	A._shape(c,"9 -52 23 -69 22 -61 35 -81 31 -63 40 -66 27 -46",Y,INK,2.6)
	A._mark(c,"25 -54 33 -74 28 -59 36 -63 30 -54",W)
	A._shape(c,"-27 -52 Q -22 -70 -8 -64 Q -1 -74 9 -65 Q 29 -68 29 -48 Q 38 -37 28 -29 Q 18 -16 1 -22 Q -12 -12 -21 -25 Q -37 -27 -27 -44","8dd2fc",INK,2.7)
	A._mark(c,"-24 -48 Q -22 -68 -8 -61 Q -1 -72 8 -61 Q 27 -64 26 -47 Q 34 -36 22 -30 -17 -30 Q -32 -34 -24 -48","e7ffff")
	A._oval(c,2,-42,21.4,16.5,"4981bf",INK,2.4)
	A._oval(c,3,-44,19.2,14.3,"88ecfd")
	H._smile(c,4,-42,active,3.1)
	A._stroke(c,"-11 -50 -4 -47",INK,2.3)
	A._stroke(c,"11 -47 18 -51",INK,2.3)
	A._shape(c,"0 -69 -9 -56 -1 -57 -4 -46 12 -62 5 -61 8 -69",Y,INK,2.2)
	A._shape(c,"-26 -29 -2 -23 0 -29 8 -24 27 -31 20 -19 10 -20 6 -11 -1 -16 -14 -15 -24 -21","4e91ce",INK,2.4)
	G._star(c,Vector2(3,-21),8,6,0.54,"e4ffff",INK,1.5)
