extends "res://costumes.gd"

var toast := ""
var toast_time := 0.0
var motes: Array[Dictionary] = []
var bonuses: Array[Dictionary] = []
var money_flash := 0.0
var carrying := false
var blasts: Array[Dictionary] = []
var fallen: Array[Dictionary] = []

var magic: Array[Dictionary] = []

func _ability(kind: int, start: Vector2, end: Vector2) -> void:
	magic.append({"kind":kind,"a":start,"b":end,"age":0.0})

func _enemy_fx(kind: int, at: Vector2) -> void:
	_ability(200+kind,at,at)

func _flash(fx: Dictionary, f: float) -> void:
	var p: Vector2 = fx.b
	if fx.kind>=200:
		var enemy: int = fx.kind-200
		var tint := Color("ff7b64")
		if enemy==Run.QUEEN: tint = CYAN
		elif enemy==Run.WIZARD: tint = Color("e6b2ff")
		elif enemy==Run.MAGMA: tint = Color("ff9e37")
		elif enemy==Run.STORM: tint = Color("8decff")
		elif enemy==Run.EMPEROR: tint = Color("af9fff")
		elif enemy==Run.MEDIC: tint = Color("8cffa3")
		elif enemy==Run.THIEF: tint = GOLD
		draw_arc(p,22+36*f,0,TAU,34,Color(tint,1.0-f),4,true)
		for j in range(6):
			var v := Vector2.RIGHT.rotated(j*TAU/6+f*0.65)
			if enemy==Run.STORM:
				var angle := v.angle()+f*2.3
				draw_arc(p,22+4*j+f*23,angle,angle+1.7,18,Color(tint,1-f),3,true)
			elif enemy==Run.EMPEROR:
				var offset := v*(27+24*f)
				draw_line(p+offset,p+offset.rotated(TAU/6),Color(tint,1-f),5,true)
				glint(p+offset,7,Color("fffcc8"))
			elif enemy==Run.MAGMA:
				ring(p+v*(22+f*25)-Vector2(0,f*46),9*(1-f),Color("ffed6c"),Color("fc6328"),2)
			elif enemy==Run.BOSS:
				var foot := p+v*31+Vector2(0,20)
				var spike := foot+Vector2(v.x*10,-maxf(1.0,66*sin(f*PI)))
				draw_colored_polygon(PackedVector2Array([foot-Vector2(7,0),foot+Vector2(7,0),spike]),Color("923662"))
			else:
				glint(p+v*(20+30*f),8*(1-f),tint)
	elif fx.kind>=100:
		var k: int = fx.kind-100
		var tint := Color(PLANT_COLORS[k])
		var r := Run.BOARD
		draw_rect(r,Color(tint,0.15*(1-f)))
		for n in range(18):
			var off := Vector2(r.position.x+35.0+fmod(n*169.0+sin(8*f+n)*18.0,997.0),r.position.y+fposmod(n*151.0+f*178,518.0)+23)
			var radius := 12.0*sin(f*PI)
			if k==20:
				ring(off,radius+4,Color("87dcff99"),Color("f0ffff"),2)
				glint(off-Vector2(4,5),4,Color.WHITE)
			elif k in [25,26,27]:
				draw_arc(off,2+radius*2,0,TAU,18,Color(tint,1-f),3,true)
				draw_arc(off,6+radius*3,PI*f,PI*f+3.6,18,Color(tint,1-f),3,true)
			elif k in [3,16]:
				for line in range(3):
					var axis := Vector2.RIGHT.rotated(line*PI/3+f*2.1)*radius
					draw_line(off-axis,off+axis,CYAN,3,true)
			elif k in [0,7,15,23]:
				dew_icon(off,radius+1)
			elif k in [4,10,17,19,21,29]:
				draw_line(off-Vector2(27,46),off,Color(1,0.5,0.14,1.0-f),7,true)
				ring(off,radius*0.8,Color("ffb637"),Color("eb6338"),2)
			elif k in [2,9,13,22,28]:
				draw_line(off-Vector2.RIGHT*radius,off+Vector2.RIGHT*radius,Color("d5ffaf"),5,true)
				draw_line(off-Vector2.UP*radius,off+Vector2.UP*radius,Color("d5ffaf"),5,true)
			elif k in [1,6,12,24]:
				off.x = 180+1100.0*f+(n%3)*43.0
				off.y = Run.row_y(n/3)+sin(n+f*7)*13
				draw_line(off-Vector2(46,0),off,Color(tint,0.8),9,true)
				ring(off,radius,Color("ff643b") if k==1 else Color("baed4d"),BROWN,2)
			else:
				glint(off,radius+1,tint)
		for j in range(3):
			var at := r.position.x+(f*1.25-j*0.1)*r.size.x
			if at>r.position.x and at<r.end.x:
				line2(at,r.position.y,at,r.end.y,Color(tint,0.46*(1-f)),8)
				for n in range(6):
					glint(Vector2(at,Run.row_y(n)+sin(n*3+f*20)*34),10,tint)
	elif fx.kind==29:
		var origin: Vector2 = fx.a
		var fade := 1.0-f
		var direction := (p-origin).normalized()
		var cross := direction.orthogonal()
		draw_line(origin,p,Color(1.0,0.45,0.12,0.48*fade),24*fade+1,true)
		draw_line(origin,p,Color(1.0,0.78,0.12,0.92*fade),12*fade+1,true)
		draw_line(origin,p,Color(1.0,1.0,0.8,fade),4*fade+1,true)
		for j in 8:
			var spot: Vector2 = origin.lerp(p,(j+f)/8.0)+cross*sin(j*2+f*9)*12
			glint(spot,9*fade,Color("fff8ad"))
	elif fx.kind==18:
		for i in range(5):
			var c := Color.from_hsv(0.16*i,0.53,1.0,1.0-f)
			line2(fx.a.x,fx.a.y+i*3-6,p.x,p.y+i*3-6,c,3)
		glint(p,22*(1.0-f),Color.WHITE)
	elif fx.kind==19:
		var pos: Vector2 = fx.a.lerp(p,minf(1,f*4))
		line2(pos.x-55,pos.y-66,pos.x,pos.y,Color(0.87,0.68,1,1-f),20)
		star(pos,25*(1-f),true,fx_time*7)
		if f>0.25: draw_arc(p,103*sqrt(f-0.25),0,TAU,36,Color(1,0.76,1,1-f),7,true)
	elif fx.kind==16:
		draw_circle(p,114*f,Color(0.4,0.93,1,0.28*(1-f)))
		for i in range(9):
			glint(p+Vector2.RIGHT.rotated(i*TAU/9)*113*f,13*(1-f),CYAN)

