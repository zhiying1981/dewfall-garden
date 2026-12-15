extends RefCounted
## Small permanent upgrades, centred on the shop's round display plinth.
const INK := Color("183f36")
const UMBER := Color("723f29")
const GOLD := Color("ffd25e")
const GLOW := Color("fff6b5")
const ICE := Color("c9fbff")
const PLUM := Color("383365")
const AQUA := Color("15596a")
const SHINE := [Vector2(14,-18),Vector2(-12,-13),Vector2(16,-26),Vector2(22,-15),Vector2(15,-5),Vector2(-16,-17)]


static func draw(c, slot: int, p: Vector2, scale_factor: float, t: float) -> void:
	if slot<0 or slot>=SHINE.size() or scale_factor<=0:
		return
	var swing := sin(t*2.7+slot)
	var center := p+Vector2(0,1.3*swing*scale_factor)
	var angle := 0.068*swing if slot==1 else 0.0
	c.draw_set_transform(center,angle,Vector2.ONE*scale_factor)
	match slot:
		0: _can(c)
		1: _chime(c)
		2: _sunpot(c,center,scale_factor,t)
		3: _wreath(c)
		4: _medal(c)
		5: _crystal(c)
	c.draw_set_transform(Vector2.ZERO)
	var point: Vector2 = SHINE[slot]
	c.glint(center+point.rotated(angle)*scale_factor,(4.6+1.5*sin(t*4.1+slot))*scale_factor,Color.WHITE)


static func _can(c) -> void:
	# A brass grip and sprinkler on a turquoise enamel watering can.
	c.draw_arc(Vector2(-11,-1),21,PI*0.97,TAU+0.2,28,INK,11,true)
	c.draw_arc(Vector2(-11,-1),21,PI*0.97,TAU+0.2,28,Color("e49b48"),5.6,true)
	c.draw_arc(Vector2(-11,-1),21,3.65,4.84,12,GLOW,1.9,true)
	c.poly([6,9,26,-12,32,-5,12,25],Color("349696"),INK,2.7)
	c.poly([11,9,26,-9,28,-6,12,16],Color("99f0dc"))
	c.poly([23,-9,19,-19,27,-24,39,-12,35,-5,29,-4],GOLD,UMBER,2.5)
	c.poly([22,-18,27,-21,34,-14,26,-12],GLOW)
	c.poly([-32,-5,-26,-10,8,-10,15,-5,13,23,8,29,-24,29,-30,24],Color("258884"),INK,3)
	c.poly([-29,-4,11,-5,9,17,5,23,-22,23,-27,19],Color("59d1b4"))
	c.poly([-29,-3,-20,-4,-21,21,-26,18],Color("9ef3c7"))
	c.poly([-32,-8,-27,-12,10,-12,16,-8,14,-3,-32,-2],Color("a3f0ca"),INK,2.4)
	c.line2(-25,3,-24,12,Color.WHITE,2.5)
	c.poly([-9,-1,-1,9,0,14,-3,19,-9,21,-15,19,-18,14,-17,9],Color("41c9f2"),AQUA,2.1)
	c.poly([-9,3,-4,9,-5,15,-11,17,-15,14,-14,9],ICE)
	c.ring(Vector2(-12,10),2.3,Color.WHITE)
	c.poly([34,-34,38,-29,38,-25,35,-23,31,-25,31,-29],Color("58d7f6"),AQUA,1.7)
	c.ring(Vector2(26,-33),2.7,Color("61ddec"),AQUA,1.3)


