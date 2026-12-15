extends "res://trainer.gd"
## 玩法入口、配方、关卡编辑、试验场与战斗报告的绘制。
var custom: Array = []
var editing := 0
var lab_kind := 0
var lab_lane := -1
var lab_amount := 1
var stats_origin := ""
var recipe_origin := ""
var recipe_page := 0
var offers: Array = []
var report_column := 0

func _overlay() -> void:
	if popup not in ["arcade","draft","design","recipes","stats","target"]:
		super._overlay()
		return
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0c3027b4"))
	match popup:
		"arcade": _arcade_panel()
		"draft": _expedition()
		"design","target": _enemy_panel(popup=="target")
		"recipes": _recipes()
		"stats": _report()

func _arcade_panel() -> void:
	_panel(1320,795,"挑战乐园")
	label("任选挑战  ·  单独结算",280,111,21,TEAL)
	label("冒险星级保持不变",1102,111,20,TEAL)
	var ids := ["draft","fusion","tide","limit","lab","random","rush","custom"]
	var descriptions := ["每轮三选一，组好六张卡出征","每种配方首次融合返还露珠","每过一波，潮水就会移到新列","场上限种十二株，融合只占一格",
		"借用所有植物，自由投放僵尸","抽六张卡，随机前往已解锁关卡","六位首领与援军轮番登场","自选敌人和数量，安排出场顺序"]
	var colors := ["c9edc1","ffdf9e","b8e7fc","ffd1c1","cdedb2","e2d2ff","ffd3a7","bde8ec"]
	for i in ids.size():
		var x := 104+(i%4)*311
		var y := 152+floori(i/4.0)*308
		var r := Rect2(x,y,294,287)
		var id: String = ids[i]
		areas[id] = r
		if r.has_point(pointer):
			r = shift(r,-4)
			y -= 4
		var color := Color(colors[i])
		tile(r,color.lightened(0.14) if r.has_point(pointer) else color,Color("bd9e6a"),24,6)
		var center := Vector2(x+147,y+68)
		ring(center,51,Color("fff9db88"),Color("fff6d8"),2)
		match id:
			"draft","random":
				for j in 3:
					var a := center+Vector2((j-1)*57,abs(j-1)*9)
					tile(Rect2(a.x-30,a.y-42,60,84),Color(["fce89f","addbfd","ffc1ba"][j]),Color("a4788a"),11,3)
					_flower([23,1,24][j],a+Vector2(0,25),0.61,clock+j)
				if id=="random":
					box(Rect2(center.x-30,center.y-42,60,84),Color("9262bf"),11,INK,3)
					label("?",center.x,center.y,48,CREAM)
			"fusion":
				_fusion_flower(9,center+Vector2(-38,41),0.98,clock)
				_fusion_flower(11,center+Vector2(37,44),1.01,clock+1)
			"tide":
				for j in 3:
					for n in 5:
						var at := center+Vector2((n-2)*35,5+j*13+3*sin(clock*2+n))
						draw_arc(at,19,0.4,2.74,12,Color("378eb5") if j==1 else Color("e7ffff"),5,true)
				_flower(20,center+Vector2(0,36),1.13,clock)
			"limit":
				for j in 12:
					var p := center+Vector2((j%4-1.5)*39,(floori(j/4.0)-1)*30)
					box(Rect2(p-Vector2(18,14),Vector2(36,28)),Color("7bb258") if (j+j/4)%2==0 else Color("a5d35f"),6)
				_flower(22,center+Vector2(0,37),1.0,clock)
			"lab":
				_flower(8,center+Vector2(-30,38),1.05,clock)
				_flower(28,center+Vector2(36,46),0.96,clock+1)
			"rush":
				_zombie(15,center+Vector2(-58,36),0.65,clock)
				_zombie(16,center+Vector2(56,36),0.67,clock+1)
				_zombie(17,center+Vector2(0,54),0.84,clock)
			"custom":
				_flag(center+Vector2(-32,27),true,true,2.75)
				_zombie(0,center+Vector2(25,44),0.95,clock)
		for j in 3:
			glint(center+Vector2.RIGHT.rotated(3.4+j*1.35)*96,5+2*sin(clock*2+j),Color("ffffed"))
		label(Run.TITLES_BY_MODE[id],x+147,y+141,26)
		label(descriptions[i],x+147,y+176,16,INK,false)
		var note := "不限时  ·  自由补给" if id=="lab" else "最多 10 波  ·  自动记住配置"
		if Run.PAYOUTS.has(id):
			note = "获胜  %d 金币 + %d 张强化卡"%Run.PAYOUTS[id]
		label(note,x+147,y+205,16,TEAL)
		button(Rect2(x+47,y+229,200,41),["开始选卡","抽取配方","迎接潮水","布置防线","进入试验场","抽取阵容","迎战首领","编辑关卡"][i],"play",true,18)
	label("四项新挑战各有五波敌人。试验场与自定义关卡可自由练习，不发放奖励。",720,793,19,TEAL)

