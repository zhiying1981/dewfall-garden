extends Node2D
## 小型绘图工具。文字位置以字框中心为准。
const INK := Color("183f36")
const DEEP := Color("163c33")
const TEAL := Color("256351")
const CREAM := Color("fff7da")
const GOLD := Color("ffd25e")
const BROWN := Color("723f29")
const CYAN := Color("6ee6ef")
const Critter := preload("res://art/creatures.gd")
const Run := preload("res://modes.gd")
var face: SystemFont
var heavy: SystemFont
var pointer := Vector2(-1, -1)
var clock := 0.0
var _boxes := {}

func setup_type() -> void:
	face = SystemFont.new()
	heavy = SystemFont.new()
	for f in [face, heavy]:
		f.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","PingFang SC","Noto Sans CJK SC","Source Han Sans SC","DengXian","SimHei"])
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.hinting = TextServer.HINTING_LIGHT
	heavy.font_weight = 750

func label(s: String, x: float, y: float, sz: int, tint: Color = INK, bold: bool = true, outline: int = 0, stroke: Color = INK, centered: bool = true) -> void:
	var f: Font = heavy if bold else face
	if centered:
		x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*0.5
	var pos := Vector2(roundf(x),roundf(y+(f.get_ascent(sz)-f.get_descent(sz))*0.5))
	if outline > 0:
		draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,stroke)
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tint)

func box(rect: Rect2, fill: Color, radius: int = 12, edge: Color = INK, width: int = 0) -> void:
	var key := hash([fill, radius, edge, width])
	if not _boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(radius)
		style.corner_detail = 10
		style.border_color = edge
		style.set_border_width_all(width)
		_boxes[key] = style
	draw_style_box(_boxes[key], rect)

func shift(rect: Rect2, y: float) -> Rect2:
	return Rect2(rect.position + Vector2(0,y), rect.size)

func tile(rect: Rect2, fill: Color, bottom: Color, radius: int = 20, depth: int = 6, border: Color = INK) -> void:
	box(shift(rect,depth+4),Color("11352851"),radius)
	box(shift(rect,depth),bottom,radius,border,3)
	box(rect,fill,radius,border,3)
	if rect.size.x >= 34:
		var w := minf(rect.size.x*0.65, rect.size.x-radius*1.2)
		var p := rect.position+Vector2(radius*0.8,6)
		draw_line(p, p + Vector2(w,0), Color(1,1,0.9,0.56),2.8,true)

