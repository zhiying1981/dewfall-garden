extends "res://board.gd"
## 修改器界面。局内只展示当局可执行的指令，永久改动统一在首页进行。
const SWITCHES := [
	["无限露珠","种植和大招不消耗露珠"],
	["零冷却","种植和大招立即就绪"],
	["植物无敌","免受伤害，解除并免疫冰封"],
	["一击必杀","造成伤害即可击败僵尸和首领"]
]
var assists := [false,false,false,false]
var trainer_origin := ""
var backup_stamp := ""
var gold_origin := ""
var gold_text := ""
var gold_replace := false

func _gold_panel() -> void:
	_panel(926,738,"增加金币")
	var amount := gold_text.to_int()
	var valid := amount>0 and amount<=Store.MAX_ADD and profile.coins<=9223372036854775807-amount
	var total := profile.coins+amount if valid else profile.coins
	label("修改器",374,127,21,TEAL)
	box(Rect2(298,171,420,537),Color("fae9b9"),23,Color("debd74"),2)
	coin(Vector2(348,224),26)
	label("当前余额",439,222,22,TEAL)
	label(str(profile.coins),594,222,25 if profile.coins<100000000 else 17,BROWN)
	box(Rect2(320,271,376,108),Color("fffaf0"),20,Color("d6af63"),2)
	label("本次增加",393,324,21,TEAL)
	label("+"+str(amount),564,321,32,BROWN)
	line2(339,409,674,409,Color("ddb776"),2)
	label("快捷金额",507,445,21,BROWN)
	for j in range(4):
		var n: int = [1000,10000,100000,1000000][j]
		var r := Rect2(322+(j%2)*193,479+floori(j/2.0)*71,177,53)
		option("sum"+str(n),r,"+"+str(n),"",amount==n,21)
	label("增加后余额",408,652,19,TEAL)
	label(str(total),590,652,24 if total<100000000 else 16,INK)
	for i in range(12):
		var digit: String = str(i+1) if i<9 else ["清空","0","退格"][i-9]
		var id: String = "num"+digit if digit.is_valid_int() else ("reset_amount" if i==9 else "erase_digit")
		var area := Rect2(750+(i%3)*134,175+floori(i/3.0)*104,117,80)
		option(id,area,digit,"",false,29 if digit.is_valid_int() else 22)
	option("add_amount",Rect2(750,602,385,84),"确认增加","check",true,27,valid)
	box(Rect2(298,730,837,52),TEAL,17)
	label(feedback if feedback_until>clock else "点选金额或输入 1～7 位数字，按回车确认。首次修改前自动备份。",716,755,18,CREAM)


func _overlay() -> void:
	if popup not in ["trainer","restore_check","gold"]:
		super._overlay()
		return
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0a322bc1"))
	if popup=="gold":
		_gold_panel()
		return
	if popup=="restore_check":
		_panel(748,398,"恢复原存档",false)
		label("将回到  "+backup_stamp+"  的进度",720,357,26)
		label("备份之后获得的星星、卡片和其他奖励都会回退。",720,414,22,BROWN)
		label("当前进度会另存一份，所有战斗辅助将关闭。",720,456,21,TEAL,false)
		option("back",Rect2(428,523,265,68),"取消","back",false,25)
		option("tr_restore",Rect2(746,523,265,68),"确认恢复","",true,25)
		return
	_panel(1220,754,"花园修改器")
	wallet(149,95)
	option("tr_gold",Rect2(985,90,238,52),"     增加金币","",true,22)
	coin(Vector2(1042,115),16)
	box(Rect2(146,169,562,535),Color("faeabe"),25,Color("dec58d"),2)
	box(Rect2(732,169,562,535),Color("dcefc9"),25,Color("a6c384"),2)
	if run:
		_battle_tools()
	else:
		_progress_tools()
	_switches()
	box(Rect2(146,723,1148,73),INK,22)
	var msg := "首次使用前自动备份，随时可在首页恢复原进度。"
	if backup_stamp:
		msg = "修改前的备份    "+backup_stamp+"     ·     后续操作会保留这份备份"
	if run:
		msg = "战斗已暂停。返回首页后可修改关卡、植物和资源，或恢复存档。"
	var notice := feedback_until>clock
	label(feedback if notice else msg,176,758,20,GOLD if notice else CREAM,true,0,INK,false)
	if run:
		option("tr_resume",Rect2(1059,733,222,48),"继续战斗","play",true,21)
	else:
		option("tr_check",Rect2(1059,733,222,48),"恢复原存档","back",false,20,backup_stamp!="")

