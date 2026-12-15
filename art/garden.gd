extends Node2D

## Static landscape and terrain. Only a small foreground layer is animated.
const Ambience = preload("res://art/ambience.gd")
const GRASS := Rect2(180, 210, 1080, 570)
const CELL := Vector2(108, 95)
const ROWS := 6
const COLS := 10
const SOIL := Color("794636")
const INK := Color("2e5b42")
const IVORY := Color("fff9ce")
const PETALS := [Color("fffbe5"), Color("ffd45f"), Color("ffa28c"), Color("fff6d8"), Color("e5c1ff")]
const LEAVES := [Color("43964e"), Color("68b941"), Color("86c53f"), Color("539b34"), Color("309263")]
# Shadow, sunny turf, lower slope, edging and global light by stage.
const PALETTE := [
	["9cd35a","bfe476","6fbf65","83ac35","ffffff"],
	["aed05a","d4e57c","e8a933","b9852a","ffefca"],
	["46b477","7ed993","46a4b6","37737b","dbcff7"],
	["61d2a2","9be9b1","42c6b5","308e75","eafffa"],
	["c9d356","eee475","f0ba54","ca832d","fff8dc"],
	["3bb6ac","67dbbd","4f7ddc","3a6593","d1edff"],
	["92cfd9","c2e7eb","97b8e7","6d9abc","f4faff"],
	["cda457","efd37b","e78660","a65633","ffdbba"],
	["7375ba","9c9cda","4966b7","494287","e4e3ff"],
	["93cc62","c3df71","f2bf4b","be872f","fffbcf"],
	["98b67b","c2cb97","9e8064","80614d","fff1df"],
	["5bb958","8ada80","47ba8b","2c764f","eaffed"],
	["d6d35e","f2ea86","c1cf4b","bb9345","fffaed"],
	["47c7ad","79dfca","5caedf","278794","f1ffff"],
	["abcadd","daeafa","9288da","728ace","eef2ff"],
	["8a995a","bcc77c","537556","50562e","ffddcb"],
	["65bdd4","88dfec","88aec9","37648f","edfcff"],
	["97cf93","b6eeb6","9bade2","5788a4","fff5ff"],
	["518fbc","73bbce","8278ce","4c598c","dbfaff"],
	["8662af","b087d5","7b5bcc","55337b","f5eaff"],
	["4cccd3","97ebdc","379bba","2d8794","f1fffe"],
	["df8954","ffc679","cd4a51","a93d35","ffe8ce"],
	["d8b455","fae584","d98634","a7632a","fff4ca"],
	["6090cc","93cfe1","6178d9","3e519e","e7efff"],
	["9cc55f","d3e589","67c1a1","468958","fffbd6"],
	["998ebe","ccb8d6","677daa","615085","eee8ff"],
	["4bb587","7ad1a1","3596b2","26686c","ecfff8"],
	["dba363","f6d493","c2875b","a1623c","fff2dd"],
	["57bbb9","99d9df","7bb1e7","40549c","e1fbff"],
	["efbe67","fff0b3","ed9562","b16b41","fffced"],
]
const CANOPY := [
	["235d3c","378044","65a937","8dc734"],
	["71462a","a1812f","e97537","eaaa2f"],
	["1e365c","265577","229789","8574bd"],
	["174e50","247554","37b685","5acdc1"],
	["794a29","7e913e","d38b2e","daae3c"],
	["1a244e","2e417a","4a5897","466c89"],
	["385988","5090b3","75b9cf","7295bb"],
	["673348","ad4543","e45434","f18938"],
	["171e51","2c3578","524e93","724f9d"],
	["624126","557f40","d48e28","e5bc31"],
	["263d34","315952","507a55","83975b"],
	["1c5847","225236","5cb149","90d553"],
	["865321","c9952f","edab36","99b948"],
	["136579","127584","1f9979","64c898"],
	["344973","436795","929ed3","739bd3"],
	["24283c","3c4941","426250","606741"],
	["1c4268","358aab","538ecc","6eb4b9"],
	["395a6d","5787b3","6cbb91","b690c6"],
	["16274b","2a5488","358199","9382cb"],
	["1b1747","442e75","6251a2","973aac"],
	["14576b","177f96","33ab9a","f47975"],
	["652741","9a3042","d33129","fc7923"],
	["684128","926336","e1912c","e8ad39"],
	["192e58","364f83","5475bd","7180c2"],
	["26513c","31745e","499960","8abd50"],
	["2c2950","404778","6969a4","9e659b"],
	["123549","185756","256f68","336d94"],
	["804033","a45b3f","c9894e","e3ae63"],
	["1e2b60","365093","3884a4","4fc5ae"],
	["8c4032","b96041","e3a53d","eacc58"],
]
const PATH_LIGHT := ["00000000","00000000","00000000","2daaadfb","ffbb4780","2b4373ed","e6fdffce","bd4e36a8","3b3970ec",
	"f1a5297a","aa9482cc","72b777e7","ffce73bd","25b6d2ef","ecf1fff7","405860ee","3f90cce5","5aa5dcda","4574b9ef","3b2a63fc",
	"239fcffa","ac3536b8","cc7820b2","3748a7f4","ecc25d94","514477fa","1b5258f9","eed581bd","236598fa","f7d87cca"]
