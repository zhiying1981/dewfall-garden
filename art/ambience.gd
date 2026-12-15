extends Node2D

## Wind, light and wildlife live on their own layer below the units.
## Time is supplied by the game, so menus and pauses freeze the scene.
var level := 0
var time := 0.0
var glow := GradientTexture2D.new()


func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.18,.45,1])
	gradient.colors = PackedColorArray([Color.WHITE,Color("ffffff9c"),Color("ffffff39"),Color("ffffff00")])
	glow.gradient = gradient
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)


func _draw() -> void:
	var breeze := sin(time*1.23)+.35*sin(time*2.6)
	if level in [0,1,3,4,7,9,10,11,12,13,17,20,22,24,27,29]:
		_sunlight(breeze)
	if level in [0,1,7,10,11,12,21,22,24,29]:
		_fall()
	_sprigs()
	match level:
		0:
			_butterfly(Vector2(43,315),.72,1.0,Color("ffab49"))
			_butterfly(Vector2(1394,622),1.8,.9,Color("68edec"))
			_butterfly(Vector2(53,698),3.33,.73,Color("ff898a"))
		1:
			for i in range(3):
				_paper_mill(Vector2(43,299+i*190), time*1.9 + breeze*.47 + i*2, i)
		2:
			for i in range(3):
				_lantern(Vector2(55,251+i*190),i)
			_fireflies()
		3,13:
			_stream()
			_butterfly(Vector2(55,514),2.2,.87,Color("9ee9ff"))
		4,9:
			for i in range(3):
				_bee(Vector2(57 if i!=1 else 1392,305+i*175),i)
			if level==9:
				_butterfly(Vector2(1391,271),1.5,.9,Color("ff934f"))
		5:
			_sparkles(Color("66fff2"))
			_butterfly(Vector2(54,516),.7,1.1,Color("ba93ff"))
		6,14,18:
			_snow()
			if level==14:
				_sparkles(Color("ddf8ff"))
			if level==18:
				_ribbon(true)
		7:
			for i in range(3):
				_lantern(Vector2(56,255+i*190),i)
			for i in range(9):
				var p := Vector2(1335+60*sin(time*.59+i*21),799-fposmod(i*73+time*17,615))
				_light(p,17,Color("ffdc62",.62+.23*sin(time*2+i)))
				draw_circle(p,1.9,Color("ffef96"),true,-1,true)
		8,19:
			_sparkles(Color("ffde78"))
			if level==19:
				_ribbon(true)
				_shooting_stars()
			for i in range(2):
				var f := fposmod(time*.19+i*.5,1.)
				var p := Vector2(67 if i==0 else 1381,206)+Vector2(21*sin(8*f),593*f)
				var a := sin(f*PI)
				draw_line(p,p-Vector2(10*cos(8*f),80),Color("fff3bb",.4*a),2,true)
				_light(p,29,Color("ffc655",a))
				draw_circle(p,3,Color("fffdeb",a),true,-1,true)
		10:
			_butterfly(Vector2(1392,393),2.0,.9,Color("f4ba68"))
		11:
			for i in range(3):
				var t := time*1.7+i
				var p := Vector2(58,300+190*i)
				draw_set_transform(p,.24*sin(t))
				draw_line(Vector2(0,0),Vector2(0,39),Color("fff1ae"),2.2,true)
				draw_circle(Vector2.ZERO,10,Color("ffe267"),true,-1,true)
				_shape([Vector2(-5,22),Vector2(5,22),Vector2(5,44),Vector2(-5,44)],Color("ff7658"),Color("8d3b32"),1.5)
				draw_set_transform(Vector2.ZERO)
		12:
			_butterfly(Vector2(52,632),.2,1.,Color("ff9861"))
			_bee(Vector2(1379,320),2)
		15:
			_fireflies()
			for i in range(3):
				_lantern(Vector2(52,315+i*190),i)
		16:
			_stream()
			_sparkles(Color("a5faff"))
		17:
			_stream()
			_ribbon(false)
		20:
			_stream()
			_bubbles()
		21:
			_embers()
			_butterfly(Vector2(51,471),.7,1.,Color("ffeca6"))
		22:
			_sparkles(Color("ffe365"))
			_bee(Vector2(55,592),2)
		23:
			_stream()
			_fireflies()
			_butterfly(Vector2(50,476),1.74,.85,Color("d1edff"))
		24:
			_butterfly(Vector2(1395,532),2.24,1.,Color("ff709d"))
			_butterfly(Vector2(54,290),1.02,.92,Color("ffbc47"))
		25:
			_sparkles(Color("9af7ff"))
			_pulses(true)
		26:
			_fireflies()
			_pulses(false)
			_butterfly(Vector2(1396,637),1.72,.95,Color("a78fff"))
		27:
			_sand()
		28:
			_stream()
			_ribbon(true)
			_sparkles(Color("adfff3"))
		29:
			_sparkles(Color("ffbd29"))
			_embers()
			for i in range(3):
				_lantern(Vector2(55,261+i*190),i)