func _magic_fx() -> void:
	for fx in magic:
		var t: float = fx.age/0.42
		var p: Vector2 = fx.b
		if fx.kind in [18,29]: continue
		if fx.kind>=16:
			_flash(fx,t)
		elif fx.kind==Run.COTTON:
			var pos := p+Vector2(0,-t*39-15)
			var light := Color(0.55,1,0.68,1-t)
			draw_arc(p,22+t*16,0,TAU,30,light,3,true)
			line2(pos.x-10,pos.y,pos.x+10,pos.y,light,7)
			line2(pos.x,pos.y-10,pos.x,pos.y+10,light,7)
		elif fx.kind==Run.LAVA:
			draw_circle(p,99*sqrt(t),Color(1,0.32,0.06,0.24*(1-t)))
			for size in [68,112]:
				draw_arc(p,size*sqrt(t),0,TAU,42,Color(1,0.78,0.26,1-t),7*(1-t)+1,true)
		else:
			var pts := PackedVector2Array([fx.a])
			var axis: Vector2 = (p-fx.a).normalized().orthogonal()
			for j in range(1,10):
				pts.append(fx.a.lerp(p,0.1*j)+axis*(1 if j%2 else -1)*9*cos(7*t+2*j))
			pts.append(p)
			draw_polyline(pts,Color(0.15,0.64,1,0.76*(1-t)),9,true)
			draw_polyline(pts,Color(1,1,0.66,1-t),3,true)
			glint(p,16*(1-t),Color("fff382"))

func _explode_fx(at: Vector2) -> void:
	blasts.append({"at":at,"age":0.0})
	if profile.skins[Run.PEPPER]!=0:
		_burst(at,Color("b79fff") if profile.skins[Run.PEPPER]==1 else Color("ffec72"),22)

func _skin_aura(style: int, at: Vector2, intensity: float) -> void:
	# 近战、生产和治疗动作也显示与衣橱相同的星光或蜜滴。
	var tint := Color("c5b3ff") if style==1 else Color("ffdf6b")
	for j in range(4):
		var pos := at+Vector2.RIGHT.rotated(0.7+j*PI*0.5+(1-intensity)*1.4)*(38+15*(1-intensity))
		if style==1:
			glint(pos,9*intensity,tint)
			glint(pos,5*intensity,Color.WHITE)
		else:
			ring(pos,6*intensity,tint,Color("b96521"),1)
			ring(pos-Vector2(1.5,1.5),2*intensity,Color.WHITE)

func _fall_fx(at: Vector2, kind: int, offset: float) -> void:
	fallen.append({"at":at,"kind":kind,"age":0.0,"t":fx_time+offset})

func _draw_falls() -> void:
	for d in fallen:
		var f: float = d.age / (0.75 if Run.is_boss(d.kind) else 0.54)
		var at: Vector2 = d.at + Vector2(29*f,35 - sin(PI*f)*31 + 10*f)
		var zoom: float = (1.0-f*f)*(1.0 if d.kind>=3 else 0.91)
		if f < 0.95:
			_zombie(d.kind,at,zoom,d.t+f*0.32,1)
		for j in range(4):
			var point: Vector2 = d.at + Vector2.RIGHT.rotated(j*PI*0.5+f*2.4)*(20.0+f*24.0)
			glint(point+Vector2(10,-f*37),sin(PI*f)*(7+j),Color("fff6bf"))

func _draw_blasts() -> void:
	for blast in blasts:
		var f: float = blast.age/0.63
		var c: Vector2 = blast.at
		var e := 1.0-pow(1.0-f,3.0)
		draw_circle(c,e*153,Color(1.0,0.45,0.08,0.30*(1-f)),true,-1,true)
		draw_arc(c,e*167,0,TAU,72,Color(1.0,0.87,0.31,1.0-f),maxf(1,11*(1-f)),true)
		for j in range(11):
			var dir := Vector2.RIGHT.rotated(j*TAU/11.0+0.12)
			var p := c+dir*e*(79.0+12*(j%3))
			var sz := (46+8*(j%2))*sin(PI*pow(f,0.63))
			ring(p,sz,Color(0.94,0.2,0.06,0.86*(1-f)))
			ring(p-dir*10,sz*0.79,Color(1,0.63,0.06,0.93*(1-f)))
			line2(p.x,p.y,p.x+dir.x*e*56,p.y+dir.y*e*56,Color(1,0.97,0.67,1-f),maxf(1,8*(1-f)))
		if f<0.70:
			ring(c,85*sin(PI*f/0.70),Color(1,0.88,0.25,0.95))
			glint(c,75*sin(PI*f/0.7),Color("fffddd"))


func _message(s: String) -> void:
	toast = s
	toast_time = 1.9

func _burst(at: Vector2, tint: Color, count: int) -> void:
	for i in range(count):
		var velocity := Vector2(randf_range(-92,92),randf_range(-160,8))
		motes.append({"pos":at, "vel":velocity, "color":tint,"life":randf_range(0.22,0.59), "big":i%4==0})

func _bonus(at: Vector2, n: int) -> void:
	bonuses.append({"pos":at,"life":1.0,"n":n})
	money_flash = 1.0
	_burst(at,Color("93edff"),6)

