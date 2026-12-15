extends "res://basecamp.gd"
## 战前选卡、每日任务和星光宝箱。只有确认阵容时才创建战局。
const Store := preload("res://trainer_store.gd")
var store := Store.new()
var draft: Array = []
var pending_level := 0
var pending_endless := false
var pending_mode := ""
var pending_weather := 0
var mode_title := ""
var mode_tip := ""
var mode_detail := ""
var deck_origin := ""
var focus_kind := 0
var daily := true
var draw_result: Dictionary = {}
var ten_results: Array = []
var drawn_at := -10.0

func _collection_action(id: String) -> bool:
	if popup=="deck" and (id.begins_with("preset_save") or id.begins_with("preset_load")):
		var slot := id.right(1).to_int()
		if pending_mode in Run.LOAN_MODES or slot<0 or slot>=profile.presets.size():
			return true
		if id=="preset_save"+str(slot):
			var previous: Array = profile.presets[slot]
			if not profile.save_preset(slot,draft):
				_tip("请选择 1～8 种已拥有的植物。")
			elif store.save(profile):
				_tip("已保存阵容 %d，共 %d 张卡。" % [slot+1,draft.size()])
			else:
				profile.presets[slot] = previous
				_tip("保存失败，原阵容仍可使用。")
		elif id=="preset_load"+str(slot):
			var ids := profile.load_preset(slot)
			if not ids.is_empty():
				draft = ids
				focus_kind = ids[0]
				plant_page = floori(focus_kind/15.0)
				_tip("已换上阵容 %d，可以继续调整。" % (slot+1))
		areas.clear()
		queue_redraw()
		return true
	if popup=="treasure" and id=="draw_ten":
		if clock-drawn_at<0.65 or profile.coins<Profile.TEN_COST:
			return true
		# 写入失败时不保留本次开箱，也不重复扣费。
		var previous := ConfigFile.new()
		profile.write(previous,false)
		var batch := profile.chest_ten()
		if batch.is_empty():
			return true
		if not store.save(profile):
			profile = Profile.new()
			profile.read(previous)
			_tip("存档写入失败，本次十连已取消，金币已退回。")
		else:
			draw_result = {}
			ten_results = batch
			drawn_at = clock
			feedback_until = 0
			chosen_plant = batch[0].kind
			for result in batch:
				if result.fresh:
					chosen_plant = result.kind
					break
		areas.clear()
		queue_redraw()
		return true
	return false

func _deck_text(s: String, x: float, y: float, max_width: float, size: int, color: Color) -> void:
	# 较长的自定义模式说明换成两行，不挤占下方的阵容栏。
	if heavy.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=max_width:
		label(s,x,y,size,color)
		return
	var half := ceili(s.length()*.5)
	var comma := s.find("，")
	if comma>=4 and comma<s.length()-3 and absi(comma+1-half)<=5:
		half = comma+1
	var a := s.left(half)
	var b := s.substr(half)
	while size>13 and maxf(heavy.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,heavy.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)>max_width:
		size -= 1
	label(a,x,y-size*.59,size,color)
	label(b,x,y+size*.59,size,color)

