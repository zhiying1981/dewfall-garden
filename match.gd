extends RefCounted

## 单局规则。所有计时使用游戏秒，界面层负责暂停、倍速与存档。
signal sound(id: String)
signal notice(message: String)
signal particles(at: Vector2, tint: Color, count: int)
signal reward(at: Vector2, amount: int)
signal blast(at: Vector2)
signal ability(kind: int, start: Vector2, end: Vector2)
signal defeated(at: Vector2, kind: int, pose_time: float)
signal endless_clear(count: int)
signal enemy_fx(kind: int, at: Vector2)

enum Phase { ACTIVE, WIN, LOSS }
enum Stage { GROW, SMALL, ALERT, MASS, REST }
const Waves := preload("res://waves.gd")
const ROWS := Waves.ROWS
const COLS := 10
const TILE := Vector2(108,95)
const BOARD := Rect2(180,210,COLS*108,ROWS*95)
const Plants := preload("res://plants.gd")
const NAMES := Plants.NAMES
const COST := Plants.COST
const HP := Plants.HP
const COOLDOWN := Plants.COOLDOWN
const SHOVEL := 30
const PODS := 6
const PEACH := 7
const VINE := 8
const COTTON := 9
const LAVA := 10
const MOON := 11
const ATTACK_TIME := [0,1.30,0,1.70,0,1.95,1.12,0,1.65,0,2.30,1.95,0.88,0,1.50,0,2.0,1.20,1.45,2.8,
	1.85,1.85,0,0,1.30,1.25,1.85,2.15,1.40,2.35]
const PEPPER := 4
const PETAL := 5
const BOSS := 4
const JUMPER := 5
const MEDIC := 6
const SPLITTER := 7
const THIEF := 8
const RUNNER := 9
const GUARD := 10
const DRUMMER := 11
const SNOWCAP := 12
const QUEEN := 13
const WIZARD := 14
const MAGMA := 15
const STORM := 16
const EMPEROR := 17
const FUSE := 0.72
const EXPLOSION_DAMAGE := 820.0
const TITLES := [
	"苹果篱下","风车小径","暮色果园","薄荷溪谷","蜜糖花坡","萤石林地","霜雪庭院","夕照枫林","星月花园",
	"蜂鸣丘陵","岩松峡谷","风铃竹海","晴光花田","碧波浅滩","银雪山麓","烛火沼泽","琉璃湖畔","彩虹瀑布","极光冰原","星陨之巅",
	"珊瑚岸湾","红枫火径","琥珀山谷","月露池畔","仙掌绿洲","磁石矿场","回声幽林","流沙古道","极光港湾","日冕圣庭"
]
const ENEMIES := [
	"菌帽僵尸","飞翼僵尸","铁角僵尸","巨木僵尸","荆棘领主","弹跳僵尸","医生僵尸","分裂僵尸",
	"盗贼僵尸","狂奔僵尸","盾牌僵尸","鼓手僵尸","雪帽僵尸","霜冠女王","唤星巫王","熔岩巨王","风暴祭司","曜石皇帝"
]
const WAVE_TOTAL := Waves.BIG_COUNTS
const TRAITS := Plants.TRAITS
## 配方首项决定融合植物的主类型，以及战报中的归属。
const RECIPES := [[1,3],[0,2],[5,6],[8,16],[1,6],[3,14],[7,9],[11,17],[20,8],[21,16],[24,12],[29,18]]
const FUSION_NAMES := ["冰莓射手","晶露堡垒","繁星连荚","霜雷藤","绯红双星","寒风铃","蜜桃云","焰月兰","电泡藻","冰火枫","毒刺球","七曜莲"]
const FUSION_TRAITS := [
	"强化莓果命中减速，三击冰冻。",
	"反弹伤害提高 25%，产露提高 50%。",
	"向三行连发两轮强化穿透花瓣。",
	"寒霜闪电最多击中四只并减速。",
	"快速连射两颗强化莓果。",
	"冰风击退普通敌人，三击冰冻。",
	"每 10 秒强化产露并治疗九格。",
	"月刃往返穿透，每次命中附加灼烧。",
	"连锁闪电使最多三只敌人陷入泡牢。",
	"冰火交织，范围灼烧并减速三行。",
	"三路散射强化尖刺，持续造成毒伤。",
	"炽光贯穿三行，中路伤害更高。"
]
const ENEMY_TRAITS := [
	"步子慢，常常成群结队地出现。",
	"移动很快，用霜晶花拖住它的脚步。",
	"护甲厚实，集中火力或用刺栗盾拦住它。",
	"扛着树甲，攻击很重，怕持续冰冻。",
	"荆棘刺向三行前排植物，半血后狂暴加速。",
	"能跳过遇到的第一株植物，后排也要防守。",
	"定期治疗附近一名受伤的普通僵尸。",
	"被击败时分成两个小菌帽，风车可直接扫除。",
	"入园时偷走至多 25 点露珠，击败后归还。",
	"间歇加速冲刺，停下时集中火力。",
	"盾牌先替它吸收伤害，击碎后才能伤到本体。",
	"鼓点让附近的普通僵尸短时间加速。",
	"不受减速和冰冻影响，适合用高伤害植物迎击。",
	"冰封数株植物，使它们暂时无法行动。",
	"反复召唤菌帽与飞翼僵尸，从其他行支援。",
	"点燃三行的前排植物，持续灼伤 4 秒。月露草可灭火。",
	"周期性召来风暴，使自己和所有普通僵尸短暂加速。",
	"周期性为自己和全场随从补充护盾，磁力菇能快速破盾。"
]
const BUG_HP := [140,108,380,690,1690,165,182,176,128,185,245,220,280,1620,1570,1820,1710,1950]
const BUG_SPEED := [34,66,24,19,16,43,29,30,51,35,24,28,33,17,16,16,17,15]
const BUG_BITE := [35,30,67,144,186,38,29,38,25,40,52,32,48,145,132,166,146,180]
const BITE_INTERVAL := [0.95,0.88,1.02,1.42,1.18,1.0,1.1,1.05,0.84,0.91,1.15,1.1,1.0,1.22,1.25,1.18,1.15,1.22]

const START_DEW := 50
const FIRST_DROP := 6.0
const EARLY_DROP_INTERVAL := 10.0
const NORMAL_DROP_INTERVAL := 5.8

