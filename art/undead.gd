extends RefCounted
## Beetle-cloaked orchard ghosts. The arm, boot and body panels move independently.
const A := preload("res://art/creatures.gd")
const INK := "302639"
const SKIN := "83d6a3"
const MINT := "b5e8af"
const SHADE := "499981"
const CLOAK := ["874897", "cd393e", "3f64a5"]
const LIGHT := ["cc7ace", "ff8050", "78b7df"]
const DARK := ["53325e", "812643", "283761"]
const SHEET := "res://art/undead.png"
static var _atlas: Texture2D
static var _checked := false


static func _tile(c: CanvasItem, kind: int, row: int, size: float) -> void:
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET, "Texture2D"):
			_atlas = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var img := Image.load_from_file(SHEET)
			if img and not img.is_empty():
				img.generate_mipmaps()
				_atlas = ImageTexture.create_from_image(img)
	if _atlas and size < 3.1:
		var rect := Rect2(-48, -88, 96, 96)
		if row == 2:
			rect = Rect2(-16, -22, 28, 26)
		elif row == 3:
			rect = Rect2(-32, -32, 51, 26)
		var start := (Vector2(kind, row)*96 + rect.position + Vector2(48,88))*3
		c.draw_texture_rect_region(_atlas, rect, Rect2(start, rect.size*3))
	else:
		_panel(c, kind, row)