func _deck_panel() -> void:
	_panel(1320,804,"选择出战植物")
	var fixed := pending_mode in ["random","fusion"]
	var loan := pending_mode in Run.LOAN_MODES
	var level_id := clampi(pending_level,0,Profile.LAST)
	var stage_name := "无尽挑战" if pending_endless else "第 %d 关   %s" % [level_id+1,Run.TITLES[level_id]]
	if pending_mode not in ["","practice"]:
		stage_name = mode_title
	if pending_mode in ["","practice"] and not pending_endless:
		_deck_text(stage_name,179,99,181,20,TEAL)
		option("levels",Rect2(273,76,69,45),"换关","",false,18)
	else:
		_deck_text(stage_name,218,99,242,23,TEAL)
	option("weather",Rect2(350,76,140,45),"天气 · "+["晴","雨","雪"][clampi(pending_weather,0,2)],"",false,19)
	option("recipes",Rect2(936,76,112,45),"融合配方","",false,18)
	option("defaults",Rect2(1060,76,113,45),"初始阵容","",false,18,not fixed)
	option("empty",Rect2(1185,76,84,45),"清空","",false,18,not fixed)
	var focus := clampi(focus_kind,0,Plants.NAMES.size()-1)
	if floori(focus/15.0)!=plant_page: focus = plant_page*15
	_plant_tabs(105,145,803)
	for k in range(plant_page*15,plant_page*15+15):
		var x := 105+(k%5)*163
		var y := 219+floori((k%15)/5.0)*123
		var r := Rect2(x,y,151,100)
		var slot := draft.find(k)
		var owned: bool = loan or profile.ranks[k]>0
		var hover := r.has_point(pointer)
		if not fixed:
			areas["deck"+str(k)] = r
		if hover:
			focus = k
			y -= 2
			r.position.y = y
		var col := Color(PLANT_COLORS[k])
		if not owned:
			col = col.lerp(Color("d7d6ca"),0.73)
		if slot>=0:
			box(r.grow(4),Color("eda62e"),20)
		tile(r,col.lightened(0.12) if hover else col,Color("ad946a"),17,4)
		_flower(k,Vector2(x+39,y+84),0.77,clock+k)
		label(Plants.NAMES[k],x+108,y+22,19)
		if owned:
			dew_icon(Vector2(x+89,y+48),10)
			label(str(Plants.COST[k]),x+122,y+48,18)
			var note := "已进化" if profile.evolved[k] else "Lv.%d" % maxi(1,profile.ranks[k])
			if profile.ranks[k]==0:
				note = "借用 Lv.1"
			label(note,x+108,y+74,15,TEAL)
		else:
			label("第 %d 关" % Plants.UNLOCK[k] if Plants.UNLOCK[k]>0 else "商店",x+107,y+58,16,TEAL)
			icon("lock",Vector2(x+20,y+19),0.50)
		if slot>=0:
			ring(Vector2(x+17,y+16),14,TEAL,Color("fff2a3"),2)
			label(str(slot+1),x+17,y+15,16,CREAM)
		elif owned:
			ring(Vector2(x+16,y+15),7,RARITY_INK[Profile.RARITY[k]],CREAM,1)
	var boss_kind: int = Run.BOSS if pending_endless else Run.Waves.BOSSES[level_id]
	box(Rect2(932,148,398,418),Color("f2e6be"),23,Color("cbb071"),2)
	box(Rect2(947,161,368,132),Color(PLANT_COLORS[focus]),19)
	_flower(focus,Vector2(1030,277),1.24,clock)
	label(Plants.NAMES[focus],1200,191,26)
	label(Profile.RARITY_NAMES[Profile.RARITY[focus]],1200,228,20,RARITY_INK[Profile.RARITY[focus]])
	var status := "已进化" if profile.evolved[focus] else "等级 %d" % maxi(1,profile.ranks[focus])
	if profile.ranks[focus]==0:
		status = "借用 · 等级 1" if loan else Plants.source(focus)
	label(status,1200,264,18,TEAL)
	_deck_text(Plants.TRAITS[focus],1131,320,376,16,INK)
	label("大招 · "+Plants.SKILL[focus],1131,356,18,Color("724898"))
	line2(955,378,1306,378,Color("c5a96c"),2)
	if pending_mode not in ["","practice"]:
		box(Rect2(950,392,362,42),TEAL,14)
		_deck_text(mode_title,1131,412,350,21,CREAM)
		_deck_text(mode_tip,1131,463,352,18,INK)
		_deck_text(mode_detail,1131,519,352,17,TEAL)
	else:
		_zombie(boss_kind,Vector2(1015,492),0.92,clock)
		label("六位首领轮番登场" if pending_endless else Run.ENEMIES[boss_kind],1194,410,21,TEAL)
		label("每大波奖励 40 金币" if pending_endless else "共 %d 大波" % Run.WAVE_TOTAL[level_id],1194,448,18,INK)
		label("最高纪录 %d 大波" % profile.best if pending_endless else ("本关特色   "+Run.ENEMIES[Run.Waves.FEATURED[level_id]] if level_id>=3 else "注意右侧来路提示"),1194,483,17,TEAL)
		_deck_text("植物保留至防线失守。" if pending_endless else Run.ENEMY_TRAITS[boss_kind],1131,533,372,16,INK)
	var help := "点卡片加入或移除，按选择顺序排列。"
	if not draft.has(0) and not draft.has(7) and not draft.has(15) and not draft.has(23):
		help = "没有产露植物，前期需要等待天降露珠。"
	if loan:
		box(Rect2(104,583,1225,65),Color("e3ecbe"),18,Color("a9ba7a"),2)
		if fixed:
			var hint := "随机阵容已锁定。想尝试别的搭配，可以重新抽一组。"
			if pending_mode=="fusion":
				var names := PackedStringArray()
				for j in 4:
					for n in Run.RECIPES.size():
						if Run.RECIPES[n]==draft.slice(j*2,j*2+2):
							names.append(Run.FUSION_NAMES[n])
							break
				hint = "从左到右，每两张融合为    "+"   ·   ".join(names)
			label(hint,595,615,20,TEAL)
			option("reroll",Rect2(1118,593,188,40),"换一组","",true,19)
			help = "本局不修改已保存的阵容。"
		elif pending_mode=="practice":
			label("关卡试玩    ·    可借用全部 30 种植物。试玩不计星级、不发奖励，也不会覆盖常用阵容。",716,615,20,TEAL)
		else:
			label("试验场可借用全部 30 种植物。未解锁的植物按 1 级使用，本局阵容不写入预设。",716,615,20,TEAL)
	else:
		var hover_hint := _preset_strip()
		if hover_hint:
			help = hover_hint
	box(Rect2(104,665,1225,146),TEAL,22)
	label("已选 %d / 8" % draft.size(),189,695,21,GOLD)
	if feedback_until>clock:
		help = feedback
	label(help,286,695,18,CREAM,false,0,INK,false)
	for i in range(8):
		var x := 132+100*i
		var r := Rect2(x,722,86,74)
		var edge := Color("90b277")
		if pending_mode=="fusion":
			edge = Color(["ffcb5a","94edff","ffadbf","d8b1ff"][floori(i/2.0)])
			if i%2:
				ring(Vector2(x-7,759),10,edge)
				label("+",x-7,758,17,INK)
		box(r,Color(PLANT_COLORS[draft[i]]) if i<draft.size() else INK,14,edge,3)
		if i<draft.size():
			if not fixed:
				areas["remove"+str(i)] = r
			_flower(draft[i],Vector2(x+44,790),0.76,clock+i)
		label(str(i+1),x+12,736,14,INK if i<draft.size() else CREAM)
	option("deploy",Rect2(968,699,324,79),"开始试玩" if pending_mode=="practice" else "开始战斗","play",true,30,not draft.is_empty())