func _bubbles() -> void:
	for i in range(18):
		var f := fposmod(i*.373+time*(.051+.023*(i%3)),1.)
		var x := 40. if i%3==0 else 1316.+(i%5)*14.
		var p := Vector2(x+19*sin(i+f*10),782.-f*568)
		var r := 4.+i%7
		var a := .87*sin(f*PI)
		draw_circle(p,r,Color("90fcff",.27*a),true,-1,true)
		draw_circle(p,r,Color("c7fcff",a),false,1.6,true)
		draw_arc(p,r*.72,-2.9,-1.4,9,Color("ffffff",a),2.,true)


func _embers() -> void:
	for i in range(23):
		var f := fposmod(time*(.1+.019*(i%4))+i*.327,1.)
		var p := Vector2(48. if i%3==0 else 1297.+(29*i)%92,789.-f*585.)
		p.x += 21*sin(i*2.+f*9.)
		var a := sin(f*PI)*(.79+.21*cos(24*f+i))
		var tint := Color("ffb444" if level==21 else "fff786",a)
		_light(p,18.+8*a,tint)
		draw_line(p,p+Vector2(-1,6),tint,2.7,true)
		draw_circle(p,2.,Color("fffada",a),true,-1,true)


func _pulses(magnetic: bool) -> void:
	for i in range(4):
		var p: Vector2 = [Vector2(29,422),Vector2(33,679),Vector2(1414,234),Vector2(1390,436)][i]
		var c := Color("74fbe9")
		if magnetic:
			c = Color("ff83c9") if i%2==0 else Color("89ddff")
		for j in range(2):
			var f := fposmod(time*.39+.22*i+.27*j,1.)
			var alpha := .68*sin(f*PI)
			var start := (PI if i>=2 else 0.)-1.1
			draw_arc(p,22+46*f,start,start+2.2,20,Color(c,alpha),2.4,true)
		_light(p,52,Color(c,.26+.18*cos(time*2+i)))


func _sand() -> void:
	for i in range(14):
		var f := fposmod(time*(.46+.03*(i%5))+i*.31,1.)
		var p := Vector2((1353. if i%3 else 95.)+130*(.5-f),220.+i*41.+12*sin(7*f+i))
		var a := sin(f*PI)
		var v := Vector2(23.+i%4*4.,4.*cos(7*f+i))
		draw_line(p,p+v,Color("fff2bf",a*.8),2.,true)
		draw_line(p+Vector2(19,7),p+Vector2(19,7)+v*.48,Color("ffddb3",a*.88),1.6,true)
		draw_circle(p-Vector2(7,1),1.8,Color("fff4d2",a),true,-1,true)


func _ribbon(aurora: bool) -> void:
	var t := time*.72
	for n in range(6):
		var col := Color(["ff6574","ffbb46","fef071","71f678","68d9ff","c796ff"][n])
		if aurora:
			col = Color("76ffe5").lerp(Color("ab70ff"),n*.18)
		var line := PackedVector2Array()
		for i in range(48):
			var y := 92.+6*n+12*sin(i*.24+t)+8*sin(.13*i+2*t)
			line.append(Vector2(1273+y*.68+6*n,182+i*14))
		draw_polyline(line,Color(col,.18),14,true)
		draw_polyline(line,Color(col,.38),6.8,true)


func _shooting_stars() -> void:
	for i in range(5):
		var f := fposmod(time*.4+.21*i,1.)
		var p := Vector2(1390 if i%2 else 148,195+580*f)
		p.x -= 104*f
		var a := .8*sin(f*PI)
		var tint := Color("ffca71",a)
		draw_line(p,p+Vector2(17,-94),Color(tint,a*.46),2.6,true)
		_light(p,35,tint)
		draw_circle(p,3.3,Color("fff4bd",a),true,-1,true)