static func draw_enemy(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var bite := clampf(action, 0.0, 1.0)
	var flying := kind == 1
	var step := t * (6.1 if kind == 2 else 8.0)
	var bob := -5.0 + sin(t*6.8)*2.7 if flying else -absf(sin(step))*1.8
	var roll := sin(step)*0.027 - bite*0.069
	var drag := -3.1*bite
	A._pose(c, pos, scale_factor)
	if not A._tile(c, 1, 4, scale_factor):
		A._shadow(c,true)
	for i in 2:
		var dx := -6.0 if i == 0 else 9.0
		var lift := sin(step + i*PI)
		var turn := 0.0
		if flying:
			dx += 8 + lift*2.0
			lift = bob-1
			turn = -0.32
		else:
			dx += cos(step + i*PI)*5.3
			lift = -maxf(0, lift)*4.6
		A._pose(c, pos, scale_factor, dx, lift, turn)
		_tile(c, kind, 2, scale_factor)
	A._pose(c, pos, scale_factor, drag, bob, roll)
	var frame := 3 if flying and sin(t*26.0)<0 else kind
	_tile(c, frame, int(bite > 0.29), scale_factor)
	A._pose(c, pos, scale_factor, drag-3*bite, bob-2*bite, roll+0.06*cos(step)+0.10*bite)
	_tile(c, kind, 3, scale_factor)
	c.draw_set_transform(Vector2.ZERO)


static func _panel(c: CanvasItem, col: int, row: int) -> void:
	var k := 1 if col == 3 else col
	if row == 2:
		A._stroke(c,"2 -16 3 -9 2 -5",INK,9.4)
		A._stroke(c,"2 -15 3 -9 2 -5",SKIN,5)
		A._shape(c,"-11 -6 Q -9 -9 -4 -8 -1 -11 6 -10 7 -2 Q -4 1 -12 -2",DARK[k],INK,2.3)
		A._stroke(c,"-8 -5 -4 -6",LIGHT[k],2.4)
		A._dot(c,3,-6,1.5,"ffc970")
		return
	if row == 3:
		# Rolled sleeve, mint-green arm, three curled fingers.
		A._shape(c,"-2 -24 Q 1 -29 9 -25 Q 16 -21 8 -15 2 -12 -6 -19",CLOAK[k],INK,2.4)
		A._shape(c,"2 -22 -6 -23 Q -12 -22 -17 -24 Q -22 -29 -25 -26 Q -27 -25 -24 -23 Q -30 -24 -29 -20 Q -29 -18 -26 -18 Q -27 -14 -24 -14 Q -22 -11 -18 -15 -14 -16 Q -6 -12 3 -16",SHADE,INK,2.2)
		A._mark(c,"-1 -21 -9 -21 -17 -23 Q -23 -28 -24 -25 -22 -21 Q -29 -23 -27 -19 Q -21 -20 -17 -17 Q -6 -16 -1 -18",SKIN)
		A._stroke(c,"-24 -20 -21 -20","b9efb2",1.7)
		A._shape(c,"0 -24 5 -24 6 -16 1 -14","ffbd5c",INK,1.8)
		A._dot(c,3,-20,1.15,"fff7b2")
		return
	if k == 1:
		_wings(c, col == 3)
	# A tasselled coat and the outstretched rear hand.
	A._shape(c,"-7 -34 Q 8 -43 24 -31 Q 26 -20 34 -13 23 -14 20 -8 11 -11 2 -8 -3 -12 -17 -10 Q -17 -27 -7 -33",CLOAK[k],INK,2.8)
	A._mark(c,"1 -29 20 -32 30 -15 16 -18 8 -13 -2 -16",DARK[k])
	A._shape(c,"-13 -31 -2 -29 0 -14 -8 -12 -16 -16","f8bd64",INK,2)
	A._shape(c,"-18 -29 -27 -32 Q -33 -38 -35 -34 -34 -31 Q -42 -35 -41 -29 -38 -27 Q -39 -23 -35 -24 Q -32 -20 -29 -24 -18 -21",SHADE,INK,2.3)
	A._mark(c,"-19 -26 -28 -30 -33 -34 -32 -29 Q -40 -33 -39 -29 Q -34 -29 -30 -26 -22 -24",SKIN)
	if k == 2:
		A._shape(c,"8 -30 24 -41 34 -39 40 -26 34 -21 22 -18 12 -22","466ca9",INK)
		A._mark(c,"16 -30 25 -39 32 -37 36 -31 25 -34","91c6e6")
		A._stroke(c,"28 -23 36 -26","90c1df",2.4)
		A._dot(c,31,-30,2.3,"ffd481")
	elif k == 1:
		A._shape(c,"9 -34 Q 26 -40 38 -28 Q 34 -16 22 -15 14 -17","ff7142",INK,2.5)
		A._mark(c,"20 -33 25 -33 32 -21 27 -18","ffc350")
		A._dot(c,30,-28,2.4,INK)
	else:
		A._shape(c,"8 -35 Q 27 -42 30 -28 35 -17 Q 18 -12 10 -22","a168b7",INK,2.3)
		A._dot(c,26,-25,3.2,"673e83")
	_face(c, row == 1, k)
	match k:
		0: _mushroom(c)
		1: _ember(c)
		2: _knight(c)


static func _face(c: CanvasItem, bite: bool, k: int) -> void:
	A._shape(c,"-29 -45 Q -30 -63 -8 -63 Q 17 -66 20 -45 26 -45 Q 30 -36 17 -35 Q 13 -26 2 -26 -17 -26 Q -29 -26 -29 -37",SHADE,INK,2.8)
	A._mark(c,"-27 -44 Q -26 -61 -6 -60 Q 12 -60 15 -46 Q 17 -32 4 -30 -12 -28 Q -27 -27 -27 -38",SKIN)
	A._mark(c,"-27 -43 Q -24 -54 -7 -53 6 -50 Q -16 -49 -27 -39",MINT)
	A._oval(c,-19,-42,7.6,8.1,"418279")
	A._oval(c,-2,-42,9.1,9.7,"418279")
	A._oval(c,-20,-42,6.4,6.2,"ffebaa",INK,1.7)
	A._oval(c,-3,-42,7.7,7.3,"fff2bf",INK,1.9)
	A._dot(c,-22.2,-41.6,2.6,INK)
	A._dot(c,-23,-42.5,0.9,"ffffff")
	A._dot(c,-5.2,-41.8,3.6,INK)
	A._dot(c,-6,-43.1,1.25,"fffdf2")
	A._stroke(c,"8 -40 14 -37","346f64",1.6)
	A._stroke(c,"12 -41 10 -37","346f64",1.5)
	if k == 2:
		A._stroke(c,"-9 -46 3 -50",INK,2.5)
	if bite:
		A._oval(c,-15,-30,8.4,5.4,"6d3144",INK,1.7)
		A._oval(c,-14,-27.7,3.8,1.55,"ff8b8b")
		A._shape(c,"-20 -34 -16 -35 -16 -31 -19 -30","fff4c6",INK,1.1)
		A._shape(c,"-11 -35 -8 -33 -10 -30 -13 -31","fff4c6",INK,1.1)
	else:
		A._stroke(c,"-22 -32 Q -17 -30 -8 -33",INK,2.4)
		A._shape(c,"-20 -32 -16 -32 -16 -28 -20 -28","fff5d0",INK,1.4)
		A._shape(c,"-11 -32 -8 -33 -8 -30 -11 -29","fff5d0",INK,1.3)


static func _mushroom(c: CanvasItem) -> void:
	A._stroke(c,"5 -59 Q 13 -70 23 -74",INK,3.0)
	A._oval(c,24,-74,4.4,4.4,"ffa45b",INK,2.1)
	A._dot(c,23,-75,1.5,"ffefad")
	A._shape(c,"-34 -52 Q -32 -72 -10 -74 Q 14 -80 23 -61 Q 36 -44 15 -40 10 -49 Q -2 -55 -15 -51 Q -28 -46 -34 -51","824997",INK,2.9)
	A._mark(c,"-31 -55 Q -26 -71 -10 -72 Q 11 -77 21 -60 22 -55 Q 6 -62 -9 -58 Q -21 -53 -31 -55","b96ac7")
	A._stroke(c,"-19 -65 Q -13 -69 -6 -69","ffe0e7",3.5)
	A._oval(c,-24,-57,4.5,3.6,"ffdaa1")
	A._oval(c,-3,-61,5.3,4.3,"ffedb1")
	A._oval(c,12,-66,4.2,3.5,"ffdea4")
	A._oval(c,19,-52,4,4.2,"ffdb99")
	A._stroke(c,"-27 -52 Q -1 -61 10 -54","7e438b",2)


static func _wings(c: CanvasItem, down: bool) -> void:
	if down:
		A._shape(c,"9 -41 Q 28 -74 38 -61 Q 47 -49 12 -36","c7fbf9ec",INK,2.5)
		A._shape(c,"12 -36 Q 37 -51 41 -40 Q 46 -28 14 -31","a3e3f3f0",INK,2.5)
		A._stroke(c,"24 -39 36 -40","fffdeb",2.2)
	else:
		A._shape(c,"9 -41 Q 7 -78 20 -75 Q 32 -73 15 -39","c9faf7ed",INK,2.6)
		A._shape(c,"13 -40 Q 29 -72 38 -61 Q 48 -48 16 -34","b0eef5f0",INK,2.6)
		A._stroke(c,"26 -48 35 -57","fffdeb",2.2)


static func _ember(c: CanvasItem) -> void:
	A._stroke(c,"-12 -60 Q -19 -67 -29 -68",INK,3.1)
	A._oval(c,-30,-68,4.2,4,"ffbe50",INK,2.3)
	A._shape(c,"-33 -49 Q -27 -68 -6 -68 Q 8 -70 16 -61 27 -63 21 -55 28 -54 20 -48 17 -39 9 -40 6 -50 Q -6 -54 -15 -51 -25 -48","d83d3b",INK,2.7)
	A._mark(c,"-29 -52 Q -21 -68 -4 -66 Q 9 -67 14 -58 23 -61 17 -54 Q 5 -61 -10 -56","ff7951")
	A._stroke(c,"-18 -59 Q -12 -64 -4 -63","ffc68a",3.1)
	A._shape(c,"-2 -66 5 -65 11 -53 5 -52","ffd062",INK,1.8)
	A._oval(c,13,-48,6,6.1,"ffb952",INK,2.2)
	A._dot(c,13,-48,2.8,"913144")
	A._dot(c,12,-49,1.2,"fff8bb")


static func _knight(c: CanvasItem) -> void:
	A._shape(c,"-35 -49 Q -32 -70 -12 -72 Q 14 -77 25 -60 33 -55 27 -50 31 -37 17 -33 11 -49 Q -2 -53 -13 -50 -22 -53","4566a4",INK,3)
	A._mark(c,"-31 -54 Q -29 -70 -9 -70 Q 15 -74 23 -58 28 -55 16 -54 Q -5 -59 -31 -54","6da6db")
	A._shape(c,"-36 -54 -20 -58 10 -56 12 -50 -16 -49 -35 -50","8ec4e4",INK,2.2)
	A._shape(c,"-22 -54 Q -40 -61 -39 -81 Q -32 -70 -20 -70 -21 -78 Q -8 -71 -10 -61 Q -11 -56 -19 -54","e6a75d",INK,2.6)
	A._mark(c,"-34 -71 Q -24 -65 -13 -68 Q -10 -58 -20 -58 Q -30 -60 -34 -71","ffea9e")
	A._stroke(c,"-29 -67 -21 -64","fff8da",2.4)
	A._shape(c,"8 -57 16 -68 23 -63 20 -53 26 -43 14 -36","5488c2",INK,2.4)
	A._stroke(c,"12 -56 16 -62","a8e4fb",2.4)
	A._oval(c,17,-48,4.6,4.6,"f8ba59",INK,1.8)
	A._dot(c,16,-49,1.8,"fff3b0")