func poly(a: Array, fill: Color, edge: Color = INK, width: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in range(0,a.size(),2):
		pts.append(Vector2(a[i],a[i+1]))
	draw_colored_polygon(pts, fill)
	if width > 0:
		pts.append(pts[0])
		draw_polyline(pts,edge,width,true)

func ring(p: Vector2, r: float, fill: Color, border: Color = INK, width: float = 0) -> void:
	draw_circle(p,r,fill,true,-1,true)
	if width > 0:
		draw_circle(p,r,border,false,width,true)

func line2(a: float,b: float,c: float,d: float,color: Color,w: float) -> void:
	draw_line(Vector2(a,b),Vector2(c,d),color,w,true)

func star(p: Vector2, size: float, on: bool = true, rot: float = 0.0) -> void:
	draw_set_transform(p,rot,Vector2.ONE*size/20)
	var a := []
	for i in range(10):
		var v: Vector2 = Vector2.UP.rotated(PI*i/5.0) * (20 if i%2 == 0 else 10.5)
		a.append_array([v.x,v.y])
	poly(a,Color("ffd142") if on else Color("d9d7ac"),Color("915524") if on else Color("9b9e74"),2.5)
	if on:
		poly([0,-16,0,0,-15,-4,-6,-6],Color("fff4a4"))
	draw_set_transform(Vector2.ZERO)

func glint(p: Vector2, size: float, tint: Color) -> void:
	draw_set_transform(p,0,Vector2.ONE*size*0.1)
	poly([0,-13,3,-3,10,0,3,3,0,13,-3,3,-10,0,-3,-3],tint)
	draw_set_transform(Vector2.ZERO)

func dew_icon(p: Vector2, size: float, glow: bool = false) -> void:
	draw_set_transform(p,0,Vector2.ONE*size/20)
	if glow:
		ring(Vector2.ZERO,39,Color("fffbb335"))
		ring(Vector2.ZERO,32,Color("fffc9956"))
		ring(Vector2.ZERO,27,Color("ffffd7d2"))
	poly([0,-24,-6,-15,-14,-5,-17,2,-17,9,-13,16,-7,20,1,21,9,19,15,14,18,6,17,0,13,-7,6,-15],Color("24a6d3"),Color("125670"),2.7)
	poly([0,-20,-5,-13,-12,-4,-15,4,-13,11,-8,15,0,16,8,13,13,8,14,1,10,-6],Color("55e0ee"))
	ring(Vector2(-5,1),5.3,Color("ffffff"))
	ring(Vector2(-1,-6),2,Color("ebffff"))
	draw_arc(Vector2(0,4),12,0.51,1.52,13,Color("a1fff7"),2.4,true)
	draw_set_transform(Vector2.ZERO)

func leaf(p: Vector2, s: float, angle: float, color: Color) -> void:
	draw_set_transform(p, angle, Vector2.ONE*s)
	poly([-1,1,0,-13,5,-27,19,-38,40,-41,39,-24,31,-9,17,-1],color,INK,3.2)
	line2(0,0,29,-31,INK,2.6)
	line2(15,-16,16,-27,INK,2)
	draw_set_transform(Vector2.ZERO)

func icon(id: String, p: Vector2, s: float = 1.0, color: Color = INK) -> void:
	draw_set_transform(p,0,Vector2.ONE*s)
	match id:
		"sliders":
			for i in range(3):
				var y := (i-1)*13
				line2(-17,y,17,y,color,4)
				ring(Vector2([-7,9,-3][i],y),6,GOLD if i!=1 else CYAN,color,2.5)
		"play":
			poly([-10,-17,-7,-17,15,-2,15,2,-7,17,-10,17], color)
		"pause":
			for x in [-13,3]:
				box(Rect2(x,-16,10,32),color,3)
		"book":
			for d in [-1,1]:
				poly([0,-10,10*d,-15,20*d,-14,20*d,12,11*d,11,0,15],Color("fff1b6"),color,3.2)
				for j in range(2):
					line2(5*d,-4+7*j,15*d,-6+7*j,color,2)
		"chest":
			box(Rect2(-19,-13,38,30),Color("db8a49"),6,color,3)
			box(Rect2(-20,-16,40,16),Color("edab54"),6,color,3)
			for x in [-15,10]:
				box(Rect2(x,-15,5,30),GOLD,2)
			box(Rect2(-6,-6,12,13),GOLD,3,color,2)
			ring(Vector2(0,-1),2,color)
		"quests":
			box(Rect2(-15,-17,30,36),Color("e5f39f"),6,color,3)
			box(Rect2(-8,-20,16,8),GOLD,3,color,2)
			draw_polyline(PackedVector2Array([Vector2(-9,1),Vector2(-3,8),Vector2(10,-5)]),color,4,true)
		"shop":
			box(Rect2(-16,-6,32,24),Color("fae5ad"),4,color,3)
			box(Rect2(-6,3,12,15),Color("bd8456"),2,color,2)
			poly([-20,-6,-14,-18,14,-18,20,-6],Color("fc8652"),color,2.5)
			for j in range(5):
				ring(Vector2(-16+8*j,-5),4.6,Color("ffbe59") if j%2 else Color("f97a57"),color,1.5)
		"upgrade":
			box(Rect2(-15,-18,30,36),Color("b696ea"),5,color,2.5)
			poly([0,-12,-10,0,-4,0,-4,10,4,10,4,0,10,0],Color("fff599"),color,1.5)
		"levels":
			for i in range(4):
				box(Rect2(-16+(i%2)*18,-16+floori(i/2.0)*18,14,14),color,4)
		"close":
			line2(-11,-11,11,11,color,5)
			line2(-11,11,11,-11,color,5)
		"sound","mute":
			poly([-19,-6,-12,-6,-3,-14,0,-14,0,14,-3,14,-12,6,-19,6],color)
			if id == "sound":
				for rad in [10,18]:
					draw_arc(Vector2(0,0),rad,-0.83,0.83,18,color,3.7,true)
			else:
				line2(6,-6,18,6,color,3.6)
				line2(6,6,18,-6,color,3.6)
		"expand":
			for d in [-1,1]:
				for k in [-1,1]:
					draw_polyline(PackedVector2Array([Vector2(d*5,k*14),Vector2(d*16,k*14),Vector2(d*16,k*4)]),color,4,true)
		"shovel":
			draw_set_transform(p,0.66,Vector2.ONE*s)
			box(Rect2(-5,-24,10,41),Color("ed9653"),2,INK,2)
			box(Rect2(-13,-32,26,16),Color("ffb05b"),7,INK,3)
			box(Rect2(-7,-28,14,7),Color("fff0b3"),3,INK,1)
			poly([-15,6,15,6,16,18,13,24,0,34,-13,24,-16,18],Color("91b1b9"),INK,3)
			poly([-12,9,0,9,0,29,-11,21],Color("e2edf0"))
		"lock":
			draw_arc(Vector2(0,-3),10,PI,TAU,24,color,4,true)
			box(Rect2(-15,-4,30,22),color,5)
			ring(Vector2(0,5),3,CREAM)
			line2(0,5,0,11,CREAM,2.8)
		"check":
			draw_polyline(PackedVector2Array([Vector2(-14,0),Vector2(-4,11),Vector2(15,-11)]),color,5,true)
		"back":
			line2(-15,0,15,0,color,5)
			draw_polyline(PackedVector2Array([Vector2(-3,-13),Vector2(-16,0),Vector2(-3,13)]),color,5,true)
	draw_set_transform(Vector2.ZERO)

func button(r: Rect2, text: String, glyph: String = "", primary: bool = false, size: int = 26, enabled: bool = true) -> void:
	var hot := r.has_point(pointer) and enabled
	if hot:
		r = shift(r,-3)
	var top := (Color("ffe176") if hot else GOLD) if primary else (Color("ffffff") if hot else CREAM)
	var bottom := Color("ec903b") if primary else Color("cbac71")
	var ink := BROWN if primary else INK
	if not enabled:
		top = Color("dadfc3")
		ink = Color("808777")
	tile(r,top,bottom,mini(27,roundi(r.size.y*0.34)),7 if primary else 5)
	var mid := r.get_center()
	var offset := 0.0
	if glyph != "":
		var tw := heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var scale_icon := clampf(size/31.0,0.7,1.12)
		icon(glyph,mid-Vector2(tw*0.5+(9 if text else 0),0),scale_icon,ink)
		offset = 26*scale_icon
	if text:
		label(text,mid.x+offset,mid.y-1,size,ink)

func fan(pos: Vector2, turn: float, scale_factor: float) -> void:
	draw_set_transform(pos,0,Vector2.ONE*scale_factor)
	ring(Vector2(0,35),13,Color("78644563"))
	box(Rect2(-4,-2,8,39),Color("e7a856"),4,Color("67492d"),2)
	for i in range(4):
		draw_set_transform(pos,turn+i*PI*0.5,Vector2.ONE*scale_factor)
		var col := Color(["ff7848","ffe268","44c9c1","fff0b1"][i])
		poly([0,2,-24,-28,3,-31,10,-19,9,-8],col,Color("553b30"),2.5)
		poly([0,-1,-21,-27,-9,-20],Color("ffffff89"))
		poly([0,0,-7,-16,4,-15,9,-10],Color("66322e46"))
	ring(Vector2.ZERO,9,Color("f6b941"),Color("623f24"),2.8)
	ring(Vector2(-2,-3),3,Color("fff4b4"))
	draw_set_transform(Vector2.ZERO)
