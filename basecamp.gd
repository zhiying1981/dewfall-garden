extends "res://screens.gd"
## 商店与植物强化。结算页打开时，关闭后返回原结算，不会重复发奖。
const Facility := preload("res://art/facility.gd")
var shop_page := 0
var chosen_plant := 0
var return_panel := ""
var feedback := ""
var feedback_until := 0.0

func _tip(s: String) -> void:
	feedback = s
	feedback_until = clock+3.4

func _gear_icon(kind: int, p: Vector2, scale_factor: float) -> void:
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	if kind==1:
		for j in range(8):
			draw_set_transform(p,j*PI/4,Vector2.ONE*scale_factor)
			poly([-7,-18,0,-35,7,-18],Color("ffa633"),BROWN,2)
		ring(Vector2.ZERO,23,Color("ffe673"),BROWN,3)
		poly([-16,-4,-6,-16,9,-14,17,-1,4,17,-10,13],Color("ff6e30"),BROWN,2)
		poly([-15,-4,-6,-15,8,-13,-3,-3],Color("ffd781"))
		poly([-3,-3,15,-1,4,15],Color("dd4129"))
	elif kind==2:
		poly([0,-33,28,-21,26,8,18,23,0,34,-18,23,-26,8,-28,-21],Color("559d80"),INK,3)
		poly([0,-28,23,-18,20,7,12,19,0,27,-12,19,-20,7,-23,-18],Color("a5e9a7"),INK,2)
		poly([0,-28,22,-18,20,6,12,18,0,26],Color("66c593"))
		poly([0,-19,14,-8,11,7,0,18,-11,7,-14,-8],Color("ffb143"),BROWN,2)
		poly([0,-18,12,-8,0,-3,-11,-8],Color("ffeb92"))
		poly([0,-3,12,-7,10,6,0,16],Color("e87d36"))
	else:
		poly([-18,20,-21,5,-18,-8,-8,-6,-16,-14,-1,-27,26,-34,26,-12,20,2,10,4,18,7,4,18,-10,21],Color("77ccfa"),Color("334373"),3)
		poly([-16,16,-16,2,6,-23,24,-32],Color("d3ffff"))
		poly([-14,19,20,-20,10,3,17,7,3,17],Color("9586ed"))
		line2(-26,30,13,-15,INK,5)
		line2(-26,30,13,-15,Color("fff2ae"),2.5)
	draw_set_transform(Vector2.ZERO)
	glint(p+Vector2(20,-24)*scale_factor,7*scale_factor,Color.WHITE)

func _header(shop: bool) -> void:
	_panel(1270,778,"花园商店" if shop else "植物强化")
	wallet(132,90)
	option("upgrade" if shop else "shop",Rect2(1118,88,119,49) if shop else Rect2(1048,88,183,49),"去强化" if shop else "逛商店","upgrade" if shop else "shop",false,21)
	box(Rect2(130,756,1180,56),TEAL,20)
	var note := "通关赚取金币。新植物可永久使用，道具可在强化页自由装卸。" if shop else "优先使用专属卡，缺少时用强化卡补齐。5 级可进化，技能数值和生命再提升 20%，同时解锁大招。"
	if shop and shop_page==1:
		note = "购买后自动启用，下局起生效。设施可同时使用，也可免费开关，不占植物装备栏。"
	elif shop and shop_page==2:
		note = "植物可提前解锁，通关仍能获得对应卡片。强化卡包可重复购买。"
	elif not shop and profile.facilities.has(1):
		note = "面板数值已计入启用的花园设施。植物达到 5 级后，可消耗金币和强化卡进化。"
	if feedback_until>clock:
		note = feedback
	label(note,720,783,20,GOLD if feedback_until>clock else CREAM)