func _preset_strip() -> String:
	var hint := ""
	for slot in range(3):
		var x := 104+413*slot
		var ids: Array = profile.presets[slot]
		var active := not ids.is_empty() and ids==draft
		var r := Rect2(x,582,399,67)
		box(r,Color("d9efb4") if active else Color("f4e6bc"),17,Color("90b865") if active else Color("d9bc78"),2)
		label("阵容 %d" % (slot+1),x+51,615,19,TEAL)
		label(("空" if ids.is_empty() else "%d 张" % ids.size()),x+122,615,17,BROWN)
		option("preset_save"+str(slot),Rect2(x+165,593,99,39),"保存","",false,18,not draft.is_empty() and not active)
		option("preset_load"+str(slot),Rect2(x+278,593,106,39),"已选" if active else "换上","",true,18,not ids.is_empty() and not active)
		if r.has_point(pointer) and not ids.is_empty():
			var names := PackedStringArray()
			for k in ids:
				names.append(Plants.NAMES[k])
			hint = "  ".join(names)
	return hint

func _quests_panel() -> void:
	_panel(1150,764,"任务与成就")
	wallet(181,101)
	option("dailies",Rect2(438,160,251,57),"每日任务","quests",daily,23)
	option("badges",Rect2(749,160,251,57),"永久成就","levels",not daily,23)
	var goals := profile.tasks(daily)
	for i in range(goals.size()):
		var t: Dictionary = goals[i]
		var y := 249+i*(109 if daily else 67)
		var h := 96 if daily else 59
		var cy := y+h/2.0
		box(Rect2(219,y,1002,h),Color("d8efb7") if t.ready else (Color("ebe4ca") if t.claimed else Color("f7e8b8")),17)
		star(Vector2(254,cy),18,t.ready or t.claimed)
		label(t.title,289,cy-12,20,INK,true,0,INK,false)
		box(Rect2(290,cy+9,259,9),Color("c1bb98"),5)
		if t.progress>0:
			box(Rect2(290,cy+9,259*float(t.progress)/t.goal,9),TEAL,5)
		label("%d / %d" % [t.progress,t.goal],618,cy,19,TEAL)
		coin(Vector2(731,cy),16)
		label("+%d" % t.coins,792,cy,20)
		ticket(Vector2(902,cy),16)
		label("+%d" % t.wild,947,cy,20)
		option("claim"+str(i),Rect2(1022,cy-22,168,44),"已领取" if t.claimed else ("领取" if t.ready else "进行中"),"",t.ready,19,t.ready)
	var note := "每日任务按本机日期在午夜刷新，请及时领取奖励。" if daily else "每项成就限领取一次，奖励自动保存。"
	box(Rect2(222,736,997,58),TEAL,18)
	label(feedback if feedback_until>clock else note,720,764,19,CREAM)

