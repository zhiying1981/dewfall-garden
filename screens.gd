extends "res://paint.gd"
## 标题画面、图鉴、关卡选择及结算。按钮绘制和命中使用同一块区域。
const Enemy := preload("res://art/undead.gd")
const Special := preload("res://art/special.gd")
const Eclipse := preload("res://art/eclipse.gd")
const PLANT_COLORS := ["ffe699","ffdeb5","f9e3b8","b9f1e4","ffc7a4","ebd7ff","c6f0aa","ffc5cc","c4e8ff","ffdfdb","ffd1a3","d7c8ff","ffe99e","ddd1aa","a7efc5","ffda82","c1efff","ffbd9a","f3c7ee","d1beff",
	"b9f2fa","ffc5a3","ffe49e","d5dbff","c5efbe","ffccde","b4eddf","ffe2ac","c6f3f2","ffdc83"]
const RARITY_INK := [Color("306543"),Color("245e99"),Color("7542a3"),Color("a24e10")]
const Legends := preload("res://art/legends.gd")
const Profile := preload("res://profile.gd")
const Plants := preload("res://plants.gd")
const Harvest := preload("res://art/harvest.gd")
var profile := Profile.new()
var prize := {}
var guide_page := 0
var plant_page := 0
var level_cursor := 0
var level_origin := ""
var ultimate := false
var run: Run
var popup := ""
var areas: Dictionary = {}
var music: bool:
	get: return profile.music
	set(value): profile.music = value
var speed := 1
var selected := -1
var fx_time := 0.0