func _expedition() -> void:
	_panel(1250,764,"三选一远征")
	option("weather",Rect2(153,99,163,46),"天气 · "+Run.WEATHER_NAMES[pending_weather],"",false,20)
	label("五波远征  ·  风暴祭司",1094,122,21,TEAL)
	var done := draft.size()>=6
	var subtitle := "挑选一名伙伴" if draft.size()>=2 else ("先选一株产露植物" if draft.is_empty() else "补充远程火力")
	label("阵容集结完毕" if done else "第 %d / 6 轮    ·    %s"%[draft.size()+1,subtitle],720,169,26,TEAL)
	for i in 3:
		var k: int = offers[i]
		var x := 153+i*385
		var y := 219
		var r := Rect2(x,y,364,352)
		var active: bool = done and k==draft.back()
		if not done:
			areas["offer"+str(i)] = r
			if r.has_point(pointer):
				r = shift(r,-6)
				y -= 6
		var paper := Color(PLANT_COLORS[k])
		tile(r,paper if not done or active else paper.lerp(Color("d6d5c8"),0.7),Color("bd9e6a"),28,7)
		var rarity: int = Profile.RARITY[k]
		box(Rect2(x+19,y+18,85,34),RARITY_INK[rarity],16)
		label(Profile.RARITY_NAMES[rarity],x+62,y+35,17,CREAM)
		dew_icon(Vector2(x+275,y+35),14)
		label(str(Plants.COST[k]),x+316,y+35,20)
		ring(Vector2(x+182,y+104),73,Color("fff7de88"))
		_flower(k,Vector2(x+182,y+169),1.58,clock+i)
		label(Plants.NAMES[k],x+182,y+192,26)
		_deck_text(Plants.TRAITS[k],x+182,y+238,326,18,TEAL)
		var state := "已进化" if profile.evolved[k] else ("Lv.%d"%profile.ranks[k] if profile.ranks[k] else "借用 Lv.1")
		button(Rect2(x+65,y+282,234,48),("已选择" if active else "未选择") if done else "选它   ·   "+state,"",active or not done,20,not done or active)
	box(Rect2(153,613,1134,171),TEAL,25)
	label("本局阵容    ·    未解锁的伙伴按 1 级借用，不会替换常用阵容。",509,646,18,CREAM)
	for i in 6:
		var x := 190+i*114
		box(Rect2(x,675,97,89),Color(PLANT_COLORS[draft[i]]) if i<draft.size() else INK,16,Color("9ac98a"),2)
		if i<draft.size():
			_flower(draft[i],Vector2(x+49,755),0.88,clock+i)
		else:
			label(str(i+1),x+48,719,24,Color("8dbd96"))
	option("rebuild",Rect2(927,636,312,45),"重新选卡","",false,19,draft.size()>0)
	option("expedition",Rect2(927,698,312,60),"开始远征" if done else "还需选择 %d 张"%(6-draft.size()),"play",true,23,done)