func _chest_art(p: Vector2, opening: float) -> void:
	var lift := sin(PI*opening)
	draw_set_transform(p+Vector2(sin(45*opening)*lift*6,-lift*12),0,Vector2(1.0-lift*0.045,1.0+lift*0.09))
	box(Rect2(-120,75,240,22),Color("153d467c"),11)
	box(Rect2(-110,-9,220,90),Color("903f2c"),18,INK,6)
	box(Rect2(-103,1,206,65),Color("d47536"),12)
	for j in range(3):
		line2(-99,13+j*21,99,13+j*21,Color("ad5028"),3)
	for x in [-96,69]:
		box(Rect2(x,-14,27,92),GOLD,7,BROWN,4)
		ring(Vector2(x+13,56),4,BROWN)
	box(Rect2(-116,-24,232,27),Color("e68b31"),10,INK,4)
	box(Rect2(-108,-23,216,18),Color("ffda58"),7)
	box(Rect2(-112,-84-lift*24,224,70),Color("e37639"),22,INK,5)
	box(Rect2(-101,-75-lift*24,202,45),Color("ffab57"),18)
	for x in [-97,70]:
		box(Rect2(x,-82-lift*24,27,66),GOLD,9,BROWN,4)
	box(Rect2(-29,-35,58,62),Color("ffbf30"),15,BROWN,5)
	box(Rect2(-22,-30,44,47),Color("fff38b"),11)
	ring(Vector2(0,-13),10,TEAL)
	poly([-3,-12,3,-12,7,7,-7,7],TEAL)
	draw_set_transform(Vector2.ZERO)

func _treasure_panel() -> void:
	_panel(1150,754,"星光宝箱")
	wallet(181,106)
	var t := clampf((clock-drawn_at)/0.65,0,1)
	box(Rect2(214,182,1012,415),Color("243d4b"),26)
	box(Rect2(227,195,986,389),Color("294756"),19,Color("628478"),2)
	if ten_results.size()==10:
		_ten_board(t)
	else:
		_single_board(t)
	var one := profile.coins>=Profile.CHEST_COST
	var ten := profile.coins>=Profile.TEN_COST
	option("draw",Rect2(244,634,450,76),"单抽   ·   180 金币","chest",false,25,one and t>=1.)
	option("draw_ten",Rect2(732,634,464,76),"十连抽   ·   1800 金币","chest",true,25,ten and t>=1.)
	var note := "每箱 3 张卡，单抽和十连共享保底。满级卡转为强化卡，熔岩果和月刃兰为商店专属。"
	if not one:
		note = "金币不足 180，可通过冒险、任务或无尽挑战赚取金币。"
	if feedback_until>clock:
		note = feedback
	label(note,720,766,19,TEAL,false)