func _shop() -> void:
	_header(true)
	option("tr_gold",Rect2(943,89,159,47),"修改器加金币","",false,18)
	var tabs := ["植物与装备","花园设施","植物与大卡包"]
	for j in range(3):
		option("shop_tab"+str(j),Rect2(218+339*j,158,318,46),tabs[j],["shop","levels","chest"][j],shop_page==j,21)
	var colors := ["ffce9d","d4c8fc","e3d4ff","ffe69f","c9e8bd","bbebff",
		"bcebf3","d5efbe","ffe5ac","ffd4de","ffdf9f","ded4ff",
		"ffcedb","bfe6fa","c7f1f2","d7cafa","e4d6ff","ffdd98"]
	var info := [
		["种植 200 露珠","投出熔岩球，灼烧","落点周围三行敌人。"],
		["种植 175 露珠","月刃贯穿整行，","返回时再攻击一次。"],
		["通用强化卡","适用于全部植物，","补足升级所缺的卡。"],
		[Plants.EFFECT[1],"加强伤害、产露","或治疗效果。"],
		[Plants.EFFECT[2],"提高最大生命值，","适合前排抗伤。"],
		[Plants.EFFECT[3],"缩短种植等待时间，","更快补齐防线。"],
		["开局露珠 +25","每局额外获得露珠，","更快种下第一排。"],
		["3 秒自动收取","露珠落下后自动收取，","也可以随时点击。"],
		["种植冷却 −10%","所有植物都能更快","再次种植。"],
		["植物生命 +15%","提高生命上限，","让前排更耐打。"],
		["技能数值 +10%","增强伤害、治疗和","产露，不影响大招。"],
		["大招冷却 −20%","进化大招冷却时间","从 40 秒缩至 32 秒。"],
		["种植 100 露珠","定期产出大颗露珠，","支撑高消耗阵容。"],
		["种植 200 露珠","释放连锁闪电，","一次击中至多三只。"],
		["种植 175 露珠","冰球在三行内爆开，","造成伤害并减速。"],
		["种植 275 露珠","陨石锁定高生命敌人，","冲击波伤及周围。"],
		["通用强化卡","一次获得 20 张，","比买小包节省 90 金币。"],
		["通用强化卡","一次获得 50 张，","比买小包省 400 金币。"]
	]
	for pos in range(6):
		var i := shop_page*6+pos
		var x := 131+(pos%3)*398
		var y := 227+floori(pos/3.0)*263
		var r := Rect2(x,y,380,239)
		var facility := shop_page==1
		var plant := Profile.SHOP_PLANTS.has(i)
		var pack := Profile.SHOP_PACKS.has(i)
		var state: int = profile.facilities[pos] if facility else 0
		var owned: bool = plant and profile.ranks[Profile.SHOP_PLANTS[i]]>0
		var badge := ""
		if facility:
			badge = ["永久设施","已启用","已停用"][state]
		elif plant: badge = "永久植物"
		elif pack: badge = "通用卡包"
		else: badge = "库存 ×%d" % profile.bag[i-2]
		tile(r,Color(colors[i]),Color("c49d61"),23,5)
		var at := Vector2(x+76,y+110)
		ring(at,52,Color("fff9db99"),Color("fff9e5"),2)
		if plant:
			_flower(Profile.SHOP_PLANTS[i],at+Vector2(0,43),1.12,clock+2*i)
		elif pack:
			if i>=16:
				ticket(at+Vector2(-14,2),29)
				if i==17: ticket(at+Vector2(14,-3),29)
			ticket(at,34)
		elif facility:
			Facility.draw(self,pos,at,1.09,clock)
		else:
			_gear_icon(i-2,at,1.14)
		label(Profile.GOODS[i],x+22,y+28,24,INK,true,0,INK,false)
		box(Rect2(x+247,y+12,112,34),Color("876343") if state==2 else TEAL,16)
		label(badge,x+303,y+28,17,GOLD if state==1 else CREAM)
		label(info[i][0],x+148,y+77,20,TEAL,true,0,INK,false)
		for line in range(2):
			label(info[i][line+1],x+148,y+111+line*27,17,INK,false,0,INK,false)
		var action := Rect2(x+165,y+168,191,50)
		if state>0:
			label("永久拥有",x+81,y+194,19,BROWN)
			option("switch_facility"+str(pos),action,"停用" if state==1 else "重新启用","",state==2,21)
		else:
			coin(Vector2(x+46,y+193),17)
			label(str(Profile.PRICES[i]),x+103,y+193,23,BROWN)
			var can := profile.can_buy(i)
			var caption := "已拥有" if owned else ("购买" if can else ("金币不足" if profile.coins<Profile.PRICES[i] else "已满"))
			option("buy"+str(i),action,caption,"check" if owned else "",can,21,can)

func _attributes(k: int, rank: int, gear: int, evo: bool) -> Array:
	var power := Plants.power(k,rank,gear,evo)
	var hp := Plants.health(k,rank,gear,evo)
	var cooldown := _seed_cooldown(k,rank,gear)
	if profile.facilities[4]==1: power = roundi(power*1.1)
	if profile.facilities[3]==1: hp = roundi(hp*1.15)
	return [str(power),str(hp),"%.2f 秒"%cooldown]

func _collection() -> void:
	_plant_tabs(127,166,614)
	for k in range(plant_page*15,plant_page*15+15):
		var x := 127+(k%5)*125
		var y := 243+floori((k%15)/5.0)*170
		var r := Rect2(x,y,114,130)
		var active := k==chosen_plant
		var locked: bool = profile.ranks[k]==0
		areas["pick"+str(k)] = r
		if r.has_point(pointer):
			y -= 3
			r.position.y = y
		var paper := Color(PLANT_COLORS[k]).lerp(Color("dcdfcc"),0.60 if locked else 0.0)
		if active:
			box(r.grow(5),Color("f1a530"),22)
		tile(r,paper,Color("bb995c"),17,4,TEAL if active else INK)
		_flower(k,Vector2(x+57,y+78),0.83,clock+k)
		label(Run.NAMES[k],x+57,y+92,18)
		if locked:
			icon("lock",Vector2(x+17,y+18),0.48)
			label(Plants.source(k),x+57,y+115,14,TEAL)
		else:
			box(Rect2(x+6,y+6,39,20),TEAL,9)
			label("进化" if profile.evolved[k] else "Lv.%d" % profile.ranks[k],x+26,y+16,12,GOLD if profile.evolved[k] else CREAM)
			if profile.equipped[k]:
				_gear_icon(profile.equipped[k],Vector2(x+95,y+20),0.40)
			elif profile.can_upgrade(k) or profile.can_evolve(k):
				icon("upgrade",Vector2(x+95,y+19),0.56)
			label("专属 ×%d" % profile.cards[k] if profile.ranks[k]<5 else Plants.SKILL[k],x+57,y+115,15,TEAL)

