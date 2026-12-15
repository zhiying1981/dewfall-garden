@tool
extends Node2D
## 标题画面。固定种子绘制远山、果树、风车与小路，只在场景变化时重绘。
var r := RandomNumberGenerator.new()

func _oval(x: float, y: float, w: float, h: float, c: Color, a: float = 0) -> void:
	draw_set_transform(Vector2(x,y), a, Vector2(w,h)/48.0)
	draw_circle(Vector2.ZERO, 48, c, true, -1, true)
	draw_set_transform(Vector2.ZERO)

func _shape(v: Array, color: String) -> void:
	var points := PackedVector2Array()
	for i in range(0, v.size(), 2):
		points.append(Vector2(v[i], v[i+1]))
	draw_colored_polygon(points, Color(color))

func _hill(y: float, height: float, period: float, phase: float, color: String) -> void:
	var a: Array = [-20, 940]
	for i in range(-20, 1481, 8):
		a.append(i)
		a.append(y + height * (sin(i / period + phase) + 0.36 * sin(i * 2.4 / period)))
	a.append_array([1490, 940])
	_shape(a, color)

func _tree(x: float,y: float,sz: float) -> void:
	draw_line(Vector2(x,y), Vector2(x,y-sz*0.8), Color("648656"),sz*0.12)
	_oval(x, y-sz*0.85, sz*0.44, sz*0.74, Color("69ac70"))
	_oval(x-sz*0.04, y-sz*1.03, sz*0.38, sz*0.55, Color("97c65f"))

func _cloud(x: float, y: float, s: float) -> void:
	for layer in [0, 1]:
		var c := Color("cef1e3") if layer == 0 else Color("fffee7")
		var k := 15 if layer == 0 else 0
		_oval(x, y + k*s, 150*s, 22*s, c)
		for b in [[-90, -11, 47], [-24, -40, 67], [49, -22, 50], [92, -8, 35]]:
			_oval(x+b[0]*s, y+(b[1]+k)*s, b[2]*s, b[2]*s*0.82, c)
	_oval(x+168*s, y-32*s, 26*s, 8*s, Color("fffdeb"))

func _mill() -> void:
	_shape([1114,448,1133,308,1198,308,1226,448],"d39365")
	_shape([1114,448,1133,308,1174,308,1184,448],"fff0ba")
	_shape([1101,318,1166,249,1224,318,1224,326,1101,326],"9e5641")
	_shape([1101,318,1166,249,1200,318],"ec7747")
	_oval(1153,399,12,26,Color("94543a"))
	draw_rect(Rect2(1141,399,24,47),Color("94543a"))

func _bough(x: float,y: float,sz: float,dark: bool = false) -> void:
	var palette := ["255c48","387749","5d9947","82b83d","add948"]
	if dark:
		palette = ["193f39","1e5140","296646","408245","679c45"]
	_oval(x, y, sz, sz*0.86, Color(palette[0]))
	_oval(x, y-sz*0.07, sz*0.97, sz*0.85, Color(palette[1]))
	_oval(x, y-sz*0.21, sz*0.92, sz*0.7, Color(palette[2]))
	_oval(x-sz*0.09, y-sz*0.39, sz*0.77, sz*0.53, Color(palette[3]))
	for i in range(10):
		var a := r.randf_range(-2.6, -0.45)
		var px := x + cos(a) * sz * r.randf_range(0.55,0.82)
		var py := y + sin(a) * sz * r.randf_range(0.48,0.8)
		_oval(px,py,sz*0.14,sz*0.057,Color(palette[4]),a+PI*0.5)

func _daisy(x: float, y: float, sz: float, color: Color) -> void:
	draw_line(Vector2(x,y+sz*2),Vector2(x,y),Color("46733a"),sz*0.23,true)
	_oval(x+sz*0.6,y+sz*1.2,sz*0.73,sz*0.26,Color("8cc643"),-0.6)
	for i in range(5):
		var a := i*TAU/5-1.55
		_oval(x+cos(a)*sz*0.62, y+sin(a)*sz*0.62, sz*0.6, sz*0.42, color,a)
	_oval(x, y, sz*0.46, sz*0.46,Color("da7835"))
	_oval(x, y-sz*0.1, sz*0.42, sz*0.38,Color("ffce3b"))

func _apple(x: float, y: float, s: float) -> void:
	var p := Vector2(x,y)
	draw_line(p+Vector2(0,-13)*s,p+Vector2(8,-41)*s,Color("603f27"),7*s,true)
	_oval(x-10*s,y-32*s,16*s,8*s,Color("bfdc4a"),0.46)
	_oval(x+1*s,y+4*s,28*s,29*s,Color("743f29"))
	_oval(x-1*s,y+1*s,26*s,28*s,Color("d94728"))
	_oval(x-4*s,y-4*s,24*s,23*s,Color("ff7040"))
	_oval(x-12*s,y-13*s,9*s,5*s,Color("ffeb9c"),-0.75)