func _tick_fx(dt: float) -> void:
	fx_time += dt
	for j in range(magic.size()-1,-1,-1):
		magic[j].age += dt
		if magic[j].age>=0.42:
			magic.remove_at(j)
	for i in range(blasts.size()-1,-1,-1):
		blasts[i].age += dt
		if blasts[i].age>=0.63:
			blasts.remove_at(i)
	for i in range(fallen.size()-1,-1,-1):
		fallen[i].age += dt
		if fallen[i].age >= (0.75 if Run.is_boss(fallen[i].kind) else 0.54):
			fallen.remove_at(i)
	money_flash = maxf(0,money_flash - dt * 3.6)
	toast_time = maxf(0,toast_time-dt)
	for i in range(motes.size()-1,-1,-1):
		var f: Dictionary = motes[i]
		f.life -= dt
		f.vel.y += dt*330
		f.pos += f.vel*dt
		if f.life <= 0:
			motes.remove_at(i)
	for i in range(bonuses.size()-1,-1,-1):
		var b: Dictionary = bonuses[i]
		b.life -= dt
		if b.life <= 0:
			bonuses.remove_at(i)

func _effects() -> void:
	for f in motes:
		if f.big:
			glint(f.pos,minf(8,f.life*35.0),f.color)
		else:
			ring(f.pos,minf(4.5,f.life*16.0),f.color)
	for d in run.drops:
		dew_icon(d.pos,20+sin(fx_time*5.0)*1.5,true)
		glint(d.pos+Vector2(16,-19),6+2*cos(fx_time*5.0),Color.WHITE)
	for b in bonuses:
		var t: float = 1.0-b.life
		var dest: Vector2 = b.pos.lerp(Vector2(75,74),minf(1,t*t*1.5))
		dest.y -= sin(PI*t)*44
		if t < 0.8:
			dew_icon(dest,14)
		label("+%d" % b.n,b.pos.x,b.pos.y-19-t*55,25,Color("c1fbff"),true,7,Color("195763"))

func _card(slot: int) -> void:
	var pitch := 900.0/maxi(6,run.hand.size())
	var w := pitch-8
	var r := Rect2(166+slot*pitch,17,w,114)
	if slot>=run.hand.size():
		box(r,Color("17453094"),18,Color("99c17090"),2)
		label("空位",r.get_center().x,73,17,Color("deedc8"),false)
		return
	var i: int = run.hand[slot]
	areas["plant%d" % i] = r
	var chosen := selected==i
	var cd: float = run.special_cd[i] if ultimate else run.cooldown[i]
	var price: int = Plants.SKILL_COST if ultimate else Plants.COST[i]
	var can: bool = not ultimate or run.evolved[i]
	var ready := cd<=0 and (run.free_dew or run.dew>=price) and can
	var color := Color(PLANT_COLORS[i])
	if not ready:
		color = color.lerp(Color("969b8b"),0.58)
	if r.has_point(pointer) or chosen:
		r = shift(r,-3)
		color = color.lightened(0.13)
	if chosen or (ultimate and ready):
		box(r.grow(4),GOLD,22)
	tile(r,color,Color("be914a") if ready else Color("92946f"),17,6)
	var p := r.position
	ring(p+Vector2(17,16),12,TEAL)
	label(str(slot+1),p.x+17,p.y+16,15,Color.WHITE)
	var name_text: String = Plants.SKILL[i] if ultimate else Plants.NAMES[i]
	label(name_text,p.x+w/2+11,p.y+17,16 if ultimate else 18,INK)
	_flower(i,p+Vector2(w*0.26,94),minf(w/160.0,0.81),clock*0.9+i)
	var mid := p.x+w*0.735
	if run.evolved[i]:
		label("进化",mid,p.y+47,16,Color("782d92"))
	else:
		label("Lv.%d" % run.ranks[i],mid,p.y+47,15,TEAL)
	if can:
		box(Rect2(mid-26,p.y+62,54,29),CREAM,13,Color("bba777"),1)
		dew_icon(Vector2(mid-15,p.y+77),8)
		label("0" if run.free_dew else str(price),mid+8,p.y+76,16,INK if run.free_dew or run.dew>=price else Color("ac372b"))
	else:
		icon("lock",Vector2(mid,p.y+76),0.59)
	if cd>0:
		var progress: float = 1.0-cd/(run.special_interval if ultimate else run.interval[i])
		box(Rect2(p.x+9,p.y+100,w-18,6),INK,3)
		box(Rect2(p.x+9,p.y+100,maxf(3,(w-18)*progress),6),GOLD if ultimate else CYAN,3)
	elif run.evolved[i] and run.special_cd[i]==0:
		glint(p+Vector2(14,41),7,Color("fff992"))
	if chosen:
		ring(p+Vector2(w-4,4),13,TEAL,CREAM,2)
		icon("check",p+Vector2(w-4,4),0.52,Color.WHITE)