func _recipes() -> void:
	_panel(1200,738,"融合配方")
	option("recipe_prev",Rect2(169,111,198,47),"上一页","back",false,20)
	option("recipe_next",Rect2(987,111,210,47),"下一页   %d / 3"%(recipe_page+1),"",true,20)
	label("将两种伙伴种在同一格，先后顺序不限。第二株照常消耗露珠和冷却。",720,175,20,TEAL)
	var can_add := recipe_origin=="deck" and pending_mode not in ["random","fusion"]
	var zoom := 0.88 if can_add else 1.08
	for j in 4:
		var i := recipe_page*4+j
		var x := 163+567*(j%2)
		var y := 210+floori(j/2.0)*267
		var pair: Array = Run.RECIPES[i]
		var a: int = pair[0]
		var b: int = pair[1]
		tile(Rect2(x,y,544,241),Color(["c9ebfc","ffe6a1","f9d3e0","dcd8ff"][j]),Color("c4a46a"),23,5)
		_flower(a,Vector2(x+68,y+126),zoom,clock+i)
		_flower(b,Vector2(x+211,y+126),zoom,clock+i+2)
		label("+",x+139,y+86,32,TEAL)
		label("=",x+295,y+86,32,TEAL)
		label(Plants.NAMES[a],x+68,y+152,20)
		label(Plants.NAMES[b],x+211,y+152,20)
		ring(Vector2(x+425,y+83),64,Color("fffbe5a4"))
		_fusion_flower(i,Vector2(x+425,y+134),1.25,clock)
		label(Run.FUSION_NAMES[i],x+425,y+155,23,BROWN)
		box(Rect2(x+15,y+184,514,43),Color("fff9dfda"),14)
		dew_icon(Vector2(x+43,y+206),13)
		label(str(Plants.COST[a]+Plants.COST[b]),x+85,y+205,19)
		label(Run.FUSION_TRAITS[i],x+316,y+205,18,TEAL)
		if can_add:
			var available: bool = pending_mode in ["lab","practice"] or (profile.ranks[a]>0 and profile.ranks[b]>0)
			var both := a in draft and b in draft
			option("pair"+str(i),Rect2(x+85,y+10,108,32),"已带齐" if both else ("加入阵容" if available else "尚未集齐"),"",not both,16,available and not both)
	var note := "融合后生命上限相加，保留原有生命比例。战报会单独列出融合植物的贡献。"
	label(feedback if feedback_until>clock else note,720,772,19,TEAL)

func _wave_valid() -> bool:
	for group in custom:
		if group.is_empty(): return false
	return not custom.is_empty()