func _upgrade_panel() -> void:
	_header(false)
	_collection()
	var k := chosen_plant
	var rank: int = profile.ranks[k]
	var gear: int = profile.equipped[k]
	var next := mini(Plants.MAX_LEVEL,rank+1)
	var locked := rank==0
	var full := rank==Plants.MAX_LEVEL
	var evo: bool = profile.evolved[k]
	var cost: int = Plants.NEED[rank]
	box(Rect2(765,164,545,567),Color("ffefd0"),24,Color("d9b271"),2)
	box(Rect2(779,177,518,138),Color(PLANT_COLORS[k]),20)
	_flower(k,Vector2(842,302),1.39,clock+k)
	label(Plants.NAMES[k],931,209,29,INK,true,0,INK,false)
	label(Profile.RARITY_NAMES[Profile.RARITY[k]],1066,210,17,RARITY_INK[Profile.RARITY[k]])
	label("已进化" if evo else ("未解锁" if locked else "Lv.%d / %d" % [rank,Plants.MAX_LEVEL]),1196,210,21,TEAL)
	var info_size := 17 if face.get_string_size(Plants.TRAITS[k],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=365 else 15
	label(Plants.TRAITS[k],920,246,info_size,INK,false,0,INK,false)
	for i in range(Plants.MAX_LEVEL):
		star(Vector2(933+i*35,283),14,i<rank)
	dew_icon(Vector2(1169,284),12)
	label(str(Run.COST[k]),1220,282,21,TEAL)
	var names := [Plants.METRIC[k],"生命值","种植冷却"]
	var values := _attributes(k,rank,gear,evo)
	var upgrades := _attributes(k,next,gear,full)
	for i in range(3):
		var y := 347+i*38
		box(Rect2(784,y-17,505,34),Color("fff9e5"),12)
		label(names[i],865,y,18,TEAL)
		label(values[i],1034,y,19,INK)
		if not (locked or evo):
			label("→",1117,y,22,TEAL)
			label(upgrades[i],1210,y,19,Color("21814e"))
		else:
			label("基础属性" if locked else "已进化",1204,y,17,TEAL,false)
	label("强化道具",846,475,20,TEAL)
	label("每株可装备一件   ·   "+Plants.GEAR[gear],1130,475,17,INK,false)
	for j in range(1,4):
		var x := 783+(j-1)*171
		var r := Rect2(x,500,162,89)
		var active := gear==j
		var available: bool = not locked and (active or profile.bag[j]>0)
		if not locked:
			areas["gear"+str(j)] = r
		var col := Color("bee9b7") if active else (Color("fff9dc") if available else Color("ebe4ce"))
		box(r,col,16,TEAL if active or r.has_point(pointer) else Color("c6af7a"),3 if active else 2)
		_gear_icon(j,Vector2(x+28,539),0.58)
		label(Plants.GEAR[j],x+103,520,17)
		label("已装备" if active else "库存 ×%d" % profile.bag[j],x+103,545,15,TEAL,false)
		label(Plants.EFFECT[j],x+81,571,15,TEAL)
	if full:
		var effect: String = Plants.SKILL[k]+" · "+Plants.SPECIAL[k]
		var text_size := 16 if heavy.get_string_size(effect,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=516 else 14
		label(effect,1038,618,text_size,Color("784493"))
		if evo:
			box(Rect2(802,647,475,57),TEAL,17)
			label("已进化    战斗中按 Q，再点选这张卡",1038,675,19,GOLD)
		else:
			option("evolve",Rect2(799,646,478,56),"进化    %d 金币 + %d 强化卡" % [Profile.EVO_COINS,Profile.EVO_CARDS],"upgrade",true,20,profile.can_evolve(k))
		return
	var can := profile.can_upgrade(k)
	var info := "获取方式   "+_plant_source(k) if locked else "已经达到最高等级"
	if not (locked or full):
		var used := mini(cost,profile.cards[k])
		info = "升级需 %d 张    专属卡 %d  +  强化卡 %d" % [cost,used,cost-used]
		if not can:
			info += "    还差 %d 张" % (cost-used-profile.wild)
	label(info,1036,622,18,TEAL)
	var text := "升至 Lv.%d" % next if can else ("已满级" if full else ("尚未解锁" if locked else "卡片不足"))
	if locked and Profile.SHOP_PLANTS.values().has(k):
		option("shop_for",Rect2(858,649,356,55),"去商店购买","shop",true,22)
	else:
		option("level_up",Rect2(858,649,356,55),text,"upgrade" if can else "",true,22,can)

func _overlay() -> void:
	if popup not in ["shop","upgrade"]:
		super._overlay()
		return
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0c3027a9"))
	if popup=="shop":
		_shop()
	else:
		_upgrade_panel()