func _toolbar() -> void:
	tile(Rect2(15,17,140,114),Color("e4f9dd"),Color("89bd86"),21,6)
	dew_icon(Vector2(47,71),20+money_flash*3)
	label("露珠",105,46,20,TEAL)
	label("∞" if run.free_dew else str(run.dew),104,84,41 if run.free_dew else (32 if run.dew<1000 else 24),INK)
	for i in range(maxi(6,run.hand.size())):
		_card(i)
	var spade := Rect2(1073,17,86,114)
	areas["plant%d"%Run.SHOVEL] = spade
	if spade.has_point(pointer) or selected==Run.SHOVEL:
		spade = shift(spade,-4)
	if selected==Run.SHOVEL:
		box(spade.grow(5),GOLD,20)
	tile(spade,Color("fff2d1"),Color("c48c56"),18,6)
	icon("shovel",spade.get_center()+Vector2(2,-10),0.92)
	label("铲子",spade.get_center().x,spade.position.y+89,19)
	ring(spade.position+Vector2(18,18),12,TEAL)
	label("X",spade.position.x+18,spade.position.y+17,15,Color.WHITE)
	option("guide",Rect2(1172,17,56,54),"","book",false,26)
	option("music",Rect2(1237,17,56,54),"","sound" if music else "mute",false,26)
	option("speed",Rect2(1302,17,56,54),str(speed)+"×","",speed==2,23)
	option("pause",Rect2(1367,17,56,54),"","pause",true,26)
	option("super_mode",Rect2(1172,86,251,45),"取消大招   Q" if ultimate else "进化大招   Q","upgrade",ultimate,19)
	# 关卡信息与进度
	var band := Color("163e34ee")
	box(Rect2(43,155,323,48),band,22,Color("79a95e"),2)
	var stage_text := "无尽" if run.endless else "第 %d 关" % (run.level+1)
	var garden_text: String = "守住 %d 波" % run.cleared if run.endless else Run.TITLES[run.level]
	if run.mode=="practice":
		stage_text = "试玩 %d 关"%(run.level+1)
	elif run.mode!="":
		stage_text = "试验场" if run.mode=="lab" else run.title()
		garden_text = "投放僵尸  T" if run.mode=="lab" else ("第 %d 关" % (run.level+1) if run.mode=="random" else "第 %d / %d 波" % [run.wave+1,run.total_waves])
		if run.mode=="limit":
			garden_text = "已种 %d / 12 株"%run.plants.size()
		elif run.mode=="fusion":
			garden_text = "融合 %d / 3 种"%mini(3,run.discoveries.size())
		if run.mode=="lab":
			areas["targets"] = Rect2(43,155,323,48)
			box(Rect2(182,161,177,36),GOLD,16)
	label(stage_text,112,178,20,GOLD)
	label(garden_text,269,178,20,INK if run.mode=="lab" else CREAM)
	line2(177,166,177,192,Color("67926a"),2)
	_wave_meter(band)
	box(Rect2(1073,155,324,48),band,22,Color("79a95e"),2)
	var guards := run.fans.count(0.0)
	fan(Vector2(1110,178),0.32+clock*0.4,0.46)
	label("%d / %d" % [guards,Run.ROWS],1165,178,22,CREAM)
	line2(1223,166,1223,192,Color("67926a"),2)
	label("击退  %d" % run.kills,1308,178,21,CREAM)

func _flag(p: Vector2, passed: bool, current: bool, factor: float = 1.0) -> void:
	draw_set_transform(p,0,Vector2.ONE*factor)
	var c := Color("ffd25e") if passed else (Color("ff754b") if current else Color("c0d2a9"))
	line2(0,6,0,-19,INK,5)
	line2(0,6,0,-19,Color("fff3bc"),2.5)
	poly([0,-19,18,-19,13,-12,18,-5,0,-5],c,INK,2)
	ring(Vector2(0,5),4.7,c,INK,1.8)
	draw_set_transform(Vector2.ZERO)

func _wave_meter(band: Color) -> void:
	var count: int = run.total_waves
	var n := run.wave+1
	box(Rect2(399,155,642,48),band,22,Color("79a95e"),2)
	if run.mode=="lab":
		label("自由试验   ·   "+Run.WEATHER_NAMES[run.weather]+"   ·   按 S 查看战斗统计",720,178,20,CREAM)
		areas["stats"] = Rect2(399,155,642,48)
		return
	var text: String
	if run.stage == Run.Stage.GROW:
		text = "发育中"
	elif run.stage == Run.Stage.ALERT:
		text = "最终波将至" if not run.endless and n == count else "大波将至"
	elif run.stage == Run.Stage.REST:
		text = "短暂休整"
	elif run.stage == Run.Stage.MASS:
		text = "最终大波" if not run.endless and n == count else "第 %d 大波" % n
	else:
		text = "小波 %d / %d" % [run.small_wave,Run.Waves.SMALL_COUNT]
	label(text,487,178,20,GOLD if run.stage in [Run.Stage.MASS,Run.Stage.ALERT] else CREAM)
	var f := run.progress()
	box(Rect2(564,175,433,14),Color("112f2a"),8,Color("75a473"),1)
	if f>0:
		box(Rect2(567,178,427*f,8),Color("bddf5c"),5)
	if run.endless:
		_flag(Vector2(994,178),run.stage==Run.Stage.REST,true)
		return
	for i in range(count):
		var px := 567+(i+1)*427.0/count
		_flag(Vector2(px,178),f*count+0.0001>=i+1,run.wave==i)