var phase := Phase.ACTIVE
var level: int
var total_waves: int
var weather := 0
var stats: Array[Dictionary] = []
# 融合数据是主类型总贡献中的一部分，汇总时不可再相加。
var fusion_stats: Array[Dictionary] = []
var dew := START_DEW
var elapsed := 0.0
var kills := 0
# wave 从 0 开始，代表当前大波组。small_wave 从 1 开始，每组严格十小波。
var wave := 0
var small_wave := 0
# 发育期间沿用正常游戏时钟和种植规则，只延后第一次出怪。
var stage := Stage.GROW
var planner: Waves
var remaining := Waves.GROW_SECONDS
var batch_time := 0.0
var batch_id := 0
var batch_hp := 0.0
var trigger_ratio := 0.0
var earliest := 0.0
var upcoming: Array[Dictionary] = []
var sent := 0
var next_spawn := 0.0
var next_drop := FIRST_DROP
var plants: Dictionary = {}
var cooldown: Array[float] = []
var health: Array[int] = []
var power: Array[int] = []
var interval: Array[float] = []
var ranks: Array[int] = []
var evolved: Array[bool] = []
var special_cd: Array[float] = []
var special_interval := Plants.SKILL_CD
var _collect_after := 8.0
var _facilities_applied := false
var bugs: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var fans := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var serial := 0
var boss: Dictionary = {}
var orders: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var endless := false
var cleared := 0

# 只作用于这一局。实际余额、植物的射击和产露计时器均单独保留。
var free_dew := false
var one_hit := false
var fast_cooldown := false:
	set(value):
		fast_cooldown = value
		if value:
			cooldown.fill(0.0)
			special_cd.fill(0.0)

var safe_plants := false:
	set(value):
		safe_plants = value
		if value:
			for p in plants.values():
				p.iced = 0.0
				p.erase("scorch")

func set_assists(free: bool, fast: bool, safe: bool, lethal: bool) -> void:
	free_dew = free
	fast_cooldown = fast
	safe_plants = safe
	one_hit = lethal

func reset_fans() -> void:
	if phase == Phase.ACTIVE:
		fans.fill(0.0)

func sweep() -> int:
	if phase != Phase.ACTIVE:
		return 0
	var count := bugs.size()
	# 和风车一样，直接消灭分裂僵尸，保留尚未登场的队列和原本的出怪时间。
	for i in range(count-1,-1,-1):
		_kill(i,true)
	return count

func instant_win() -> bool:
	if endless or phase != Phase.ACTIVE:
		return false
	sweep()
	shots.clear()
	orders.clear()
	upcoming.clear()
	sent = 0
	next_spawn = 0.0
	remaining = 0.0
	cleared = total_waves
	wave = cleared-1
	small_wave = Waves.SMALL_COUNT
	batch_id = cleared*(Waves.SMALL_COUNT+1)
	stage = Stage.MASS
	_finish_adventure()
	return true

func _finish_adventure() -> void:
	phase = Phase.WIN
	sound.emit("win")

static func is_boss(kind: int) -> bool:
	return kind in [BOSS,QUEEN,WIZARD,MAGMA,STORM,EMPEROR]

func boss_kind() -> int:
	return planner.boss_kind(wave,endless)

func _init(lvl: int, replay_seed: int = -1, owned: Array=[], gear: Array=[], forms: Array=[], lineup: Array=[]) -> void:
	# 只快照这一局需要的属性，避免改写存档。
	for k in range(NAMES.size()):
		var rank: int = owned[k] if k<owned.size() else int(k<6)
		var item: int = gear[k] if k<gear.size() else 0
		if not lineup.is_empty() and k not in lineup:
			rank = 0
		ranks.append(rank)
		stats.append({"damage":0.0, "heal":0.0, "dew":0})
		evolved.append(rank==Plants.MAX_LEVEL and forms.size()>k and forms[k])
		special_cd.append(0.0)
		cooldown.append(0.0)
		health.append(Plants.health(k,rank,item,evolved[k]))
		power.append(Plants.power(k,rank,item,evolved[k]))
		interval.append(Plants.cooldown(k,rank,item))
	for _recipe in RECIPES:
		fusion_stats.append({"damage":0.0, "heal":0.0, "dew":0})
	level = lvl
	total_waves = WAVE_TOTAL[level]
	planner = Waves.new(level, replay_seed)
	rng.seed = planner.rng.seed ^ 137947

## 在玩法设定开局露珠后调用一次。设施叠加在本局等级、进化、装备的结果上。
func apply_facilities(values: Array) -> void:
	if _facilities_applied:
		return
	_facilities_applied = true
	for id in range(mini(6,values.size())):
		if typeof(values[id])!=TYPE_INT or values[id]!=1:
			continue
		match id:
			0: dew += 25
			1: _collect_after = 3.0
			2:
				for k in range(interval.size()):
					interval[k] = snappedf(interval[k]*0.9,0.01)
			3:
				for k in range(health.size()):
					health[k] = roundi(health[k]*1.15)
			4:
				for k in range(power.size()):
					power[k] = roundi(power[k]*1.10)
			5: special_interval = Plants.SKILL_CD*0.8

static func cell_at(point: Vector2) -> Vector2i:
	if not BOARD.has_point(point):
		return Vector2i(-1, -1)
	return Vector2i((point - BOARD.position) / TILE)

static func center(cell: Vector2i) -> Vector2:
	return BOARD.position + (Vector2(cell) + Vector2(0.5, 0.5)) * TILE

static func row_y(lane: int) -> float:
	return BOARD.position.y + (lane+0.5) * TILE.y

static func blast_range(cell: Vector2i) -> Rect2:
	return Rect2(center(cell)-TILE*1.5,TILE*3.0)

func _add_plant(cell: Vector2i, kind: int) -> void:
	plants[cell] = {"kind":kind, "hp":health[kind], "pos":center(cell),
		"timer":{0:5.0,PEACH:7.0,15:8.0,23:7.0,PEPPER:FUSE}.get(kind,0.13), "action":0.0, "pop":1.0, "hit":0.0}

func plant_limit(p: Dictionary) -> int:
	return p.get("max_hp",health[p.kind])

## 只判断是否能组成配方，露珠和冷却由 legal 统一检查。
func fusion_for(cell: Vector2i, kind: int) -> int:
	if not plants.has(cell) or kind<0 or kind>=SHOVEL or ranks[kind]<1:
		return -1
	var base: Dictionary = plants[cell]
	if base.has("fusion") or base.kind==kind or ranks[base.kind]<1:
		return -1
	for i in range(RECIPES.size()):
		if base.kind in RECIPES[i] and kind in RECIPES[i]:
			return i
	return -1

