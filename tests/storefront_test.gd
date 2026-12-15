extends SceneTree
## godot --headless --script res://tests/storefront_test.gd
## 购买与读档在内存里验证，修改器测试使用独立临时目录。
const Profile := preload("res://profile.gd")
const Plants := preload("res://plants.gd")
const Store := preload("res://trainer_store.gd")
const PRICES := [320,420,160,200,140,180,500,600,850,750,1000,1200,480,650,900,1500,550,1200]
var checks := 0
var failures := 0

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	_catalog()
	_facilities()
	_plants()
	_packs()
	_compatibility()
	_trainer()
	print("Storefront tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _text(p: Profile) -> String:
	var cfg := ConfigFile.new()
	p.write(cfg,false)
	return cfg.encode_to_text()

func _reload(p: Profile) -> Profile:
	var cfg := ConfigFile.new()
	verify(cfg.parse(_text(p))==OK and cfg.get_value("garden","version",0)==4,"存档格式仍为版本 4")
	var next := Profile.new()
	next.read(cfg)
	verify(_text(next)==_text(p),"全部字段独立往返")
	return next

func _reject(p: Profile, item: int) -> void:
	var before := _text(p)
	verify(not p.can_buy(item) and not p.buy(item) and _text(p)==before,"不可购买商品 %d 不改写存档或每日任务" % item)

func _catalog() -> void:
	verify(Profile.GOODS.size()==18 and Profile.PRICES==PRICES,"三页商品的数量和售价")
	verify(Profile.GOODS.slice(6,12)==["露珠水壶","采露风铃","暖阳花盆","生命花冠","勇气勋章","能量宝石"],"设施顺序与战斗槽位一致")
	verify(Profile.SHOP_PLANTS=={0:10,1:11,12:7,13:8,14:16,15:19},"商店植物索引")
	verify(Profile.SHOP_PACKS=={2:5,16:20,17:50},"商店卡包数量")
	for item in range(18):
		var p := Profile.new()
		p.coins = PRICES[item]-1
		_reject(p,item)
		p.coins += 1
		verify(p.can_buy(item) and p.buy(item) and p.coins==0,"恰好够支付商品 %d" % item)
		verify(p.daily_progress==[0,1,0,0] and p.tasks(true)[1].ready,"购买商品 %d 累计一次任务" % item)
		verify(p.claim(true,1) and p.coins==50 and not p.claim(true,1),"来自商品 %d 的每日奖励只能领取一次" % item)
	var rich := Profile.new()
	rich.coins = 100000
	for item in [-999,-1,18,19,99]:
		_reject(rich,item)

func _facilities() -> void:
	var p := Profile.new()
	p.coins = 9000
	verify(p.facilities==[0,0,0,0,0,0],"新档不附带设施")
	for i in range(6):
		var expected := p.facilities.duplicate()
		verify(not p.toggle_facility(i) and p.facilities==expected,"不能开启未购买设施 %d" % i)
		expected[i] = 1
		verify(p.buy(i+6) and p.facilities==expected,"购买后只自动启用相应设施 %d" % i)
		_reject(p,i+6)
		var coins := p.coins
		expected[i] = 2
		verify(p.toggle_facility(i) and p.facilities==expected,"关闭设施 %d" % i)
		_reject(p,i+6)
		expected[i] = 1
		verify(p.toggle_facility(i) and p.facilities==expected,"重新启用设施 %d" % i)
		verify(p.coins==coins and p.daily_progress[1]==i+1,"切换不收费不累计购买任务 %d" % i)
	verify(not p.toggle_facility(-1) and not p.toggle_facility(6) and not p.toggle_facility(88),"拒绝非法槽位")
	verify(p.coins==4100 and p.bag==[0,0,0,0] and p.wild==0,"设施购买不占背包和强化卡")
	for i in [1,3,5]:
		p.toggle_facility(i)
	var next := _reload(p)
	verify(next.facilities==[1,2,1,2,1,2],"保留混合开关状态")
	next.toggle_facility(0)
	verify(p.facilities[0]==1 and next.facilities[0]==2,"存档与原对象互不影响")
	for i in range(6):
		_reject(next,i+6)

func _plants() -> void:
	var p := Profile.new()
	p.coins = 10000
	for item in Profile.SHOP_PLANTS:
		var k: int = Profile.SHOP_PLANTS[item]
		verify(Plants.NAMES[k]==Profile.GOODS[item] and p.buy(item) and p.ranks[k]==1,"立即解锁 "+Plants.NAMES[k])
		_reject(p,item)
	verify(p.cards.count(0)==30 and p.wild==0 and p.stars.count(0)==30 and p.unlocked==0,"购买伙伴不消耗关卡首通机会")
	verify(p.save_preset(2,[10,11,7,8,16,19]) and p.set_deck([19,0,7]),"提前解锁的植物可加入预设和出战卡组")
	p = _reload(p)
	verify(p.load_preset(2)==[10,11,7,8,16,19] and p.deck==[19,0,7],"重载后保持购买权限、预设和出战顺序")
	var campaign := Profile.new()
	for stage in range(30):
		var result := p.award(stage,3)
		campaign.award(stage,3)
		if stage in [2,4,14,19]:
			verify(result.first and not result.fresh and result.count==2 and p.cards[result.kind]==2,"已购买的植物仍获得第 %d 关的两张首通卡" % (stage+1))
	for item in range(12,16):
		_reject(campaign,item)
		_reject(p,item)
	verify(campaign.can_buy(0) and campaign.can_buy(1),"全部通关后商店专属植物仍可购买")
	var maxed := Profile.new()
	maxed.coins = 480
	maxed.buy(12)
	maxed.ranks[7] = 5
	for i in range(2):
		maxed.award(i,3)
	var a := maxed.award(2,3)
	verify(a.first and not a.fresh and a.count==0 and a.wild==4,"提前买到的满级植物仍享受专属卡转换")

func _packs() -> void:
	var p := Profile.new()
	p.coins = 3820
	for i in range(2):
		for item in [2,16,17]:
			var previous := p.wild
			verify(p.buy(item) and p.wild==previous+Profile.SHOP_PACKS[item],"各规格卡包支持重复购买")
	verify(p.wild==150 and p.coins==0 and p.daily_progress[1]==6,"六次购买总额及购物计数")
	verify(p.cards.count(0)==30 and p.bag==[0,0,0,0] and p.facilities.count(0)==6,"通用卡包不影响专属卡、装备或设施")

func _compatibility() -> void:
	var data := ConfigFile.new()
	data.parse("[garden]\nversion=4\ncoins=2301\nwild=39\ndeck=[0,1,3]\n[presets]\n0=[3,1,0]\n[score]\n0=3\n")
	var old := Profile.new()
	old.read(data)
	verify(old.facilities.count(0)==6 and old.coins==2301 and old.wild==39 and old.load_preset(0)==[3,1,0],"旧档保留资源和阵容，设施默认未购买")
	data.set_value("garden","facilities",[1,2,3,-1,1.0,"1",2])
	var malformed := Profile.new()
	malformed.read(data)
	verify(malformed.facilities==[1,2,0,0,0,0],"只接受范围内的整数，忽略多余槽位")
	data.set_value("garden","facilities",[2,true])
	var short_list := Profile.new()
	short_list.read(data)
	verify(short_list.facilities==[2,0,0,0,0,0],"缺失值和布尔值不能解锁设施")
	data.set_value("garden","facilities","bad data")
	var bad := Profile.new()
	bad.read(data)
	verify(bad.facilities.count(0)==6 and bad.deck==[0,1,3],"设施段损坏不影响其余进度")
	bad.facilities[1] = 9
	verify(not bad.toggle_facility(1) and not bad.buy(7) and bad.coins==2301,"运行时状态异常不扣款")

func _trainer() -> void:
	var folder := "user://storefront-test-%d-%d/" % [OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		verify(false,"创建独立测试目录")
		return
	var store := Store.new(folder)
	var p := Profile.new()
	p.coins = 8500
	for item in [6,8,10,12,13,14,15,16,17]:
		p.buy(item)
	p.toggle_facility(2)
	p.save_preset(0,[7,8,16,19])
	p.set_custom_waves([[1,2],[13,0]])
	p.buy_skin(19,1)
	var before := _text(p)
	verify(store.save(p),"保存购买记录")
	var trained := store.change(p,"max")
	verify(trained!=null and trained.facilities==[1,0,2,0,1,0] and trained.load_preset(0)==[7,8,16,19],"修改器升级不影响设施与预设")
	if trained!=null:
		trained.toggle_facility(0)
		trained.buy(7)
		verify(store.save(trained),"修改后普通保存")
		var restored := store.change(trained,"restore")
		verify(restored!=null and _text(restored)==before,"修改器恢复先前的设施、金币、卡片、皮肤和预设")
	for file in [store.current,store.original,store.previous]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder.trim_suffix("/"))
