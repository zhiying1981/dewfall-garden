extends RefCounted
## 每局独立抽取路线、类型和间隔。测试可以提供固定种子来重放同一局。
const SMALL_COUNT := 10
const ROWS := 6
const GROW_SECONDS := 25.0
const ALERT_SECONDS := 7.5
const REST_SECONDS := 7.0
const BIG_COUNTS := [3,4,5,4,4,5,5,5,6,4,5,5,5,5,5,5,6,6,6,6,6,6,6,6,6,6,7,7,7,7]
const BOSSES := [4,4,4,4,4,4,13,4,14,4,13,14,4,14,13,4,14,4,13,14,16,15,17,16,15,17,16,15,16,17]
const ROTATION := [4,13,14,15,16,17]
# 0 代表本关不加入特殊兵种。第四关开始依次引入八种新敌人。
const FEATURED := [0,0,0,5,6,7,8,9,10,11,12,5,6,7,12,8,10,9,11,12,5,9,10,6,7,11,8,9,12,10]

enum Region { STREAM = 3, HONEY, FOREST, FROST, MAPLE, MOON }
enum Pattern { NORMAL, FLIGHT, CROWD, GIANT, ARMOR, TWINS }

# 新地区交替两类进攻。大波的后半程才安排双巨木，避免开场堆叠。
const LATE_PATTERNS := [
	[Pattern.FLIGHT,Pattern.NORMAL], [Pattern.CROWD,Pattern.FLIGHT],
	[Pattern.ARMOR,Pattern.NORMAL], [Pattern.NORMAL,Pattern.CROWD],
	[Pattern.CROWD,Pattern.ARMOR], [Pattern.ARMOR,Pattern.FLIGHT],
	[Pattern.FLIGHT,Pattern.CROWD], [Pattern.FLIGHT,Pattern.ARMOR],
	[Pattern.ARMOR,Pattern.CROWD], [Pattern.CROWD,Pattern.FLIGHT]
]

var rng := RandomNumberGenerator.new()
var _recent: Array[int] = []
var level: int

func _init(lvl: int, replay_seed: int = -1) -> void:
	level = lvl
	if replay_seed < 0:
		rng.randomize()
	else:
		rng.seed = replay_seed

# 前三关沿用原曲线。后续关卡按本关已走过的大波比例成长，
# 避免短关的最后一波过弱，或六大波的关卡把速度和血量叠得过高。
func health_factor(group: int) -> float:
	if level < Region.STREAM:
		return 1.0 + level * 0.18 + group * (0.15 + level * 0.025)
	var step := level - Region.STREAM
	var progress: float = float(group) / (BIG_COUNTS[level] - 1)
	if level>=20:
		var depth := level-19
		return lerpf(1.828+0.017*depth,2.80+0.030*depth,clampf(progress,0.0,1.0))
	return lerpf(1.38 + 0.028*step, 2.16 + 0.04*step, clampf(progress,0.0,1.0))

func speed_factor(group: int) -> float:
	if level < Region.STREAM:
		return 1.0 + level * 0.07 + group * 0.08
	var step := level - Region.STREAM
	var progress: float = float(group) / (BIG_COUNTS[level] - 1)
	if level>=20:
		return 1.32+0.005*(level-19)+0.30*clampf(progress,0.0,1.0)
	return 1.16 + 0.01*step + 0.30*clampf(progress,0.0,1.0)

# 普通波的最短间隔。开局留出种植和收集的时间，守住首轮后提速。
func min_interval(group: int, slot: int) -> float:
	if group == 0:
		if slot <= 3:
			return rng.randf_range(13.0, 16.0)
		if slot <= 6:
			return rng.randf_range(9.0, 11.0)
	return rng.randf_range(6.1, 7.4)

# 给玩家时间铺开经济，第一组的前四小波在所有关卡都保持原样。
func _pattern(group: int, slot: int, massive: bool) -> int:
	if level < Region.STREAM or (group == 0 and slot < 5 and not massive):
		return Pattern.NORMAL
	if level>=20:
		if massive and group>=3:
			return Pattern.TWINS
		if group>0 and not massive and slot==8 and level in [22,25,28,29]:
			return Pattern.GIANT
		if massive or slot in [6,9] or (group>=2 and slot==3):
			return LATE_PATTERNS[level-20][(group+slot)%2]
		return Pattern.NORMAL
	match level:
		Region.STREAM:
			if massive or slot % 3 == 0:
				return Pattern.FLIGHT
		Region.HONEY:
			if massive or slot % 2 == 0:
				return Pattern.CROWD
		Region.FOREST:
			if group >= 1 and slot == 8 and not massive:
				return Pattern.GIANT
		Region.FROST:
			if massive or slot in [3,6,8,10]:
				return Pattern.ARMOR
		Region.MAPLE:
			if massive:
				return Pattern.FLIGHT if group % 2 == 0 else Pattern.ARMOR
			return Pattern.FLIGHT if slot % 2 == 1 else Pattern.ARMOR
		Region.MOON:
			if massive:
				return Pattern.TWINS if group >= 3 else Pattern.ARMOR
			if group >= 1 and slot == 8:
				return Pattern.GIANT
			return [Pattern.FLIGHT,Pattern.CROWD,Pattern.ARMOR][(slot+group)%3]
		_:
			if massive and level >= 16 and group >= 3:
				return Pattern.TWINS
			if group > 0 and slot == 8 and level in [10,14,16,19]:
				return Pattern.GIANT
			if massive or slot % 3 == 0:
				return [Pattern.FLIGHT,Pattern.ARMOR,Pattern.CROWD][(level+group+slot)%3]
	return Pattern.NORMAL