func _fuse(p: Dictionary, recipe: int) -> void:
	var pair: Array = RECIPES[recipe]
	var ratio: float = p.hp / float(plant_limit(p))
	# 就地更新以保留已有的护盾和冰封，同时避免融合免费回满生命。
	if recipe in [1,6]:
		p.timer = minf(p.timer,5.0) if p.kind==pair[0] else 5.0
	else:
		p.timer = 0.13
	p.kind = pair[0]
	p.fusion = recipe
	p.max_hp = health[pair[0]] + health[pair[1]]
	p.hp = p.max_hp * ratio
	p.pop = 1.0

func legal(cell: Vector2i, kind: int) -> bool:
	if phase != Phase.ACTIVE:
		return false
	if cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS:
		return false
	if kind == SHOVEL:
		return plants.has(cell)
	if kind < 0 or kind >= NAMES.size() or ranks[kind]<1:
		return false
	if (not free_dew and dew < COST[kind]) or cooldown[kind] > 0:
		return false
	if plants.has(cell):
		return fusion_for(cell,kind)>=0
	if kind == PEPPER:
		return true
	for b in bugs:
		if b.lane == cell.y and absf(b.x - center(cell).x) < 42:
			return false
	return true

func place(cell: Vector2i, kind: int) -> bool:
	if not legal(cell, kind):
		return false
	if kind == SHOVEL:
		var refund := 25
		plants.erase(cell)
		dew += refund
		reward.emit(center(cell), refund)
		sound.emit("remove")
	else:
		if plants.has(cell):
			_fuse(plants[cell],fusion_for(cell,kind))
		else:
			_add_plant(cell,kind)
		if not free_dew:
			dew -= COST[kind]
		if not fast_cooldown:
			cooldown[kind] = interval[kind]
		sound.emit("plant")
	particles.emit(center(cell) + Vector2(0, 24), Color("e7f686"), 11)
	return true

func skip_rest() -> void:
	if phase == Phase.ACTIVE and stage == Stage.REST:
		_begin_group()

func _begin_group() -> void:
	wave += 1
	small_wave = 0
	_launch(false)

func _health_for(kind: int) -> float:
	var factor := planner.health_factor(wave)
	if endless:
		factor += maxf(0.0,wave-4.0)*0.16
	return BUG_HP[kind] * factor

func _launch(massive: bool) -> void:
	batch_id += 1
	batch_time = 0.0
	sent = 0
	next_spawn = 0.0
	if massive:
		stage = Stage.MASS
		remaining = 0.0
		if not endless and wave+1 != total_waves:
			sound.emit("wave")
	else:
		stage = Stage.SMALL
		small_wave += 1
		remaining = planner.rng.randf_range(25.0, 30.0)
		earliest = planner.min_interval(wave,small_wave)
		trigger_ratio = planner.rng.randf_range(0.50,0.65)
	if upcoming.is_empty():
		upcoming = planner.roll(wave,small_wave,massive,endless)
	orders = upcoming
	upcoming = []
	batch_hp = 0.0
	for order in orders:
		batch_hp += _health_for(order.kind)
	_spawn()

func _spawn() -> void:
	var data: Dictionary = orders[sent]
	_add_enemy(data.kind,data.lane,1420.0)
	next_spawn = data.gap
	sent += 1

func _add_enemy(kind: int, lane: int, x: float, mini_unit: bool = false) -> Dictionary:
	var hp := _health_for(kind)
	var pace := planner.speed_factor(wave)
	if mini_unit:
		hp *= 0.40
		pace *= 1.25
	if stage == Stage.SMALL and wave == 0 and small_wave >= 1 and small_wave <= 3:
		# 首只僵尸慢走，给玩家留出针对来路补种的机会。
		pace *= 0.63 if small_wave == 1 else 0.82
	serial += 1
	var unit := {"id":serial, "frost":0, "frozen":0.0, "angry":false, "lane":lane, "kind":kind, "hp":hp, "max_hp":hp, "batch":batch_id,
		"x":x, "slow":0.0, "hit":0.0, "bite":0.0, "action":0.0, "mini":mini_unit,
		"pace":rng.randf_range(0.95, 1.05)*pace, "seed":rng.randf()*4,
		"guard":hp*0.5 if kind==GUARD else 0.0, "jump":0.0, "jumped":false, "stolen":0, "took":false, "bubble":0.0,
		"skill":4.0 if is_boss(kind) else 1.8, "rush":0.0, "boost":0.0}
	bugs.append(unit)
	if is_boss(kind):
		boss = unit
		sound.emit("boss")
		notice.emit(ENEMIES[kind]+"登场！")
	return unit

func _current_hp() -> float:
	var hp := 0.0
	for b in bugs:
		if b.batch == batch_id:
			hp += b.hp
	return hp

func progress() -> float:
	var slots := Waves.SMALL_COUNT + 1.0
	var complete := 0.0 if endless else wave*slots
	if stage == Stage.REST or phase == Phase.WIN:
		complete += slots
	elif stage == Stage.ALERT:
		complete += Waves.SMALL_COUNT
	elif stage == Stage.MASS or stage == Stage.SMALL:
		complete += Waves.SMALL_COUNT if stage == Stage.MASS else small_wave-1
		if sent == orders.size() and batch_hp > 0:
			complete += clampf(1.0-_current_hp()/batch_hp,0.0,1.0)
	return complete / (slots if endless else total_waves*slots)

func preview_lane() -> int:
	if phase != Phase.ACTIVE:
		return -1
	if sent < orders.size():
		return orders[sent].lane
	if not upcoming.is_empty() and remaining <= 2.0:
		return upcoming[0].lane
	return -1

func _tick_waves(dt: float) -> void:
	batch_time += dt
	if sent < orders.size():
		next_spawn -= dt
		if next_spawn <= 0.00001:
			_spawn()
	if stage == Stage.MASS:
		return
	remaining = maxf(0, remaining-dt)
	# 只评估本小波的生命值。打得快时给两秒缓冲，打得慢时按超时推进。
	if stage == Stage.SMALL and sent == orders.size() and remaining > 2.0:
		if batch_time >= earliest-2.0 and _current_hp() <= batch_hp*trigger_ratio:
			remaining = 2.0
	if remaining <= 2.0 and upcoming.is_empty():
		match stage:
			Stage.GROW: upcoming = planner.roll(0,1,false,endless)
			Stage.REST: upcoming = planner.roll(wave+1,1,false,endless)
			Stage.ALERT: upcoming = planner.roll(wave,small_wave,true,endless)
			Stage.SMALL:
				if small_wave < Waves.SMALL_COUNT:
					upcoming = planner.roll(wave,small_wave+1,false,endless)
	if remaining > 0.00001 or sent < orders.size():
		return
	match stage:
		Stage.GROW: _launch(false)
		Stage.REST: _begin_group()
		Stage.SMALL:
			if small_wave == Waves.SMALL_COUNT:
				stage = Stage.ALERT
				remaining = Waves.ALERT_SECONDS
				sound.emit("alert")
			else:
				_launch(false)
		Stage.ALERT: _launch(true)