func _stream() -> void:
	for i in range(17):
		var t := time*.86+i*2
		var y := 210+fposmod(i*203+time*29,575.)
		var p := Vector2(1289+(i%4)*22+7*sin(t),y)
		var a := .49+.28*cos(t)
		draw_line(p,p+Vector2(14+6*sin(t*.77),-1),Color("dafbff",a),2.4,true)
		draw_line(p+Vector2(9,5),p+Vector2(15,5),Color("eeffff",a*.69),1.4,true)
	for i in range(6):
		var f := fposmod(time*.53+i*.31,1.)
		draw_set_transform(Vector2(1304+34*sin(i*8),266+i*95),0,Vector2(1,.46))
		draw_circle(Vector2.ZERO,3+f*23,Color("eaffee",.86*(1.-f)),false,2.,true)
	draw_set_transform(Vector2.ZERO)


func _bee(origin: Vector2, i: int) -> void:
	var t := time*1.1+2.4*i
	var p := origin+Vector2(24*sin(t),48*sin(1.3*t)+5*cos(4*t))
	var ink := Color("4d3132")
	draw_set_transform(p,.2*sin(5*t),Vector2(1 if cos(t)>0 else -1,1))
	for k in [-1,1]:
		var q := Vector2(-3+k*4,-7-4*absf(sin(t*18)))
		draw_circle(q,6.5,ink,true,-1,true)
		draw_circle(q,5.4,Color("c7f9ff"),true,-1,true)
	_shape([Vector2(-9,-3),Vector2(-17,0),Vector2(-9,3)],ink)
	draw_line(Vector2(-3,0),Vector2(3,0),ink,19,true)
	for x in [-3,2]:
		draw_circle(Vector2(x,0),10,ink,true,-1,true)
		draw_circle(Vector2(x,0),8,Color("ffcf32"),true,-1,true)
	draw_line(Vector2(-4,-8),Vector2(-4,8),ink,4,true)
	draw_circle(Vector2(6,-1),2,ink,true,-1,true)
	draw_circle(Vector2(5,3),1.6,Color("ff7d38"),true,-1,true)
	draw_set_transform(Vector2.ZERO)


func _snow() -> void:
	for i in range(62):
		var t := time*.89+i*2.73
		var h := fposmod(time*(31.+i%6*6)+i*89,643.)
		var x := fposmod(i*197.,1440.) if i>=28 else (51. if i%2==0 else 1387.)
		var p := Vector2(x+28*sin(t)+15*sin(t*1.7),180+h)
		var a := smoothstep(0,65,h)*smoothstep(640,590,h)
		var c := Color("ffffff",a*.97 if i<28 else a*.58)
		if i%6==0:
			for k in range(3):
				var d := Vector2.from_angle(.42*t+k*PI/3)*(6 if i<28 else 4)
				draw_line(p-d,p+d,c,1.8,true)
		else:
			draw_circle(p,1.8+i%3*.7,c,true,-1,true)


func _sparkles(color: Color) -> void:
	for i in range(24):
		var t := time*(.7+i%5*.12)+1.96*i
		var p := Vector2(49 if i%2==0 else 1397,244+fposmod(i*123.,514.))
		if i>=14:
			p = Vector2(227+(i-14)*107,218 if i%2 else 778)
		p += Vector2(25*cos(1.7*t),23*sin(t))
		var a := pow(.5+.5*cos(2.1*t),1.4)
		_light(p,19+26*a,Color(color,.96*a))
		draw_set_transform(p,.2*sin(t),Vector2.ONE*(.25+.8*a))
		_shape([Vector2(0,10),Vector2(-2,2),Vector2(-7,0),Vector2(-2,-2),Vector2(0,-10),Vector2(2,-2),Vector2(7,0),Vector2(2,2)],Color("fffef2",a))
	draw_set_transform(Vector2.ZERO)


func _light(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,color)


func _shape(pts: PackedVector2Array, color: Color, ink := Color.TRANSPARENT, w := 1.0) -> void:
	draw_colored_polygon(pts,color)
	if ink.a > 0.:
		pts.append(pts[0])
		draw_polyline(pts,ink,w,true)


func _sunlight(wind: float) -> void:
	var tint := Color("fff9a11a") if level == 0 else Color("ffea8a2a")
	for i in range(4):
		var q := Vector2(15+136*i,175)
		var tail := q+Vector2(-248+wind*22,401)
		var w := 20+25*sin(i*2.7)+28
		var corner := Vector2(w,0)
		var dim := Color(tint,0)
		draw_polygon(PackedVector2Array([q,q+corner,tail+corner*2,tail]), PackedColorArray([tint,tint,dim,dim]))
	for i in range(8):
		var p := Vector2(68 + i*160 + 11*sin(time+i),215+19*cos(i*.88+time*.83))
		_light(p,120,Color(tint,.10+.05*sin(time*.77+i)))


