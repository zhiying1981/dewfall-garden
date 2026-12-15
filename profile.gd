extends RefCounted
## 关卡外的永久进度。rank 0 表示未解锁，装备编号 0 表示空槽。
const Plants := preload("res://plants.gd")
const CARDS := [6,0,7,1,8,3,9,5,6,12,13,14,15,2,16,17,4,18,8,19,20,21,22,23,24,25,26,27,28,29]
const LAST := 29
const RARITY := [0,0,0,1,1,1,0,1,2,1,2,3,1,2,1,2,2,3,2,3,1,2,1,2,1,2,2,2,3,3]
const RARITY_NAMES := ["普通","稀有","史诗","传说"]
const CHEST_COST := 180
const PITY_LIMIT := 10
const EVO_COINS := 300
const EVO_CARDS := 6
const DECK_LIMIT := 8
const SKIN_COST := 200
const SKIN_NAMES := ["默认","星夜","蜜糖"]
const TEN_COST := CHEST_COST*10
const DAILY := [
	["通关冒险关卡",1,80,1],["购买商品或开宝箱",1,50,1],
	["无尽累计守住大波",3,120,2],["通关冒险关卡",3,150,2]
]
const ACHIEVEMENTS := [
	["首次守住果园",1,100,2],["收集植物",10,160,3],
	["累计获得星星",30,240,4],["完成植物进化",1,200,3],
	["无尽单局守住大波",10,300,5],["通关 20 关冒险",20,500,8],
	["通关全部 30 关",30,800,12]
]
const GOODS := [
	"熔岩果","月刃兰","强化卡 ×5","烈阳石","守护琥珀","疾风羽",
	"露珠水壶","采露风铃","暖阳花盆","生命花冠","勇气勋章","能量宝石",
	"蜜露桃","雷光藤","雪绒球","星陨树","强化卡 ×20","强化卡 ×50"
]
const PRICES := [320,420,160,200,140,180,500,600,850,750,1000,1200,480,650,900,1500,550,1200]
const SHOP_PLANTS := {0:10,1:11,12:7,13:8,14:16,15:19}
const SHOP_PACKS := {2:5,16:20,17:50}
const PACK := SHOP_PACKS[2]
var stars := []
var ranks := []
var cards := []
var equipped := []
var evolved := []
var deck := [0,1,2,3,4,5]
var presets := [[],[],[]]
var custom_waves := [[0,0,0,0],[1,1,2,2],[4,0,0,0,0]]
var skins := []
var owned_skins := []
var bag := [0,0,0,0]
# 六个设施槽依次对应商品 6～11。0 未购买，1 启用，2 已关闭。
var facilities := [0,0,0,0,0,0]
var coins := 0
var wild := 0
var unlocked := 0
var music := true
var pity := 0
var best := 0
var _paid_wave := 0
var day := Time.get_date_string_from_system()
var daily_progress := [0,0,0,0]
var daily_claims := [false,false,false,false]
var achievements := []
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	achievements.resize(ACHIEVEMENTS.size())
	achievements.fill(false)
	stars.resize(LAST+1)
	stars.fill(0)
	for a in [ranks,cards,equipped,evolved,skins,owned_skins]:
		a.resize(RARITY.size())
		a.fill(0)
	evolved.fill(false)
	for i in range(6):
		ranks[i] = 1

func _valid_deck(ids: Array) -> bool:
	if ids.is_empty() or ids.size()>DECK_LIMIT:
		return false
	var valid := []
	for k in ids:
		if typeof(k)!=TYPE_INT or k<0 or k>=ranks.size() or ranks[k]==0 or valid.has(k):
			return false
		valid.append(k)
	return true

func set_deck(ids: Array) -> bool:
	if not _valid_deck(ids):
		return false
	deck = ids.duplicate()
	return true

func save_preset(slot: int, ids: Array) -> bool:
	if slot<0 or slot>=presets.size() or not _valid_deck(ids):
		return false
	presets[slot] = ids.duplicate()
	return true

func load_preset(slot: int) -> Array:
	if slot<0 or slot>=presets.size() or not _valid_deck(presets[slot]):
		return []
	# 只替换待选阵容，直到点击出战才应用到当前卡组。
	return presets[slot].duplicate()