func _hint() -> String:
	var what := action_at(pointer)
	if what.begins_with("plant"):
		return _plant_hint(what.trim_prefix("plant").to_int())
	match what:
		"recipes": return "查看 12 组配方。把两种植物种在同一格即可融合。"
		"targets": return "选择僵尸种类、数量和出现的行，还可以补充露珠。"
		"stats": return "查看每种植物的伤害、治疗和产露量。"
		"trainer": return "按 F2 打开修改器，可在战斗中切换辅助。"
		"super_mode": return "按 Q 后选择进化植物，免费使用大招。" if run.free_dew else "进化后按 Q，再点植物卡施放专属大招，消耗 100 露珠。"
		"pause": return "暂停游戏，或重新开始这一关。"
		"speed": return "点击切换 1 倍与 2 倍速度，也可以按 F 键。"
		"music": return "点击开启或关闭音乐与音效，也可以按 M 键。"
		"guide": return "打开花园图鉴，查看伙伴技能和僵尸的弱点。"
	if ultimate:
		if run.free_dew:
			return "选择一张进化卡免费释放大招，按 Q 或右键取消。"
		return "选择一张进化卡释放大招。每次 100 露珠，按 Q 或右键取消。"
	if selected>=0:
		var cell := Run.cell_at(pointer)
		if cell.x>=0 and run.block_reason(cell,selected)!="":
			return run.block_reason(cell,selected)
		var fusion := run.fusion_for(cell,selected)
		if fusion>=0:
			return "点击融合为"+Run.FUSION_NAMES[fusion]+"    "+Run.FUSION_TRAITS[fusion]
		return _plant_hint(selected)+"    右键取消"
	if run.mode=="lab":
		return "按 T 投放僵尸或补给。可借用全图鉴植物，风车会自动复位。"
	if run.mode=="tide":
		if run.stage==Run.Stage.REST:
			var next_col := 1+posmod(2-run.wave,5)
			return "下波第 %d、%d 列涨潮，趁现在提前种植。"%[next_col,next_col+5]
		return "水中不能新种。已种下的伙伴可以继续战斗和融合，每波潮水都会移动。"
	if run.mode=="limit":
		return "同时最多种 12 株。两株原地融合只占一个位置，铲掉植物可腾出位置。"
	if run.mode=="fusion":
		return "已达成融合目标，胜利可多得 120 金币！" if run.discoveries.size()>=3 else "每两张卡配成一对。首次合成每种返 100 露珠，集齐三种再获胜有奖金。"
	if not run.waves.is_empty():
		match run.stage:
			Run.Stage.GROW: return "先布置防线。每波来袭前会有预警，守住后可提前迎战。"
			Run.Stage.REST: return "大波已过，补种植物后可以提前迎接下一组。"
			Run.Stage.ALERT: return "大波将至，优先补强没有风车的行！"
			Run.Stage.MASS: return "守住本轮攻势！按 S 查看植物的伤害、治疗与产露。" 
	if run.free_dew and run.stage in [Run.Stage.GROW, Run.Stage.SMALL]:
		return "无限露珠已开启，可以自由种植。留意右侧的来袭提示。"
	if (not run.ranks[0] or not run.ranks[1]) and run.wave==0 and run.small_wave<=3:
		return "点击收集露珠，留意右边的橙色箭头，在敌人来路种下攻击植物。"
	if run.stage == Run.Stage.GROW:
		if run.preview_lane() >= 0:
			return "第一只僵尸快到了，留意右侧的橙色箭头。"
		if run.plants.is_empty():
			return "先在左侧种一株铃露花，点击蓝色露珠就能收集。"
		return "趁现在积攒露珠，等右侧出现橙色箭头再补上莓果手。"
	if run.batch_id == 1:
		for plant in run.plants.values():
			if plant.kind in [1,3,Run.PETAL]:
				return "继续收集露珠，准备给其他行补上火力。"
		if run.plants.is_empty() and run.dew < Run.COST[1]:
			return "先在左侧种一株铃露花，点击蓝色露珠就能收集。"
		return "攒够 100 点露珠，在第一只僵尸所在的行种一株莓果手。"
	match run.stage:
		Run.Stage.ALERT:
			return "大波将至，优先补强没有风车的行！"
		Run.Stage.REST:
			return "大波已过，补种植物后可以提前迎接下一组。"
		Run.Stage.MASS:
			return "最后一大波！击退场上所有僵尸就能过关。" if not run.endless and run.wave+1==run.total_waves else "大波来袭！优先补强前排防线，集中火力击退强敌。"
	if run.wave == 0 and run.small_wave <= 3:
		return "留意右侧的橙色箭头，在僵尸出现的行种一株莓果手。"
	if run.level == 2 and run.wave >= 2 and floori(run.elapsed / 12.0) % 3 == 0:
		return "铁角和巨木僵尸越来越多了，用霜晶花减速，再用星瓣菊穿透前排。"
	var hints := ["每 10 小波后有一次大波，红旗标记下一次大波。", "右侧的箭头会提示下一只僵尸的来路。", "每行左侧的风车只能救场一次。", "霜晶花能拖慢僵尸，搭配莓果手效果更好。"]
	return hints[floori(run.elapsed/11.0)%4]

func _plant_hint(kind: int) -> String:
	if kind==Run.SHOVEL:
		return "铲子   移除一株植物，返还 25 点露珠。"
	if ultimate:
		return Plants.SKILL[kind]+"   "+(Plants.SPECIAL[kind] if run.evolved[kind] else "需要先在强化页进化该植物。")
	if run.ranks[kind]==0:
		return Run.NAMES[kind]+"   "+Plants.source(kind)+"解锁。"+Run.TRAITS[kind]
	return "%s Lv.%d   %s %d   %s" % [Run.NAMES[kind],run.ranks[kind],Plants.METRIC[kind],run.power[kind],Run.TRAITS[kind]]

func _bottom() -> void:
	box(Rect2(44,804,988,70),Color("153e32f5"),26,Color("8ebc67"),3)
	var aided := run.free_dew or run.fast_cooldown or run.safe_plants or run.one_hit
	areas["trainer"] = Rect2(57,813,60,51)
	var active: bool = areas.trainer.has_point(pointer) or aided
	box(Rect2(60,817,54,44),GOLD if active else Color("bfe570"),16)
	label("F2",87,838,21)
	var hint := _hint()
	var font_size := 22
	while font_size>15 and heavy.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>886:
		font_size -= 1
	label(hint,126,838,font_size,CREAM,true,0,INK,false)
	if not run.boss.is_empty():
		var b: Dictionary = run.boss
		box(Rect2(1056,798,340,81),Color("392540"),23,GOLD,3)
		_zombie(b.kind,Vector2(1103,870),0.64,fx_time)
		label(Run.ENEMIES[b.kind]+(" · 狂暴" if b.angry else ""),1226,822,20,CREAM)
		label("%d%%" % ceili(100*b.hp/b.max_hp),1348,822,19,GOLD)
		box(Rect2(1148,844,222,16),INK,8)
		box(Rect2(1150,846,maxf(2,218*b.hp/b.max_hp),12),Color("ff6545") if b.angry else Color("ef76bf"),6)
	elif run.mode=="lab":
		option("recipes",Rect2(1060,798,333,75),"融合配方","book",false,25)
	elif run.stage == Run.Stage.REST:
		option("skip_rest",Rect2(1060,798,333,75),"提前迎战","play",true,29)
	elif run.stage == Run.Stage.GROW:
		box(Rect2(1060,804,333,70),Color("153e32f5"),26,Color("8ebc67"),3)
		_flag(Vector2(1125,849),true,true,1.52)
		label("无尽 · 首领轮换" if run.endless else "本关共 %d 大波" % run.total_waves,1255,838,23,CREAM)
	else:
		box(Rect2(1060,804,333,70),Color("153e32f5"),26,Color("8ebc67"),3)
		_flag(Vector2(1102,849),true,true,1.52)
		label("第 %d 组" % (run.wave+1) if run.endless else "大波 %d / %d" % [run.wave+1,run.total_waves],1194,838,20,GOLD)
		line2(1254,824,1254,853,Color("7fa072"),2)
		label("在场 %d" % run.bugs.size(),1320,838,21,CREAM)

