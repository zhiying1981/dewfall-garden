extends RefCounted
## Ember pepper, star daisy, living stump and thorn sovereign.
## Panels use a 128 × 120 drawing space, anchored at the bottom centre.
const A := preload("res://art/creatures.gd")
const INK := "352538"
const LEAF := "284638"
const FROST := "fffbe0"
const SHEET := "res://art/special.png"
static var _atlas: Texture2D
static var _checked := false


static func _tile(c: CanvasItem, col: int, row: int, size: float) -> void:
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET, "Texture2D"):
			_atlas = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var image := Image.load_from_file(SHEET)
			if image and not image.is_empty():
				image.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(image)
	if _atlas and size < 3.2:
		var local := Rect2(-64,-112,128,120)
		if row == 2:
			local = Rect2(-20,-28,40,34) if col < 2 else Rect2(-36,-52,80,55)
		elif col < 2:
			local = Rect2(-48,-90,96,96)
		var xy := Vector2(128*col,120*row)+local.position+Vector2(64,112)
		c.draw_texture_rect_region(_atlas,local,Rect2(xy*3,local.size*3))
	else:
		_panel(c,col,row)


static func plant(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var power := clampf(action,0,1)
	var hot := kind == 4
	var sway := sin(t*3.2)
	var charge := sin(t*22.0)*0.022*power
	var size := scale_factor * (1.0 + (0.105*power + charge if hot else 0.0))
	var stretch := 1.0 + 0.015*sway + (-0.04*power if hot else 0.025*power)
	A._pose(c,pos,scale_factor)
	if not A._tile(c,0,4,scale_factor):
		A._shadow(c,false)
	A._pose(c,pos,size,0,0,sway*0.036 + (charge if hot else -power*0.1),stretch)
	if hot and power > 0.02:
		A._oval(c,0,-40,40,40,Color(1,0.55,0.12,power*0.19).to_html())
		A._oval(c,0,-40,34,34,Color(1,0.8,0.18,power*0.24).to_html())
	_tile(c,kind-4,int(power>0.3 or fposmod(t,5.2)>5.07),size)
	if hot:
		A._sparkle(c,23,-70+2*sin(t*6.5),2.4+power*2.3+sway)
		A._dot(c,-23,-63+sin(t*6.9)*2,1.9,"ffcf53")
		A._dot(c,-28,-69+sway*3,1.15,"fff3a9")
	else:
		A._sparkle(c,32,-70,3.8+sin(t*3.6)+power)
		A._sparkle(c,-31,-34,2.8+cos(t*4.1)+power)
	c.draw_set_transform(Vector2.ZERO)


static func draw_enemy(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var boss := kind == 4
	var power := clampf(action,0,1)
	var step := t*(5.8 if boss else 4.8)
	var lean := sin(step)*0.022-power*0.074
	var rise := -absf(sin(step))*2.3+power*1.7
	var push := -3.0*power
	A._pose(c,pos,scale_factor*1.28)
	if not A._tile(c,1,4,scale_factor):
		A._shadow(c,true)
	for i in 2:
		var dx := (-13.0 if i == 0 else 12.0) + cos(step+PI*i)*6.5
		var dy := -maxf(0.0,sin(step+PI*i))*5.4
		A._pose(c,pos,scale_factor,dx,dy)
		_tile(c,kind-3,2,scale_factor)
	A._pose(c,pos,scale_factor,push,rise,lean,1.0+0.008*sin(t*3.3))
	_tile(c,kind-1,int(power>0.31),scale_factor)
	if boss:
		A._sparkle(c,-22,-90,2.2+1.1*sin(3.2*t))
		A._sparkle(c,-46,-61,2.9+1.3*sin(4*t))
	var arm_y := rise + (5.0 if boss else 2.6) - 2*power
	A._pose(c,pos,scale_factor,push-6*power,arm_y,lean+0.048*cos(step)-power*0.09)
	_tile(c,kind-1,2,scale_factor)
	c.draw_set_transform(Vector2.ZERO)


static func _panel(c: CanvasItem, col: int, row: int) -> void:
	if row == 2:
		match col:
			0, 1: _boot(c,col==1)
			2: _bark_arm(c)
			3: _thorn_arm(c)
		return
	match col:
		0: _pepper(c,row==1)
		1: _daisy(c,row==1)
		2: _stump(c,row==1)
		3: _sovereign(c,row==1)


static func _pepper(c: CanvasItem, lit: bool) -> void:
	# A burning wick sprouts through a cap of green sepals.
	A._root(c)
	A._shape(c,"-12 -55 Q -20 -67 -13 -74 -10 -68 Q -3 -70 -4 -82 Q 5 -80 9 -70 12 -74 Q 20 -62 10 -55","fa6b29" if not lit else "ffb22b",INK,2.6)
	A._mark(c,"-8 -58 Q -14 -61 -11 -67 -7 -64 Q 0 -69 0 -76 Q 10 -68 6 -63 11 -66 Q 12 -59 6 -58","ffdc36" if not lit else "fff698")
	A._mark(c,"-4 -59 Q -4 -66 1 -68 5 -59","fff7b5")
	A._shape(c,"-29 -23 Q -37 -38 -24 -52 Q -15 -61 -2 -57 Q 13 -63 25 -52 Q 35 -42 30 -28 Q 30 -15 18 -12 Q 11 -7 3 -10 Q -11 -5 -18 -13 Q -26 -14 -29 -23","bc3035" if not lit else "e23628",INK,3.1)
	A._mark(c,"-27 -27 Q -33 -40 -23 -49 Q -12 -58 -4 -54 Q 15 -61 24 -49 Q 31 -40 28 -28 Q 25 -14 14 -15 Q 1 -7 -12 -14 Q -24 -14 -27 -27","f44b32" if not lit else "ff8725")
	A._mark(c,"-20 -29 Q -21 -51 -4 -55 Q 15 -58 21 -45 Q 25 -33 17 -21 Q 7 -13 -3 -15 Q -19 -17 -20 -29","ff7433" if not lit else "ffb932")
	A._mark(c,"-19 -38 Q -16 -54 -2 -53 Q 11 -55 18 -44 Q 9 -49 -2 -44 Q -12 -45 -19 -38","ffaf4e" if not lit else "fff075")
	A._shape(c,"-2 -58 Q -14 -66 -25 -58 Q -18 -51 -9 -53 Q -8 -47 -3 -48 5 -54 Q 16 -50 22 -58 Q 13 -64 4 -60","85bc33",LEAF,2.4)
	A._mark(c,"-20 -58 Q -14 -62 -5 -57 Q -13 -56 -20 -58","cfec52")
	A._stroke(c,"-24 -41 Q -23 -46 -18 -48","fff4a7",3.9)
	A._dot(c,-25,-35,1.7,"ffd897")
	A._oval(c,-11,-28,4,2.4,"ff9e70")
	A._oval(c,23,-28,3.6,2.2,"ff9e70")
	if lit:
		A._stroke(c,"-9 -36 -3 -33 -9 -31",INK,2.5)
		A._stroke(c,"21 -37 16 -34 21 -32",INK,2.5)
		A._oval(c,6,-27,4.6,4.2,"a83a35",INK,2.1)
		A._dot(c,6,-26,1.8,"ffe88c")
	else:
		A._eye(c,-5,-34,0,3.5)
		A._eye(c,17,-35,0,3.25)
		A._stroke(c,"-11 -42 -3 -39",INK,2.5)
		A._stroke(c,"15 -40 21 -43",INK,2.4)
		A._stroke(c,"1 -28 Q 6 -24 11 -29",INK,2.2)
	# Two ember buds frame the fruit.
	A._shape(c,"-32 -24 Q -43 -29 -36 -42 Q -33 -36 -29 -35 Q -23 -27 -31 -24","f66328",INK,2.2)
	A._mark(c,"-35 -34 Q -35 -29 -31 -32 Q -28 -25 -33 -26 Q -37 -27 -35 -34","ffe26c")
	A._shape(c,"30 -21 Q 26 -29 35 -35 Q 42 -21 31 -20","fc6e27",INK,2.1)
	A._dot(c,33,-25,2.4,"ffe272")


static func _daisy(c: CanvasItem, flash: bool) -> void:
	A._stroke(c,"-1 -8 Q -14 -19 -4 -41",LEAF,10)
	A._stroke(c,"-1 -8 Q -14 -19 -4 -41","5fc278",5.3)
	A._root(c,true)
	# Five bright petals with a second layer of curled lilac petals.
	A._shape(c,"-29 -37 Q -34 -47 -24 -54 Q -32 -71 -13 -68 -6 -67 Q 5 -75 14 -68 Q 30 -74 27 -55 Q 39 -41 27 -35 Q 22 -19 8 -24 Q 0 -12 -11 -23 Q -27 -18 -29 -37","9361b5",INK,2.5)
	A._shape(c,"-15 -57 Q -9 -76 0 -81 Q 9 -77 15 -58 Q 32 -61 38 -55 Q 36 -46 22 -37 Q 29 -22 24 -14 Q 11 -15 0 -26 Q -13 -15 -24 -16 Q -27 -27 -20 -37 Q -35 -45 -38 -55 Q -32 -61 -15 -57","d252ac",INK,2.9)
	A._mark(c,"-13 -55 Q -8 -72 0 -78 Q 7 -74 13 -54 Q 27 -58 35 -54 Q 31 -47 20 -40 Q 25 -28 22 -19 Q 9 -24 1 -32 Q -12 -21 -21 -19 Q -21 -32 -16 -40 Q -29 -45 -34 -54 Q -26 -57 -13 -55","fa88c9" if not flash else "ffa7d9")
	A._mark(c,"-10 -58 Q -4 -72 0 -75 5 -59 -1 -51","ffbfdf")
	A._mark(c,"-34 -53 Q -22 -57 -13 -52 -15 -44","ffc4db")
	A._mark(c,"19 -53 35 -54 19 -45","ffcae2")
	A._mark(c,"-19 -23 -14 -37 -6 -33","fda7dc")
	A._mark(c,"10 -32 19 -38 22 -21","fda7dc")
	for xy in [Vector2(0,-71),Vector2(29,-51),Vector2(-28,-51),Vector2(19,-23),Vector2(-18,-24)]:
		A._dot(c,xy.x,xy.y,2.95,"ffef91")
		A._dot(c,xy.x-0.45,xy.y-0.75,1.25,FROST)
	A._oval(c,1,-45,20,17.5,"f6a342",INK,2.5)
	A._oval(c,2,-47,17.9,14.1,"ffda6b" if not flash else "ffea8e")
	A._stroke(c,"-12 -53 Q -9 -57 -3 -58","fff8b3",2.9)
	A._oval(c,-9,-41,3.6,1.95,"ff8f75")
	A._oval(c,16,-42,3.1,1.95,"ff8f75")
	if flash:
		A._stroke(c,"-8 -46 Q -5 -51 -2 -46",INK,2.4)
		A._stroke(c,"10 -47 Q 13 -52 16 -47",INK,2.4)
		A._oval(c,5,-41.2,2.8,3.0,"984461",INK,1.6)
	else:
		A._eye(c,-4,-46,0)
		A._eye(c,12,-47,0)
		A._stroke(c,"1 -41 Q 4 -36 8 -42",INK,2.1)


static func _boot(c: CanvasItem, boss: bool) -> void:
	A._stroke(c,"0 -19 1 -9",INK,17)
	A._stroke(c,"0 -19 1 -9","497e6f",11)
	A._shape(c,"-15 -3 Q -15 -11 -8 -11 -6 -17 11 -15 12 -3 Q 2 0 -14 -2","4e3465" if boss else "824432",INK,2.7)
	A._mark(c,"-12 -5 Q -13 -9 -6 -9 -5 -14 9 -13 8 -10 0 -10 -3 -6","9956b0" if boss else "c77b44")
	A._stroke(c,"-6 -12 8 -10","f5b950" if boss else "e8ab60",2.7)
	A._dot(c,5,-7,2.3,"f5b957")


static func _bark_arm(c: CanvasItem) -> void:
	A._shape(c,"10 -43 Q 26 -52 38 -38 35 -20 19 -13 2 -22","925336",INK,2.9)
	A._mark(c,"13 -39 23 -46 35 -37 32 -24 21 -27","c67846")
	A._stroke(c,"25 -41 29 -35","f1b865",2.4)
	A._shape(c,"10 -32 -3 -34 Q -9 -40 -17 -36 -24 -37 Q -31 -35 -29 -28 Q -33 -22 -29 -20 Q -32 -14 -24 -13 -7 -14 11 -16","468874",INK,2.6)
	A._mark(c,"6 -29 -4 -31 Q -12 -38 -18 -33 Q -31 -36 -26 -29 Q -31 -25 -26 -21 Q -27 -16 -19 -17 5 -20","8ad095")
	A._stroke(c,"-26 -29 -20 -28","336b57",2.1)
	A._stroke(c,"-26 -22 -21 -21","336b57",2.1)
	A._shape(c,"-5 -35 8 -40 21 -33 18 -16 9 -11 -4 -14","a8623d",INK,2.7)
	A._mark(c,"-3 -33 8 -38 17 -32 17 -25 4 -31 -3 -28","e3a156")
	A._oval(c,6,-24,7.4,7.8,"f1b45c","673b31",2.1)
	A._oval(c,6,-24,3.7,4,"cc8743","965331",1.4)
	A._dot(c,5,-25,1.5,"fff1b7")


static func _thorn_arm(c: CanvasItem) -> void:
	A._shape(c,"7 -45 27 -48 25 -42 39 -43 31 -34 40 -29 32 -24 36 -18 22 -18 9 -15 -3 -26","692d76",INK,2.8)
	A._mark(c,"9 -42 23 -46 20 -39 34 -41 27 -34 34 -29 19 -29","ae55b6")
	A._shape(c,"4 -34 -12 -36 Q -22 -46 -25 -40 -23 -36 Q -34 -40 -33 -33 -28 -30 Q -31 -23 -24 -23 -17 -19 Q -12 -17 -9 -22 4 -20","348574",INK,2.6)
	A._mark(c,"1 -32 -13 -34 Q -24 -43 -22 -37 -19 -32 Q -31 -38 -31 -33 Q -25 -27 -22 -29 Q -28 -24 -21 -24 -15 -23 0 -26","74da99")
	A._stroke(c,"-20 -33 -16 -31","c3f6b2",1.9)
	A._shape(c,"2 -40 11 -38 22 -44 18 -35 27 -31 17 -21 17 -15 0 -18","d18438",INK,2.7)
	A._mark(c,"4 -37 12 -35 19 -40 15 -33 23 -30 13 -21 2 -23","ffd769")
	A._shape(c,"4 -30 10 -35 16 -29 10 -23","d84b88",INK,1.8)
	A._dot(c,9,-31,1.9,"ffcfda")


static func _mouth(c: CanvasItem, bite: bool, boss: bool) -> void:
	if bite:
		A._oval(c,-14,-40,11,6.6,"7d354e",INK,2.3)
		A._oval(c,-14,-37,5.5,2.5,"e86d80")
		A._shape(c,"-23 -43 -18 -46 -18 -39 -21 -39",FROST,INK,1.45)
		A._shape(c,"-11 -46 -6 -44 -9 -39 -12 -40",FROST,INK,1.45)
	else:
		A._stroke(c,"-25 -41 Q -15 -38 -5 -43",INK,2.9)
		A._shape(c,"-22 -41 -18 -40 -18 -36 -22 -36",FROST,INK,1.5)
		A._shape(c,"-12 -41 -7 -42 -8 -37 -11 -37",FROST,INK,1.5)
	if boss:
		A._shape(c,"-30 -44 -26 -41 -26 -34 -31 -39","ffefae",INK,1.7)
		A._shape(c,"-3 -36 2 -45 3 -38","ffefae",INK,1.7)


static func _stump(c: CanvasItem, bite: bool) -> void:
	# The entire torso is a hollow, split trunk with tiny leaves in its cracks.
	A._shape(c,"-29 -65 29 -68 38 -51 34 -37 42 -16 30 -18 33 -10 12 -12 4 -8 -11 -12 -28 -9 -24 -18 -36 -17 -31 -30","854730",INK,3.2)
	A._mark(c,"-25 -58 31 -60 31 -43 24 -35 29 -24 9 -26 3 -14 -13 -17 -23 -14 -19 -23 -30 -22","c4763c")
	A._stroke(c,"-16 -27 -19 -18","77402f",2.8)
	A._stroke(c,"-1 -27 0 -18","804532",2.9)
	A._shape(c,"-23 -45 -35 -44 Q -43 -43 -40 -38 Q -48 -35 -44 -29 Q -46 -21 -39 -20 -27 -20 -21 -24","458775",INK,2.7)
	A._mark(c,"-27 -41 -36 -42 -37 -37 Q -45 -36 -42 -31 -37 -28 -41 -26 -37 -23 -29 -25","85cb8a")
	A._stroke(c,"-42 -30 -36 -31",LEAF,1.7)
	A._shape(c,"-32 -60 Q -25 -74 -5 -71 Q 20 -71 25 -53 Q 30 -35 9 -30 -20 -30 Q -35 -32 -32 -55","427965",INK,2.8)
	A._mark(c,"-29 -54 Q -26 -72 -7 -69 Q 12 -68 16 -56 Q 16 -39 3 -35 -22 -33 Q -30 -38 -29 -53","8dca8a")
	A._oval(c,-22,-53,8,7.7,"f8eaae",INK,2.3)
	A._oval(c,-2,-53,10,9,"ffefaf",INK,2.6)
	A._dot(c,-24,-52.5,3.6,INK)
	A._dot(c,-5,-53,4.4,INK)
	A._dot(c,-6,-54,1.5,FROST)
	A._dot(c,-25,-53,1.25,FROST)
	A._stroke(c,"9 -47 16 -43","3e735b",2.1)
	A._stroke(c,"14 -48 11 -43","3e735b",1.55)
	_mouth(c,bite,false)
	# Bark helmet with a visible cross-section and rings.
	A._shape(c,"-34 -62 -30 -84 23 -84 29 -73 32 -61 24 -63 18 -52 9 -62 -5 -64 -13 -60 -19 -65","985335",INK,2.8)
	A._mark(c,"-31 -66 -29 -80 22 -78 26 -68 14 -71 15 -63 5 -70 -8 -66 -16 -70","d88d49")
	A._stroke(c,"-21 -73 -23 -66","704137",2.4)
	A._stroke(c,"3 -74 2 -67","704137",2.5)
	A._oval(c,-4,-81,28,9,"edaf65",INK,2.7)
	A._oval(c,-4,-81,21,5.8,"ffce7e","b56a3b",1.65)
	A._oval(c,-4,-81,11,2.8,"e4a352","ba7445",1.4)
	A._stroke(c,"-24 -87 -17 -83","804837",2)
	A._shape(c,"19 -71 Q 11 -86 19 -93 Q 29 -90 25 -77 Q 32 -87 42 -81 Q 36 -70 20 -70","6eb847",LEAF,2.6)
	A._mark(c,"20 -90 Q 25 -86 22 -77 18 -86","c3ec5c")
	A._mark(c,"28 -76 Q 31 -82 39 -81 33 -76","c1ec6b")
	A._shape(c,"16 -58 20 -68 32 -68 40 -58 35 -43 23 -41","bc7340",INK,2.5)
	A._oval(c,29,-55,8.2,9.5,"e7a862","764030",2)
	A._oval(c,29,-55,4,5,"cb8548","9d5834",1.5)


static func _sovereign(c: CanvasItem, bite: bool) -> void:
	# The briars curl around the crown, leaving the emerald face in the light.
	A._shape(c,"-32 -36 -47 -59 -38 -57 -45 -76 -30 -70 -21 -66 11 -71 28 -89 29 -78 46 -88 39 -72 51 -74 41 -58 54 -51 43 -45 52 -33 43 -30 55 -16 39 -18 42 -10 24 -15 14 -8 4 -16 -9 -8 -14 -14 -31 -11 -26 -24 -40 -24","57295f",INK,3.4)
	A._mark(c,"19 -68 26 -81 28 -73 42 -84 36 -67 46 -70 35 -55 47 -51 35 -47 45 -34 34 -35 46 -21 29 -28 18 -24 7 -33","9444a4")
	A._mark(c,"28 -63 42 -82 38 -66 46 -69 36 -60","d579cf")
	A._mark(c,"-42 -71 -32 -65 -34 -51","bb5ac4")
	A._shape(c,"-27 -33 12 -39 23 -21 11 -14 2 -20 -7 -13 -18 -19 -27 -18","a44995",INK,2.4)
	A._stroke(c,"-20 -24 -10 -19 3 -26","ffbb56",2.6)
	A._shape(c,"-36 -60 Q -36 -79 -12 -81 Q 9 -84 23 -68 34 -72 26 -52 16 -49 Q 13 -30 -8 -30 -21 -31 Q -37 -32 -36 -53","287c6f",INK,3.1)
	A._mark(c,"-33 -60 Q -32 -74 -10 -75 Q 6 -75 13 -65 Q 20 -48 3 -36 Q -23 -27 -31 -41","50c18c")
	A._mark(c,"-32 -61 Q -24 -76 -4 -71 Q -19 -59 -30 -52","92ebb0")
	A._shape(c,"-34 -64 -18 -57 Q -18 -47 -25 -47 Q -34 -47 -34 -61","ffd75c",INK,2.6)
	A._shape(c,"-13 -56 11 -66 Q 12 -48 -2 -47 Q -12 -47 -13 -54","ffdc63",INK,2.8)
	A._oval(c,-26,-54,3.2,4.5,INK)
	A._oval(c,-5,-54,3.95,5.3,INK)
	A._dot(c,-6,-55,1.6,"fffdf2")
	A._dot(c,-27,-55,1.25,"fffdf2")
	A._stroke(c,"9 -49 15 -46","295762",2)
	A._stroke(c,"14 -50 11 -45","295762",2)
	_mouth(c,bite,true)
	# A large faceted jewel is set in the three-point golden diadem.
	A._shape(c,"-37 -70 -43 -95 -25 -83 -14 -105 -1 -86 18 -100 14 -85 30 -92 18 -68 1 -72 -14 -66 -23 -70","d58136",INK,3.1)
	A._mark(c,"-35 -74 -40 -91 -23 -79 -14 -101 -2 -82 15 -96 11 -81 26 -88 16 -73 1 -78 -14 -70 -23 -74","ffce50")
	A._mark(c,"-14 -101 -14 -78 -22 -81","fff1a0")
	A._mark(c,"4 -85 14 -94 9 -82","fff0a6")
	A._stroke(c,"-33 -74 -23 -76 -14 -72 0 -78 15 -76","ffe997",2.3)
	A._shape(c,"-21 -83 -14 -94 -6 -84 -14 -73","cd3b86",INK,2.3)
	A._mark(c,"-14 -91 -14 -78 -19 -83","ff9fc0")
	A._dot(c,-15,-86,1.65,FROST)
	A._dot(c,8,-83,2.4,"d13970")
	A._dot(c,-32,-82,2.1,"cc3474")
	A._shape(c,"-33 -42 -43 -42 -51 -45 -54 -39 -49 -36 -51 -31 -45 -28 -36 -29 -30 -33","51bb88",INK,2.5)
	A._shape(c,"-49 -25 -52 -50 -57 -56 -48 -67 -38 -57 -44 -51 -44 -25","ce813c",INK,2.5)
	A._shape(c,"-54 -56 -48 -65 -41 -57 -47 -51","c63f91",INK,1.8)
	A._dot(c,-48,-58,2.1,"ffd6e7")
	A._stroke(c,"-49 -39 -43 -40","2c655b",6.5)
	A._stroke(c,"-49 -40 -43 -41","84d899",3.3)
