extends RefCounted
## Draw in local coordinates, with (0, 0) at the root or the beetle's feet.
## Curves are tessellated once. All animation uses transforms and a few moving joints.

const INK := "392837"
const LEAF := "274638"
const INDIGO := "243751"
const SNOW := "fffdf0"
static var _curves: Dictionary = {}
static var _ellipses: Dictionary = {}
const SHEET := "res://art/creatures.png"
const TILE := Vector2(224, 192)
static var _sheet: Texture2D
static var _checked := false


# Atlas rows 0-1 contain plants, rows 2-3 insects. Odd rows show closed eyes.
# The final column of each insect row holds the alternate wing position.
# Row 4 has the two ground shadows and the two styles of segmented leg.
static func _tile(c: CanvasItem, column: int, row: int, size: float) -> bool:
	if size > 2.0:
		return false
	if not _checked:
		_checked = true
		if ResourceLoader.exists(SHEET, "Texture2D"):
			_sheet = load(SHEET)
		elif FileAccess.file_exists(SHEET):
			var image := Image.load_from_file(SHEET)
			if image and not image.is_empty():
				image.generate_mipmaps()
				_sheet = ImageTexture.create_from_image(image)
	if not _sheet:
		return false
	var region := Rect2(Vector2(column, row) * TILE, TILE)
	if row == 4:
		var dst := Rect2(-40, -8, 80, 16) if column < 2 else Rect2(-12, -22, 24, 26)
		c.draw_texture_rect_region(_sheet, dst, Rect2(region.position + (dst.position + Vector2(56, 88)) * 2, dst.size * 2))
	else:
		c.draw_texture_rect_region(_sheet, Rect2(-56, -88, 112, 96), region)
	return true


static func _sprite(c: CanvasItem, column: int, insect: bool, t: float, size: float) -> bool:
	var row := (2 if insect else 0) + int(fposmod(t, 4.6) > 4.44)
	return _tile(c, column, row, size)


static func _shadow(c: CanvasItem, insect: bool) -> void:
	_oval(c, 0, -1, 34, 6, "32283c35" if insect else "26383332")
	_oval(c, 0, -2, 26 if insect else 24, 4, "20162741" if insect else "17242a39")


static func _leg(c: CanvasItem, wide: bool) -> void:
	_stroke(c, "0 -17 2 -10 -2 -4", INK, 6.0)
	_oval(c, -2, -4, 7.6 if wide else 6.0, 3.8, "586285" if wide else "715078", INK, 2.3)


static func _path(s: String) -> PackedVector2Array:
	if _curves.has(s):
		return _curves[s]
	var args := s.split(" ", false)
	var p := PackedVector2Array()
	var i := 0
	while i < args.size():
		if args[i] == "Q":
			var a := p[p.size()-1]
			var q := Vector2(float(args[i+1]), float(args[i+2]))
			var b := Vector2(float(args[i+3]), float(args[i+4]))
			for k in range(1, 10):
				var t := k / 9.0
				p.append(a.lerp(q, t).lerp(q.lerp(b, t), t))
			i += 5
		else:
			p.append(Vector2(float(args[i]), float(args[i+1])))
			i += 2
	_curves[s] = p
	return p


static func _paint(c: CanvasItem, points: PackedVector2Array, fill: String, border: String, width: float) -> void:
	c.draw_colored_polygon(points, Color(fill))
	if border != "":
		points.append(points[0])
		c.draw_polyline(points, Color(border), width, true)
		points.resize(points.size()-1)


static func _shape(c: CanvasItem, path: String, fill: String, border: String = INK, width: float = 2.7) -> void:
	_paint(c, _path(path), fill, border, width)


static func _mark(c: CanvasItem, path: String, fill: String) -> void:
	c.draw_colored_polygon(_path(path), Color(fill))


static func _stroke(c: CanvasItem, path: String, color: String = INK, width: float = 2.0) -> void:
	var p := _path(path)
	var col := Color(color)
	c.draw_polyline(p, col, width, true)
	c.draw_circle(p[0], width * 0.5, col, true, -1, true)
	c.draw_circle(p[p.size()-1], width * 0.5, col, true, -1, true)