func set_custom_waves(waves: Array) -> bool:
	if waves.is_empty() or waves.size()>10:
		return false
	for group in waves:
		if not group is Array or group.is_empty() or group.size()>30:
			return false
		var bosses := 0
		for kind in group:
			if typeof(kind)!=TYPE_INT or kind<0 or kind>17:
				return false
			if kind in [4,13,14,15,16,17]:
				bosses += 1
				if bosses>1:
					return false
	custom_waves = waves.duplicate(true)
	return true

func owns_skin(k: int, s: int) -> bool:
	if k<0 or k>=ranks.size() or ranks[k]==0 or s<0 or s>=SKIN_NAMES.size():
		return false
	return s==0 or (owned_skins[k] & s)!=0

func wear_skin(k: int, s: int) -> bool:
	if not owns_skin(k,s) or skins[k]==s:
		return false
	skins[k] = s
	return true

func buy_skin(k: int, s: int) -> bool:
	if k<0 or k>=ranks.size() or ranks[k]==0 or s<1 or s>=SKIN_NAMES.size():
		return false
	if coins<SKIN_COST or owns_skin(k,s):
		return false
	coins -= SKIN_COST
	owned_skins[k] |= s
	skins[k] = s
	refresh_day()
	daily_progress[1] += 1
	return true

func refresh_day() -> bool:
	var today := Time.get_date_string_from_system()
	if day==today:
		return false
	day = today
	daily_progress.fill(0)
	daily_claims.fill(false)
	return true

func tasks(daily: bool) -> Array:
	refresh_day()
	var rows := DAILY if daily else ACHIEVEMENTS
	var taken := daily_claims if daily else achievements
	var progress := daily_progress
	if not daily:
		var cleared := stars.size()-stars.count(0)
		var total := 0
		for n in stars:
			total += n
		progress = [cleared,ranks.size()-ranks.count(0),total,evolved.count(true),best,cleared,cleared]
	var result := []
	for i in range(rows.size()):
		var row: Array = rows[i]
		result.append({"title":row[0],"progress":mini(progress[i],row[1]),"goal":row[1],
			"coins":row[2],"wild":row[3],"claimed":taken[i],"ready":not taken[i] and progress[i]>=row[1]})
	return result

func claim(daily: bool, index: int) -> bool:
	var rows := tasks(daily)
	if index<0 or index>=rows.size() or not rows[index].ready:
		return false
	var taken := daily_claims if daily else achievements
	taken[index] = true
	coins += rows[index].coins
	wild += rows[index].wild
	return true

func begin_endless() -> void:
	_paid_wave = 0

func endless_step(count: int) -> int:
	if count<=_paid_wave:
		return 0
	_paid_wave = count
	refresh_day()
	daily_progress[2] += 1
	best = maxi(best,count)
	coins += 40
	return 40

func can_evolve(k: int) -> bool:
	return k>=0 and k<ranks.size() and ranks[k]==Plants.MAX_LEVEL and not evolved[k] and coins>=EVO_COINS and wild>=EVO_CARDS

func evolve(k: int) -> bool:
	if not can_evolve(k):
		return false
	coins -= EVO_COINS
	wild -= EVO_CARDS
	evolved[k] = true
	return true

func chest() -> Dictionary:
	if coins<CHEST_COST:
		return {}
	var roll := _rng.randi_range(1,100)
	var rarity := 0 if roll<=55 else (1 if roll<=85 else (2 if roll<=97 else 3))
	var guaranteed := pity>=PITY_LIMIT-1
	if guaranteed:
		rarity = maxi(rarity,2)
	var pool := []
	for i in range(RARITY.size()):
		if i!=10 and i!=11 and RARITY[i]==rarity:
			pool.append(i)
	var k: int = pool[_rng.randi_range(0,pool.size()-1)]
	var fresh: bool = ranks[k]==0
	if fresh:
		ranks[k] = 1
	pity = 0 if rarity>=2 else pity+1
	coins -= CHEST_COST
	refresh_day()
	daily_progress[1] += 1
	var count := 0 if ranks[k]==Plants.MAX_LEVEL else 3
	cards[k] += count
	wild += 3-count
	return {"kind":k,"count":count,"wild":3-count,"fresh":fresh,"rarity":rarity,"guaranteed":guaranteed}