func _sprigs() -> void:
	var palette: int = [0,1,2,3,4,5,6,7,8,4,0,3,4,3,6,1,5,3,6,8,3,7,4,6,0,8,2,1,5,4][level]
	var bright := Color(["c4dd54","ffbc48","65d4b4","98fcbb","ffec75","67ead4","faffff","ff9845","ac9bfd"][palette])
	var dim := Color(["58ac3b","e36d2b","3789a1","23ad86","f9af23","5298c4","94cde4","d3322b","7650bb"][palette])
	var ink := Color(["31673c","884631","254576","206051","9c602a","192f64","4576a0","722537","2b1f5b"][palette])
	for i in range(14):
		var p := Vector2(105+(i-6)*177,817+5*sin(i*9))
		if i < 6:
			p = Vector2(1428+6*cos(i*2),280+i*95)
		else:
			draw_line(p+Vector2(0,15),p-Vector2(0,3),ink,4,true)
			draw_line(p+Vector2(-.5,13),p-Vector2(0,2),dim,1.6,true)
		var swing := .16*sin(time*1.86+i*3) + .11*sin(time*3.6+i)
		for side in [-1,1]:
			var s := .86+.18*sin(i*4+side)
			draw_set_transform(p,(-1.2 if i<6 else 0.)+.65*side+swing,Vector2(s,s))
			_shape([Vector2(0,0),Vector2(-9,-12),Vector2(-8,-22),Vector2(1,-34),Vector2(8,-22),Vector2(9,-10)], dim,ink,1.8)
			_shape([Vector2(0,-4),Vector2(-7,-13),Vector2(-6,-21),Vector2(1,-31)],bright)
			draw_line(Vector2.ZERO,Vector2(0,-19),ink,1.5,true)
	draw_set_transform(Vector2.ZERO)


func _fall() -> void:
	# Most airborne petals stay at the hedges. Two pale ones drift through the lanes.
	for i in range(12):
		var speed := 22.+i%4*6.
		var t := time*(.73+.09*(i%3)) + 1.64*i
		var k := fposmod(75*i + time*speed,650.0)
		var alpha := smoothstep(0,80,k) * smoothstep(650,590,k)
		var x := 50. if i%2==0 else 1394.
		if i>=10:
			x = 300.+(i-10)*537. + k*.34
			alpha *= .41
		x += sin(t)*23 + sin(t*1.7)*15
		var p := Vector2(x,170+k+8*sin(1.8*t))
		var s := .7+.18*cos(i*.8)
		draw_set_transform(p, t*.85+sin(t),Vector2(s,.3+.5*absf(sin(t*2.1))))
		if level in [0,11,12,24,29]:
			_shape([Vector2(-8,0),Vector2(-4,-4),Vector2(6,-5),Vector2(9,-1),Vector2(6,0),Vector2(8,2),Vector2(5,4),Vector2(-3,3)],Color("ffe9de",alpha), Color("fbad94",alpha),1.3)
			draw_line(Vector2(-6,0),Vector2(1,-1),Color("ffbfba",alpha),2,true)
		else:
			_shape([Vector2(-9,0),Vector2(-4,-6),Vector2(4,-6),Vector2(12,0),Vector2(5,5),Vector2(-4,6)],Color("f88432",alpha),Color("b14c2b",alpha),1.4)
			_shape([Vector2(-8,0),Vector2(-3,-5),Vector2(3,-5),Vector2(11,0)],Color("ffd865",alpha))
			draw_line(Vector2(-14,.4),Vector2(6,0),Color("ad5627",alpha),1.5,true)
	draw_set_transform(Vector2.ZERO)