func _draw() -> void:
	r.seed = 99171
	for i in range(0,560,4):
		draw_rect(Rect2(0,i,1440,4), Color("65cfea").lerp(Color("fffbcb"),i/460.0))
	for i in range(12):
		draw_circle(Vector2(407,210),197-i*10,Color(1.0,0.97,0.68,0.045))
	draw_circle(Vector2(407,210),76,Color("fff9c0"),true,-1,true)
	_cloud(156,273,1.33)
	_cloud(481,348,0.72)
	_cloud(1230,173,1.22)
	_cloud(932,294,0.85)
	_hill(377,57,113,1.7,"8ccfbc")
	_hill(407,38,126,-1.4,"79c5a1")
	_hill(465,44,189,0.7,"abcf63")
	for x in range(-30,1490,33):
		if x < 1040 or x > 1210:
			_tree(x,460 + 26*sin(x/157.0), r.randf_range(28,65))
	_mill()
	_hill(489,46,167,-2.7,"85c054")
	for i in range(38):
		var x := r.randf_range(0,1440)
		_oval(x, 513 + sin(x/117)*13, r.randf_range(15,80), 5, Color("a2d359"))
	for j in range(2):
		var ps := PackedVector2Array()
		for x in range(-20,1490,10):
			ps.append(Vector2(x, 534+28*j+25*sin(x/210.0-PI/2)))
		draw_polyline(ps,Color("a05d37"), 23, true)
		draw_polyline(ps,Color("f3b45d"), 15, true)
	for x in range(-12,1500,84):
		var y := 540 + 25*sin(x/210.0-PI/2)
		draw_set_transform(Vector2(x,y),r.randf_range(-0.12,0.12))
		_shape([-18,70,-18,-36,0,-55,18,-36,18,70],"985332")
		_shape([-15,70,-15,-35,0,-50,15,-35,15,70],"eea653")
		_shape([-14,60,-14,-33,0,-50,0,65],"ffd47f")
		draw_circle(Vector2(0,-7),4,Color("9e5e38"))
	draw_set_transform(Vector2.ZERO)
	_hill(586,24,170,1.9,"c3de62")
	_hill(639,21,87,2.0,"aad648")
	_hill(762,42,128,0.27,"8fc443")
	_shape([650,573,787,568,847,607,900,668,969,773,1129,901,335,901,450,802,545,730,601,643],"f3ce79")
	_shape([662,575,763,574,815,630,886,709,935,792,998,901,410,901,529,790,597,705],"ffdf90")
	for i in range(210):
		var px := r.randf_range(0,1440)
		var py := r.randf_range(617,910)
		_oval(px,py,r.randf_range(4,19), r.randf_range(2,5), Color(1,1,0.78,0.28))
		if absf(px-720) > 395 and i % 3 == 0:
			_daisy(px,py,r.randf_range(4,15),Color("fffbe1"))
	for side in range(2):
		var edge := side * 1440
		var d := 1 - 2 * side
		for j in range(9):
			_bough(edge + d*j*35,536-32*cos(j*0.32),r.randf_range(58,103))
		_shape([edge-d*20,580,edge+d*95,596,edge+d*68,381,edge+d*240,153,edge+d*188,140,edge+d*67,262,edge+d*100,-15,edge-d*20,-15],"70432f")
		_shape([edge+d*70,564,edge+d*92,588,edge+d*64,376,edge+d*232,157,edge+d*148,225,edge+d*34,349],"b5743e")
		for i in range(17):
			var dx := r.randf_range(0,450)
			_bough(edge+d*dx, r.randf_range(-105,224-dx*0.68),r.randf_range(82,152),true)
		for i in range(8):
			_bough(edge+d*48*i, 127-i*37,r.randf_range(75,113))
		for pt in [[55,170],[130,92],[222,45],[30,309]]:
			_apple(edge+d*pt[0],pt[1]+side*21,r.randf_range(0.88,1.2))
		for i in range(12):
			var x := edge + d * i*51
			var y := 816+i*17 + r.randf_range(-23,21)
			_bough(x,y, r.randf_range(89,141), i<3)
		for i in range(33):
			var x := r.randf_range(0,514)
			var y := 742+x*0.33 + r.randf_range(-30,111)
			_daisy(edge+x*d,y,r.randf_range(12,29),Color(["fffbe4","ff9777","ffbb37","ffead5"][i%4]))