func chest_ten() -> Array:
	if coins<TEN_COST:
		return []
	var rewards := []
	for i in range(10):
		rewards.append(chest())
	return rewards

func award(stage: int, rating: int) -> Dictionary:
	if stage<0 or stage>unlocked or rating<1 or rating>3:
		return {}
	refresh_day()
	daily_progress[0] += 1
	daily_progress[3] += 1
	var first: bool = stars[stage]==0
	stars[stage] = maxi(stars[stage],rating)
	unlocked = maxi(unlocked,mini(stage+1,LAST))
	var earned := 200+stage*35+20*rating if first else 80+stage*15+10*rating
	var k: int = CARDS[stage]
	var fresh: bool = ranks[k]==0
	if fresh:
		ranks[k] = 1
	var extra := 2 if first else 1
	var count := extra
	if ranks[k]==Plants.MAX_LEVEL:
		extra += count
		count = 0
	cards[k] += count
	wild += extra
	coins += earned
	return {"first":first,"coins":earned,"kind":k,"fresh":fresh,"count":count,"wild":extra}

func can_buy(item: int) -> bool:
	if item<0 or item>=GOODS.size() or coins<PRICES[item]:
		return false
	if SHOP_PLANTS.has(item):
		return ranks[SHOP_PLANTS[item]]==0
	if item>=3 and item<=5:
		return bag[item-2]+equipped.count(item-2)<ranks.size()
	if item>=6 and item<=11:
		var slot := item-6
		return slot<facilities.size() and typeof(facilities[slot])==TYPE_INT and facilities[slot]==0
	return SHOP_PACKS.has(item)

func buy(item: int) -> bool:
	if not can_buy(item):
		return false
	refresh_day()
	daily_progress[1] += 1
	coins -= PRICES[item]
	if SHOP_PLANTS.has(item):
		ranks[SHOP_PLANTS[item]] = 1
	elif SHOP_PACKS.has(item):
		wild += SHOP_PACKS[item]
	elif item>=6 and item<=11:
		facilities[item-6] = 1
	else:
		bag[item-2] += 1
	return true

func toggle_facility(slot: int) -> bool:
	if slot<0 or slot>=6 or slot>=facilities.size():
		return false
	if typeof(facilities[slot])!=TYPE_INT or facilities[slot] not in [1,2]:
		return false
	facilities[slot] = 2 if facilities[slot]==1 else 1
	return true

func can_upgrade(k: int) -> bool:
	return k>=0 and k<ranks.size() and ranks[k]>0 and ranks[k]<Plants.MAX_LEVEL and cards[k]+wild>=Plants.NEED[ranks[k]]

func upgrade(k: int) -> bool:
	if not can_upgrade(k):
		return false
	var cost: int = Plants.NEED[ranks[k]]
	var use := mini(cards[k],cost)
	cards[k] -= use
	wild -= cost-use
	ranks[k] += 1
	if ranks[k]==Plants.MAX_LEVEL:
		wild += cards[k]
		cards[k] = 0
	return true

func equip(k: int, slot: int) -> bool:
	if k<0 or k>=ranks.size() or ranks[k]==0 or slot<0 or slot>=bag.size():
		return false
	var old: int = equipped[k]
	if old==slot or (slot>0 and bag[slot]<=0):
		return false
	if old:
		bag[old] += 1
	if slot:
		bag[slot] -= 1
	equipped[k] = slot
	return true