static func _oval(c: CanvasItem, x: float, y: float, w: float, h: float, color: String, border: String = "", line: float = 2.6) -> void:
	var key := Vector4(x, y, w, h)
	if not _ellipses.has(key):
		var points := PackedVector2Array()
		var n := 16 if w < 10 else 32
		for i in n:
			var a := i * TAU / n
			points.append(Vector2(x + cos(a) * w, y + sin(a) * h))
		_ellipses[key] = points
	_paint(c, _ellipses[key], color, border, line)


static func _dot(c: CanvasItem, x: float, y: float, r: float, color: String) -> void:
	c.draw_circle(Vector2(x, y), r, Color(color), true, -1.0, true)


static func _eye(c: CanvasItem, x: float, y: float, t: float, radius: float = 3.1) -> void:
	if fposmod(t, 4.6) > 4.44:
		_oval(c, x, y, radius+0.6, 1.15, INK)
	else:
		_oval(c, x, y, radius, radius*1.36, "302233")
		_dot(c, x-0.65, y-1.35, radius*0.39, SNOW)


static func _sparkle(c: CanvasItem, x: float, y: float, r: float) -> void:
	c.draw_line(Vector2(x-r*0.7, y), Vector2(x+r*0.7, y), Color("fff7cc"), 1.6, true)
	c.draw_line(Vector2(x, y-r), Vector2(x, y+r), Color(SNOW), 1.8, true)
	_dot(c, x, y, r*0.39, SNOW)


static func _pose(c: CanvasItem, base: Vector2, size: float, x: float = 0, y: float = 0, tilt: float = 0, stretch: float = 1) -> void:
	c.draw_set_transform(base + Vector2(x, y)*size, tilt, Vector2(size/stretch, size*stretch))


static func _root(c: CanvasItem, cool: bool = false) -> void:
	var light := "9de6ae" if cool else "bade56"
	var mid := "3bbd94" if cool else "68b946"
	var dark := "1f8376" if cool else "3c913b"
	_shape(c, "-3 -5 Q -24 -1 -33 -21 Q -14 -27 -3 -12", mid, LEAF)
	_mark(c, "-29 -20 Q -14 -23 -6 -13 Q -17 -17 -27 -16", light)
	_stroke(c, "-23 -16 Q -12 -12 -6 -7", dark, 2.0)
	_shape(c, "0 -6 Q 16 -25 31 -18 Q 28 -4 8 -3", mid, LEAF)
	_mark(c, "7 -8 Q 19 -19 29 -17 Q 29 -15 25 -12", light)
	_shape(c, "3 -5 Q -4 -20 -25 -5 Q -20 0 -10 0 Q -3 0 3 -4", mid, LEAF, 2.4)
	_mark(c, "-21 -5 Q -10 -13 -3 -8 Q -14 -8 -18 -4", light)
	_shape(c, "-1 -5 Q 9 -18 24 -4 Q 13 4 0 -3", mid, LEAF, 2.4)
	_mark(c, "3 -6 Q 11 -13 20 -5 Q 13 -8 4 -4", light)