func _flower(kind: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if kind>=20:
		Eclipse.plant(self,kind,p,zoom,t,power,0)
	elif kind>=12:
		Legends.plant(self,kind,p,zoom,t,power)
	elif kind>=Run.PODS:
		Harvest.plant(self,kind,p,zoom,t,power)
	elif kind >= Run.PEPPER:
		Special.plant(self,kind,p,zoom,t,power)
	else:
		Critter.plant(self,kind,p,zoom,t,power)

func _zombie(kind: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if kind>=15:
		Eclipse.draw_enemy(self,kind,p,zoom,t,power)
	elif kind>=5:
		Legends.draw_enemy(self,kind,p,zoom,t,power)
	elif kind >= 3:
		Special.draw_enemy(self,kind,p,zoom,t,power)
	else:
		Enemy.draw_enemy(self,kind,p,zoom,t,power)

func option(id: String, r: Rect2, text: String, glyph: String = "", primary: bool = false, sz: int = 26, enabled: bool = true) -> void:
	if enabled:
		areas[id] = r
	button(r,text,glyph,primary,sz,enabled)

func action_at(p: Vector2) -> String:
	for key in areas:
		if areas[key].has_point(p):
			return key
	return ""

func _logo() -> void:
	var bounce := sin(clock*1.8)*3
	# 叠印字与两片嫩叶。
	for layer in range(4):
		for i in range(4):
			var a := (i-1.5)*0.078
			var h := 194 + absf(i-1.5)*14.0 + bounce
			var p := Vector2(720+(i-1.5)*147.0,h)
			draw_set_transform(p,a)
			var t := "露珠小队"[i]
			match layer:
				0:
					label(t,0,17,138,INK,true,27,Color("16584353"))
				1:
					label(t,0,8,138,INK,true,25,Color("fffade"))
				2:
					label(t,0,7,138,INK,true,18,Color("174a39"))
				3:
					label(t,0,-3,138,Color("fff8d4") if i<2 else Color("ffda55"),true,10,Color("174a39"))
	draw_set_transform(Vector2.ZERO)
	leaf(Vector2(708,127+bounce),1.24,-1.79,Color("9bd746"))
	leaf(Vector2(708,127+bounce),1.51,0.04,Color("b3e34c"))
	dew_icon(Vector2(395,194+bounce),37)
	glint(Vector2(1034,168+bounce),19,Color("fffac2"))
	glint(Vector2(1063,139+bounce),9,Color("fffac2"))
	draw_set_transform(Vector2(720,326+bounce))
	poly([-155,-20,-232,-16,-208,9,-232,35,-134,34,-134,11,134,11,134,34,232,35,208,9,232,-16,155,-20],Color("226652"),INK,4)
	box(Rect2(-173,-33,346,66),Color("21765c"),18,INK,4)
	box(Rect2(-165,-25,330,50),Color.TRANSPARENT,12,Color("8bcca1"),2)
	label("花 园 保 卫 战",0,-1,29,CREAM)
	draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		star(Vector2(720+side*130,326+bounce),13,true,0.16)

func _dust(n: int = 22) -> void:
	for i in range(n):
		var x := fposmod(91.0*i + clock*(6+i%4) + 13.0*sin(clock+i),1480.0)-20
		var y := fposmod(i*i*33.0 - clock*(8+i%8),870.0)
		var a := (sin(i*33+clock*2.0)+1.0)*0.22 + 0.11
		if i%4 == 0:
			glint(Vector2(x,y),4+i%5,Color(1,1,0.86,a))
		else:
			ring(Vector2(x,y),2+i%3,Color(1,1,0.81,a))

func coin(p: Vector2, radius: float) -> void:
	ring(p+Vector2(0,radius*0.12),radius,Color("d4822f"),BROWN,2)
	ring(p,radius,Color("ffd65b"),Color("934624"),2)
	ring(p,radius*0.75,Color("ffb638"),Color("fff2a8"),2)
	star(p,radius*0.62,true,0.16)
	glint(p-Vector2(radius*0.63,radius*0.55),radius*0.25,Color.WHITE)

func ticket(p: Vector2, size: float) -> void:
	draw_set_transform(p,-0.25,Vector2.ONE*size/20.0)
	box(Rect2(-16,-17,28,40),Color("c9c5ff"),5,INK,2)
	box(Rect2(-11,-20,28,40),Color("7745a3"),5,INK,2)
	box(Rect2(-8,-17,22,34),Color("aa71dd"),4,Color("fff8c7"),2)
	poly([3,-10,-5,0,0,0,0,9,6,9,6,0,11,0],Color("ffeb79"))
	draw_set_transform(Vector2.ZERO)
	glint(p+Vector2(size*0.85,-size*0.75),size*0.3,Color("fffbdb"))

func wallet(x: float,y: float) -> void:
	box(Rect2(x,y,329,47),INK,23,Color("91b064"),2)
	coin(Vector2(x+26,y+23),15)
	var digits := str(profile.coins).length()
	label(str(profile.coins),x+96,y+22,20 if digits<=8 else (16 if digits<=10 else 12),CREAM)
	line2(x+154,y+8,x+154,y+39,Color("58866d"),2)
	ticket(Vector2(x+180,y+23),13)
	label("强化卡 "+str(profile.wild),x+256,y+22,18,CREAM)

func _home_art() -> void:
	var t := clock
	for i in range(4):
		draw_set_transform(Vector2(1164,320), t*0.39 + i*PI*0.5)
		line2(0,0,0,-116,Color("a16346"),7)
		poly([0,-115,24,-115,19,-34,0,-34],Color("fffce0"),Color("bd7b50"),3)
		for j in range(3):
			line2(0,-60-18*j,18,-60-18*j,Color("ebc888"),2)
	draw_set_transform(Vector2.ZERO)
	ring(Vector2(1164,320),15,Color("ffc751"),Color("98513c"),4)
	_dust(38)
	# 前景伙伴从左右两侧包围小径。
	Critter.plant(self,3,Vector2(128,635),2.03,t+2)
	Critter.plant(self,0,Vector2(280,626),2.86,t)
	Critter.plant(self,2,Vector2(180,762),2.38,t+1.2)
	Critter.plant(self,1,Vector2(393,764),3.04,t+0.75)
	_zombie(Run.BOSS,Vector2(1272,718),2.64,t+1)
	Enemy.draw_enemy(self,1,Vector2(1093,559),2.06,t+2.4)
	Enemy.draw_enemy(self,0,Vector2(1053,755),2.42,t+0.2)
	for i in range(12):
		var p := Vector2(305+fmod(i*289,853),389+sin(i*4.5)*154+4*cos(t*1.7))
		glint(p,4+3*sin(i*1.4+2*t),Color("fffbe8"))
	_logo()
	var begin := "开始冒险"
	if not popup:
		wallet(36,34)
		option("trainer",Rect2(36,102,205,54),"修改器   F2","sliders",false,22)
		option("skins",Rect2(36,176,205,54),"植物衣橱","shop",false,22)
		option("recipes",Rect2(36,250,205,54),"融合配方","book",false,22)
	if profile.unlocked > 0:
		begin = "继续冒险" if profile.stars[Profile.LAST] == 0 else "再玩一局"
	option("levels",Rect2(522,404,396,86),"关卡选择","levels",true,34)
	option("begin",Rect2(508,514,202,62),begin,"play",false,24)
	option("arcade",Rect2(730,514,202,62),"挑战乐园","levels",true,24)
	option("infinite",Rect2(508,601,202,61),"无尽挑战","play",false,24)
	option("guide",Rect2(730,601,202,61),"图鉴","book",false,25)
	option("shop",Rect2(508,684,202,61),"商店","shop",false,25)
	option("upgrade",Rect2(730,684,202,61),"强化","upgrade",false,25)
	option("treasure",Rect2(508,767,202,61),"宝箱","chest",true,25)
	option("quests",Rect2(730,767,202,61),"任务成就","quests",false,24)
	if not popup:
		for row in profile.tasks(true)+profile.tasks(false):
			if row.ready:
				ring(Vector2(917,771),14,Color("ef623f"),INK,2)
				label("!",917,771,19,CREAM)
				break
	option("music",Rect2(1256,30,65,62),"","sound" if music else "mute",false,30)
	option("fullscreen",Rect2(1340,30,65,62),"","expand",false,30)

func _panel(w: float,h: float,title: String,closable: bool = true) -> void:
	var r := Rect2(720-w/2,450-h/2,w,h)
	tile(r,CREAM,Color("d59e57"),36,10)
	box(r.grow(-12),Color.TRANSPARENT,26,Color("e9d39e"),2)
	var top := r.position.y
	tile(Rect2(522,top-34,396,78),TEAL,INK,24,5)
	label(title,720,top+4,35,CREAM)
	leaf(Vector2(530,top),0.79,-1.9,Color("a1d355"))
	leaf(Vector2(912,top+1),0.8,0.13,Color("a1d355"))
	if closable:
		option("back",Rect2(r.end.x-76,top+18,55,51),"","close",false,24)

func _plant_tabs(x: float, y: float, width: float) -> void:
	var w := (width-16)/2
	for i in 2:
		option("seeds"+str(i),Rect2(x+i*(w+16),y,w,44),["果园伙伴   01 – 15","星辉伙伴   16 – 30"][i],"",plant_page==i,19)

func _level_select() -> void:
	_panel(1340,790,"关卡选择")
	var cleared := profile.stars.size()-profile.stars.count(0)
	var earned := 0
	for n in profile.stars: earned += n
	box(Rect2(92,88,347,49),TEAL,22)
	label("已通关  %d / 30"%cleared,184,112,20,CREAM)
	line2(275,98,275,126,Color("87b888"),2)
	star(Vector2(306,112),15)
	label("%d / 90"%earned,375,111,20,GOLD)
	option("locate",Rect2(1011,85,250,48),"回到当前关卡" if run and not run.endless and run.mode in ["","practice"] else ("定位最新关卡" if cleared<30 else "定位最终关卡"),"levels",false,19)
	for i in Run.TITLES.size():
		var r := Rect2(92+(i%6)*152,161+floori(i/6.0)*125,139,108)
		areas["stage"+str(i)] = r
		var focus := i==level_cursor
		var open := i<=profile.unlocked
		var passed: bool = profile.stars[i]>0
		var kind: int = Profile.CARDS[i]
		var paper := Color(PLANT_COLORS[kind])
		if not open: paper = paper.lerp(Color("f1efe1"),0.38)
		if focus:
			r = shift(r,-3)
			box(r.grow(5),Color("ffae29"),21)
		tile(r,paper.lightened(0.08) if focus else paper,Color("d6b778"),16,4)
		var x := r.position.x
		var y := r.position.y
		box(Rect2(x+9,y+9,40,28),TEAL if open else Color("546c78"),11)
		label("%02d"%(i+1),x+29,y+23,18,CREAM)
		_flower(kind,Vector2(x+88,y+56),0.61,clock+i)
		label(Run.TITLES[i],x+69,y+68,19)
		if passed:
			for j in 3:
				star(Vector2(x+44+25*j,y+92),11,profile.stars[i]>j)
		elif open:
			box(Rect2(x+20,y+82,99,22),TEAL,10)
			label("当前进度",x+69,y+93,15,CREAM)
		else:
			label("可试玩",x+69,y+92,15,Color("456474"),false)
	_level_details(level_cursor)
	var tip := "点击关卡选择出战植物，也可以按方向键选关、回车确认。未解锁的关卡可以试玩。"
	if run and run.phase==Run.Phase.ACTIVE:
		tip = "当前战斗已暂停。开始新战斗后会放弃本局，按 Esc 可返回。"
	label(tip,720,802,19,TEAL)

func _level_details(i: int) -> void:
	var k: int = Profile.CARDS[i]
	var boss: int = Run.Waves.BOSSES[i]
	var sky := Run.level_weather(i)
	var preview := i>profile.unlocked
	var replay: bool = profile.stars[i]>0
	var cx := 1180
	box(Rect2(1011,158,338,614),Color("eae1ba"),25,Color("c4a66b"),2)
	box(Rect2(1022,169,316,592),CREAM,20)
	label("第 %d 关   %s"%[i+1,Run.TITLES[i]],cx,204,25)
	var colors := ["bfe8c1","c3e6f1","d5defb"]
	box(Rect2(1037,232,286,211),Color(colors[sky]),19)
	ring(Vector2(cx,321),74,Color("fff9dc89"),Color("fffde3"),3)
	for j in 6:
		var at := Vector2(cx+cos(j*PI/3.0)*104,320+sin(j*PI/3.0)*69)
		glint(at,5+2*sin(clock*2+j),CREAM)
	_zombie(boss,Vector2(cx,384),1.19,clock+i)
	box(Rect2(1066,395,228,37),TEAL,17)
	label("首领   "+Run.ENEMIES[boss],cx,413,19,CREAM)
	label("%d 大波    ·    %s"%[Run.WAVE_TOTAL[i],Run.WEATHER_NAMES[sky]],cx,472,21,TEAL)
	box(Rect2(1037,499,286,92),Color(PLANT_COLORS[k]),17)
	_flower(k,Vector2(1089,581),0.85,clock+k)
	label("冒险奖励" if preview else ("重玩奖励" if replay else "首通奖励"),1220,526,17,TEAL)
	label("通用强化卡" if profile.ranks[k]>=5 else Plants.NAMES[k]+("卡" if profile.ranks[k] else ""),1220,559,23)
	if preview:
		label("通关第 %d 关后正式解锁"%i,cx,619,18,TEAL)
		label("试玩不计星级，不发放奖励",cx,648,17,BROWN,false)
	else:
		label(("已获三星，可重复领取奖励" if profile.stars[i]==3 else "重玩可刷新最高星级") if replay else "守住最后一波，领取首通奖励",cx,618,17,TEAL)
		label("每 10 小波后迎来一次大波",cx,647,17,TEAL,false)
	option("go_level",Rect2(1041,678,278,60),"开始试玩" if preview else ("重玩本关" if replay else "开始冒险"),"play",true,24)

func _plant_source(k: int) -> String:
	var alternative := "或商店购买" if Profile.SHOP_PLANTS.values().has(k) and Plants.UNLOCK[k]>0 else ""
	return Plants.source(k)+alternative

func _seed_cooldown(k: int, rank: int, gear: int) -> float:
	var cd := Plants.cooldown(k,rank,gear)
	return snappedf(cd*0.9,0.01) if profile.facilities[2]==1 else cd

func _guide() -> void:
	_panel(1290,790,"花园图鉴")
	label("植物伙伴",130,123,23,TEAL,true,0,INK,false)
	option("flip_guide",Rect2(299,99,165,42),"下一页   %d / 6" % (guide_page+1),"",false,18)
	label("僵尸与首领",840,123,23,TEAL,true,0,INK,false)
	for row in range(5):
		var k := row+guide_page*5
		var y := 211+111*row
		box(Rect2(120,y-50,678,102),Color(PLANT_COLORS[k]).lightened(0.19),16)
		_flower(k,Vector2(174,y+36),0.99,clock+k)
		label(Run.NAMES[k],235,y-30,21,INK,true,0,INK,false)
		label(Profile.RARITY_NAMES[Profile.RARITY[k]],352,y-30,17,RARITY_INK[Profile.RARITY[k]])
		dew_icon(Vector2(415,y-30),10)
		label(str(Run.COST[k]),453,y-30,17,TEAL)
		var info := "Lv.%d    冷却 %.2f 秒" % [profile.ranks[k],_seed_cooldown(k,profile.ranks[k],profile.equipped[k])] if profile.ranks[k] else _plant_source(k)
		label(info,649,y-30,16,TEAL)
		label(Plants.TRAITS[k],235,y,17,INK,false,0,INK,false)
		label(Plants.SKILL[k]+" · "+Plants.SPECIAL[k],235,y+30,16,Color("704284"),true,0,INK,false)
	var foes := [0,1,2,3,5,6,7,8,9,10,11,12,4,13,14,15,16,17]
	for n in range(3):
		var i: int = foes[n+guide_page*3]
		var y := 242+n*186
		box(Rect2(816,y-81,502,173),Color("f1e7cb") if guide_page<4 else Color("eadcf9"),17)
		_zombie(i,Vector2(880,y+59),0.97 if Run.is_boss(i) else 1.08,clock+i)
		label(Run.ENEMIES[i],954,y-36,23,INK,true,0,INK,false)
		var traits: String = Run.ENEMY_TRAITS[i]
		var split := 20
		if traits.length()>20:
			var comma := traits.find("，")
			var stop := traits.find("。")
			if stop>=6 and stop<20: split = stop+1
			elif comma>=5 and comma<20: split = comma+1
		label(traits.left(split),954,y+5,17,TEAL,false,0,INK,false)
		label(traits.substr(split),954,y+34,17,TEAL,false,0,INK,false)
	box(Rect2(120,730,1198,78),Color("265e4b"),19)
	var cd := run.special_interval if run else (32.0 if profile.facilities[5]==1 else 40.0)
	label("进化后按 Q 再点植物卡可释放专属大招，每次消耗 100 露珠，各自冷却 %d 秒。"%int(cd),720,753,19,CREAM)
	label("1 – 8  选植物     X  铲子     右键  取消     空格  暂停 / 继续     F  倍速     M  声音     F11  全屏",720,785,17,Color("ddedb6"),false)

func _break_menu() -> void:
	_panel(570,614,"休息一下")
	label(run.title()+"   ·   "+Run.WEATHER_NAMES[run.weather],720,237,24,TEAL)
	option("stats",Rect2(520,272,189,49),"战斗统计  S","",false,20)
	option("recipes",Rect2(731,272,189,49),"融合配方","",false,20)
	option("resume",Rect2(545,341,350,64),"继续游戏","play",true,28)
	option("trainer",Rect2(545,428,350,59),"修改器   F2","sliders",false,24)
	option("restart",Rect2(520,510,189,59),"重新开始","",false,22)
	option("levels",Rect2(731,510,189,59),"关卡选择","levels",false,22)
	option("home",Rect2(545,592,350,59),"返回首页","back",false,24)
	label("雨天每颗天降露珠 +40" if run.weather==1 else ("雪天僵尸步行减速 20%" if run.weather==2 else "晴天，植物和僵尸行动如常"),720,703,19,TEAL,false)

func _result() -> void:
	if popup=="loss":
		_panel(664,528,"无尽挑战结算" if run.endless else "防线被突破",false)
		Enemy.draw_enemy(self,0,Vector2(720,368),1.45,clock)
		label("守住 %d 大波   ·   最佳 %d 波" % [run.cleared,profile.best] if run.endless else "第 %d 关   ·   %s" % [run.level+1,Run.TITLES[run.level]],720,410,29)
		label("击退 %d 只僵尸      用时 %d 分 %02d 秒" % [run.kills,int(run.elapsed)/60,int(run.elapsed)%60],720,464,22,TEAL,false)
		label("已获得 %d 金币，每大波自动入账。" % (run.cleared*40) if run.endless else "试试用强化卡升级伙伴，再回来挑战。",720,514,21,TEAL)
		option("home",Rect2(429,579,153,70),"返回首页","",false,22)
		option("levels",Rect2(600,579,186,70),"关卡选择","levels",false,22)
		option("restart",Rect2(804,579,205,70),"再试一次","play",true,24)
		return
	var complete := run.level==Profile.LAST
	var k: int = prize.kind
	_panel(914,706,"全境大丰收" if complete else "守住花园了",false)
	for j in range(3):
		star(Vector2(720+(j-1)*99,218-17*(j%2)),39+(j%2)*8,run.rating()>j,(j-1)*0.15)
	label("第 %d 关   ·   %s" % [run.level+1,Run.TITLES[run.level]],720,292,28)
	label("击退 %d 只僵尸     用时 %d 分 %02d 秒" % [run.kills,int(run.elapsed)/60,int(run.elapsed)%60],720,337,21,TEAL,false)
	var names := ["金币",Run.NAMES[k]+"卡","强化卡"]
	var values := ["+%d" % prize.coins,"+%d" % prize.count if prize.count else "已转化","+%d" % prize.wild]
	for j in range(3):
		var x := 457+j*263
		box(Rect2(x-121,377,242,177),Color(["ffe7a6",PLANT_COLORS[k],"e3d7fe"][j]),23,Color("b58f55"),2)
		if j==0:
			coin(Vector2(x,440),36)
		elif j==1:
			_flower(k,Vector2(x,481),1.12,clock)
		else:
			ticket(Vector2(x,439),35)
		label(names[j]+"  "+values[j],x,516,23,INK)
	var note := "首通奖励已入账" if prize.first else "重玩奖励已入账"
	if prize.fresh:
		note = "已解锁"+Run.NAMES[k]+"！下次选卡时可以带上它。"
	elif prize.count==0:
		note = Run.NAMES[k]+"已满级，专属卡已转成通用强化卡。"
	label(note,720,599,23,TEAL)
	option("home",Rect2(320,666,155,72),"首页","back",false,24)
	option("shop",Rect2(490,666,161,72),"商店","shop",false,24)
	option("upgrade",Rect2(666,666,170,72),"强化","upgrade",false,24)
	if not complete:
		option("levels",Rect2(307,134,178,48),"关卡选择","levels",false,19)
	option("levels" if complete else "next",Rect2(852,666,264,72),"关卡选择" if complete else "下一关","play",true,27)

func _overlay() -> void:
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0c3027a9"))
	match popup:
		"levels": _level_select()
		"guide": _guide()
		"pause": _break_menu()
		"win","loss": _result()