func _progress_tools() -> void:
	label("冒险存档",252,210,28)
	box(Rect2(525,190,153,40),Color("f8d587"),18)
	label("永久生效",601,209,19,BROWN)
	box(Rect2(171,249,512,64),Color("fff8df"),18)
	star(Vector2(208,281),19,true,-0.12)
	var points := 0
	for n in profile.stars:
		points += n
	label("%d / 90 星"%points,297,280,22)
	line2(407,263,407,298,Color("d8c28e"),2)
	_flower(0,Vector2(455,306),0.58,clock)
	label("%d / 30 种植物"%(profile.ranks.size()-profile.ranks.count(0)),567,280,21)
	var r := Rect2(171,333,512,85)
	areas["tr_clear"] = r
	var hot := r.has_point(pointer)
	if hot:
		r = shift(r,-3)
	tile(r,Color("ffe581") if hot else GOLD,Color("e29134"),22,7)
	var mid := r.get_center()
	for i in range(3):
		star(mid+Vector2(-205+i*31,5 if i!=1 else -8),21 if i!=1 else 26,true,(i-1)*0.22)
	label("一键三星通关",mid.x+50,mid.y-15,29,BROWN)
	label("全部 30 关   ·   补发未领的首通奖励",mid.x+50,mid.y+18,17,BROWN,false)
	option("tr_unlock",Rect2(171,444,248,63),"解锁全部植物","",false,22)
	option("tr_max",Rect2(435,444,248,63),"全员满级进化","upgrade",false,21)
	option("tr_coins",Rect2(171,529,248,62),"   金币 +10000","",false,21)
	option("tr_cards",Rect2(435,529,248,62),"   强化卡 +100","",false,21)
	coin(Vector2(211,560),16)
	ticket(Vector2(477,560),15)
	option("tr_gear",Rect2(171,613,248,61),"补装备各 30 件","chest",false,20)
	option("levels",Rect2(435,613,248,61),"关卡选择","levels",false,22)

func _battle_tools() -> void:
	label("战场指令",252,210,28)
	box(Rect2(525,190,153,40),Color("f8d587"),18)
	label("仅限本局",601,209,19,BROWN)
	box(Rect2(171,249,512,92),Color("fff8df"),18)
	_zombie(Run.BOSS,Vector2(223,329),0.53,clock)
	var title := run.title()
	label(title,448,275,23)
	label("在场 %d 只僵尸      剩余 %d 架风车" % [run.bugs.size(),run.fans.count(0.0)],448,313,19,TEAL)
	var can_win := not run.endless and run.mode!="lab"
	option("tr_win",Rect2(171,365,512,73),"本关立即胜利" if can_win else "当前模式无法跳关","check" if can_win else "lock",true,26,can_win)
	var note := "按剩余风车评星，正常发放通关奖励"
	if run.endless: note = "无尽模式按大波结算奖励"
	elif run.mode=="practice": note = "本局为关卡试玩，不计星级、不发奖励"
	elif run.mode!="": note = "试验和自定义关卡不发放奖励" if run.mode in ["lab","custom"] else "正常发放挑战奖励，不影响冒险星级"
	label(note,427,475,19,BROWN,false)
	option("tr_sweep",Rect2(171,515,512,65),"清除在场僵尸","",false,23)
	option("tr_fans",Rect2(171,607,512,65),"恢复全部风车","",false,23)
	fan(Vector2(309,634),clock*0.6,0.52)

func _switches() -> void:
	label("战斗辅助",840,210,28)
	label("退出游戏后自动关闭",1166,210,19,TEAL,false)
	for i in range(4):
		var r := Rect2(754,249+i*90,518,78)
		areas["tr_flag"+str(i)] = r
		var on: bool = assists[i]
		var over := r.has_point(pointer)
		var tint := Color("fff8dc") if on else Color("f4f9e8")
		box(r,Color.WHITE if over else tint,18,TEAL if over or on else Color("b8ce9e"),2)
		var y := r.get_center().y
		var at := Vector2(796,y)
		if i==0:
			dew_icon(at,23)
		else:
			_flower([0,15,2,1][i],at+Vector2(0,27),0.66,clock+i)
		label(SWITCHES[i][0],841,y-15,22,INK,true,0,INK,false)
		label(SWITCHES[i][1],841,y+15,17,TEAL,false,0,INK,false)
		box(Rect2(1151,y-21,102,42),TEAL if on else Color("d4decb"),21)
		ring(Vector2(1231 if on else 1173,y),15,GOLD if on else Color.WHITE)
		label("开" if on else "关",1185 if on else 1219,y-1,19,CREAM if on else TEAL)
	option("tr_off",Rect2(754,613,518,61),"全部关闭   ·   已开启 %d / 4"%assists.count(true),"",false,21,assists.has(true))