func _cell_cursor() -> void:
	var cell := Run.cell_at(pointer)
	if cell.x < 0 or popup:
		return
	var p := Run.center(cell)
	var r := Rect2(p-Run.TILE*0.5,Run.TILE).grow(-2)
	if selected < 0:
		box(r,Color("fffeb728"),10,Color("ffffeaa5"),3)
		return
	var legal := run.legal(cell,selected)
	var col := Color("fff69c") if legal else Color("f97553")
	if selected in [Run.PEPPER,Run.COTTON,22,23]:
		var area := Run.blast_range(cell).intersection(Run.BOARD)
		box(area,Color("ff693646") if selected==Run.PEPPER else Color("7affab75"),13,Color("fff2b7"),3)
	elif selected==Run.PETAL:
		for j in range(maxi(0,cell.y-1),mini(Run.ROWS,cell.y+2)):
			var left := p.x-Run.TILE.x*0.5
			box(Rect2(left,Run.row_y(j)-45,Run.BOARD.end.x-left,90),Color("f9d4ff60"),10)
	else:
		box(Rect2(Run.BOARD.position.x,p.y-46,Run.BOARD.size.x,92),Color("fffcb931"),10)
		box(Rect2(p.x-52,Run.BOARD.position.y,104,Run.BOARD.size.y),Color("fffcb927"),10)
	box(r,Color(col,0.4),11,col,4)
	if legal and selected<Run.SHOVEL:
		var fusion := run.fusion_for(cell,selected)
		if fusion>=0:
			box(r,Color("fff0bdeb"),11,GOLD,4)
			_fusion_flower(fusion,p+Vector2(0,30),0.92,clock)
		else:
			_flower(selected,p+Vector2(0,30),0.92,clock)

func _health(p: Vector2, fraction: float, ally: bool=false, large: bool=false) -> void:
	if fraction>=0.999 and not large:
		return
	var w := 77.0 if large else 56.0
	var y := maxf(208.0,p.y-(64.0 if large else 44.0))
	box(Rect2(p.x-w*0.5,y,w,8),INK,4)
	box(Rect2(p.x-w*0.5+2,y+2,maxf(2,(w-4)*fraction),4),Color("8fea72") if ally else Color("ff9460"),3)