func _single_board(t: float) -> void:
	var opened := not draw_result.is_empty()
	var tier: int = draw_result.get("rarity",2)
	var accent := Color(["c4f492","78deff","ebacff","ffcf55"][tier])
	for i in range(23):
		var angle := clock*0.1+i*TAU/23
		var at := Vector2(464,382)
		var ray := (149+16*sin(i*7+clock))*(1+0.13*sin(t*PI))
		draw_colored_polygon(PackedVector2Array([at,at+Vector2.RIGHT.rotated(angle)*ray,at+Vector2.RIGHT.rotated(angle+0.13)*ray]),Color(accent,0.12))
		glint(at+Vector2.RIGHT.rotated(angle)*ray,3.5+2.6*sin(i*5-clock*3),accent)
	line2(701,226,701,551,Color("608675"),3)
	if not opened or t<0.45:
		_chest_art(Vector2(461,381),minf(1,t/0.45) if opened else 0.0)
		label("抽取植物卡，解锁新伙伴",461,540,23,CREAM)
	else:
		var k: int = draw_result.kind
		var f := (t-0.45)/0.55
		var p := Vector2(460,460+pow(1.0-f,3)*40)
		box(Rect2(340,222,242,313),Color(PLANT_COLORS[k]),25,accent,5)
		box(Rect2(372,241,180,40),RARITY_INK[tier],17)
		label(Profile.RARITY_NAMES[tier]+(" · 新伙伴" if draw_result.fresh else " · 植物卡"),462,261,19,CREAM)
		_flower(k,p,1.94+sin(PI*f)*0.19,clock)
		label(Plants.NAMES[k]+" ×3" if draw_result.count else "满级转强化卡 ×3",460,496,23)
		label("已解锁，可在战前选用" if draw_result.fresh else "奖励已放入背包",460,559,19,accent)
	label("每箱 3 张同种植物卡",954,240,28,CREAM)
	label("首次抽到可直接解锁该植物",954,289,19,Color("c1e8ca"),false)
	for i in range(4):
		var x := 745+(i%2)*219
		var y := 332+floori(i/2.0)*59
		box(Rect2(x,y,198,46),Color(["cceda6","b9e9ff","e7cafb","ffdb8b"][i]),14)
		label("%s    %d%%" % [Profile.RARITY_NAMES[i],[55,30,12,3][i]],x+99,y+23,19,RARITY_INK[i])
	label("至多 %d 箱内获得史诗或传说" % (Profile.PITY_LIMIT-profile.pity),955,486,22,GOLD)
	for j in range(Profile.PITY_LIMIT):
		star(Vector2(770+41*j,534),13,j<profile.pity)

func _ten_board(t: float) -> void:
	var fresh := 0
	for result in ten_results:
		if result.fresh:
			fresh += 1
	label("十连收获",310,222,24,GOLD)
	label("共 30 张卡   ·   新伙伴 %d 种" % fresh,551,222,18,CREAM)
	label("至多 %d 箱内获得史诗或传说" % (Profile.PITY_LIMIT-profile.pity),1016,222,18,Color("d2f8ec"))
	for i in range(10):
		var result: Dictionary = ten_results[i]
		var tier: int = result.rarity
		var k: int = result.kind
		var x := 248+(i%5)*191
		var y := 248+floori(i/5.)*163
		var f := clampf((t-i*.069)/.35,0.,1.)
		var glow := Color(["aee780","87ddff","e3a4ff","ffca4c"][tier])
		var rect := Rect2(x,y,180,150)
		if f<.02:
			box(rect,Color("345769"),15,Color("507483"),2)
			star(rect.get_center(),18,false)
			continue
		var dy := 10.*(1.-f)-4.*sin(PI*f)
		box(shift(rect,dy),Color(PLANT_COLORS[k]).lightened(.18),15,glow,4)
		box(Rect2(x+10,y+9+dy,61,25),RARITY_INK[tier],11)
		label(Profile.RARITY_NAMES[tier],x+40,y+21+dy,15,Color.WHITE)
		if result.fresh:
			box(Rect2(x+105,y+9+dy,65,25),Color("b24437"),11)
			label("新伙伴",x+137,y+21+dy,15,Color.WHITE)
		elif result.guaranteed:
			label("保底",x+142,y+21+dy,15,Color("7a4289"))
		_flower(k,Vector2(x+89,y+106+dy),.87+.09*sin(PI*f),clock+i)
		if result.count:
			label(Plants.NAMES[k]+" ×3",x+90,y+126+dy,19)
		else:
			label(Plants.NAMES[k]+" · 强化卡 ×3",x+90,y+126+dy,15,Color("653c83"))

func _overlay() -> void:
	if popup not in ["deck","quests","treasure"]:
		super._overlay()
		return
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0b3027aa"))
	match popup:
		"deck": _deck_panel()
		"quests": _quests_panel()
		"treasure": _treasure_panel()
