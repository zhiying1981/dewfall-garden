extends "res://match.gd"
## 独立玩法共用正常植物、碰撞和结算时钟。只替换出怪安排，不改冒险波表。
const TITLES_BY_MODE := {"lab":"植物试验场","rush":"首领车轮战","custom":"自定义关卡","random":"随机挑战",
	"draft":"三选一远征","fusion":"融合试炼","tide":"潮汐花园","limit":"十二株防线"}
const LOAN_MODES := ["lab","random","draft","fusion","practice"]
const PAYOUTS := {"random":[180,2],"rush":[600,6],"draft":[280,3],"fusion":[240,3],"tide":[300,3],"limit":[350,4]}
const THEMES := {"draft":26,"fusion":29,"tide":20,"limit":24,"rush":25}
const PLANT_LIMIT := 12
const HARVESTERS := [0,7,15,23]
const SHOOTERS := [1,3,12,14,20]
const TRIALS := {
	"draft":[[0,0,0],[0,1,0,2,0],[2,0,5,1,0,6],[0,8,2,0,5,1,0,3],[STORM,0,2,1,7,0,1,2]],
	"fusion":[[0,0,0],[1,0,6,0,5],[1,0,8,0,2,3],[9,1,0,7,2,0,5,1],[EMPEROR,1,0,6,12,2,0,3]],
	"tide":[[0,0,0],[5,0,1,0,5],[6,0,9,0,1,2],[7,5,1,0,2,5,10],[STORM,6,0,2,0,9,1,6]],
	"limit":[[0,0,0],[1,0,2,0,1],[2,0,1,8,0,2],[3,0,1,11,0,2,1],[MAGMA,0,3,0,7,0,1]]
}
const WEATHER_NAMES := ["晴天","雨天","雪天"]
const RUSH := [[4,0,0,0,1,0],[13,2,0,1,0,2,0],[14,1,2,0,0,1,2,0],
	[MAGMA,5,0,3,0,1,0,7],[STORM,6,2,0,9,1,0,6,2],[EMPEROR,1,10,2,11,0,12,5,3]]
const LAB_LIMIT := 60
var mode := ""
var hand: Array = []
var waves: Array = []
var discoveries := {}

# 远征的前两次选择保证有产露和远程攻击，之后可从全部剩余卡中选择。
static func draft_offer(picked: Array) -> Array:
	var pool := range(NAMES.size())
	if picked.is_empty():
		pool = HARVESTERS.duplicate()
	elif picked.size()==1:
		pool = SHOOTERS.duplicate()
	for k in picked:
		pool.erase(k)
	pool.shuffle()
	return pool.slice(0,3)

# 四对连号种子，保证一对生产、一对基础火力和至少两对新增配方。
static func fusion_hand() -> Array:
	var pairs := [1,[0,4].pick_random()]
	var cards: Array = RECIPES[pairs[0]]+RECIPES[pairs[1]]
	var pool := range(4,RECIPES.size())
	pool.shuffle()
	for id in pool:
		var pair: Array = RECIPES[id]
		if pair[0] not in cards and pair[1] not in cards:
			cards.append_array(pair)
			if cards.size()==8: break
	return cards

func flooded(col: int) -> bool:
	# 五轮正好扫过十列。提前种下的伙伴可以继续战斗和融合。
	return mode=="tide" and col>=0 and col<COLS and (col%5)==posmod(3-wave,5)

func block_reason(cell: Vector2i, kind: int) -> String:
	if kind!=SHOVEL and not plants.has(cell):
		if flooded(cell.x):
			return "潮水漫过了这里，换一列种植吧。"
		if mode=="limit" and plants.size()>=PLANT_LIMIT:
			return "已种满 12 株，可以原地融合或先铲掉一株。"
	return ""

func legal(cell: Vector2i, kind: int) -> bool:
	return block_reason(cell,kind)=="" and super.legal(cell,kind)

func place(cell: Vector2i, kind: int) -> bool:
	var recipe := fusion_for(cell,kind) if mode=="fusion" else -1
	if not super.place(cell,kind):
		return false
	if recipe>=0 and not discoveries.has(recipe):
		discoveries[recipe] = true
		dew += 100
		reward.emit(center(cell),100)
	return true