func _enemy_panel(lab: bool) -> void:
	_panel(1312,790,"投放僵尸" if lab else "自定义关卡")
	if lab:
		label("已暂停  ·  在场 %d / %d" % [run.bugs.size(),Run.LAB_LIMIT],258,111,23,TEAL)
		option("supply",Rect2(938,82,144,48),"补给 +1000","",false,17)
		option("wipe",Rect2(1096,82,175,48),"清除在场僵尸","",false,18)
		label("选择来路",166,176,20)
		for i in range(7):
			option("lane"+str(i),Rect2(247+102*i,154,91,44),"分散" if i==0 else "第 %d 行"%i,"",lab_lane==i-1,18)
		for i in range(3):
			var n: int = [1,3,6][i]
			option("amount"+str(n),Rect2(999+108*i,154,94,44),"%d 只"%n,"",lab_amount==n,18,not Run.is_boss(lab_kind) or n==1)
	else:
		label("共 %d 波  ·  第 %d 波有 %d 只" % [custom.size(),editing+1,custom[editing].size()],270,109,21,TEAL)
		option("blank",Rect2(1030,82,187,47),"清空当前波","",false,19,not custom[editing].is_empty())
		for j in range(custom.size()):
			option("round"+str(j),Rect2(107+74*j,154,64,46),str(j+1)+("!" if custom[j].is_empty() else ""),"",editing==j,20)
		option("add_wave",Rect2(868,154,139,46),"新增一波","",false,18,custom.size()<10)
		option("copy_wave",Rect2(1024,154,139,46),"复制此波","",false,18,custom.size()<10)
		option("del_wave",Rect2(1180,154,146,46),"删除此波","",false,18,custom.size()>1)
	for k in Run.ENEMIES.size():
		var x := 104+(k%6)*206
		var y := 228+floori(k/6.0)*149
		var rect := Rect2(x,y,196,135)
		var count: int = 0 if lab else custom[editing].count(k)
		var picked: bool = lab_kind==k if lab else count>0
		var color := Color("f6e4bb") if not Run.is_boss(k) else Color("ebd3f5")
		if picked: color = Color("c4ebad") if not Run.is_boss(k) else Color("ffd480")
		if picked and lab: box(rect.grow(4),GOLD,20)
		tile(rect,color.lightened(0.09) if rect.has_point(pointer) else color,Color("b69464"),17,4)
		_zombie(k,Vector2(x+36,y+104),0.56 if Run.is_boss(k) or k==3 else 0.74,clock+k)
		label(Run.ENEMIES[k],x+129,y+32,19)
		if lab:
			areas["target"+str(k)] = rect
			label("基础生命  %d"%Run.BUG_HP[k],x+129,y+69,16,TEAL,false)
			box(Rect2(x+75,y+93,109,28),TEAL if picked else Color("fff9da"),12)
			label("已选择" if picked else ("首领" if Run.is_boss(k) else "选择"),x+129,y+106,16,CREAM if picked else TEAL)
		else:
			option("minus"+str(k),Rect2(x+69,y+65,39,44),"−","",false,24,count>0)
			label(str(count),x+129,y+87,23)
			option("plus"+str(k),Rect2(x+150,y+65,39,44),"+","",true,23)
	box(Rect2(103,691,1228,107),TEAL,21)
	var a: String
	var b: String
	if lab:
		a = Run.ENEMIES[lab_kind]+"   ·   "+Run.ENEMY_TRAITS[lab_kind]
		b = "首领每次只能在场一位。按 T 再次投放，按 S 查看统计。"
		option("spawn",Rect2(987,710,316,62),"投放 %d 只并继续"%lab_amount,"play",true,22)
	else:
		a = "每波 1～30 只，最多 1 位首领。按添加顺序出场，路线随机。"
		b = "保存配置后进入选卡页。标有 ! 的波次尚未添加僵尸。"
		option("build",Rect2(987,710,316,62),"保存并选卡","play",true,24,_wave_valid())
	label(feedback if feedback_until>clock else a,131,724,20,GOLD if feedback_until>clock else CREAM,true,0,INK,false)
	label(b,131,765,18,Color("d0efb7"),false,0,INK,false)

func _report_data() -> Array:
	# 主类型总量包含融合后的贡献，拆成两行前先减去重合部分。
	var rows := []
	var active := []
	for p in run.plants.values():
		if p.has("fusion"): active.append(p.fusion)
	for k in run.hand:
		var base: Dictionary = run.stats[k].duplicate()
		base.id = k
		base.fused = false
		rows.append(base)
		for i in range(Run.RECIPES.size()):
			if k!=Run.RECIPES[i][0]: continue
			var fusion: Dictionary = run.fusion_stats[i].duplicate()
			if fusion.damage+fusion.heal+fusion.dew==0 and i not in active: continue
			fusion.id = i
			fusion.fused = true
			for field in ["damage","heal","dew"]:
				base[field] = maxf(0.0,base[field]-fusion[field])
			rows.append(fusion)
	return rows