static func _chime(c) -> void:
	c.ring(Vector2(0,-31),6.6,GOLD,UMBER,2.5)
	c.ring(Vector2(0,-31),2.7,UMBER)
	c.poly([-3,-21,-14,-31,-31,-31,-28,-22,-18,-17,-7,-17],Color("72bc49"),INK,2.4)
	c.poly([-25,-29,-16,-29,-6,-22,-19,-23],Color("c8ed70"))
	c.poly([3,-23,16,-33,30,-32,26,-22,13,-17,5,-17],Color("69c698"),INK,2.4)
	c.line2(8,-22,23,-29,Color("caff9c"),2)
	c.line2(0,8,0,24,UMBER,3.6)
	c.poly([-27,7,-22,0,-20,-13,-14,-21,-7,-25,7,-25,14,-21,20,-13,22,0,27,7],Color("1b8b92"),INK,3)
	c.poly([-22,5,-19,-4,-17,-13,-11,-19,0,-23,9,-20,14,-12,15,-4,19,4],Color("64ddcc"))
	c.poly([-17,1,-15,-11,-10,-18,-5,-20,-9,-10,-10,-1],Color("b8f9d5"))
	c.poly([-27,4,27,4,29,9,26,13,-26,13,-29,9],Color("f6aa3c"),UMBER,2.7)
	c.line2(-24,7,20,7,GLOW,2.7)
	c.poly([0,-16,8,-6,0,2,-8,-6],GOLD,UMBER,2.1)
	c.poly([0,-13,0,-5,-5,-6],GLOW)
	c.poly([0,15,8,25,9,30,6,35,0,38,-6,35,-9,30,-8,25],Color("38b6e3"),AQUA,2.3)
	c.poly([0,19,5,25,5,31,0,34,-5,31,-5,26],Color("81edfa"))
	c.ring(Vector2(-3,27),2.1,Color.WHITE)
	for d in [-1,1]:
		c.line2(20*d,14,20*d,21,UMBER,2.3)
		c.ring(Vector2(20*d,24),4.2,GOLD,UMBER,1.8)


static func _sunpot(c, center: Vector2, size: float, t: float) -> void:
	var sun := center+Vector2(0,-14*size)
	for j in 10:
		c.draw_set_transform(sun,j*TAU/10.0+0.07*sin(t*2.0),Vector2.ONE*size)
		c.poly([-4,-15,0,-25,4,-15],Color("ffa239"),UMBER,1.9)
	c.draw_set_transform(center,0,Vector2.ONE*size)
	c.ring(Vector2(0,-14),17.6,Color("f5962d"),UMBER,2.7)
	c.ring(Vector2(-1,-16),14.9,Color("ffe570"))
	c.draw_arc(Vector2(-1,-16),11.5,3.32,4.29,12,GLOW,3,true)
	for d in [-1,1]:
		c.ring(Vector2(6.4*d,-15),2.1,UMBER)
		c.poly([1*d,6,12*d,-5,23*d,-11,36*d,-11,32*d,-1,22*d,7],Color("67b956"),INK,2.5)
		c.poly([8*d,4,23*d,-8,33*d,-9,27*d,-5],Color("c5ec75"))
		c.line2(13*d,4,25*d,-3,INK,1.6)
	c.draw_arc(Vector2(0,-13),3.8,0.15,PI-0.15,9,UMBER,1.8,true)
	c.poly([-23,10,23,10,18,32,13,35,-13,35,-18,32],Color("c85e38"),UMBER,2.8)
	c.poly([-20,14,17,14,11,29,-13,29],Color("f28a4a"))
	c.poly([-28,6,-24,3,24,3,28,6,27,14,-27,14],Color("ffaa58"),UMBER,2.7)
	c.line2(-23,7,10,7,Color("ffdf8a"),2.6)
	c.poly([0,20,-6,17,-10,21,-9,25,0,31,9,25,10,21,6,17],Color("fff190"),UMBER,1.8)