func _drop(at: Vector2, target: Vector2, amount: int = 25) -> void:
	drops.append({"amount":amount,"pos":at, "start":at, "end":target, "age":0.0})

func collect(pos: Vector2) -> bool:
	var found := false
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		if d.pos.distance_to(pos) < 40:
			_take_drop(i)
			found = true
	return found

func _take_drop(i: int) -> void:
	var p: Vector2 = drops[i].pos
	var amount: int = drops[i].amount
	drops.remove_at(i)
	dew += amount
	reward.emit(p, amount)
	sound.emit("dew")

func _tick_drops(dt: float) -> void:
	next_drop -= dt
	if next_drop <= 0.00001:
		next_drop += EARLY_DROP_INTERVAL if elapsed < 60.0 else NORMAL_DROP_INTERVAL
		var dst := Vector2(rng.randf_range(338, 1172), rng.randf_range(301, 719))
		_drop(Vector2(dst.x, 198), dst, 40 if weather==1 else 25)
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		d.age += dt
		var f := clampf(d.age / 0.85, 0.0, 1.0)
		d.pos = d.start.lerp(d.end, f) + Vector2(0, -sin(f * PI) * 37.0 + sin(d.age * 3.0) * 4)
		if d.age >= _collect_after-0.00001:
			_take_drop(i)

func _detonate(cell: Vector2i) -> void:
	var area := blast_range(cell)
	plants.erase(cell)
	sound.emit("boom")
	blast.emit(center(cell))
	particles.emit(center(cell), Color("ffaf45"), 32)
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		if area.has_point(Vector2(b.x,row_y(b.lane))):
			_damage(i,power[PEPPER],PEPPER)

## 进化技能按卡片施放，无须选中草地上的单株。每种独立冷却。
func cast(k: int) -> bool:
	if phase!=Phase.ACTIVE or k<0 or k>=SHOVEL or not evolved[k] or ranks[k]==0:
		return false
	if (not free_dew and dew<Plants.SKILL_COST) or special_cd[k]>0.0:
		return false
	if bugs.is_empty() and k not in [0,2,7,9,13,15,22,23,28]:
		return false
	if not free_dew:
		dew -= Plants.SKILL_COST
	if not fast_cooldown:
		special_cd[k] = special_interval
	notice.emit("进化技 · "+Plants.SKILL[k])
	sound.emit("wave" if k in [4,8,10,17,19,21,24,25,26,29] else "dew")
	ability.emit(100+k,BOARD.get_center(),BOARD.get_center())
	if k in [0,7,15,23]:
		var bonus: int = {0:350,7:250,15:180,23:220}[k]
		dew += bonus
		stats[k].dew += bonus
		reward.emit(Vector2(628,393),bonus)
		if k==15:
			cooldown.fill(0.0)
	if k in [2,7,9,13,22,23,28]:
		for p in plants.values():
			if k in [2,13,22]:
				p.ward = maxf(p.get("ward",0.0),{2:380.0,13:200.0,22:520.0}[k])
			if k==23:
				p.erase("scorch")
			if k==9:
				p.iced = 0.0
				_restore(p,plant_limit(p),k)
			elif k!=2:
				_restore(p,{7:160,13:400,22:120,23:210,28:260}[k],k)
			particles.emit(p.pos,Color("acff98"),4)
	if k in [0,2,7,9,13,15,22,23] or bugs.is_empty():
		return true
	# 在造成伤害前锁定目标，避免分裂和召唤改变同一技能的目标。
	var targets := bugs.duplicate()
	targets.sort_custom(func(a,b): return a.x<b.x)
	var lead: Dictionary = targets.front()
	var strongest: Dictionary = lead
	var fronts := {}
	var mighty := {}
	for b in targets:
		if b.hp>strongest.hp:
			strongest = b
		if not fronts.has(b.lane):
			fronts[b.lane] = []
			mighty[b.lane] = b
		if fronts[b.lane].size()<2:
			fronts[b.lane].append(b.id)
		if b.hp>mighty[b.lane].hp:
			mighty[b.lane] = b
	if k==8:
		targets.sort_custom(func(a,b): return a.hp>b.hp)
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		var at := Vector2(b.x,row_y(b.lane))
		var damage := 0.0
		match k:
			1:
				if b.lane==lead.lane: damage = 650
			3,16:
				b.frozen = maxf(b.frozen,(2.0 if is_boss(b.kind) else 6.0) if k==3 else (1.0 if is_boss(b.kind) else 3.0))
				if k==16: damage = 130
			4:
				if absf(b.x-lead.x)<=TILE.x*1.5 and absi(b.lane-lead.lane)<=1: damage = 1350
			5: damage = 185
			6:
				if b.id in fronts[b.lane]: damage = 340
			8:
				if targets.find(b)<6:
					ability.emit(VINE,Vector2(at.x-60,204),at)
					damage = 420
			10:
				if b.id==fronts[b.lane][0]:
					ability.emit(LAVA,at,at)
				for lane in fronts:
					if absi(lane-b.lane)<=1 and absf(b.x-_lead_x(targets,lane))<=122:
						damage += 210
			11:
				if absi(b.lane-lead.lane)<=1: damage = 380
			12,17:
				_afflict(b, k==12, 55 if k==12 else 85, 8 if k==12 else 5)
			14:
				b.slow = maxf(b.slow,7.0)
				if not is_boss(b.kind): b.x = minf(1420,b.x+285.0)
			18:
				if b.id==mighty[b.lane].id:
					damage = 600
					ability.emit(18,Vector2(180,at.y),at)
			19:
				if b.id==strongest.id:
					damage = 1600
					ability.emit(19,at-Vector2(150,150),at)
				elif absf(b.x-strongest.x)<=180 and absi(strongest.lane-b.lane)<=1:
					damage = 400
			20:
				damage = 140
				b.bubble = maxf(b.bubble,1.5 if is_boss(b.kind) else 4.0)
			21:
				if absi(b.lane-lead.lane)<=1:
					damage = 360
					_afflict(b,false,45,3,21)
			24:
				damage = 400 if b.id==fronts[b.lane][0] else 220
			25:
				damage = b.guard+185
			26:
				_afflict(b,false,140,3,26)
			27:
				damage = 140
				b.slow = maxf(b.slow,8.0)
				if not is_boss(b.kind):
					b.x = minf(1420.0,b.x+165)
			28:
				damage = 215
			29:
				damage = 650 if b.lane==lead.lane else 240
				if b.id==fronts[b.lane][0]:
					ability.emit(29,Vector2(180,at.y),Vector2(1440,at.y))
		if damage>0 or k in [3,12,14,17,26]:
			particles.emit(at,Color("ffe67a"),7)
			if damage>0:
				_damage(i,damage,k)
	return true