func _projectile(s: Dictionary) -> void:
	var py := Run.shot_y(s)
	var c := CYAN if s.kind==3 else Color("ff5241")
	if s.get("delay",0)>0:
		return
	_skin_shot(s.kind,Vector2(s.x,py),fx_time)
	if s.has("fusion"):
		var tint := Color("acfcff") if s.fusion!=2 else Color("fff18c")
		line2(s.x-46,py,s.x,py,Color(tint,0.6),9)
		glint(Vector2(s.x-18,py+sin(s.x*0.17)*9),9,tint)
	if s.kind>=20:
		var at := Vector2(s.x,py)
		var tint := Color(PLANT_COLORS[s.kind])
		line2(s.x-38,py,s.x,py,Color(tint,0.6),7)
		match s.kind:
			20:
				ring(at,14,Color("77d6f984"),Color("e0ffff"),2.5)
				glint(at+Vector2(-5,-5),5,Color.WHITE)
				ring(at-Vector2(24,-5),5,Color("61e1fa94"),Color("cbfbff"),1.5)
			21:
				draw_set_transform(at)
				poly([-35,-12,-21,1,-30,11,6,9,16,-1,5,-11],Color("ff6b2b"),Color("ae3e1b"),1.8)
				draw_set_transform(Vector2.ZERO)
				ring(at,8,Color("ffe34c"))
				glint(at,8,Color.WHITE)
			24:
				draw_set_transform(at)
				poly([-16,-7,20,0,-16,7,-9,0],Color("c8ff63"),Color("286336"),2)
				draw_set_transform(Vector2.ZERO)
			25:
				for n in 2:
					var angle := n*PI+fx_time*8.0
					draw_arc(at,10,angle,angle+2.85,16,Color("ff5773") if n==0 else CYAN,5,true)
				glint(at,7,Color.WHITE)
			26:
				for n in 3:
					draw_arc(at-Vector2(n*10,0),8.0+n*3,-1.0,1.0,15,Color("a2fff3"),4,true)
			27:
				ring(at,13,Color("efae56"),BROWN,2)
				for n in 3:
					draw_arc(at+Vector2.RIGHT.rotated(fx_time*11+n*TAU/3)*4,8,fx_time*11+n*TAU/3,fx_time*11+n*TAU/3+2.5,12,Color("fff0ab"),2,true)
			28:
				for n in 3:
					line2(s.x-35,py+sin(fx_time*9+n)*9,s.x,py,Color.from_hsv(0.37+n*0.19,0.63,1),4)
				glint(at,14,Color.WHITE)
		return
	if s.kind in [12,14,16,17]:
		var tint: Color = {12:Color("e7fb50"),14:Color("6dffce"),16:Color("9beaff"),17:Color("ff8e41")}[s.kind]
		line2(s.x-34,py,s.x,py,Color(tint,0.52),8)
		if s.kind==14:
			draw_arc(Vector2(s.x-12,py),20,-1.45,1.45,20,tint,6,true)
		elif s.kind==12:
			draw_set_transform(Vector2(s.x,py))
			poly([-16,-5,18,0,-16,5,-8,0],tint,BROWN,2)
			draw_set_transform(Vector2.ZERO)
		else:
			ring(Vector2(s.x,py),12,tint,INK,2)
			glint(Vector2(s.x,py),10,Color.WHITE)
		return
	if s.kind==Run.MOON:
		draw_set_transform(Vector2(s.x,py),s.x*0.035)
		poly([-17,-17,-3,-9,6,0,-3,9,-17,17,-4,18,10,11,17,0,10,-11,-4,-18],Color("b6befd"),Color("503884"),2)
		glint(Vector2(7,0),8,Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		return
	if s.kind==Run.VINE:
		line2(s.x-32,py,s.x,py,Color("79dfff"),6)
		glint(Vector2(s.x,py),14,GOLD)
		ring(Vector2(s.x,py),6,Color.WHITE)
		return
	if s.kind==Run.LAVA:
		line2(s.x-26,py,s.x,py,Color("ffe457bb"),13)
		ring(Vector2(s.x,py),14,Color("c34c29"),BROWN,2)
		ring(Vector2(s.x,py),9,Color("ff9929"))
		glint(Vector2(s.x-2,py-1),7,Color("ffe99e"))
		return
	if s.kind==Run.PODS:
		c = Color("a6ea49")	
	if s.kind==Run.PETAL:
		var old_y := Run.row_y(s["from"])-5.0
		var f := smoothstep(0,1,(s.x-s.origin-52)/78.0)
		var tail := lerpf(old_y,Run.row_y(s.lane)-5.0,f)
		line2(s.x-32,tail,s.x,py,Color("feeaff9a"),8)
		draw_set_transform(Vector2(s.x,py),s.x*0.032)
		for j in range(5):
			ring(Vector2.UP.rotated(j*TAU/5)*6.8,5.4,Color("ffb8f6"),Color("993e8c"),1.5)
		ring(Vector2.ZERO,5,Color("ffec7a"),BROWN,1.3)
		draw_set_transform(Vector2.ZERO)
		return
	line2(s.x-34,py,s.x,py,Color(c,0.36),9)
	line2(s.x-21,py,s.x,py,Color("ffffb793"),4)
	ring(Vector2(s.x,py),10,c,Color("276c89") if s.kind==3 else Color("7c2b32"),2.6)
	ring(Vector2(s.x-3,py-3),3.5,Color("ffffdf"))
	if s.kind==3:
		glint(Vector2(s.x,py),8,Color.WHITE)

func _draw_bug(b: Dictionary) -> void:
	var at := Vector2(b.x,Run.row_y(b.lane))
	# 第一行紧邻进度条，给领主的王冠和树甲顶部预留空间。
	var first_large: bool = b.lane==0 and (b.kind==3 or Run.is_boss(b.kind))
	if first_large:
		at.y += 5
	if Run.is_boss(b.kind):
		var pulse := (50.0 if first_large else 56.0)+sin(fx_time*(8 if b.angry else 4))*3
		ring(at,pulse,Color("ff63276e") if b.angry else Color("8a42ab59"),Color("ffdc74"),2)
		for j in range(3):
			glint(at+Vector2.RIGHT.rotated(fx_time*1.3+j*TAU/3.0)*pulse,6,GOLD)
	if b.slow>0:
		ring(at,37,Color("96efff66"),Color("daffff"),2)
		glint(at+Vector2(18,-28),9,CYAN)
		glint(at+Vector2(-29,11),7,Color.WHITE)
	var pose_time: float = fx_time+b.seed
	if b.frozen>0 or b.get("bubble",0)>0:
		pose_time = b.seed
	var scale_factor := 1.0 if Run.is_boss(b.kind) else (0.96 if b.kind==3 else 0.88)
	if first_large:
		scale_factor *= 0.87
	if b.get("mini",false):
		scale_factor *= 0.68
	if b.get("jump",0)>0:
		at.y -= 55.0*sin(PI*b.jump/0.42)
	if b.get("boost",0)>0 or b.get("rush",0)>0:
		for j in range(3):
			line2(at.x+18,at.y+j*9,at.x+48+j*4,at.y+j*9,Color("ffe792ae"),4)
	_zombie(b.kind,at+Vector2(b.hit*4,36),scale_factor,pose_time,b.action)
	if b.frozen>0:
		draw_set_transform(at)
		poly([-34,29,-38,-3,-25,-22,-10,-11,3,-29,11,-8,26,-19,38,3,33,29,2,36],Color("85e9ffad"),Color("efffff"),2)
		line2(-22,26,-13,4,Color("e7ffff"),3)
		line2(-13,27,-6,10,Color("e7ffff"),2)
		draw_set_transform(Vector2.ZERO)
	# 领主有独立血条，避免头顶的血条盖住王冠。
	if b.get("bubble",0)>0:
		var radius := (48 if Run.is_boss(b.kind) else 40)+sin(fx_time*9)*2.2
		ring(at,radius,Color("84dfff46"),Color("b6f9ff"),2.5)
		draw_arc(at,radius-5,3.5,4.3,12,Color.WHITE,3,true)
		glint(at+Vector2(23,-25),7,Color.WHITE)
	if b.get("guard",0)>0:
		draw_arc(at,39,PI*0.52,PI*1.47,36,Color("ffd662"),4,true)
	if b.has("burn") or b.has("toxin"):
		glint(at+Vector2(26,-35),8,Color("ff954f") if b.has("burn") else Color("bef24a"))
	if not Run.is_boss(b.kind):
		_health(at,b.hp/b.max_hp,false,b.kind==3)

func _tide() -> void:
	for col in Run.COLS:
		if not run.flooded(col): continue
		var x := Run.BOARD.position.x+Run.TILE.x*col
		box(Rect2(x+1,211,106,568),Color("208ace9e"),13,Color("a6f4ff"),2)
		for row in Run.ROWS:
			var y := Run.row_y(row)
			for j in 2:
				var pts := PackedVector2Array()
				for n in 17:
					pts.append(Vector2(x+14+n*5,y+20+11*j+sin(n*0.79+fx_time*3+row)*3))
				draw_polyline(pts,Color("d3ffffcc"),2.3,true)
			for i in 3:
				var off := fposmod(fx_time*17+row*43+col*31+i*19,74)
				ring(Vector2(x+20+i*32+4*sin(off*0.2),y+36-off),2.6+i,Color("baf5ff42"),Color("dbfffcb8"),1.2)
		box(Rect2(x+12,216,84,25),Color("186289"),12)
		label("涨潮",x+54,228,15,Color.WHITE)

func _plot() -> void:
	if run.mode=="tide": _tide()
	_weather_fx(run.weather,fx_time)
	_dust(17)
	_cell_cursor()
	for lane in range(Run.ROWS):
		var x: float = run.fans[lane]
		var y := Run.row_y(lane)
		if x == 0:
			fan(Vector2(130,y-3),fx_time*0.67+lane*0.31,0.93)
		elif x > 0:
			for j in range(3):
				line2(x-115+j*24,y-28+j*23,x-23,y-28+j*23,Color("fff4acbe"),5)
			fan(Vector2(x,y),fx_time*16,1.5)
	var incoming := run.preview_lane()
	if incoming >= 0:
		var y := Run.row_y(incoming)
		var x := 1296+sin(clock*5)*5
		draw_set_transform(Vector2(x,y))
		poly([19,-13,-1,-13,-1,-23,-25,0,-1,23,-1,13,19,13],Color("ff8a44"),BROWN,3.5)
		draw_set_transform(Vector2.ZERO)
	# 贯穿光束在角色背后通过，让前排植物和首领的表情始终可见。
	for fx in magic:
		if fx.kind in [18,29]:
			_flash(fx,fx.age/0.42)
			if profile.skins[fx.kind]:
				_skin_shot(fx.kind,fx.a.lerp(fx.b,fx.age/0.42),fx_time)
	for cell in run.plants:
		var p: Dictionary = run.plants[cell]
		var at: Vector2 = p.pos + Vector2(sin(p.hit*PI*3)*p.hit*4,33)
		var size := 0.91 + sin(p.pop*PI)*0.11
		if run.evolved[p.kind]:
			draw_arc(p.pos,40,fx_time*2.4,fx_time*2.4+4.6,32,Color("ffec7fce"),3,true)
			glint(p.pos+Vector2.RIGHT.rotated(fx_time*2.4)*40,7,GOLD)
		if p.get("ward",0)>0:
			ring(p.pos,43,Color("6cffc64d"),Color("beffef"),3)
		var planted_time: float = fx_time+cell.y*2.1+cell.x*0.83
		var iced: bool = p.get("iced",0)>0
		if profile.skins[p.kind] and p.action>0.12 and not p.has("fusion"):
			_skin_aura(profile.skins[p.kind],p.pos,p.action)
		if p.has("fusion"):
			_fusion_flower(p.fusion,at-Vector2(3*p.action,3*p.action),size,0.0 if iced else planted_time,p.action)
		else:
			_flower(p.kind,at-Vector2(3*p.action,3*p.action),size,0.0 if iced else planted_time,p.action)
		if run.evolved[p.kind]:
			var crown_pos: Vector2 = p.pos+Vector2(32,-29+1.5*sin(fx_time*3+cell.x))
			draw_set_transform(crown_pos,0.34)
			poly([-11,-7,-5,-3,0,-11,5,-3,11,-7,8,5,-8,5],GOLD,BROWN,2)
			ring(Vector2.ZERO,3,Color("e479ff"),INK,1)
			draw_set_transform(Vector2.ZERO)
		if p.get("scorch",0)>0:
			for j in 4:
				var h := fposmod(fx_time*58+j*17,44)
				var ember: Vector2 = p.pos+Vector2(j*16-23+4*sin(h*0.25),29-h)
				ring(ember,7-h*0.1,Color("ffcd40"),Color("fb5325"),2)
		if iced:
			box(Rect2(p.pos-Vector2(39,38),Vector2(78,76)),Color("76d8ff9a"),18,Color("eaffff"),3)
			glint(p.pos+Vector2(21,-24),13,Color.WHITE)
		_health(p.pos,float(p.hp)/run.plant_limit(p),true)
	# 战斗判定仍按出场顺序。绘制时让体型较大的角色保持可见。
	for b in run.bugs:
		if b.kind!=3 and not Run.is_boss(b.kind):
			_draw_bug(b)
	for b in run.bugs:
		if b.kind==3:
			_draw_bug(b)
	_draw_falls()
	if not run.boss.is_empty():
		_draw_bug(run.boss)
	for s in run.shots:
		_projectile(s)
	_draw_blasts()
	_magic_fx()
	_effects()

func _board() -> void:
	_plot()
	_toolbar()
	_bottom()
	# 顶部只显示波次状态，场中大字短暂出现，选卡时让位。
	if run.stage == Run.Stage.ALERT and run.remaining>Run.Waves.ALERT_SECONDS-1.6 and selected<0:
		var final_wave: bool = run.endless or run.wave+1 == run.total_waves or not run.waves.is_empty()
		var caption: String = Run.ENEMIES[run.boss_kind()]+"即将登场！" if final_wave and run.boss_kind()>=0 else "一大波僵尸即将来袭！"
		var y := 444.0 - 8.0*sin((Run.Waves.ALERT_SECONDS-run.remaining)*1.8)
		label(caption,720,y+4,47,Color("7c291e"),true,17,Color("70221b"))
		label(caption,720,y,47,Color("b6261f"),true,10,Color("fff0ae"))
	elif toast_time>0.0:
		var h := 251.0-12.0*maxf(0,1-toast_time*3)
		var w := maxf(272,heavy.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+76)
		box(Rect2(720-w/2,h-29,w,58),Color("14382bee"),22,GOLD,2)
		label(toast,720,h-1,25,CREAM)
	if popup == "" and selected >= 0:
		if selected == Run.SHOVEL and Run.BOARD.has_point(pointer):
			icon("shovel",pointer+Vector2(19,-23),0.83)
		elif carrying and selected<Run.SHOVEL and not Run.BOARD.has_point(pointer):
			_flower(selected,pointer+Vector2(4,28),0.88,clock)