static func _wreath(c) -> void:
	# A living crown holds the heart-shaped ruby in a pair of leafy branches.
	for d in [-1,1]:
		c.poly([d*7,19,d*20,4,d*33,2,d*39,6,d*32,16,d*22,20],Color("55b986"),INK,2.4)
		c.poly([d*8,18,d*30,5,d*36,6,d*28,10],Color("a3f273"))
		c.poly([d*16,10,d*18,-8,d*27,-23,d*37,-26,d*36,-14,d*29,-3],Color("5abc61"),INK,2.4)
		c.line2(d*23,0,d*32,-19,Color("c4f26d"),2.7)
		c.poly([d*5,-8,d*5,-23,d*17,-34,d*21,-25,d*17,-10],Color("9ddd55"),INK,2.5)
	c.poly([-31,-5,-15,4,0,-12,15,4,31,-5,25,23,0,31,-25,23],Color("e79b32"),UMBER,2.8)
	c.poly([-28,0,-14,8,0,-7,14,8,28,0,22,17,0,24,-22,17],Color("ffe375"))
	c.poly([-26,19,0,25,26,19,25,27,0,33,-25,27],GOLD,UMBER,2.5)
	c.poly([0,-15,-7,-21,-15,-19,-20,-11,-18,-2,0,15,18,-2,20,-11,15,-19,7,-21],Color("db3659"),Color("69223d"),2.9)
	c.poly([0,-11,-8,-18,-15,-15,-17,-8,-11,-2,0,5,15,-9,12,-17,7,-17],Color("ff7f80"))
	c.poly([-9,-16,-14,-13,-14,-8,-7,-11],Color("ffe1c9"))
	c.ring(Vector2(0,22),5.6,Color("64e1bd"),INK,2)
	c.ring(Vector2(-1.5,21),1.7,Color.WHITE)


static func _medal(c) -> void:
	c.poly([-29,-35,-7,-35,11,-8,-7,4],Color("e4484a"),UMBER,2.8)
	c.poly([-21,-33,-15,-33,0,-10,-5,-7],Color("ffb559"))
	c.poly([6,-35,28,-35,9,-2,-10,-6],Color("df414b"),UMBER,2.8)
	c.poly([13,-33,20,-33,6,-8,-1,-10],Color("ffae51"))
	for d in [-1,1]:
		c.poly([d*15,0,d*38,-8,d*36,3,d*29,6,d*34,8,d*28,15,d*18,16],GOLD,UMBER,2.5)
		c.line2(d*21,4,d*34,-2,GLOW,2.4)
	c.ring(Vector2(0,9),26,Color("e9872e"),UMBER,3)
	c.ring(Vector2(0,7),23.8,GOLD)
	c.ring(Vector2(0,8),19.4,Color("d0473c"),UMBER,2.1)
	c.ring(Vector2(0,6),16.5,Color("ed5b44"))
	c.poly([0,-9,5,2,17,3,8,12,10,23,0,17,-10,23,-8,12,-17,3,-5,2],Color("ffde58"),UMBER,2.3)
	c.poly([0,-6,0,9,-14,5,-4,4],GLOW)
	c.poly([0,9,14,5,7,11,8,19],Color("f8ae36"))
	c.poly([0,9,-8,19,0,15],GLOW)


static func _crystal(c) -> void:
	c.poly([0,-38,25,-19,30,7,0,37,-30,7,-25,-19],Color("6d56bc"),PLUM,3)
	c.poly([0,-35,0,-19,-15,-8,-23,-18],Color("b8afff"))
	c.poly([0,-35,23,-18,15,-8,0,-19],Color("aa6eed"))
	c.poly([-23,-16,-15,-7,-14,7,-28,5],Color("6ed8f6"))
	c.poly([23,-16,28,5,14,7,15,-7],Color("5944a7"))
	c.poly([-27,8,-13,10,0,33],Color("9c9cf7"))
	c.poly([0,33,13,10,27,8],Color("473788"))
	c.poly([0,-21,16,-8,14,10,0,30,-14,10,-16,-8],Color("58c7f6"),PLUM,2.3)
	c.poly([-14,-7,0,-18,13,-7,3,-2,-11,6],Color("a4f7ff"))
	c.poly([-12,9,12,9,0,26],Color("678cea"))
	c.poly([4,-18,-11,4,-2,3,-5,19,12,-5,2,-4],GOLD,Color("674140"),2.2)
	c.poly([2,-12,-8,2,0,0,-2,10,7,-2,0,-2],GLOW)
	for d in [-1,1]:
		c.poly([d*31,-16,d*37,-10,d*32,-3,d*28,-10],Color("a988ef"),PLUM,1.9)