func _lead_x(targets: Array, lane: int) -> float:
	for b in targets:
		if b.lane==lane: return b.x
	return 1500

func _afflict(b: Dictionary, poison: bool, amount: int, seconds: int, source: int = -1, fusion: int = -1) -> void:
	var key := "echo" if source==26 else ("toxin" if poison else "burn")
	if source<0:
		source = 12 if poison else 17
	var wait := 1.0
	if b.has(key):
		if amount<b[key].power: return
		wait = b[key].wait
	# 同类效果保留最强一份及其来源，续期不重置下一跳时间。
	b[key] = {"power":amount,"ticks":seconds,"wait":wait,"source":source,"fusion":fusion}

func _effects_tick(dt: float) -> void:
	for k in range(special_cd.size()):
		special_cd[k] = maxf(0,special_cd[k]-dt)
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		if not (b.has("toxin") or b.has("burn") or b.has("echo")): continue
		for key in ["toxin","burn","echo"]:
			if not b.has(key): continue
			var state: Dictionary = b[key]
			state.wait -= dt
			while state.wait<=0.00001 and state.ticks>0:
				state.wait += 1.0
				state.ticks -= 1
				if state.ticks<=0: b.erase(key)
				var tint := Color("abeefc") if key=="echo" else (Color("b7ff4c") if key=="toxin" else Color("ff7930"))
				particles.emit(Vector2(b.x,row_y(b.lane)),tint,4)
				_damage(i,state.power,state.source,state.fusion)
				if b.hp<=0: break
			if b.hp<=0: break

func _meteor(p: Dictionary, lane: int) -> void:
	var target := {}
	for b in bugs:
		if b.lane==lane and b.x>=p.pos.x-12 and (target.is_empty() or b.hp>target.hp):
			target = b
	if target.is_empty(): return
	var at := Vector2(target.x,row_y(lane))
	ability.emit(19,at-Vector2(150,200),at)
	sound.emit("boom")
	particles.emit(at,Color("ecc5ff"),12)
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		if b.id==target.id:
			_damage(i,power[19],19)
		elif absi(b.lane-lane)<=1 and absf(b.x-at.x)<112:
			_damage(i,roundi(power[19]*0.55),19)

func _prism(p: Dictionary, lane: int) -> void:
	var fusion: int = p.get("fusion",-1)
	var spread := 1 if fusion==11 else 0
	for row in range(maxi(0,lane-spread),mini(ROWS,lane+spread+1)):
		ability.emit(p.kind,p.pos,Vector2(1440,row_y(row)))
	sound.emit("petal")
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		if absi(b.lane-lane)<=spread and b.x>=p.pos.x-12:
			var damage := power[p.kind]
			if fusion==11:
				damage = (damage if b.lane==lane else roundi(damage*0.5))+power[18]
			_damage(i,damage,p.kind,fusion)

func _restore(p: Dictionary, amount: float, source: int, fusion: int = -1) -> float:
	var restored := minf(amount,plant_limit(p)-p.hp)
	if restored<=0:
		return 0.0
	p.hp += restored
	stats[source].heal += restored
	if fusion>=0:
		fusion_stats[fusion].heal += restored
	return restored

func _support_neighbors(cell: Vector2i, p: Dictionary) -> void:
	var healed := false
	var fusion: int = p.get("fusion",-1)
	var amount := roundi(power[COTTON]*1.5) if fusion==6 else power[p.kind]
	for other in plants:
		if absi(other.x-cell.x)>1 or absi(other.y-cell.y)>1:
			continue
		var recipient: Dictionary = plants[other]
		if p.kind==22:
			if recipient.get("ward",0.0)>=amount:
				continue
			recipient.ward = float(amount)
			particles.emit(recipient.pos,Color("ffda75"),4)
		elif _restore(recipient,amount,p.kind,fusion)<=0:
			continue
		ability.emit(COTTON,p.pos,recipient.pos)
		healed = true
	if healed:
		sound.emit("dew")
		p.action = 1.0
	if p.kind==COTTON:
		p.timer = 3.8 if healed else 0.25
	elif p.kind==22:
		p.timer = 6.0

func _aurora(p: Dictionary, row: int) -> void:
	var target := {}
	var missing := 0.0
	for cell in plants:
		if cell.y!=row: continue
		var other: Dictionary = plants[cell]
		var gap: float = plant_limit(other)-other.hp
		if gap>missing:
			missing = gap
			target = other
	if not target.is_empty():
		_restore(target,roundi(power[28]*0.65),28)
		ability.emit(COTTON,p.pos,target.pos)

func _tick_plants(dt: float) -> void:
	# 爆发会移除植物，按独立键列表遍历。
	for cell in plants.keys():
		var p: Dictionary = plants[cell]
		var kind: int = p.kind
		var fusion: int = p.get("fusion",-1)
		if p.has("scorch"):
			var before: float = p.scorch
			p.scorch = maxf(0.0,before-dt)
			var ticks := ceili(before-0.00001)-ceili(p.scorch-0.00001)
			if p.scorch<=0.00001:
				p.erase("scorch")
			if ticks>0:
				_hurt_plant(cell,18.0*ticks)
				if not plants.has(cell):
					continue
		if p.get("iced",0.0)>0:
			p.iced = maxf(0,p.iced-dt)
			continue
		p.timer = maxf(0, p.timer - dt)
		if kind == PEPPER:
			p.action = 1.0 - p.timer/FUSE
			if p.timer <= 0:
				_detonate(cell)
			continue
		if p.timer > 0 or kind == 2:
			continue
		if kind==13:
			if _restore(p,power[kind],kind)>0:
				ability.emit(COTTON,p.pos,p.pos)
				p.action = 1.0
				p.timer = 4.0
			continue
		if kind in [0,PEACH,15,23]:
			var amount := roundi(power[kind]*1.5) if fusion in [1,6] else power[kind]
			_drop(p.pos + Vector2(0, -12), p.pos + Vector2(31, -30),amount)
			stats[kind].dew += amount
			if fusion>=0:
				fusion_stats[fusion].dew += amount
			p.timer = 10.0 if fusion==6 else {0:11.0,PEACH:13.0,15:14.0,23:12.0}[kind]
			if kind==23 or fusion==6:
				_support_neighbors(cell,p)
			p.action = 1.0
			continue
		if kind in [COTTON,22]:
			_support_neighbors(cell,p)
			continue
		var spread := 1 if kind in [PETAL,24] or fusion==11 else 0
		for b in bugs:
			if absi(b.lane-cell.y) > spread or b.x < p.pos.x-12 or b.x >= 1430:
				continue
			p.timer = 1.0 if fusion==4 else ATTACK_TIME[kind]
			p.action = 1.0
			if kind in [18,29]:
				_prism(p,cell.y)
				break
			if kind==28:
				_aurora(p,cell.y)
			if kind==19:
				_meteor(p,cell.y)
				break
			for lane in range(maxi(0,cell.y-spread),mini(ROWS,cell.y+spread+1)):
				var bolt := {"kind":kind,"lane":lane,"from":cell.y,"x":p.pos.x+20.0,
					"origin":p.pos.x,"hit_id":-1}
				if fusion>=0:
					bolt.fusion = fusion
				if kind==MOON:
					bolt["back"] = false
					bolt["struck"] = {}
				var repeats := 2 if kind==26 else int(kind==PODS or fusion in [2,4])
				for n in range(repeats):
					var follow := bolt.duplicate()
					follow["delay"] = 0.17*(n+1)
					shots.append(follow)
				shots.append(bolt)
			sound.emit("petal" if kind in [PETAL,MOON] else ("frost" if kind in [3,VINE] else "shoot"))
			break