func write(data: ConfigFile, refresh: bool=true) -> void:
	if refresh:
		refresh_day()
	data.set_value("garden","version",4)
	data.set_value("settings","music",music)
	data.set_value("garden","coins",coins)
	data.set_value("garden","wild",wild)
	data.set_value("garden","pity",pity)
	data.set_value("garden","best",best)
	data.set_value("garden","deck",deck.duplicate())
	data.set_value("garden","facilities",facilities.duplicate())
	data.set_value("garden","custom_waves",custom_waves.duplicate(true))
	for i in range(presets.size()):
		data.set_value("presets",str(i),presets[i].duplicate())
	data.set_value("daily","day",day)
	for i in range(DAILY.size()):
		data.set_value("daily",str(i),daily_progress[i])
		data.set_value("claimed",str(i),daily_claims[i])
	for i in range(ACHIEVEMENTS.size()):
		data.set_value("achievements",str(i),achievements[i])
	for i in range(stars.size()):
		data.set_value("score",str(i),stars[i])
	for k in range(ranks.size()):
		data.set_value("ranks",str(k),ranks[k])
		data.set_value("cards",str(k),cards[k])
		data.set_value("gear",str(k),equipped[k])
		data.set_value("evolved",str(k),evolved[k])
		data.set_value("skins",str(k),skins[k])
		data.set_value("owned_skins",str(k),owned_skins[k])
	for j in range(1,bag.size()):
		data.set_value("items",str(j),bag[j])

# 使用全新的 Profile 读档。旧版只保存星级，按已通过的关卡一次性补发首通奖励。
func read(data: ConfigFile) -> bool:
	music = bool(data.get_value("settings","music",true))
	var version := int(data.get_value("garden","version",0))
	var legacy := version<3
	for i in range(stars.size()):
		var rating := clampi(int(data.get_value("score",str(i),0)),0,3)
		if rating>0:
			unlocked = maxi(unlocked,i)
			if legacy:
				award(i,rating)
			else:
				stars[i] = rating
				unlocked = maxi(unlocked,mini(i+1,LAST))
	if legacy:
		daily_progress.fill(0)
		return true
	coins = maxi(0,int(data.get_value("garden","coins",0)))
	wild = maxi(0,int(data.get_value("garden","wild",0)))
	for k in range(ranks.size()):
		var source: int = Plants.UNLOCK[k]
		var minimum := 1 if source==0 or (source>0 and stars[source-1]>0) else 0
		ranks[k] = clampi(int(data.get_value("ranks",str(k),minimum)),minimum,Plants.MAX_LEVEL)
		cards[k] = maxi(0,int(data.get_value("cards",str(k),0)))
		if ranks[k]>0:
			equipped[k] = clampi(int(data.get_value("gear",str(k),0)),0,3)
			var mask: Variant = data.get_value("owned_skins",str(k),0)
			if typeof(mask)==TYPE_INT and mask>=0 and mask<=3:
				owned_skins[k] = mask
			var worn: Variant = data.get_value("skins",str(k),0)
			if typeof(worn)==TYPE_INT and owns_skin(k,worn):
				skins[k] = worn
		if ranks[k]==Plants.MAX_LEVEL:
			evolved[k] = bool(data.get_value("evolved",str(k),false))
	for j in range(1,bag.size()):
		bag[j] = maxi(0,int(data.get_value("items",str(j),0)))
	if version==3:
		return true
	pity = clampi(int(data.get_value("garden","pity",0)),0,PITY_LIMIT-1)
	best = maxi(0,int(data.get_value("garden","best",0)))
	var saved_deck: Variant = data.get_value("garden","deck",[])
	if saved_deck is Array:
		set_deck(saved_deck)
	var saved_facilities: Variant = data.get_value("garden","facilities",[])
	if saved_facilities is Array:
		for slot in range(mini(facilities.size(),saved_facilities.size())):
			var state: Variant = saved_facilities[slot]
			if typeof(state)==TYPE_INT and state in [0,1,2]:
				facilities[slot] = state
	var waves: Variant = data.get_value("garden","custom_waves",[])
	if waves is Array:
		set_custom_waves(waves)
	for i in range(presets.size()):
		var saved: Variant = data.get_value("presets",str(i),[])
		if saved is Array:
			save_preset(i,saved)
	for i in range(ACHIEVEMENTS.size()):
		achievements[i] = bool(data.get_value("achievements",str(i),false))
	day = str(data.get_value("daily","day",""))
	for i in range(DAILY.size()):
		daily_progress[i] = maxi(0,int(data.get_value("daily",str(i),0)))
		daily_claims[i] = bool(data.get_value("claimed",str(i),false))
	return refresh_day()