func _report() -> void:
	_panel(1140,776,"战斗统计")
	label(run.title(),324,115,23,TEAL)
	label("击退 %d 只  ·  %02d:%02d" % [run.kills,int(run.elapsed)/60,int(run.elapsed)%60],1074,115,20,TEAL)
	var fields := ["damage","heal","dew"]
	var colors := [Color("fa9460"),Color("8ad36e"),Color("61dbe8")]
	var totals := [0.0,0.0,0.0]
	var highest := [0.0,0.0,0.0]
	var order := _report_data()
	for row in order:
		for j in range(3):
			var value: float = row[fields[j]]
			totals[j] += value
			highest[j] = maxf(highest[j],value)
	box(Rect2(191,161,1058,77),TEAL,18)
	label("出战伙伴",323,198,22,CREAM)
	for j in range(3):
		var x := 590+j*250
		areas["sort"+str(j)] = Rect2(x-117,167,234,65)
		if report_column==j:
			box(areas["sort"+str(j)],Color("174432"),15)
		label(["伤害","治疗","产露"][j]+"  "+str(roundi(totals[j])),x,198,22,GOLD if report_column==j else CREAM)
	var key: String = fields[report_column]
	order.sort_custom(func(a,b): return a[key]>b[key])
	var step := mini(64,floori(512.0/maxi(1,order.size())))
	var compact := step<55
	for i in range(order.size()):
		var entry: Dictionary = order[i]
		var k: int = entry.id
		var y := 246+step*(0.5+i)
		var shade := Color("f7e7b9") if i%2==0 else Color("f9f2d9")
		box(Rect2(191,y-step*0.5+2,1058,step-4),Color("d8eac5") if entry.fused else shade,11)
		var at := Vector2(243,y+step*0.39)
		if entry.fused:
			_fusion_flower(k,at,step*0.0096,clock+i)
		else:
			_flower(k,at,step*0.0096,clock+i)
		label(Run.FUSION_NAMES[k] if entry.fused else Plants.NAMES[k],339,y,18 if compact else 20)
		if i==0 and highest[report_column]>0:
			star(Vector2(420,y),14,true,0.12)
		for j in range(3):
			var x := 590+j*250
			var value: float = entry[fields[j]]
			var bar_height := 5 if compact else 8
			box(Rect2(x-98,y+9,196,bar_height),Color("dbcda7"),4)
			if value>0:
				box(Rect2(x-98,y+9,maxf(3,196*value/highest[j]),bar_height),colors[j],4)
			label(str(roundi(value)),x,y-6,17 if compact else 19,INK)
	label("点击表头排序。伤害含破盾，治疗只算实际恢复，产露不计天降。",720,781,19,TEAL)

func _result() -> void:
	if run.mode=="":
		super._result()
		if popup=="win":
			option("stats",Rect2(953,134,178,48),"战后统计","quests",false,19)
		else:
			option("stats",Rect2(624,747,192,56),"战后统计","quests",false,21)
		return
	var won := popup=="win"
	var practice := run.mode=="practice"
	_panel(790,574,("试玩成功" if practice else "挑战成功") if won else "防线被突破",false)
	if won and practice:
		_flower(Profile.CARDS[run.level],Vector2(720,335),1.52,clock)
		for side in [-1,1]:
			glint(Vector2(720+side*92,265+sin(clock*2+side)*6),12,GOLD)
	elif won:
		for j in range(3):
			star(Vector2(720+(j-1)*88,278-14*(j%2)),34+(j%2)*8,run.rating()>j,(j-1)*0.15)
	else:
		_zombie(0,Vector2(720,324),0.95,clock)
	label(run.title(),720,365,28)
	label("击退 %d 只僵尸     用时 %d 分 %02d 秒" % [run.kills,int(run.elapsed)/60,int(run.elapsed)%60],720,413,21,TEAL,false)
	var note := "关卡配置已保留，可以继续调整波次。" if run.mode=="custom" else "本次挑战未获得奖励。"
	if practice:
		note = "试玩不计星级和奖励。通过第 %d 关后可正式挑战本关。"%run.level
	elif won and run.mode!="custom":
		note = "已获得 %d 金币和 %d 张强化卡" % [prize.coins,prize.wild]
		if run.mode=="fusion" and run.discoveries.size()>=3:
			note += "（含 120 融合奖金）"
	box(Rect2(389,461,662,64),Color("f5e5af"),16)
	label(note,720,492,22,BROWN)
	option("stats",Rect2(588,548,264,54),"战后统计","quests",false,22)
	option("home",Rect2(380,633,183,62),"返回首页","",false,22)
	option("levels" if practice else "arcade",Rect2(584,633,213,62),"关卡选择" if practice else "挑战乐园","",practice,22)
	option("restart",Rect2(819,633,236,62),"再来一局","play",not practice,23)