static func shot_y(s: Dictionary) -> float:
	var distance: float = s.x-s.origin
	var f := clampf((distance-20.0)/78.0,0.0,1.0)
	return lerpf(row_y(s["from"]),row_y(s.lane),smoothstep(0,1,f))-5-sin(distance*0.014)*4

func _damage(i: int, amount: float, source: int = -1, fusion: int = -1) -> void:
	var b: Dictionary = bugs[i]
	if source>=0 and amount>0:
		var remaining_hp: float = b.guard + b.hp
		var actual := remaining_hp if one_hit else minf(amount,remaining_hp)
		stats[source].damage += actual
		if fusion>=0:
			fusion_stats[fusion].damage += actual
	if one_hit and amount>0:
		b.guard = 0.0
		b.hp = 0.0
		_kill(i)
		return
	if b.guard > 0.0:
		var blocked := minf(amount,b.guard)
		b.guard -= blocked
		amount -= blocked
		if b.guard <= 0:
			_enemy_effect(b,Color("ffe99c"))
	b.hp -= amount
	b.hit = 1.0
	if b.hp <= 0:
		_kill(i)
	elif b.kind==BOSS and not b.angry and b.hp <= b.max_hp*0.5:
		b.angry = true
		b.pace *= 1.32
		notice.emit("荆棘领主狂暴了！")
		particles.emit(Vector2(b.x,row_y(b.lane)),Color("ff9052"),24)

func _lightning(start: int, point: Vector2, fusion: int = -1) -> void:
	var struck := {}
	var idx := start
	var source := 20 if fusion==8 else VINE
	var damage := power[VINE]
	if fusion==3: damage += power[16]
	if fusion==8: damage += power[20]
	for jump in range(4 if fusion==3 else 3):
		var b: Dictionary = bugs[idx]
		var at := Vector2(b.x,row_y(b.lane))
		struck[b.id] = true
		ability.emit(VINE,point,at)
		particles.emit(at,Color("fff188"),6)
		if fusion==3:
			b.slow = maxf(b.slow,3.5)
		elif fusion==8:
			b.bubble = maxf(b.bubble,0.45 if is_boss(b.kind) else 1.15)
		_damage(idx,damage,source,fusion)
		var closest := 202.0
		idx = -1
		for j in range(bugs.size()):
			var nxt: Dictionary = bugs[j]
			if struck.has(nxt.id) or absi(nxt.lane-b.lane)>1:
				continue
			var distance := at.distance_to(Vector2(nxt.x,row_y(nxt.lane)))
			if distance<closest:
				idx = j
				closest = distance
		if idx<0:
			break
		point = at

func _lava_hit(at: Vector2) -> void:
	ability.emit(LAVA,at,at)
	particles.emit(at,Color("ffb54d"),12)
	for i in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[i]
		if absf(b.x-at.x)<=118 and absf(row_y(b.lane)-at.y)<=TILE.y:
			_damage(i,power[LAVA],LAVA)

func _moon_flight(s: Dictionary, dt: float) -> bool:
	var last: float = s.x
	s.x += dt*(-595 if s.back else 595)
	for j in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[j]
		if b.lane!=s.lane or s.struck.has(b.id) or b.x<minf(last,s.x)-22 or b.x>maxf(last,s.x)+22:
			continue
		s.struck[b.id] = true
		particles.emit(Vector2(b.x,row_y(b.lane)),Color("e4d6ff"),4)
		var fusion: int = s.get("fusion",-1)
		var damage := power[MOON]
		if fusion==7:
			damage += roundi(power[17]*0.5)
			_afflict(b,false,power[17],4,MOON,fusion)
		_damage(j,damage,MOON,fusion)
	if not s.back and s.x>=1460:
		s.back = true
		s.struck.clear()
	return s.back and s.x<=s.origin

func _area_hit(s: Dictionary, x: float) -> void:
	var fusion: int = s.get("fusion",-1)
	var flame: bool = s.kind==21
	var radius := 185.0 if s.kind==27 else (160.0 if flame else 116.0)
	var spread := 0 if flame and fusion!=9 else 1
	var damage := power[s.kind]+(power[16] if fusion==9 else 0)
	var at := Vector2(x,row_y(s.lane))
	if s.kind==27:
		particles.emit(at,Color("ffdb79"),16)
	else:
		ability.emit(LAVA if flame else 16,at,at)
	sound.emit("boom" if flame else "frost")
	for j in range(bugs.size()-1,-1,-1):
		var b: Dictionary = bugs[j]
		if absi(b.lane-s.lane)>spread or absf(b.x-x)>radius:
			continue
		if flame:
			_afflict(b,false,roundi(power[21]*0.30),3,21,fusion)
		if not flame or fusion==9:
			b.slow = maxf(b.slow,5.0 if s.kind==27 else 3.5)
		_damage(j,damage,s.kind,fusion)