const MOTIF := [0,1,2,3,4,5,6,7,8,4,10,11,12,3,6,15,5,3,5,8,20,7,5,8,24,5,11,10,28,29]
const COOL_TONES := [3,5,6,8,13,14,16,17,18,19,20,23,25,26,28]
var rng := RandomNumberGenerator.new()
var level := 0
var air := Ambience.new()


func _ready() -> void:
	add_child(air)


func set_level(idx: int) -> void:
	level = clampi(idx, 0, PALETTE.size()-1)
	modulate = Color(PALETTE[level][4])
	air.level = level
	air.time = 0.0
	air.queue_redraw()
	queue_redraw()


func advance(dt: float) -> void:
	if dt > 0.0 and visible:
		air.time += dt
		air.queue_redraw()


func _row_center(i: int) -> float:
	return GRASS.position.y + (i+.5) * CELL.y


func _draw() -> void:
	rng.seed = 11857
	draw_rect(Rect2(0, 0, 1440, 900), Color("376943"))
	_trail()
	# The shady canopy behind the controls and the distant hedge.
	for i in range(22):
		_bush(Vector2(i * 72 - 20, rng.randf_range(10, 43)), 85, 0)
	for i in range(21):
		_bush(Vector2(i * 76 - 16, rng.randf_range(125, 164)), 70, 1)
	# Leave a soft edge to the shaded area underneath the status bar.
	_wash(Rect2(0,0,1440,209), Color("173d32cc"), Color("173d3200"))
	for i in range(16):
		_bush(Vector2(1430 + rng.randf_range(-7, 20), i * 48 + 184), 52, i % 2)
	_gate()
	_lawn()
	_foreground()
	if level == 2:
		_wash(Rect2(0,0,1440,900),Color("23155769"),Color("1b296336"))
	elif level == 1:
		_wash(Rect2(0,0,1440,900),Color("ffac451e"),Color("e968160b"))
	elif level in [5,18]:
		_wash(Rect2(0,0,1440,900),Color("1e165c7e"),Color("1c1a5849"))
	elif level == 7:
		_wash(Rect2(0,0,1440,900),Color("ff7c3228"),Color("8417442d"))
	elif level in [8,19]:
		_wash(Rect2(0,0,1440,900),Color("190d5477"),Color("150b5040"))
	elif level==15:
		_wash(Rect2(0,0,1440,900),Color("2316428a"),Color("2a475b4a"))
	elif level==21:
		_wash(Rect2(0,0,1440,900),Color("8e154340"),Color("fb490b15"))
	elif level in [23,28]:
		_wash(Rect2(0,0,1440,900),Color("14205782"),Color("1c28652d"))
	elif level==25:
		_wash(Rect2(0,0,1440,900),Color("28235664"),Color("36145d2e"))
	elif level==26:
		_wash(Rect2(0,0,1440,900),Color("0d1b4f9f"),Color("11254654"))
	elif level==29:
		_wash(Rect2(0,0,1440,900),Color("fff9c818"),Color("ff611026"))


func _wash(r: Rect2, upper: Color, lower: Color) -> void:
	draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([upper,upper,lower,lower]))