func _size(group: int, slot: int, massive: bool, pattern: int = Pattern.NORMAL) -> int:
	var extra := 2 if pattern == Pattern.CROWD else 0
	if massive:
		return 9 + 3 * mini(group,4) + mini(level,3) + rng.randi_range(0, 2) + extra
	if group == 0:
		if slot <= 3:
			return 1
		return 2 + floori((slot-4) / 3.0) + rng.randi_range(0, 1) + extra
	return 2 + mini(group,4) + floori((slot-1)*0.4) + rng.randi_range(-1,1) + int(level>=2) + extra

func _lane(loads: Array, massive: bool) -> int:
	# 最近出现过的行降低权重，同一小波优先分散。大波开头覆盖所有行。
	var weights := PackedFloat32Array()
	for lane in range(ROWS):
		var weight: float = 1.0 / (1.0 + float(loads[lane]) * 1.7)
		if massive and loads.has(0) and loads[lane] != 0:
			weight = 0.0
		for j in range(_recent.size()):
			if _recent[j] == lane:
				weight *= [0.035, 0.30, 0.65][j]
		weights.append(weight)
	var chosen := rng.rand_weighted(weights)
	_recent.push_front(chosen)
	if _recent.size() > 3:
		_recent.pop_back()
	loads[chosen] += 1
	return chosen

func boss_kind(group: int, endless: bool = false) -> int:
	return ROTATION[group % ROTATION.size()] if endless else BOSSES[level]

# 以特色敌人替换小队中的普通成员，不额外堆人数，也不占首领或巨木的位置。
func _specials(batch: Array[Dictionary], group: int, slot: int, massive: bool, endless: bool) -> void:
	if level<3 or (not massive and group==0 and slot<6):
		return
	var featured: int = FEATURED[level] if not endless else 5+group%8
	var pool_limit := mini(12,level+2)
	var amount := 0
	if massive:
		amount = 2 + mini(group,2) + int(level>=12)
	elif slot==6 or (group>0 and slot%3==0):
		amount = 1 + int(level>=9 and group>=2)
	elif group>0 and rng.randf()<0.36:
		amount = 1
	if not amount:
		return
	var slots := []
	for i in range(batch.size()-1,-1,-1):
		if batch[i].kind in [0,1] and (massive or i>0):
			slots.append(i)
	if slots.is_empty() and not massive:
		for i in range(1,batch.size()):
			if batch[i].kind==2:
				slots.append(i)
				break
	# 每组固定混入该关特色兵种，其余名额从已经介绍的兵种中抽取。
	for i in range(mini(amount,slots.size())):
		var idx: int = slots[i]
		batch[idx].kind = featured if i==0 else rng.randi_range(5,pool_limit)

func roll(group: int, slot: int, massive: bool = false, endless: bool = false) -> Array[Dictionary]:
	var batch: Array[Dictionary] = []
	var pattern := _pattern(group,slot,massive)
	var size := _size(group,slot,massive,pattern)
	var loads := []
	var armor := []
	loads.resize(ROWS)
	armor.resize(ROWS)
	loads.fill(0)
	armor.fill(0)
	var allow_fast := massive or group > 0 or slot >= 5
	var allow_tank := massive or group > 0 or slot >= 8
	var heavy_limit := 1 + int(massive and group >= 2)
	var tank_chance := 0.09 + 0.034*mini(group,4) + 0.018*mini(level,2) + (0.07 if massive else 0.0)
	var final_wave: bool = massive and (endless or group == BIG_COUNTS[level]-1)
	var forced_tank := rng.randi_range(1,ROWS-1) if massive else -1
	var giant := -1
	if massive and (group>0 or level>0):
		giant = 1 + (forced_tank+rng.randi_range(0,ROWS-3)) % (ROWS-1)
	elif pattern == Pattern.GIANT:
		giant = rng.randi_range(0,size-1)
	elif not massive and group>=1 and slot>=7 and rng.randf()<0.18+mini(level,2)*0.06:
		giant = rng.randi_range(0,size-1)
	# 大波前六名分占六行，额外护卫避开领主、铁角和巨木的位置。
	var escort := 1 if massive else 0
	while escort == giant or escort == forced_tank:
		escort += 1
	for i in range(size):
		var lane := _lane(loads,massive)
		var pick := rng.randf()
		var kind := 0
		if final_wave and i == 0:
			kind = boss_kind(group,endless)
			armor[lane] = heavy_limit
		elif i == giant or (i == escort and pattern == Pattern.TWINS):
			kind = 3
			armor[lane] = heavy_limit
		elif pattern == Pattern.CROWD and i >= size-2:
			kind = 0
		elif allow_fast and pattern == Pattern.FLIGHT and i != forced_tank and (i == escort or pick > 0.59):
			kind = 1
		elif allow_tank and armor[lane] < heavy_limit and (i == forced_tank or pick < tank_chance or (pattern == Pattern.ARMOR and i == escort)):
			kind = 2
			armor[lane] += 1
		elif allow_fast and pick > 0.80 - mini(group,4)*0.025:
			kind = 1
		# 大波按小群涌入，短暂错开前后排，方便看清每个目标。
		var delay := rng.randf_range(0.20,0.52)
		if massive:
			delay = rng.randf_range(0.68,0.96) if (i+1)%ROWS == 0 else rng.randf_range(0.12,0.25)
		batch.append({"lane":lane, "kind":kind, "gap":delay})
	_specials(batch,group,slot,massive,endless)
	return batch