func _butterfly(origin: Vector2, phase: float, s: float, color: Color) -> void:
	var t := time*.77 + phase
	var p := origin + Vector2(24*sin(t)+11*cos(2.4*t), 46*cos(t*.84)+12*sin(2.7*t)+5*cos(5*t))
	var angle := .17*cos(t)-.79*sin(t*1.38)
	var flap := .22+.78*absf(sin(time*9.8+.5*sin(t*4.)+phase))
	var ink := Color("59383c")
	for sign_x in [-1,1]:
		draw_set_transform(p, angle, Vector2(s*sign_x*flap,s))
		_shape([Vector2(0,2),Vector2(5,0),Vector2(11,2),Vector2(13,6),Vector2(10,11),Vector2(6,11)], color.darkened(.18),ink,1.7)
		_shape([Vector2(0,3),Vector2(2,-6),Vector2(9,-12),Vector2(15,-13),Vector2(17,-10),Vector2(17,-5),Vector2(13,0),Vector2(7,3)],color,ink,1.9)
		draw_line(Vector2(1,2),Vector2(11,-5),Color("fff8ac"),1.4,true)
		draw_circle(Vector2(12,-8),2.5,Color("fffad4"),true,-1,true)
		draw_circle(Vector2(8,6),1.9,Color("fff4bb"),true,-1,true)
	draw_set_transform(p,angle,Vector2.ONE*s)
	draw_line(Vector2(0,7),Vector2(0,-4),ink,3.4,true)
	draw_circle(Vector2(0,-5),2.4,ink,true,-1,true)
	for side in [-1,1]:
		draw_line(Vector2(0,-5),Vector2(4*side,-10),ink,1.2,true)
	draw_set_transform(Vector2.ZERO)


func _paper_mill(p: Vector2, angle: float, idx: int) -> void:
	var tint: Color = [Color("ef5c44"),Color("2ba38b"),Color("eb7343")][idx]
	var ink := Color("633c30")
	draw_line(p+Vector2(2,4),p+Vector2(2,42),ink,8,true)
	draw_line(p,p+Vector2(0,41),Color("ffcf75"),4,true)
	draw_circle(p+Vector2(2,4),25,Color("54321b40"),true,-1,true)
	for i in range(4):
		draw_set_transform(p,angle+i*PI*.5)
		_shape([Vector2(0,0), Vector2(3,-23),Vector2(19,-20), Vector2(10,-4)], Color("fff7bd"),ink,1.7)
		_shape([Vector2(.5,-1), Vector2(3,-22),Vector2(9,-14), Vector2(10,-4)],tint)
		draw_line(Vector2(11,-6),Vector2(16,-17),tint,2,true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(p,6.4,ink,true,-1,true)
	draw_circle(p,4.7,Color("ffc629"),true,-1,true)
	draw_circle(p-Vector2(1,1),2.2,Color("fff7b4"))


func _lantern(p: Vector2, idx: int) -> void:
	var t := time+idx
	var tilt := .09*sin(t*1.7)+.045*sin(t*2.4)
	var ink := Color("462d4b")
	draw_set_transform(p-Vector2(0,38),tilt)
	draw_line(Vector2.ZERO,Vector2(0,23),ink,3,true)
	var a := Vector2(0,37)
	_light(a,100,Color("ffb53c",.43+.09*sin(t*2.7)))
	_shape([Vector2(-14,23),Vector2(14,23),Vector2(12,50),Vector2(-12,50)], Color("ffbb3e"),ink,3.)
	_shape([Vector2(-9,24),Vector2(9,24),Vector2(6,48),Vector2(-7,48)], Color("fff29e"))
	_shape([Vector2(-18,23),Vector2(-6,13), Vector2(6,13), Vector2(18,23)],Color("cc734b"),ink,2.5)
	draw_line(Vector2(-10,19),Vector2(-4,15),Color("ffd373"),2,true)
	draw_line(Vector2(-14,51),Vector2(14,51),ink,6,true)
	draw_line(Vector2(0,53),Vector2(0,60),Color("ed8c44"),4,true)
	draw_circle(Vector2(0,61),3.2,Color("ffdd7f"),true,-1,true)
	_light(a,31,Color("fffb93",.72+.16*sin(t*3.6)))
	draw_set_transform(Vector2.ZERO)


func _fireflies() -> void:
	for i in range(26):
		var t := time*(.55+(i%5)*.08) + i*1.41
		var p := Vector2(53 if i%2==0 else 1385, 224+fposmod(i*83.,540.))
		if i>=14:
			p = Vector2(180+(i-14)*98,214 if i%2==0 else 788)
		p += Vector2(32*sin(t)+14*cos(t*1.91), 25*cos(t*1.42)+12*sin(t*2.71))
		var a := .12+.88*pow(.5+.5*sin(t*3.14),1.8)
		_light(p,21+11*a,Color("fff252",a*.92))
		draw_circle(p,1.3+a*1.6,Color("fffdd1",a),true,-1,true)