func _tick_shots(dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var s: Dictionary = shots[i]
		if s.get("delay",0)>0:
			s.delay -= dt
			continue
		if s.kind==MOON:
			if _moon_flight(s,dt):
				shots.remove_at(i)
			continue
		var left: float = s.x-42
		s.x += dt*(455 if s.kind==PETAL else 515)
		var target := -1
		var nearest: float = s.x+31
		if absf(shot_y(s)-row_y(s.lane))<39:
			for j in range(bugs.size()):
				var b: Dictionary = bugs[j]
				if b.lane==s.lane and b.id!=s.hit_id and b.x>=left and b.x<nearest:
					nearest = b.x
					target = j
		if target < 0:
			if s.x>1480:
				shots.remove_at(i)
			continue
		var bug: Dictionary = bugs[target]
		var fusion: int = s.get("fusion",-1)
		var point := Vector2(bug.x-19,row_y(bug.lane))
		if s.kind==VINE or s.kind==LAVA or fusion==8:
			shots.remove_at(i)
			if s.kind==VINE or fusion==8:
				_lightning(target,Vector2(s.origin,row_y(s.lane)),fusion)
				sound.emit("hit")
			else:
				_lava_hit(Vector2(bug.x,row_y(bug.lane)))
				sound.emit("boom")
			continue
		if s.kind in [16,21,27]:
			shots.remove_at(i)
			_area_hit(s,bug.x)
			continue
		var tint := Color("ff8a62")
		if s.kind==12 or s.kind==17:
			_afflict(bug,s.kind==12,roundi(power[s.kind]*0.55),3 if s.kind==12 else 4)
			tint = Color("bcff58") if s.kind==12 else Color("ffb641")
		if s.kind==20:
			bug.bubble = maxf(bug.bubble,0.3 if is_boss(bug.kind) else 0.85)
			tint = Color("8beaff")
		if fusion==10:
			_afflict(bug,true,power[12],4,24,fusion)
			tint = Color("c4ff64")
		if (s.kind==14 or fusion==5) and not is_boss(bug.kind):
			bug.x = minf(1420.0,bug.x+(42 if fusion==5 else 23))
			tint = Color("9cffee")
		if s.kind==3 or fusion==0:
			bug.slow = maxf(bug.slow,3.0)
			bug.frost += 1
			if bug.frost>=3:
				bug.frost = 0
				bug.frozen = 0.65 if is_boss(bug.kind) else 1.6
				particles.emit(point,Color("efffff"),12)
			tint = Color("93efff")
		elif s.kind==PETAL:
			tint = Color("f8a2ee")
		if s.kind==PETAL and s.hit_id==-1:
			s.hit_id = bug.id
		else:
			shots.remove_at(i)
		sound.emit("hit")
		particles.emit(point,tint,5)
		var damage: float = power[s.kind]
		if fusion==0:
			damage += power[3]
		elif fusion==2:
			damage += roundi(power[PODS]/3.0)
		elif fusion==4:
			damage += roundi(power[PODS]*0.75)
		elif fusion==5:
			damage += power[14]
		elif fusion==10:
			damage += roundi(power[12]*0.6)
		elif s.kind==25:
			damage += minf(bug.guard,3.0*power[25])
		_damage(target,damage,s.kind,fusion)

func _kill(idx: int, swept: bool = false) -> void:
	var b: Dictionary = bugs[idx]
	var pos := Vector2(b.x,row_y(b.lane))
	particles.emit(pos,Color("ffde79"),14 if b.kind<3 else 24)
	defeated.emit(pos,b.kind,b.seed)
	if is_boss(b.kind):
		boss = {}
		sound.emit("boss_down")
	else:
		sound.emit("heavy" if b.kind==3 else "defeat")
	bugs.remove_at(idx)
	kills += 1
	if b.kind==THIEF and b.stolen>0:
		dew += b.stolen
		reward.emit(pos,b.stolen)
	if b.kind==SPLITTER and not swept:
		_enemy_effect(b,Color("c4ffc6"))
		for dx in [8,44]:
			var child := _add_enemy(0,b.lane,minf(1420,b.x+dx),true)
			child.batch = b.batch
			if child.batch==batch_id:
				batch_hp += child.max_hp

func _enemy_effect(b: Dictionary, color: Color) -> void:
	var at := Vector2(b.x,row_y(b.lane))
	b.action = 1.0
	particles.emit(at,color,8)
	enemy_fx.emit(b.kind,at)

func _hurt_plant(cell: Vector2i, amount: float) -> void:
	if safe_plants:
		return
	var p: Dictionary = plants[cell]
	var ward: float = p.get("ward",0.0)
	if ward>0:
		p.ward = maxf(0.0,ward-amount)
		amount = maxf(0.0,amount-ward)
	p.hp -= amount
	p.hit = 1.0
	particles.emit(p.pos + Vector2(20,-5),Color("c6e37c"),3)
	if p.hp <= 0:
		plants.erase(cell)
		sound.emit("remove")

# 前排依次承受刺击，后排可以用治疗和护盾支援。冰封则从全场随机挑选。
func _boss_skill(b: Dictionary) -> void:
	var lane: int = b.lane
	match b.kind:
		BOSS,MAGMA:
			b.skill = 7.5 if b.kind==MAGMA else (6.0 if b.angry else 9.0)
			_enemy_effect(b,Color("ffc65e"))
			if safe_plants: return
			for row in range(maxi(0,lane-1),mini(ROWS,lane+2)):
				for col in range(COLS-1,-1,-1):
					var cell := Vector2i(col,row)
					if plants.has(cell) and plants[cell].kind!=PEPPER:
						enemy_fx.emit(b.kind,center(cell))
						if b.kind==MAGMA:
							plants[cell].scorch = 4.0
							particles.emit(center(cell),Color("ff742f"),9)
						else:
							_hurt_plant(cell,45.0 if b.angry else 30.0)
						break
			if b.kind==MAGMA:
				sound.emit("boom")
		STORM,EMPEROR:
			var gust: bool = b.kind==STORM
			b.skill = 8.0 if gust else 10.0
			_enemy_effect(b,Color("8ad9ff") if gust else Color("ffbe59"))
			for ally in bugs:
				if ally.id!=b.id and is_boss(ally.kind):
					continue
				if gust:
					ally.boost = maxf(ally.boost,4.0)
				else:
					ally.guard = maxf(ally.guard,260.0 if ally.id==b.id else minf(135,ally.max_hp*0.25))
				if ally.id!=b.id:
					enemy_fx.emit(b.kind,Vector2(ally.x,row_y(ally.lane)))
			sound.emit("wave" if gust else "shield")
		QUEEN:
			b.skill = 8.0
			if safe_plants:
				return
			var choices := plants.keys()
			var count := 0
			while not choices.is_empty() and count<3:
				var cell: Vector2i = choices.pop_at(rng.randi_range(0,choices.size()-1))
				var p: Dictionary = plants[cell]
				if p.kind==PEPPER or p.get("iced",0.0)>0:
					continue
				p.iced = 3.4
				enemy_fx.emit(QUEEN,p.pos)
				particles.emit(p.pos,Color("b5faff"),8)
				count += 1
			_enemy_effect(b,Color("b5faff"))
			sound.emit("frost")
		WIZARD:
			b.skill = 8.5
			_enemy_effect(b,Color("ecbaff"))
			for direction in [-1,1]:
				var row: int = posmod(lane+direction,ROWS)
				var x := clampf(b.x+64.0,1060.0,1400.0)
				var ally := _add_enemy(0 if direction<0 else 1,row,x)
				ally.batch = b.batch
				batch_hp += ally.max_hp
				enemy_fx.emit(WIZARD,Vector2(x,row_y(row)))
			sound.emit("heavy")

func _use_skill(b: Dictionary, dt: float) -> void:
	if b.kind==THIEF and not b.took and b.x<=BOARD.end.x:
		b.took = true
		b.stolen = mini(dew,25)
		dew -= b.stolen
		if b.stolen>0:
			_enemy_effect(b,Color("5bd8ed"))
			notice.emit("盗贼偷走 %d 点露珠，击退即可取回！" % b.stolen)
	if not is_boss(b.kind) and b.kind not in [MEDIC,DRUMMER,RUNNER]:
		return
	b.skill -= dt
	if b.skill>0:
		return
	if is_boss(b.kind):
		_boss_skill(b)
	elif b.kind==RUNNER:
		b.rush = 1.25
		b.skill = 4.0
		_enemy_effect(b,Color("ffdf82"))
	else:
		var medic: bool = b.kind==MEDIC
		var helped := false
		for ally in bugs:
			if ally.id==b.id or is_boss(ally.kind) or absi(b.lane-ally.lane)>1 or absf(ally.x-b.x)>224:
				continue
			if medic:
				if ally.hp>=ally.max_hp:
					continue
				ally.hp = minf(ally.max_hp,ally.hp+ally.max_hp*0.16)
			else:
				ally.boost = maxf(ally.boost,2.6)
			helped = true
			enemy_fx.emit(b.kind,Vector2(ally.x,row_y(ally.lane)))
			if medic:
				break
		if helped:
			_enemy_effect(b,Color("82ef95") if medic else Color("ffbc70"))
		b.skill = (4.0 if medic else 5.8) if helped else 0.4

func _tick_bugs(dt: float) -> void:
	for lane in range(ROWS):
		if fans[lane] > 0:
			fans[lane] += dt * 910
			if fans[lane] > 1550:
				fans[lane] = -1.0
	for i in range(bugs.size() - 1, -1, -1):
		var b: Dictionary = bugs[i]
		var lane: int = b.lane
		b.slow = maxf(0, b.slow - dt)
		b.hit = maxf(0, b.hit - dt * 5)
		b.action = maxf(0, b.action - dt * 3)
		b.bite = maxf(0, b.bite - dt)
		b.boost = maxf(0,b.boost-dt)
		b.rush = maxf(0,b.rush-dt)
		if fans[lane] > 0 and b.x < fans[lane] + 54 and b.x > fans[lane] - 80:
			_kill(i,true)
			continue
		if b.kind==SNOWCAP:
			if b.slow>0 or b.frozen>0:
				_enemy_effect(b,Color("defdff"))
			b.slow = 0.0
			b.frozen = 0.0
			b.frost = 0
		if b.frozen > 0 or b.bubble > 0:
			b.frozen = maxf(0,b.frozen-dt)
			b.bubble = maxf(0,b.bubble-dt)
			continue
		_use_skill(b,dt)
		if b.jump>0:
			b.jump = maxf(0.0,b.jump-dt)
			b.x = lerpf(b.jump_from,b.jump_to,1.0-b.jump/0.42)
			continue
		# 由战场中心坐标反推防线，最右列也能正确拦截。焰心椒引爆前不可被吞掉。
		var col := floori((b.x-BOARD.position.x-TILE.x*0.5+15.0)/TILE.x)
		var target := Vector2i(col,lane)
		var reach := 71.0 if b.kind==3 or is_boss(b.kind) else 59.0
		if plants.has(target) and plants[target].kind!=PEPPER and b.x-center(target).x <= reach:
			if b.kind==JUMPER and not b.jumped:
				b.jumped = true
				b.jump = 0.42
				b.jump_from = b.x
				b.jump_to = center(target).x-34
				_enemy_effect(b,Color("f4ebaf"))
				continue
			if b.bite <= 0:
				var p: Dictionary = plants[target]
				_hurt_plant(target,BUG_BITE[b.kind]*(0.6 if b.mini else 1.0))
				b.bite = BITE_INTERVAL[b.kind]*(0.80 if b.angry else 1.0)
				b.action = 1.0
				if p.kind==2 or p.get("fusion",-1)==1:
					p.action = 1.0
					_damage(i,power[2] if p.kind==2 else power[2]*1.25,p.kind,p.get("fusion",-1))
					if b.hp<=0:
						continue
		else:
			var multiplier := 1.95 if b.rush>0 else (1.33 if b.boost>0 else 1.0)
			if weather==2:
				multiplier *= 0.8
			b.x -= BUG_SPEED[b.kind] * b.pace * dt * (0.52 if b.slow > 0 else 1.0) * multiplier
		if b.x <= 154 and fans[lane] == 0:
			fans[lane] = 124.0
			sound.emit("shield")
			notice.emit("第 %d 行的风车出动了！" % (lane + 1))
			_kill(i,true)
		elif b.x < 84:
			phase = Phase.LOSS
			sound.emit("lost")
			return

func rating() -> int:
	var used := 0
	for val in fans:
		if val != 0:
			used += 1
	return 3 if used == 0 else (2 if used <= 2 else 1)

func tick(dt: float) -> void:
	if phase == Phase.WIN or phase == Phase.LOSS:
		return
	for p in plants.values():
		p.pop = maxf(0, p.pop - dt * 3)
		p.action = maxf(0, p.action - dt * 3.7)
		p.hit = maxf(0, p.hit - dt * 5)
	elapsed += dt
	for i in range(cooldown.size()):
		cooldown[i] = maxf(0, cooldown[i] - dt)
	_tick_waves(dt)
	_tick_drops(dt)
	_effects_tick(dt)
	_tick_plants(dt)
	_tick_shots(dt)
	_tick_bugs(dt)
	if phase != Phase.ACTIVE:
		return
	if stage == Stage.MASS and sent == orders.size() and bugs.is_empty():
		cleared += 1
		if not endless and wave + 1 == total_waves:
			_finish_adventure()
		else:
			stage = Stage.REST
			remaining = Waves.REST_SECONDS
			dew += 50
			reward.emit(Vector2(705, 342), 50)
			notice.emit("守住大波！获得 50 点露珠")
			if endless:
				endless_clear.emit(cleared)