func _box(r: Rect2, radius: int, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.corner_detail = 4
	style.anti_aliasing_size = 0.65
	draw_style_box(style, r)


func _oval(p: Vector2, rx: float, ry: float, col: Color, angle := 0.0) -> void:
	var points := PackedVector2Array()
	var n := 12 if rx < 8 else 26
	for i in range(n):
		points.append(p + (Vector2.from_angle(TAU * i / n) * Vector2(rx, ry)).rotated(angle))
	draw_colored_polygon(points, col)
	if col.a == 1 and rx >= 4:
		points.append(points[0])
		draw_polyline(points, col, .6, true)


func _poly(points: Array, color: Color, outline := Color.TRANSPARENT, width := 2.0) -> void:
	var poly := PackedVector2Array(points)
	draw_colored_polygon(poly, color)
	if outline.a > 0:
		poly.append(poly[0])
		draw_polyline(poly, outline, width, true)


func _line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	draw_line(a, b, col, width, true)
	draw_circle(a, width / 2, col)
	draw_circle(b, width / 2, col)


func _leaf(p: Vector2, angle: float, size: float, col: Color) -> void:
	var v := Vector2.from_angle(angle) * size
	var w := v.orthogonal() * 0.36
	var tip := p + v
	var top := p + v * 0.58 + w
	_poly([p, p + v * .32 + w * .83, top, tip, p + v * .65 - w * .68, p + v * .29 - w * .8], col, INK, 1.3)
	_poly([p + v * .12, p + v * .34 + w * .67, top - w * .15, tip - v * .09], Color("ffff934f"))
	draw_line(p, p + v * .57, Color("2c66398c"), 1.2, true)


func _flower(p: Vector2, r: float, col: Color, tiny := false) -> void:
	var rot := rng.randf_range(-.4, .4)
	_oval(p + Vector2(1, r * .3), r, r * .86, Color("26463f4c"))
	for i in range(5):
		var a := rot + TAU * i / 5
		var petal := p + Vector2.from_angle(a) * r * .57
		if not tiny:
			draw_circle(petal + Vector2(0, .8), r * .54, Color("6c502eb8"))
		draw_circle(petal, r * .46, col, true, -1, true)
	draw_circle(p + Vector2(0, .5), r * .39, Color("db7129"))
	draw_circle(p + Vector2(-.3, -.4), r * .31, Color("ffcc35"))


func _tuft(p: Vector2, s: float, shade: Color, light: Color) -> void:
	# Short clusters of folded grass blades.
	var a := p + Vector2(-.86, -.55) * s
	var b := p + Vector2(.08, -1.06) * s
	var c := p + Vector2(.9, -.75) * s
	_poly([p + Vector2(-.36, 0)*s, a, p + Vector2(-.15,-.32)*s, b, p + Vector2(.28,-.27)*s, c, p + Vector2(.47, 0)*s], shade)
	draw_line(a, p + Vector2(-.33, -.31)*s, light, 1.4, true)
	draw_line(b, p + Vector2(-.065, -.52)*s, light, 1.3, true)


func _bush(p: Vector2, r: float, tone: int) -> void:
	var base: Color = [Color("285f41"), Color("39883e"), Color("609837")][tone]
	var top: Color = [Color("378044"), Color("65a937"), Color("8dc734")][tone]
	var sun: Color = [Color("509549"), Color("89c441"), Color("b8d936")][tone]
	if level == 1:
		base = [Color("675432"), Color("aa542c"), Color("a07924")][tone]
		top = [Color("a1812f"), Color("e97537"), Color("eaaa2f")][tone]
		sun = [Color("d3ac33"), Color("ffb745"), Color("ffdd51")][tone]
	elif level == 2:
		base = [Color("233a56"), Color("185966"), Color("4e5094")][tone]
		top = [Color("265577"), Color("229789"), Color("8574bd")][tone]
		sun = [Color("3685a4"), Color("48bf9a"), Color("b3a3ed")][tone]
	elif level >= 3:
		top = Color(CANOPY[level][tone+1])
		base = top.darkened(.28)
		sun = top.lightened(.24)
	var edge := Color(CANOPY[level][0])
	_oval(p + Vector2(4, 11), r * 1.12, r * .97, Color(edge,.33))
	var lobes := [Vector2(.0,-.34), Vector2(-.49,-.03), Vector2(.48,-.07), Vector2(.06,.16)]
	var spread := sin(p.x*.9 + p.y*.45)
	for i in range(lobes.size()):
		lobes[i].x += .105 * sin(p.y+i*PI)
		lobes[i].y += .09 * cos(p.x+p.y+2*i)
	for v: Vector2 in lobes:
		draw_circle(p + v*r, r*.63 + 2, edge, true, -1, true)
	for v: Vector2 in lobes:
		var q := p + v*r
		draw_circle(q, r*.63, base, true, -1, true)
		draw_circle(q - r*Vector2(.06,.1), r*.55, top, true, -1, true)
		draw_arc(q - r*Vector2(.06, .10), r*.51, -2.73, -1.6, 12, sun, r*.069, true)
		_oval(q - r*Vector2(.19,.34), r*.13, r*.05, sun, -.52)
	for i in range(4):
		var pos := p + Vector2(rng.randf_range(-.82,.83), rng.randf_range(-.54,.37)) * r
		_oval(pos, r*.13, r*.07, sun if i%2 else base, -.68 + .45 * i)
	if r > 35 and spread < .79:
		var stem := p + Vector2(spread*.64, .21 - .36*cos(p.y))*r
		_leaf(stem, -2.6+.5*spread, r*.36, top)
		_leaf(stem, -1.27+.6*spread, r*.31, sun)


func _apple(p: Vector2, s: float) -> void:
	draw_set_transform(p, 0, Vector2.ONE*s)
	_oval(Vector2(3, 10), 17, 12, Color("193b3788"))
	if level>=3:
		_ornament()
		draw_set_transform(Vector2.ZERO)
		return
	_line(Vector2(0,-7), Vector2(5,-21), Color("5a4430"), 4)
	_leaf(Vector2(2,-13), -2.45, 20, Color("91c339"))
	for side in [-1, 1]:
		_oval(Vector2(6 * side, 0), 12, 16, Color("743937"), .24*side)
	for side in [-1, 1]:
		_oval(Vector2(6 * side, 0), 10, 14, Color("db3f28"), .24*side)
	_oval(Vector2(-5,-3), 10, 11, Color("ff6937"))
	_oval(Vector2(5,-5), 8, 8, Color("ff6937"))
	_oval(Vector2(-9,-6), 4, 2.6, Color("fff0ac"), -.8)
	draw_set_transform(Vector2.ZERO)


func _ornament() -> void:
	match MOTIF[level]:
		3:
			_oval(Vector2(0,7),23,11,Color("195f4c"))
			_oval(Vector2(0,5),22,10,Color("7bce6f"))
			for i in [0,-1,1,-2,2]:
				var p := Vector2(0,4)
				var v := Vector2.UP.rotated(i*.57)*(25-absi(i)*3)
				var w := v.orthogonal()*.35
				var tint := Color("ffa6cb")
				if level==17:
					tint = Color(["ff7f93","ffbf64","ffee66","a7fa99","65e8ff"][i+2])
				_poly([p,p+v*.41+w,p+v,p+v*.41-w],tint,Color("ac5476"),1.4)
				_poly([p,p+v*.41+w*.86,p+v*.9],Color("ffe5ed"))
			draw_circle(Vector2.ZERO,4,Color("ffda5e"))
		4:
			for p in [Vector2(-9,-4),Vector2(9,-4),Vector2(0,11)]:
				var cell := []
				for i in range(6):
					cell.append(p+11*Vector2.from_angle(i*PI/3+PI/6))
				_poly(cell,Color("ffdd52"),Color("995126"),2.)
				for i in range(6):
					cell[i] = p + (cell[i]-p)*.63
				_poly(cell,Color("e78112"))
				_oval(p+Vector2(-2,-3),2.7,1.5,Color("fff0a3"),-.33)
		5:
			for i in [-1,1,0]:
				var p := Vector2(0,15)
				var v := Vector2.UP.rotated(i*.66)*(45-absi(i)*15)
				var w := v.orthogonal()*.22
				var gem := Color("5efcec") if i==0 else Color("b68eff")
				if level==22:
					gem = Color("ffcc36") if i==0 else Color("ff8937")
				elif level==25:
					gem = Color("e3f9ff") if i==0 else Color("ff609c" if i==-1 else "52baff")
				_poly([p-w*.64,p-w+v*.71,p+v,p+w+v*.71,p+w*.64],gem,Color("73362c" if level==22 else "21376e"),2.)
				_poly([p,p+v*.63,p-w+v*.71,p-w*.64],gem.darkened(.36))
				_poly([p+v,p+v*.63,p+w+v*.71],Color("d8ffff"))
				draw_line(p+v*.54+w*.67,p+v*.2+w*.55,Color("efffff"),1.4,true)
		6:
			for q in [Vector2(-9,0), Vector2(9,5),Vector2(0,11)]:
				draw_circle(q,9,Color("782750"))
				draw_circle(q,7.5,Color("de3b60"))
				draw_circle(q-Vector2(2,2),2.7,Color("ffb4a7"))
			for i in [-1,1,0]:
				var p := Vector2(i*11,-10+abs(i)*6)
				_oval(p,12,8,Color("9dd2f4"))
				_oval(p-Vector2(0,3),12,8,Color("ffffff"))
		7:
			var red := Color("ed3c22")
			_line(Vector2(1,0),Vector2(4,19),Color("723234"),3.)
			var points := [Vector2(0,11),Vector2(-17,10),Vector2(-14,4),Vector2(-23,-7),Vector2(-8,-5),Vector2(-10,-17),Vector2(-4,-12),Vector2(0,-26),Vector2(5,-12),Vector2(12,-16),Vector2(8,-5),Vector2(23,-7),Vector2(14,4),Vector2(17,10)]
			_poly(points,red,Color("773035"),2.)
			for i in [3,5,7,9,11]:
				draw_line(Vector2(0,9),points[i]*.87,Color("ffc85f"),1.6,true)
		8:
			var moon := []
			for i in range(23):
				moon.append(Vector2.from_angle(.81+i*.222)*19)
			for i in range(1,17):
				moon.append(Vector2(9,-4)+Vector2.from_angle(4.29-i*.18)*16)
			_poly(moon,Color("ffe577"),Color("683785"),1.8)
			_oval(Vector2(-14,-4),4,1.7,Color("fffac7"),-1.2)
			var star := []
			for i in range(10):
				star.append(Vector2(11,-6)+Vector2.from_angle(i*PI/5-1.4)*(9 if i%2==0 else 4))
			_poly(star,Color("fff4a4"),Color("c88968"),1.3)
		10:
			for i in range(3):
				var p := Vector2(2*sin(i*5),9-12*i)
				_oval(p,21-5*i,10-i,Color("404544"))
				_oval(p-Vector2(1,1),19-5*i,8-i,Color("99a399"))
				_oval(p-Vector2(2,4),15-5*i,4-i,Color("e0e6bd"))
		11:
			_line(Vector2(0,-25),Vector2(0,22),Color("ffeeb8"),2.)
			_oval(Vector2.ZERO,13,14,Color("764834"))
			_oval(Vector2(0,-1),11,12,Color("ffb943"))
			_oval(Vector2(-4,-6),4,2.5,Color("fffddb"))
			_line(Vector2(-11,7),Vector2(11,7),Color("784137"),3.)
			_oval(Vector2(0,7),4,4,Color("67353a"))
			_leaf(Vector2(0,-12),-.56,19,Color("a8d350"))
		12:
			for j in range(12):
				var a := TAU*j/12
				_oval(Vector2.from_angle(a)*14,10,5,Color("e38a21"),a)
				_oval(Vector2.from_angle(a)*14,9,4,Color("fff44f"),a)
			draw_circle(Vector2.ZERO,12,Color("733d26"),true,-1,true)
			for j in range(7):
				draw_circle(Vector2.from_angle(TAU*j/7)*7,1.6,Color("f8bf57"))
		15:
			_box(Rect2(-7,-6,14,23),5,Color("ffe6ae"))
			_oval(Vector2(0,-4),20,14,Color("722847"))
			_oval(Vector2(-1,-6),18,11,Color("ff7235"))
			_oval(Vector2(-9,-7),4,3,IVORY)
			_oval(Vector2(4,-11),6,3,IVORY)
			_oval(Vector2(10,-3),3,2,IVORY)
		20:
			# Forked coral with rose-pink tips.
			var forks := [[0,18,1,-8],[1,-8,-4,-19],[1,-8,10,-19],[0,6,-15,-2],[-15,-2,-17,-12],[0,11,15,3],[15,3,19,-9],[15,3,24,1],[-15,-2,-23,-3]]
			for coat in range(3):
				for f in forks:
					var d := Vector2(-1,-1) if coat==2 else Vector2.ZERO
					_line(Vector2(f[0],f[1])+d,Vector2(f[2],f[3])+d,Color(["893652","fa635e","ffaca0"][coat]),[9.,6.,2.][coat])
			_oval(Vector2(-3,15),15,5,Color("633752"))
			_oval(Vector2(-4,13),13,4,Color("ffc184"))
		24:
			for i in [-1,1,0]:
				var p := Vector2(14*i,3 if i==1 else -2)
				var a: float = .52*i
				var size := 1.0 if i==0 else .70
				_oval(p,12*size,21*size,Color("155145"),a)
				_oval(p,10*size,19*size,Color("39ad6a"),a)
				_oval(p-Vector2(2,2),5*size,15*size,Color("97dc68"),a)
				for j in range(-1,2):
					draw_circle(p+Vector2(4 if j==0 else 0,9*j).rotated(a)*size,1.7,IVORY,true,-1,true)
			_flower(Vector2(-3,-20),8.5,Color("ff6190"))
		28:
			_oval(Vector2(1,15),23,5,Color("81f6e0"))
			_line(Vector2(-2,-25),Vector2(-2,7),Color("352e5c"),3.)
			_poly([Vector2(-21,5),Vector2(-3,-21),Vector2(-3,4)],Color("ff965f"),Color("493873"))
			_poly([Vector2(0,-24),Vector2(19,3),Vector2(0,5)],IVORY,Color("493873"))
			_poly([Vector2(-22,6),Vector2(23,5),Vector2(12,16),Vector2(-13,16)],Color("ce6749"),Color("352e5c"))
			_line(Vector2(-18,8),Vector2(18,7),IVORY,2.)
		29:
			for i in range(12):
				var v := Vector2.from_angle(i*PI/6)
				var w := v.orthogonal()*5.
				_poly([v*10.-w,v*(26. if i%2==0 else 20.),v*10.+w],Color("ffe270"),Color("9c492b"),1.6)
			draw_circle(Vector2.ZERO,14.,Color("923c35"),true,-1,true)
			draw_circle(Vector2.ZERO,12.,IVORY,true,-1,true)
			draw_circle(Vector2.ZERO,9.,Color("e64c30"),true,-1,true)
			draw_circle(Vector2(-3,-3),3.,Color("ffce6a"),true,-1,true)


func _stone(p: Vector2, s: float, warm: bool) -> void:
	var angle := rng.randf_range(-.22,.22)
	draw_set_transform(p, angle, Vector2(s, s))
	var col := Color("edbe77") if warm else Color("d6cd97")
	var pts := [Vector2(-25,-3),Vector2(-16,-13),Vector2(7,-14),Vector2(22,-9),Vector2(25,3),Vector2(16,11),Vector2(-10,13),Vector2(-23,7)]
	_oval(Vector2(2, 7), 26, 13, Color("614c305e"))
	draw_set_transform(p + Vector2(0, 4)*s, angle, Vector2(s, s))
	_poly(pts, col.darkened(.3), Color("72552f80"))
	draw_set_transform(p, angle, Vector2(s, s))
	_poly(pts, col, Color("72552f66"), 1.4)
	draw_polyline(PackedVector2Array([Vector2(-23,-3),Vector2(-15,-11),Vector2(7,-12),Vector2(19,-8)]), Color("fff0b591"), 2.8, true)
	_oval(Vector2(11,1), 4, 2.6, Color("70614135"))
	_oval(Vector2(4,5), 2, 1.2, Color("70614135"))
	draw_set_transform(Vector2.ZERO)


func _trail() -> void:
	# Loose-pebbled earth in the incoming lanes.
	draw_rect(Rect2(0, 193, 1440, 693), Color("d4914e"))
	draw_rect(Rect2(0, 204, 1440, 592), Color("f0b961"))
	for i in range(22):
		var y := 193 + i*30
		var q := Vector2(1378 + 21*cos(y*.021),y)
		_oval(q, 58, 37, Color("e5a352"))
		_oval(q + Vector2(23,0), 49, 32, Color("a79a3b"))
	for row in range(ROWS):
		var y := _row_center(row)
		_oval(Vector2(1297, y + 6), 107, 40, Color("ffe29061"))
		_oval(Vector2(1312, y + 6), 72, 26, Color("ffeaad46"))
		for i in range(33):
			var pos := Vector2(rng.randf_range(1270, 1383), y + rng.randf_range(-44, 44))
			_oval(pos, rng.randf_range(2,7), rng.randf_range(1,3), Color("c4783a61") if i%2 else Color("fff0a969"), rng.randf_range(-.4,.4))
		for i in range(4):
			_stone(Vector2(rng.randf_range(1280, 1375), y-42 + rng.randf_range(-5, 7)), rng.randf_range(.25,.48), true)
		for i in range(3):
			_tuft(Vector2(1362+rng.randf_range(-14,16),y+rng.randf_range(-40,42)),rng.randf_range(7,13),Color("9c9e35"),Color("dbe760"))
	if level >= 3:
		var tint := Color(PATH_LIGHT[level])
		_wash(Rect2(0,190,1440,654),tint,tint.lightened(.15))
		for row in range(ROWS):
			var y := _row_center(row)
			_oval(Vector2(1311,y+5),79,36,Color("fffbed2b"))
			for i in range(4):
				_stone(Vector2(1282+i*25,y-42+6*sin(i*3+row)),.39,level in [4,7])
	if level == 2:
		_wash(Rect2(0,190,1440,654),Color("5a568dbf"),Color("988ab4b5"))
		for row in range(ROWS):
			var y := _row_center(row)
			_oval(Vector2(1311, y + 6), 74, 34, Color("c3c1ee2f"))
			for i in range(4):
				_stone(Vector2(1279+i*26,y-39+5*sin(5*i+row)),.36,false)


func _nail(p: Vector2) -> void:
	draw_circle(p + Vector2(0,1), 4.4, Color("ffe794"))
	draw_circle(p, 4.2, Color("825339"))
	draw_circle(p - Vector2(.7,.7), 2.9, Color("847a64"))
	draw_circle(p - Vector2(1.3,1.3), 1.4, Color("e6dcb1"))


func _gate() -> void:
	_box(Rect2(-20,183,208,619), 23, Color("739e3d"))
	for i in range(ROWS):
		var y := _row_center(i)
		_box(Rect2(61, y-41, 128, 89), 23, Color("4c893b"))
		_box(Rect2(66, y-42, 128, 86), 21, Color("9ac345"))
		_stone(Vector2(130, y+11), 1.47, false)
		_stone(Vector2(99, y-9), .74, false)
		_stone(Vector2(154, y-16), .61, false)
		_tuft(Vector2(125, y-26), 11, Color("558a39"), Color("e0ec6a"))
		_tuft(Vector2(99, y+32), 9, Color("558a39"), Color("e0ec6a"))
	if level == 2:
		_wash(Rect2(0,180,180,622), Color("20577290"), Color("27548784"))
	elif level >= 3:
		var tint := Color(PATH_LIGHT[level],.67)
		_wash(Rect2(0,180,180,622),tint,tint.lightened(.15))
	_box(Rect2(32,190,64,614),10, Color("35663277"))
	_box(Rect2(32,174,51,635),8, SOIL)
	_box(Rect2(35,174,45,635),6, Color("b36735"))
	_box(Rect2(36,174,36,635),5, Color("e39a4b"))
	_box(Rect2(37,174,7,635),4, Color("ffd976"))
	for i in range(37):
		var p := Vector2(rng.randf_range(45,71), rng.randf_range(175,767))
		_line(p, p+Vector2(-.7,rng.randf_range(10,39)), Color("a7452673"), rng.randf_range(1.1,2.2))
	for i in range(ROWS+1):
		var y := GRASS.position.y + i*CELL.y
		_box(Rect2(17,y-18,83,45),8,Color("435d2d60"))
		_box(Rect2(19,y-23,76,46),6,SOIL)
		_box(Rect2(22,y-19,70,39),4,Color("b65d31"))
		_box(Rect2(22,y-20,70,31),4,Color("f1b257"))
		_line(Vector2(26,y-17),Vector2(87,y-17),Color("ffe187"),4)
		_line(Vector2(26,y+5),Vector2(75,y+5),Color("d3883c"),2)
		_nail(Vector2(76,y-5))
		if level in [6,14,18]:
			_box(Rect2(18,y-25,79,14),7,Color("97c9de"))
			_box(Rect2(18,y-27,79,12),6,Color("f9ffff"))
			for j in range(3):
				draw_circle(Vector2(44+j*18,y-16),6-j,Color("f9ffff"))
		var base := Vector2(101,y+6)
		_leaf(base, -1.58, 22, Color("509d38"))
		_leaf(base, -.45, 23, Color("70b733"))
		_flower(base, 8.5, PETALS[i%5])
	for i in range(10):
		_bush(Vector2(-9 + rng.randf_range(-10,10),i*71+200), rng.randf_range(41,56), i % 3)
	for p in [Vector2(28,225),Vector2(18,365),Vector2(29,422),Vector2(23,582),Vector2(33,679),Vector2(14,754)]:
		if level == 1 and p.y==679:
			p.y -= 42
		_apple(p, rng.randf_range(.83, 1.16))
		_flower(p+Vector2(-10,35), 9, IVORY)
	for i in range(10):
		var p := Vector2(84 + 15*i, 194 + sin(i*2)*5)
		_leaf(p, -2.5, 24 + 5*cos(i), LEAVES[(i+1)%5])
		_leaf(p, -1.4, 23 + 7*sin(i), LEAVES[(i+2)%5])
		if i%3 == 1:
			_flower(p, 8, PETALS[i%5])


func _lawn() -> void:
	# Turf, a narrow raised edge, then the individual grass squares.
	rng.seed = 3319 + level * 590
	var dark := Color(PALETTE[level][0])
	var pale := Color(PALETTE[level][1])
	var shade := Color(PALETTE[level][2])
	var rim := Color(PALETTE[level][3])
	var highlight := Color("e3faff") if level in COOL_TONES else Color("fff796")
	_box(Rect2(GRASS.position + Vector2(2, 6), GRASS.size).grow(11), 21, Color("61412944"))
	_box(GRASS.grow(10), 20, rim.darkened(.36))
	_box(GRASS.grow(7), 17, rim)
	_box(GRASS.grow(5), 16, pale)
	_box(GRASS.grow(2), 11, dark.darkened(.3))
	for y in range(ROWS):
		for x in range(COLS):
			var r := Rect2(GRASS.position + Vector2(x,y) * CELL, CELL)
			var lighter := (x + y) % 2 == 0
			var col := pale if lighter else dark
			col = col.lerp(shade, y*.041)
			col = col.lerp(Color("fff0a1"), rng.randf_range(.0,.075))
			_box(r.grow(-.7), 7, col.darkened(.13))
			_box(Rect2(r.position + Vector2(.8,.6),CELL - Vector2(1.6,5.2)), 6, col.lerp(highlight,.45))
			_box(Rect2(r.position + Vector2(1.0,3.1),CELL - Vector2(2.0,8.1)), 6, col)
			_wash(Rect2(r.position + Vector2(2.0,4),CELL - Vector2(4,10)),Color("fff7a714"),Color("3f973009"))
			_patch(r.position, col)
	for i in range(42):
		var x := rng.randf_range(185,1255)
		var y := 208 if i%2 == 0 else 786
		_tuft(Vector2(x, y),rng.randf_range(5,13),rim.darkened(.1),pale)
	for row in range(ROWS):
		var y := _row_center(row)
		for i in range(4):
			var q := Vector2(1267 + rng.randf_range(-3, 5), y + rng.randf_range(-41, 42))
			_tuft(q, rng.randf_range(6,12),rim,pale)
		_flower(Vector2(1266, y + 39), 6.5, IVORY)


func _patch(p: Vector2, color: Color) -> void:
	var shade := color.lerp(Color("458c34"), .42)
	var light := color.lerp(Color("bbfede") if level == 2 else Color("fcff90"), .54)
	if level >= 3:
		shade = color.lerp(Color(PALETTE[level][3]), .52)
		light = color.lerp(Color("eafff7") if level in COOL_TONES else Color("fff192"), .54)
	for i in range(4):
		var q := p + Vector2(rng.randf_range(18,89), rng.randf_range(14,82))
		var s := rng.randf_range(5, 15)
		var speck := Color("ebfa9450") if i % 2 else Color("69a3462a")
		if level >= 3:
			speck = Color(light,.31) if i%2 else Color(shade,.37)
		_oval(q,s,s*.44,speck, -.16)
		_oval(q+Vector2(s*.6, -s*.27),s*.45,s*.3,speck, -.16)
	for i in range(9):
		var q := p+Vector2(rng.randf_range(9,100), rng.randf_range(11,84))
		_oval(q, rng.randf_range(1.7, 3.8), rng.randf_range(.94,1.7), light if i%2 else shade, rng.randf_range(-.85,.45))
	for i in range(3):
		var q := p + Vector2(rng.randf_range(13,96), rng.randf_range(14,30) if i==0 else rng.randf_range(60,85))
		_tuft(q, rng.randf_range(5.2,10.5), shade,light)
	if rng.randf() < .35:
		var q := p + Vector2(rng.randf_range(12,24) if rng.randf()<.5 else rng.randf_range(81,92),rng.randf_range(16,31) if rng.randf()<.5 else rng.randf_range(65,80))
		_flower(q, rng.randf_range(4, 6.5), PETALS[rng.randi_range(0,4)], true)
		if rng.randf() < .32:
			_flower(q + Vector2(8,4), 3.8, IVORY, true)


func _foreground() -> void:
	for i in range(18):
		_bush(Vector2(i * 88, 874 + rng.randf_range(-8,12)), rng.randf_range(64,79), i % 2)
	for i in range(14):
		_bush(Vector2(i * 115, 912 + rng.randf_range(-17,13)), rng.randf_range(50,76), i%3)
	for i in range(29):
		var p := Vector2(18 + 50 * i, rng.randf_range(819,898))
		_leaf(p, -2.4, rng.randf_range(20, 41), LEAVES[i%5])
		_leaf(p, -1.13, rng.randf_range(24, 39), LEAVES[(i+2)%5])
		_flower(p, rng.randf_range(8, 13), PETALS[i%5])
		_flower(p+Vector2(15,5), rng.randf_range(5, 8), IVORY)
	for p in [Vector2(1414,234),Vector2(1390,436),Vector2(1396,681),Vector2(1336,801),Vector2(78,820),Vector2(108,849)]:
		_apple(p, rng.randf_range(.84,1.35))
		_flower(p+Vector2(10,36), 9, Color("ffbc69"))
		_flower(p+Vector2(-5,46), 8, IVORY)