static func plant(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var pulse := clampf(action, 0.0, 1.0)
	var sway := sin(t*2.5)
	_pose(c, pos, scale_factor)
	if not _tile(c, 0, 4, scale_factor):
		_shadow(c, false)
	match kind:
		0:
			_pose(c, pos, scale_factor, 0, 0, 0.033*sway, 1.0 + sway*0.012 + pulse*0.044)
			if not _sprite(c, kind, false, t, scale_factor):
				_bell(c, t)
			_sparkle(c, 32, -62, 3.8 + 1.6*sin(t*4.1))
		1:
			_pose(c, pos, scale_factor, 0, 0, 0.025*sway - 0.12*pulse, 1.0 + 0.018*sway - 0.05*pulse)
			if not _sprite(c, kind, false, t, scale_factor):
				_berry(c, t)
		2:
			_pose(c, pos, scale_factor, 0, 0, -pulse*0.055, 1.0 + 0.012*sway - 0.055*pulse)
			if not _sprite(c, kind, false, t, scale_factor):
				_chestnut(c, t)
		3:
			_pose(c, pos, scale_factor, 0, 0, -0.026*sway - pulse*0.078, 1.0 + sway*0.022 + pulse*0.03)
			if not _sprite(c, kind, false, t, scale_factor):
				_frost(c, t)
			_sparkle(c, -32, -67, 3.9 + sin(t*4.7))
			_sparkle(c, 35, -30, 3.4 + sin(t*3.4))
	c.draw_set_transform(Vector2.ZERO)


static func _bell(c: CanvasItem, t: float) -> void:
	# A bent stem supports the flower like a little reading lamp.
	_stroke(c, "-3 -8 Q -34 -33 -19 -63 Q -13 -74 5 -66", LEAF, 9.7)
	_stroke(c, "-3 -8 Q -34 -33 -19 -63 Q -13 -74 5 -66", "79bc42", 4.8)
	_stroke(c, "-23 -50 Q -21 -65 -13 -67", "cfe95c", 1.9)
	_shape(c, "-20 -32 Q -35 -33 -37 -51 Q -21 -50 -20 -36", "75bf47", LEAF, 2.4)
	_mark(c, "-35 -49 Q -24 -47 -23 -39 Q -29 -44 -33 -43", "d2ed68")
	_root(c)
	_shape(c, "-2 -64 Q -20 -75 -16 -78 Q 0 -82 5 -69 Q 8 -79 22 -78 Q 18 -66 8 -64", "78c43e", LEAF, 2.5)
	_mark(c, "0 -72 Q -7 -79 -14 -77 Q -6 -76 1 -69", "e4f66b")
	_mark(c, "9 -70 Q 12 -77 20 -77 Q 13 -72 9 -70", "cdf777")
	# Bell's amber interior and the pendant drop.
	_oval(c, 7, -32, 24, 8, "c45826", INK, 2.7)
	_shape(c, "8 -35 Q 11 -30 16 -24 Q 21 -15 12 -11 Q 1 -8 -1 -18 Q -2 -23 5 -30", "39c2dc", "333346", 2.4)
	_mark(c, "9 -31 Q 21 -18 12 -15 Q 5 -12 2 -18 Q 1 -22 8 -30", "79f6f4")
	_mark(c, "6 -15 Q 13 -15 15 -21 Q 18 -14 9 -13", "d6ffee")
	_dot(c, 5.4, -21, 2.45, SNOW)
	_shape(c, "-20 -36 Q -14 -39 -14 -49 Q -12 -67 4 -68 Q 23 -69 26 -48 Q 26 -41 34 -35 Q 38 -27 28 -28 Q 22 -27 17 -31 Q 7 -23 -3 -31 Q -11 -26 -19 -30 Q -23 -33 -20 -36", "ffbe25", INK, 3.0)
	_mark(c, "-17 -34 Q -13 -38 -12 -51 Q -7 -65 5 -66 Q 20 -64 21 -48 Q 21 -39 28 -35 Q 22 -32 17 -36 Q 8 -29 -3 -36 Q -11 -31 -17 -34", "ffe554")
	_mark(c, "-10 -47 Q -4 -66 10 -64 Q -4 -58 -4 -49", "ffef86")
	_stroke(c, "-8 -54 Q -5 -60 1 -61", "fff8bc", 3.6)
	_dot(c, -10, -49, 1.6, SNOW)
	_oval(c, -5, -40, 3.7, 2.35, "ff8850")
	_oval(c, 23, -40, 3.4, 2.2, "ff8850")
	_eye(c, 0, -45, t)
	_eye(c, 18, -46, t, 2.9)
	_stroke(c, "6 -41 Q 9 -36 13 -42", INK, 2.1)
	_dot(c, 27, -69, 1.3, "fff8c9")


static func _berry(c: CanvasItem, t: float) -> void:
	# The sling and its small berry are separate from the broad fruit face.
	_stroke(c, "-6 -9 Q 4 -19 -8 -37", LEAF, 12)
	_stroke(c, "-6 -9 Q 4 -19 -8 -37", "78bb46", 6.5)
	_root(c)
	_shape(c, "-10 -56 Q -34 -51 -35 -67 Q -26 -71 -16 -67 Q -24 -75 -20 -80 Q -7 -80 -3 -68 Q 7 -78 16 -72 Q 11 -59 1 -57", "73be43", LEAF)
	_mark(c, "-19 -78 Q -10 -77 -7 -65 Q -17 -72 -19 -78", "d9ee64")
	_mark(c, "-1 -65 Q 9 -74 14 -71 Q 6 -68 0 -63", "b9e556")
	_shape(c, "-22 -29 Q -39 -33 -30 -53 Q -27 -63 -15 -65 Q -3 -67 1 -64 Q 16 -63 18 -52 Q 24 -36 6 -25 Q -3 -16 -10 -20 Q -16 -22 -22 -29", "c83849", INK, 3)
	_mark(c, "-24 -33 Q -35 -42 -26 -55 Q -19 -66 -5 -62 Q 14 -65 16 -50 Q 20 -35 3 -26 Q -6 -18 -14 -26", "fb5652")
	_mark(c, "-28 -44 Q -26 -62 -11 -62 Q 6 -65 14 -54 Q 2 -56 -10 -51 Q -23 -48 -28 -44", "ff8060")
	_stroke(c, "-23 -52 Q -20 -58 -13 -58", "ffe6b5", 4)
	_dot(c, -25, -47, 1.5, "ffe7cd")
	_stroke(c, "-21 -40 -20 -38", "ffd981", 1.9)
	_stroke(c, "-12 -31 -11 -29", "ffcd7e", 2)
	_stroke(c, "-6 -56 -5 -54", "fff19b", 2)
	_stroke(c, "6 -55 6 -53", "fbdb82", 2)
	_eye(c, -10, -44, t, 3.45)
	_eye(c, 8, -45, t, 3.2)
	_stroke(c, "-14 -51 -8 -49", INK, 2.2)
	_stroke(c, "5 -50 10 -53", INK, 2.1)
	_oval(c, -16, -39, 3.3, 1.9, "ff9580")
	_oval(c, 13, -40, 2.6, 1.75, "ff9580")
	_stroke(c, "-4 -39 Q 0 -35 4 -40", INK, 2.1)
	_shape(c, "-15 -18 Q -27 -12 -35 -27 Q -23 -35 -14 -24", "80ca44", LEAF, 2.3)
	_oval(c, -25, -26, 7.2, 7.2, "ed454c", INK, 2.2)
	_dot(c, -27.2, -28.2, 2.1, "ffd9ad")
	# A Y-shaped green stalk bends into a natural catapult.
	_stroke(c, "8 -11 Q 22 -15 23 -27 17 -43", LEAF, 8.5)
	_stroke(c, "23 -26 Q 33 -32 36 -45", LEAF, 8.5)
	_stroke(c, "8 -11 Q 22 -15 23 -27 17 -43", "86be3d", 4.3)
	_stroke(c, "23 -26 Q 33 -32 36 -45", "acd645", 4.2)
	_stroke(c, "17 -42 23 -38 36 -44", "6d3a28", 3.5)
	_oval(c, 26, -39, 8.2, 7.8, "d93246", INK, 2.5)
	_dot(c, 26, -41, 5.6, "ff664f")
	_dot(c, 23.4, -42, 2.1, "fff3c6")
	_shape(c, "26 -46 Q 20 -52 23 -55 Q 31 -54 28 -46", "bfdd56", LEAF, 1.8)


static func _chestnut(c: CanvasItem, t: float) -> void:
	# An upturned husk, a thick chestnut shell and two little boots.
	_oval(c, -15, -5, 10, 6, "6d3e32", INK, 2.5)
	_oval(c, 17, -5, 10, 6, "6d3e32", INK, 2.5)
	_shape(c, "-27 -11 Q -37 -17 -38 -31 -32 -29 -39 -44 -28 -41 -31 -56 -21 -53 -19 -67 -8 -61 -3 -73 7 -62 18 -67 20 -55 31 -56 30 -44 38 -43 34 -32 39 -28 Q 35 -14 25 -11", "864234", INK, 2.9)
	_mark(c, "-31 -40 -29 -54 -19 -50 -18 -64 -8 -57 -3 -70 6 -57 16 -64 18 -51 29 -54 28 -42 19 -36 -21 -32", "c87939")
	_mark(c, "-16 -54 -18 -62 -12 -58", "ffd782")
	_mark(c, "-5 -61 -3 -69 2 -63", "ffd782")
	_mark(c, "13 -58 16 -63 17 -54", "ffd782")
	_shape(c, "-8 -58 Q -21 -65 -32 -62 Q -36 -76 -22 -77 Q -10 -76 -8 -63 Q -4 -77 12 -78 Q 9 -65 -8 -58", "82be40", LEAF, 2.6)
	_mark(c, "-31 -68 Q -30 -80 -17 -72 Q -25 -73 -31 -68", "cfef77")
	_stroke(c, "-27 -71 Q -17 -68 -10 -61", "49893e", 1.8)
	_shape(c, "-27 -33 Q -24 -53 -6 -56 Q -2 -58 2 -62 Q 8 -56 17 -53 Q 33 -46 33 -26 Q 35 -5 5 -5 Q -30 -3 -27 -30", "af6033", INK, 2.6)
	_mark(c, "-25 -33 Q -22 -55 -4 -54 2 -59 9 -54 Q 23 -49 29 -37 Q 13 -42 4 -43 Q -13 -42 -25 -33", "ed9950")
	_shape(c, "-18 -31 Q -14 -46 5 -47 Q 21 -48 28 -34 Q 40 -8 6 -8 Q -22 -7 -18 -31", "df954e", "633e34", 2.0)
	_mark(c, "-15 -30 Q -10 -47 7 -45 Q 25 -44 28 -30 Q 31 -14 8 -13 Q -17 -14 -15 -30", "f6c477")
	_stroke(c, "-14 -48 Q -9 -52 -3 -52", "ffe397", 2.8)
	_stroke(c, "-10 -38 -1 -34", INK, 3.3)
	_stroke(c, "15 -34 23 -39", INK, 3.3)
	_eye(c, -3, -30, t, 3.1)
	_eye(c, 18, -30, t, 2.9)
	_stroke(c, "4 -21 Q 7 -24 11 -21", INK, 2.0)
	_stroke(c, "-11 -24 -8 -25", "cd7949", 1.7)
	_stroke(c, "-10 -21 -7 -22", "cd7949", 1.7)
	# Layered husk guards protect both flanks.
	_shape(c, "-28 -9 Q -39 -13 -37 -31 -28 -26 -24 -36 -16 -27 Q -12 -14 -25 -9", "995332", INK, 2.6)
	_mark(c, "-34 -26 -27 -22 -24 -32 -18 -25 Q -19 -18 -31 -18", "cb7538")
	_dot(c, -24, -22, 2.3, "ffce73")
	_shape(c, "27 -12 Q 24 -21 35 -29 Q 42 -19 35 -12", "b36636", INK, 2.3)
	_dot(c, 33, -20, 2.1, "f7b660")


static func _frost(c: CanvasItem, t: float) -> void:
	_stroke(c, "-2 -8 Q -13 -19 1 -40", INDIGO, 11)
	_stroke(c, "-2 -8 Q -13 -19 1 -40", "3dbeb1", 6)
	_root(c, true)
	# A crown of translucent ice shards surrounds the little bloom.
	_shape(c, "-19 -29 -36 -38 -39 -56 -23 -51 -26 -72 -9 -65 0 -81 11 -65 25 -72 23 -53 37 -57 35 -40 22 -29", "388cc3", INDIGO, 2.8)
	_mark(c, "-31 -44 -37 -54 -24 -49 -18 -39", "76e8f5")
	_mark(c, "-18 -51 -24 -70 -9 -62 -5 -48", "81eef2")
	_mark(c, "-24 -70 -13 -57 -11 -64", "defff7")
	_mark(c, "-7 -61 0 -79 9 -64 3 -49", "73efff")
	_mark(c, "0 -79 1 -63 -7 -60", "e9ffff")
	_mark(c, "11 -62 23 -69 20 -52 12 -45", "99fbf6")
	_mark(c, "11 -63 22 -69 13 -57", "f1ffff")
	_mark(c, "21 -47 35 -55 30 -42 18 -38", "55def4")
	_mark(c, "31 -52 35 -55 32 -47", "ecffff")
	_shape(c, "-28 -43 Q -24 -55 -13 -55 Q -3 -66 9 -56 Q 25 -57 28 -43 Q 34 -21 6 -22 Q -26 -16 -28 -42", "35bdcf", INDIGO, 2.7)
	_mark(c, "-23 -44 Q -21 -53 -11 -53 Q -4 -63 8 -53 Q 26 -56 26 -39 Q 22 -26 3 -27 Q -26 -25 -23 -44", "8ef5e8")
	_mark(c, "-19 -42 Q -21 -52 -10 -51 Q -1 -60 8 -51 Q 19 -54 23 -45 Q 12 -49 6 -44 Q -4 -49 -19 -42", "d2fff8")
	_eye(c, -5, -40, t)
	_eye(c, 14, -41, t, 2.9)
	_stroke(c, "2 -36 Q 5 -32 8 -36", INDIGO, 1.9)
	_oval(c, -11, -36, 3.4, 1.8, "91b9e5")
	_oval(c, 19.5, -37, 3.1, 1.7, "91b9e5")
	_shape(c, "-3 -21 Q -20 -15 -31 -34 Q -14 -32 -6 -26 1 -32 7 -26 Q 18 -33 31 -34 Q 24 -17 8 -21 1 -14", "3ca8ce", INDIGO, 2.4)
	_mark(c, "-26 -31 Q -15 -30 -5 -24 Q -17 -22 -26 -31", "9ff9ef")
	_mark(c, "8 -24 Q 18 -30 27 -32 Q 22 -24 8 -24", "9ff9ef")
	_shape(c, "-5 -25 1 -32 7 -25 1 -17", "d5fffc", INDIGO, 1.8)
	_mark(c, "2 -29 6 -25 1 -19", "56d1f3")


static func bug(c: CanvasItem, kind: int, pos: Vector2, scale_factor: float, t: float, action: float = 0.0) -> void:
	var bite := clampf(action, 0.0, 1.0)
	var stride := t * (6.4 if kind == 2 else 9.0)
	_pose(c, pos, scale_factor)
	if not _tile(c, 1, 4, scale_factor):
		_shadow(c, true)
	if kind == 1:
		_pose(c, pos, scale_factor, -4.0*bite, sin(t*5.6)*2.6+4*bite, -bite*0.055)
		if not _sprite(c, 1 if sin(t*29) > 0 else 3, true, t, scale_factor):
			_wasp(c, t)
	else:
		var wide := kind == 2
		var foot := 23 if wide else 18
		for i in range(3):
			var x := (i-1)*foot
			var dx := cos(stride+PI*i)
			var dy := maxf(sin(stride+PI*i), 0.0)
			_pose(c, pos, scale_factor, x+3.6*dx, -dy*4)
			if not _tile(c, 3 if wide else 2, 4, scale_factor):
				_leg(c, wide)
		_pose(c, pos, scale_factor, -3.5*bite, -absf(sin(stride))*1.7 + bite*2.5, 0.019*cos(stride) - 0.065*bite)
		if not _sprite(c, kind, true, t, scale_factor):
			if wide:
				_rhino(c, t)
			else:
				_plum(c, t)
	c.draw_set_transform(Vector2.ZERO)


static func _plum(c: CanvasItem, t: float) -> void:
	_stroke(c, "-24 -37 Q -24 -52 -37 -54", INK, 2.8)
	_oval(c, -36, -54, 3.9, 4.2, "ffb15a", INK, 2.1)
	_oval(c, 5, -25, 28, 18, "653759", INK, 2.9)
	_oval(c, 10, -33, 27, 24, "6d3b82", INK, 3.0)
	_mark(c, "-14 -35 Q -10 -57 12 -55 Q 32 -54 34 -35 Q 32 -19 10 -20 Q -9 -19 -14 -35", "a862c1")
	_mark(c, "-8 -45 Q 11 -65 29 -44 Q 12 -51 -8 -38", "d68cd4")
	_oval(c, 25, -31, 5.6, 6, "6f3b89")
	_dot(c, 19, -45, 3, "743e8a")
	_dot(c, 31, -39, 2.1, "6f3b89")
	_stroke(c, "0 -48 Q 6 -53 13 -51", "ffd2ee", 3.8)
	_stroke(c, "1 -49 Q 18 -38 15 -19", "5a3465", 2.3)
	_shape(c, "0 -18 Q 20 -16 36 -30 Q 42 -21 26 -14 Q 14 -7 2 -12", "ce86bc", INK, 2.4)
	_stroke(c, "21 -17 29 -21", "ffc3c9", 2.25)
	# The mask is dark enough to keep the large eyes clear against the shell.
	_shape(c, "-35 -28 Q -31 -46 -14 -45 Q 6 -45 6 -26 Q 8 -7 -16 -8 Q -40 -7 -35 -27", "583854", INK, 2.8)
	_mark(c, "-33 -27 Q -29 -45 -14 -43 Q 0 -44 3 -29 Q -2 -16 -18 -15 Q -32 -15 -33 -26", "805482")
	_stroke(c, "-13 -42 Q -12 -52 -20 -59", INK, 3)
	_oval(c, -20, -59, 4.5, 4.75, "ffae50", INK, 2.3)
	_dot(c, -21, -60, 1.7, "ffebb4")
	_oval(c, -26, -27, 5, 6.5, "ffeb9a", INK, 1.8)
	_oval(c, -11, -27, 6.4, 7.6, "fff1af", INK, 1.9)
	_eye(c, -27.5, -27.2, t, 2.75)
	_eye(c, -13.1, -27.4, t, 3.3)
	_stroke(c, "-30 -35 -24 -32", INK, 2.7)
	_stroke(c, "-16 -32 -7 -36", INK, 2.7)
	_shape(c, "-25 -17 -19 -17 -22 -11", SNOW, INK, 1.5)
	_stroke(c, "-26 -17 Q -20 -15 -15 -19", INK, 1.9)
	_oval(c, -2, -20, 3.2, 1.8, "cb7b99")


static func _wasp(c: CanvasItem, t: float) -> void:
	_stroke(c, "-10 -23 Q -13 -15 -6 -12", INK, 3.5)
	_stroke(c, "3 -24 Q 0 -12 11 -10", INK, 3.6)
	_stroke(c, "11 -21 Q 13 -11 23 -13", INK, 3.5)
	# The paired wings alternate their position during each wing beat.
	if sin(t*29) > 0:
		_shape(c, "-6 -38 Q -7 -70 6 -67 Q 20 -64 2 -39", "d4fff7e7", INDIGO, 2.5)
		_shape(c, "1 -41 Q 21 -74 32 -62 Q 41 -47 6 -38", "c7f6ffed", INDIGO, 2.5)
		_stroke(c, "9 -45 26 -58", "7dcedd", 1.9)
		_dot(c, 27, -60, 2.5, SNOW)
	else:
		_shape(c, "-3 -39 Q 5 -66 18 -62 Q 29 -52 4 -38", "e4fffada", INDIGO, 2.5)
		_shape(c, "1 -41 Q 32 -61 38 -49 Q 42 -38 4 -37", "c7f6ffef", INDIGO, 2.5)
		_stroke(c, "12 -42 30 -48", "7dcedd", 1.9)
		_dot(c, 31, -49, 2.6, SNOW)
	_shape(c, "-6 -39 Q 15 -51 36 -36 27 -32 Q 28 -20 10 -17 Q -8 -15 -10 -30", "eb5136", INK, 2.7)
	_mark(c, "1 -40 Q 14 -46 31 -37 Q 12 -36 1 -27", "ff8e45")
	_shape(c, "0 -41 Q 4 -43 9 -43 Q 16 -35 11 -18 Q 7 -17 3 -18 Q 8 -31 0 -41", "ffd15b", INK, 2.15)
	_shape(c, "18 -42 24 -40 Q 28 -31 23 -24 Q 20 -20 17 -20 Q 22 -31 18 -42", "ffd15b", INK, 2.1)
	_stroke(c, "-28 -42 Q -28 -53 -36 -54", INK, 2.5)
	_oval(c, -36, -54, 3.3, 3.4, "ffe477", INK, 2.0)
	_shape(c, "-36 -32 Q -34 -49 -17 -49 Q -3 -50 3 -36 Q 10 -17 -17 -16 Q -38 -14 -36 -32", "c33834", INK, 2.8)
	_mark(c, "-34 -31 Q -33 -48 -16 -47 Q -2 -47 1 -32 Q -1 -23 -17 -22 Q -29 -21 -34 -31", "fe6839")
	_stroke(c, "-23 -43 Q -18 -46 -12 -43", "ffbe6f", 2.6)
	_stroke(c, "-10 -47 Q -10 -57 -18 -60", INK, 2.8)
	_oval(c, -18, -60, 3.6, 3.8, "ffcf5e", INK, 2.1)
	_shape(c, "-34 -37 Q -31 -37 -24 -33 Q -21 -33 -7 -39 Q -1 -21 -17 -23 Q -22 -24 -24 -28 Q -32 -19 -34 -32", "fff2bc", INK, 2.3)
	_eye(c, -29, -31, t, 2.5)
	_eye(c, -18, -30, t, 3.15)
	_stroke(c, "-27 -20 Q -23 -19 -19 -22", INK, 1.9)


static func _rhino(c: CanvasItem, t: float) -> void:
	_oval(c, 3, -27, 36, 20, "4f425d", INK, 3)
	_shape(c, "-19 -36 Q -16 -63 7 -65 12 -73 20 -63 Q 37 -58 42 -39 46 -29 Q 29 -16 -9 -22", "4264a3", INDIGO, 3.0)
	_mark(c, "-14 -43 Q -11 -60 8 -63 12 -70 18 -61 Q 33 -57 39 -41 Q 12 -32 -14 -43", "649bd2")
	_mark(c, "-8 -54 Q 4 -67 21 -58 Q 4 -58 -2 -51", "93d8f4")
	_shape(c, "-3 -64 Q 2 -67 8 -65 Q 28 -56 31 -26 20 -24 Q 19 -52 -3 -64", "6ba2d0", INDIGO, 2.3)
	_mark(c, "1 -63 Q 6 -65 10 -62 Q 22 -55 24 -47 Q 10 -61 1 -63", "a7eafb")
	_shape(c, "1 -30 Q 23 -26 43 -39 Q 51 -31 41 -24 Q 27 -16 8 -19", "7298c5", INDIGO, 2.6)
	_stroke(c, "19 -28 Q 28 -28 40 -34", "b9e8ec", 2.1)
	_dot(c, 33, -27, 3.3, INDIGO)
	_dot(c, 33, -27, 1.7, "fbd276")
	_shape(c, "-41 -30 Q -32 -59 -7 -52 Q 9 -48 14 -25 Q 18 -8 -13 -8 Q -41 -6 -41 -28", "514363", INDIGO, 2.9)
	_mark(c, "-38 -29 Q -32 -44 -10 -41 Q 4 -40 7 -26 Q 0 -17 -21 -18 Q -38 -17 -38 -27", "786087")
	_oval(c, -31, -29, 5.5, 7, "ffe382", INK, 1.9)
	_oval(c, -13, -28, 7.3, 7.9, "ffe396", INK, 2.2)
	_eye(c, -33, -29, t, 3)
	_eye(c, -16, -28.8, t, 3.85)
	_shape(c, "-42 -39 Q -38 -61 -15 -62 Q 5 -63 10 -44 14 -34 4 -31 2 -37 -21 -32", "4577b3", INDIGO, 3.0)
	_mark(c, "-38 -42 Q -34 -60 -14 -60 Q 1 -61 7 -45 -18 -40", "78b9d9")
	_stroke(c, "-27 -54 Q -21 -58 -12 -57", "b2edee", 3.6)
	_shape(c, "-43 -43 -20 -39 7 -45 9 -38 -21 -31 -44 -37", "85bdda", INDIGO, 2.6)
	# Broad ivory horn, with a warm reflection on its lower edge.
	_shape(c, "-29 -41 Q -47 -50 -45 -75 Q -37 -59 -21 -58 -24 -68 Q -11 -57 -15 -44 Q -18 -37 -29 -41", "eab977", INDIGO, 2.7)
	_mark(c, "-40 -62 Q -35 -56 -18 -54 Q -15 -49 -20 -45 Q -31 -43 -40 -62", "fff4c2")
	_stroke(c, "-33 -54 -24 -50", SNOW, 2.0)
	_shape(c, "-2 -40 Q 10 -48 16 -36 16 -22 Q 8 -15 0 -20", "527fba", INDIGO, 2.6)
	_oval(c, 8, -32, 4.4, 4.6, "e4a656", INDIGO, 2.0)
	_dot(c, 7, -33, 1.6, "fff0a5")
	_shape(c, "-38 -20 -30 -17 Q -30 -10 -25 -8 Q -37 -8 -38 -18", "ffdf9c", INK, 1.9)
	_shape(c, "-9 -19 -16 -17 Q -16 -10 -21 -8 Q -9 -7 -9 -17", "ffdf9c", INK, 1.9)
