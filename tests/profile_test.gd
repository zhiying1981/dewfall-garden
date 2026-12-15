extends SceneTree
## 在项目目录运行 godot --headless --script res://tests/profile_test.gd
## 存档通过内存中的文本往返，整个测试不读写玩家文件。
const Profile := preload("res://profile.gd")
const Plants := preload("res://plants.gd")
var checks := 0
var failures := 0


func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)


func _initialize() -> void:
	_rewards()
	_shop()
	_equipment()
	_upgrades()
	_legacy()
	_restore()
	_v4()
	_v51()
	print("Profile tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures == 0 else 1)


func _state(p: Profile) -> Array:
	# 深复制数组，防止失败的操作悄悄改写对照组。
	return [p.stars,p.unlocked,p.ranks,p.cards,p.wild,p.coins,p.equipped,p.bag,p.music,
		p.deck,p.evolved,p.pity,p.best,p.day,p.daily_progress,p.daily_claims,p.achievements,p.facilities,
		p.skins,p.owned_skins,p.presets,p.custom_waves].duplicate(true)


func _reload(p: Profile) -> Profile:
	var saved := ConfigFile.new()
	p.write(saved)
	var text := saved.encode_to_text()
	var parsed := ConfigFile.new()
	verify(parsed.parse(text)==OK,"序列化后的文本可重新解析")
	verify(parsed.get_value("garden","version",0)==4,"新档写入版本号")
	var next := Profile.new()
	verify(not next.read(parsed),"新档不可再次触发旧档补偿")
	verify(_state(next)==_state(p),"还原全部进度、资源、装备与声音开关")
	return next


func _rewards() -> void:
	var p := Profile.new()
	verify(p.ranks.slice(0,6).count(1)==6 and p.ranks.count(0)==24 and p.unlocked==0,"新档只开放初始伙伴和第一关")
	verify(p.coins==0 and p.wild==0 and p.cards.count(0)==30 and p.stars.count(0)==30,"新档无奖励")
	var before := _state(p)
	for invalid in [[-1,3],[1,2],[9,1],[0,0],[0,4]]:
		verify(p.award(invalid[0],invalid[1]).is_empty() and _state(p)==before,"无效关卡或星级不发奖 %s" % str(invalid))
	var a := p.award(0,2)
	verify(a.first and a.fresh and a.kind==6 and a.count==2 and a.wild==2 and a.coins==240,"首通结算内容")
	verify(p.coins==240 and p.wild==2 and p.cards[6]==2 and p.ranks[6]==1 and p.unlocked==1,"首通资源入账和解锁")
	a = p.award(0,1)
	verify(not a.first and not a.fresh and a.count==1 and a.wild==1 and a.coins==90,"重玩只发重复奖励")
	verify(p.stars[0]==2 and p.unlocked==1 and p.coins==330 and p.cards[6]==3 and p.wild==3,"低星重玩保留历史最好成绩")
	a = p.award(0,3)
	verify(not a.first and p.stars[0]==3 and p.coins==440 and p.cards[6]==4 and p.wild==4,"重玩可提高星级")
	var route := Profile.new()
	for i in range(9):
		var k: int = [6,0,7,1,8,3,9,5,6][i]
		var step := route.award(i,3)
		verify(step.first and step.kind==k and step.fresh==(i in [0,2,4,6]),"第 %d 关奖励对象与首次解锁" % (i+1))
		verify(route.unlocked==i+1 and route.ranks[k]==1,"第 %d 关通关后进度" % (i+1))
	verify(route.coins==3600 and route.wild==18 and route.cards.slice(0,12)==[2,2,0,2,0,2,4,2,2,2,0,0],"九关全三星的总收益")
	for i in range(9,20):
		var k: int = [12,13,14,15,2,16,17,4,18,8,19][i-9]
		var step := route.award(i,3)
		verify(step.first and step.kind==k and step.fresh==(k>=12) and route.ranks[k]==1,"第 %d 关解锁" % (i+1))
	verify(route.unlocked==20 and route.tasks(false)[5].ready and not route.claim(false,6),"打完第 20 关后解锁第 21 关，保留原成就")
	verify(route.coins==11850 and route.wild==40,"旧关卡收益不变")
	for i in range(20,30):
		var step := route.award(i,3)
		verify(step.first and step.fresh and step.kind==i and step.count==2 and route.ranks[i]==1 and Plants.UNLOCK[i]==i+1,"第 %d 关对应独立新伙伴" % (i+1))
	verify(route.award(30,3).is_empty() and route.unlocked==29,"最终关不开放第三十一关")
	verify(route.coins==23025 and route.wild==60 and route.claim(false,5) and route.claim(false,6),"新旧通关成就可同时领取")
	verify(route.coins==24325 and route.wild==80 and not route.claim(false,5) and not route.claim(false,6),"通关成就只发一次")
	verify(route.award(29,3).coins==545 and route.unlocked==29,"最终关可重玩")
	_reload(route)


func _shop() -> void:
	var p := Profile.new()
	for item in range(6):
		var price: int = [320,420,160,200,140,180][item]
		p.coins = price-1
		var before := _state(p)
		verify(not p.can_buy(item) and not p.buy(item) and _state(p)==before,"余额不足时不扣款 %d" % item)
		p.coins = price
		verify(p.can_buy(item) and p.buy(item) and p.coins==0,"刚好够支付时按标价扣款 %d" % item)
	verify(p.ranks[10]==1 and p.ranks[11]==1 and p.wild==5 and p.bag==[0,1,1,1],"商品分别进入植物、强化卡和背包")
	p.coins = 7000
	for item in [-1,0,1,18,99]:
		var before := _state(p)
		verify(not p.can_buy(item) and not p.buy(item) and _state(p)==before,"拒绝重复购买植物或越界商品 %d" % item)
	verify(p.buy(2) and p.wild==10 and p.coins==6840,"强化卡包允许再次购买")
	verify(p.equip(0,1),"背包装备可使用")
	for i in range(29):
		verify(p.buy(3),"烈阳石第 %d 件可购买" % (i+2))
	var full := _state(p)
	verify(p.bag[1]==29 and not p.buy(3) and _state(p)==full,"同类装备购买上限包括已穿戴装备")


func _equipment() -> void:
	var p := Profile.new()
	p.coins = 520
	verify(p.buy(3) and p.buy(4) and p.buy(5) and p.coins==0,"购买三种装备")
	for args in [[-1,1],[12,1],[6,1],[1,-1],[1,4],[0,0]]:
		var before := _state(p)
		verify(not p.equip(args[0],args[1]) and _state(p)==before,"拒绝无效装备操作 %s" % str(args))
	verify(p.equip(0,1) and p.bag==[0,0,1,1] and p.equipped[0]==1,"装备时取走背包物品")
	var worn := _state(p)
	verify(not p.equip(0,1) and not p.equip(1,1) and _state(p)==worn,"不能重复穿戴或共享同一件装备")
	verify(p.equip(0,2) and p.equipped[0]==2 and p.bag==[0,1,0,1],"换装时旧装备退回背包")
	verify(p.equip(1,1) and p.equip(2,3),"退回的装备可重新分配")
	worn = _state(p)
	verify(not p.equip(1,2) and _state(p)==worn,"换装目标缺货时保留原装备")
	verify(p.equip(0,0) and p.equipped[0]==0 and p.bag==[0,0,1,0],"卸下装备归还库存")
	verify(p.equip(1,0) and p.equip(2,0) and p.bag==[0,1,1,1],"全部卸下后装备数量守恒")


func _upgrades() -> void:
	var p := Profile.new()
	p.wild = 20
	for k in [-1,6,10,12]:
		var before := _state(p)
		verify(not p.can_upgrade(k) and not p.upgrade(k) and _state(p)==before,"未解锁或无效植物不可升级 %d" % k)
	p.wild = 0
	p.cards[1] = 1
	var shortfall := _state(p)
	verify(not p.upgrade(1) and _state(p)==shortfall,"缺一张卡时不扣资源")
	p.cards[1] = 3
	p.wild = 7
	verify(p.upgrade(1) and p.ranks[1]==2 and p.cards[1]==1 and p.wild==7,"升二级优先消耗两张专属卡")
	verify(p.upgrade(1) and p.ranks[1]==3 and p.cards[1]==0 and p.wild==5,"升三级用一张专属和两张通用卡")
	verify(p.upgrade(1) and p.ranks[1]==4 and p.wild==0,"升四级可单用五张通用卡")
	p.cards[1] = 11
	verify(p.upgrade(1) and p.ranks[1]==5 and p.cards[1]==0 and p.wild==3,"升满级消耗八张，余下三张转通用卡")
	p.wild = 50
	var capped := _state(p)
	verify(Plants.MAX_LEVEL==5 and not p.can_upgrade(1) and not p.upgrade(1) and _state(p)==capped,"满级后不能继续扣卡")
	for i in range(3):
		p.award(i,1)
	var wild_before := p.wild
	var a := p.award(3,1)
	verify(a.kind==1 and a.count==0 and a.wild==4 and p.cards[1]==0 and p.wild==wild_before+4,"满级伙伴首通奖励换为通用卡")
	a = p.award(3,1)
	verify(a.count==0 and a.wild==2 and p.cards[1]==0 and p.wild==wild_before+6,"满级伙伴重玩奖励换为通用卡")


func _legacy() -> void:
	var legacy := ConfigFile.new()
	verify(legacy.parse("[score]\n0=3\n1=1\n2=2\n[settings]\nmusic=false\n")==OK,"读取旧版三关存档样本")
	var p := Profile.new()
	verify(p.read(legacy),"识别未标记版本的旧存档")
	verify(not p.music and p.stars.slice(0,3)==[3,1,2] and p.unlocked==3,"迁移保留旧版星级与静音状态")
	verify(p.ranks.slice(0,8).count(1)==8 and p.ranks.count(0)==22,"迁移补发两种伙伴")
	verify(p.coins==825 and p.wild==6 and p.cards.slice(0,12)==[2,0,0,0,0,0,2,2,0,0,0,0],"按旧版实际星级补发首通资源")
	var next := _reload(_reload(p))
	verify(next.coins==825 and next.wild==6 and not next.award(1,3).first and next.coins==950,"迁移后的存档重载不重复补偿")


func _restore() -> void:
	var p := Profile.new()
	for i in range(9):
		p.award(i,1+i%3)
	p.music = false
	for item in [0,1,2,3,3,4,5]:
		verify(p.buy(item),"恢复测试准备商品 %d" % item)
	verify(p.equip(10,1) and p.equip(7,2) and p.upgrade(10) and p.upgrade(6),"同时保存穿戴、库存和强化")
	var before := _state(p)
	var next := _reload(p)
	verify(next.unlocked==9 and next.equip(10,0) and next.bag[1]==2,"恢复后能直接操作装备")
	verify(next.upgrade(10) and next.ranks[10]==3 and next.buy(2),"恢复后可以继续强化和购买")
	verify(_state(p)==before,"恢复的是独立对象，没有共享可变状态")
	_reload(next)


func _v4() -> void:
	var old := ConfigFile.new()
	old.parse("[garden]\nversion=3\ncoins=999\nwild=16\n[score]\n0=2\n[ranks]\n1=5\n10=2\n[cards]\n6=7\n[gear]\n10=1\n[items]\n2=3\n")
	var p := Profile.new()
	verify(p.read(old) and p.coins==999 and p.wild==16 and p.cards[6]==7 and p.daily_progress.count(0)==4,"三版升级不重复发首通奖励")
	verify(p.equipped[10]==1 and p.bag[2]==3 and p.ranks[10]==2 and p.ranks[6]==1,"保留商店植物与装备")
	p = _reload(p)
	verify(not p.evolve(0) and p.evolve(1) and p.coins==699 and p.wild==10 and not p.evolve(1),"进化要求与单次扣款")
	verify(not p.set_deck([]) and not p.set_deck([1,1]) and not p.set_deck([19]) and not p.set_deck([-1]),"拒绝非法卡组")
	verify(p.set_deck([10]) and p.set_deck([0,1,2,3,4,5,6,10]) and not p.set_deck([0,1,2,3,4,5,6,10,7]),"卡组长度和顺序")
	verify(p.claim(false,3) and not p.claim(false,3) and not p.claim(true,0),"成就领取状态")
	var start_coins := p.coins
	for length in [12,3]:
		p.begin_endless()
		for wave in range(1,length+1):
			verify(p.endless_step(wave)==40 and p.endless_step(wave)==0,"无尽逐波结算且不重复发奖")
	verify(p.coins==start_coins+600 and p.daily_progress[2]==15 and p.best==12 and p.endless_step(0)==0,"无尽记录与结算")
	verify(p.claim(true,2) and not p.claim(true,2) and p.claim(false,4),"无尽任务和成就分开领取")
	p = _reload(p)
	verify(p.evolved[1] and not p.claim(true,2) and not p.claim(false,4),"重载后不重复领取")
	p.day = "2000-01-01"
	verify(p.refresh_day() and not p.tasks(true)[2].claimed and p.tasks(false)[4].claimed,"跨日只重置每日任务")
	p.award(0,3)
	var initial := p.coins
	verify(p.claim(true,0) and p.coins==initial+80 and not p.claim(true,0),"通关任务单次领取")
	var f := Profile.new()
	verify(f.chest().is_empty() and f.pity==0,"余额不足不开宝箱")
	f.coins = 100*Profile.CHEST_COST
	f.pity = 9
	f = _reload(f)
	f._rng.seed = 78222
	for i in range(100):
		var previous := f.pity
		var a := f.chest()
		verify(a.kind!=10 and a.kind!=11 and a.rarity==Profile.RARITY[a.kind] and a.count==3 and f.ranks[a.kind]==1,"宝箱遵循稀有度和专属限制")
		verify(f.pity==(0 if a.rarity>=2 else previous+1) and (previous<9 or a.rarity>=2),"十次保底与重置")
	verify(f.coins==0 and f.ranks.slice(20).count(1)>0 and f.tasks(true)[1].ready,"宝箱可提前解锁新伙伴并计入每日任务")
	f.ranks.fill(5)
	f.coins = Profile.CHEST_COST
	verify(f.chest().wild==3 and f.wild==3,"满级抽卡转通用强化卡")

func _v51() -> void:
	var old := ConfigFile.new()
	old.parse("[garden]\nversion=4\ncoins=713\nwild=7\ndeck=[19,6]\nfacilities=[1,2,0,0,1,2]\n[achievements]\n5=true\n[ranks]\n19=5\n[evolved]\n19=true\n[skins]\n19=2\n[owned_skins]\n19=3\n[presets]\n1=[18,19]\n")
	for i in range(20):
		old.set_value("score",str(i),3)
	old.set_value("daily","day",Time.get_date_string_from_system())
	old.set_value("daily","0",2)
	var p := Profile.new()
	verify(not p.read(old) and p.stars.count(3)==20 and p.unlocked==20,"5.1 通关档直接继续第 21 关")
	verify(p.ranks.slice(20).count(0)==10 and p.cards.count(0)==30 and p.coins==713 and p.wild==7,"新增卡槽为空，不补发旧奖励")
	verify(p.daily_progress[0]==2 and not p.claim(false,5) and not p.claim(false,6),"保留每日进度与原成就领取状态")
	verify(p.evolved[19] and p.skins[19]==2 and p.deck==[19,6] and p.presets[1]==[18,19] and p.facilities==[1,2,0,0,1,2],"保留旧档的进化、皮肤、阵容及设施")
	p = _reload(p)
	verify(p.award(20,2).fresh and p.coins==1653 and p.wild==9 and p.cards[20]==2,"旧存档继续领取第 21 关奖励")
	_reload(p)