func challenge_reward() -> Dictionary:
	if not PAYOUTS.has(mode):
		return {"coins":0,"wild":0}
	var base: Array = PAYOUTS[mode]
	var bonus := 120 if mode=="fusion" and discoveries.size()>=3 else 0
	return {"coins":base[0]+bonus,"wild":base[1]}

static func random_hand() -> Array:
	# 一个产露位、一个基础攻击位，其余四个位置从剩余种子中抽取。
	var cards := [HARVESTERS.pick_random(),SHOOTERS.pick_random()]
	var pool := range(NAMES.size())
	for k in cards:
		pool.erase(k)
	pool.shuffle()
	cards.append_array(pool.slice(0,4))
	return cards

func configure(kind: String, cards: Array, sky: int, custom: Array=[]) -> void:
	mode = kind
	hand = cards.duplicate()
	weather = clampi(sky,0,2)
	if mode=="lab":
		stage = Stage.SMALL
		remaining = 0
		dew = 500
	elif mode in ["rush","custom"] or TRIALS.has(mode):
		var plan: Array = TRIALS.get(mode,RUSH if mode=="rush" else custom)
		waves = plan.duplicate(true)
		total_waves = waves.size()
		dew = 150 if mode=="custom" else (250 if mode in ["rush","fusion"] else 200)

static func level_weather(index: int) -> int:
	if index in [3,9,13,17,20,23,26]: return 1
	if index in [6,10,14,18,25,28]: return 2
	return 0

func title() -> String:
	if mode=="practice":
		return "试玩第 %d 关 · %s"%[level+1,TITLES[level]]
	if mode!="":
		return TITLES_BY_MODE[mode]
	return "无尽挑战" if endless else "第 %d 关  ·  %s" % [level+1,TITLES[level]]

func instant_win() -> bool:
	if mode=="lab":
		return false
	return super.instant_win()

func spawn_test(kind: int, lane: int, amount: int) -> int:
	if mode!="lab" or phase!=Phase.ACTIVE or kind<0 or kind>=ENEMIES.size() or lane < -1 or lane>=ROWS:
		return 0
	var count := clampi(amount,0,maxi(0,LAB_LIMIT-bugs.size()))
	if is_boss(kind):
		count = mini(count,1) if boss.is_empty() else 0
	var first := rng.randi_range(0,ROWS-1) if lane<0 else lane
	for n in range(count):
		var row := (first+n)%ROWS if lane<0 else first
		_add_enemy(kind,row,1286.0+(0.0 if lane<0 else 51.0*n))
	return count

func _tick_bugs(dt: float) -> void:
	if mode=="lab":
		# 试验中每行风车可反复出动，避免一次漏怪中止测试。
		for row in range(ROWS):
			if fans[row]<0:
				fans[row] = 0.0
	super._tick_bugs(dt)

func _begin_group() -> void:
	if waves.is_empty():
		super._begin_group()
		return
	wave += 1
	_warn_round()

func _warn_round() -> void:
	stage = Stage.ALERT
	sound.emit("alert")
	remaining = Waves.ALERT_SECONDS
	var roster: Array = waves[wave]
	upcoming.clear()
	var start := rng.randi_range(0,ROWS-1)
	var stride := 1 if rng.randf()<0.5 else -1
	for i in range(roster.size()):
		var k: int = roster[i]
		upcoming.append({"kind":k,"lane":posmod(start+stride*i,ROWS),"gap":rng.randf_range(0.40,0.85)})

func boss_kind() -> int:
	if not waves.is_empty():
		for k in waves[wave]:
			if is_boss(k):
				return k
		return -1
	return super.boss_kind()

func _tick_waves(dt: float) -> void:
	if mode=="lab":
		return
	if waves.is_empty():
		super._tick_waves(dt)
		return
	if stage==Stage.MASS:
		super._tick_waves(dt)
		return
	remaining = maxf(0,remaining-dt)
	if remaining>0.00001:
		return
	match stage:
		Stage.GROW: _warn_round()
		Stage.REST: _begin_group()
		Stage.ALERT: _launch(true)

func progress() -> float:
	if mode=="lab":
		return 0.0
	if waves.is_empty():
		return super.progress()
	if phase==Phase.WIN:
		return 1.0
	var value := float(cleared)
	if stage==Stage.MASS and sent==orders.size() and batch_hp>0:
		value += clampf(1.0-_current_hp()/batch_hp,0.0,1.0)
	return clampf(value/total_waves,0.0,1.0)
