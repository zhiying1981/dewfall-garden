extends SceneTree
## 在项目目录运行 godot --headless --script res://tests/harvest_test.gd
## 只在内存中创建档案和战场。敌人固定在指定位置，便于隔离一次攻击的效果。
const Run := preload("res://match.gd")
const Profile := preload("res://profile.gd")
const Plants := preload("res://plants.gd")
const CELL := Vector2i(1,2)
const DT := 1.0/60.0
var checks := 0
var failures := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	_unlock()
	var p := _roster()
	_pods(p)
	_peach(p)
	_vine(p)
	_cotton(p)
	_lava(p)
	_moon(p)
	_upgrades(p)
	print("Harvest tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _roster() -> Profile:
	var p := Profile.new()
	for level in range(9):
		p.award(level,3)
	verify(p.buy(0) and p.buy(1),"商店解锁两种新植物")
	return p

func _duel(p: Profile) -> Run:
	var r := Run.new(0,391,p.ranks,p.equipped)
	r.dew = 5000
	r.next_drop = 100.0
	return r

func _enemy(r: Run, lane: int, x: float, hp: float=140.0) -> Dictionary:
	r.orders.append({"kind":0,"lane":lane,"gap":0.4})
	r._spawn()
	var b: Dictionary = r.bugs.back()
	b.x = x
	b.hp = hp
	b.max_hp = hp
	return b

func _flight(r: Run, frames: int=300) -> void:
	for i in range(frames):
		if r.shots.is_empty():
			return
		r._tick_shots(DT)

func _unlock() -> void:
	var p := Profile.new()
	var old := _duel(p)
	for k in range(6,12):
		verify(not old.place(CELL,k) and old.dew==5000,"锁定时不能种植%s" % Plants.NAMES[k])
	for i in range(7):
		p.award(i,1)
		var r := _duel(p)
		for k in range(6,12):
			var expected := k<10 and i+1>=1+(k-6)*2
			verify(r.legal(CELL,k)==expected,"第 %d 关结束后的种植权限 %s" % [i+1,Plants.NAMES[k]])
	verify(not old.legal(CELL,Run.PODS),"新解锁不能改变已经创建的战场")

func _pods(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.PODS)
	var front := _enemy(r,2,442,23)
	var second := _enemy(r,2,570)
	var side := _enemy(r,1,442)
	r._tick_plants(0.14)
	verify(r.shots.size()==2,"双荚豆一轮发射两颗")
	_flight(r,9)
	verify(front.hp==0 and r.kills==1 and r.shots.size()==1,"首发先命中，第二颗尚未离膛")
	_flight(r)
	verify(second.hp==117 and side.hp==140 and r.shots.is_empty(),"第二颗独立命中后一个目标且不会串行")
	r._tick_plants(1.11)
	verify(r.shots.is_empty(),"双荚豆下一轮不会提前发射")
	r._tick_plants(0.02)
	verify(r.shots.size()==2,"双荚豆正常开始第二轮")

func _peach(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.PEACH)
	var balance := r.dew
	r._tick_plants(6.99)
	verify(r.drops.is_empty(),"蜜露桃首次产露前")
	r._tick_plants(0.02)
	verify(r.drops.size()==1 and r.collect(r.drops[0].pos) and r.dew==balance+50,"蜜露桃七秒首产并可拾取")
	r._tick_plants(12.99)
	verify(r.drops.is_empty(),"蜜露桃两次产露间隔至少十三秒")
	r._tick_plants(0.02)
	r._tick_drops(8.01)
	verify(r.drops.is_empty() and r.dew==balance+100,"蜜露桃第二次产露后自动入账")

func _vine(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.VINE)
	_enemy(r,2,600,32)
	var second := _enemy(r,3,622)
	var third := _enemy(r,4,655)
	var fourth := _enemy(r,5,690)
	r._tick_plants(0.2)
	_flight(r)
	verify(r.kills==1 and second.hp==108 and third.hp==108,"雷光藤首个目标死亡后仍能跨相邻行跳跃")
	verify(fourth.hp==140 and r.shots.is_empty(),"连锁最多命中三个不同目标")
	r = _duel(p)
	r.place(CELL,Run.VINE)
	var isolated := _enemy(r,2,600)
	var distant := _enemy(r,2,820)
	var apart := _enemy(r,4,600)
	r._tick_plants(0.2)
	_flight(r)
	verify(isolated.hp==108 and distant.hp==140 and apart.hp==140,"雷光藤无法跳过远距离或不相邻的行")

func _cotton(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.COTTON)
	var diagonal := CELL+Vector2i(1,1)
	var far := CELL+Vector2i(2,0)
	r.place(diagonal,1)
	r.place(far,2)
	r.plants[CELL].hp = 110
	r.plants[diagonal].hp -= 15
	r.plants[far].hp -= 100
	r._tick_plants(0.2)
	verify(r.plants[CELL].hp==175 and r.plants[diagonal].hp==190,"暖绒棉治疗自身和对角植物，不超过上限")
	verify(r.plants[far].hp==780,"暖绒棉不治疗九格外的植物")
	r._tick_plants(3.79)
	verify(r.plants[CELL].hp==175,"治疗间隔内不重复回复")
	r._tick_plants(0.02)
	verify(r.plants[CELL].hp==240,"每 3.8 秒治疗一次")

func _lava(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.LAVA)
	_enemy(r,2,600,54)
	var left := _enemy(r,1,482)
	var right := _enemy(r,3,718)
	var outside := _enemy(r,1,481)
	var far := _enemy(r,4,600)
	r._tick_plants(0.2)
	_flight(r)
	verify(r.kills==1 and left.hp==86 and right.hp==86,"熔岩果覆盖落点及相邻行左右边界")
	verify(outside.hp==140 and far.hp==140,"熔岩果不会波及范围之外的目标")

func _moon(p: Profile) -> void:
	var r := _duel(p)
	r.place(CELL,Run.MOON)
	var line := [_enemy(r,2,530),_enemy(r,2,760),_enemy(r,2,1250)]
	var side := _enemy(r,3,760)
	r._tick_plants(0.2)
	_flight(r,116)
	verify(r.shots.size()==1 and r.shots[0].back,"月刃抵达右侧后折返")
	for b in line:
		verify(b.hp==116,"月刃去程对每只敌人只命中一次")
	_flight(r)
	for b in line:
		verify(b.hp==92,"月刃回程再次命中且不重复结算")
	verify(side.hp==140 and r.shots.is_empty(),"月刃返回起点后消失，只打本行")

func _upgrades(p: Profile) -> void:
	# 通过正常强化及装备接口组装阵容。为隔离养成与经济，仅在内存补充卡和库存。
	p.wild = 1000
	p.bag = [0,12,12,12]
	for rank in range(1,6):
		for k in range(12):
			if rank>1:
				verify(p.upgrade(k),"强化 %s 至 %d 级" % [Plants.NAMES[k],rank])
		for item in range(4):
			for k in range(12):
				if p.equipped[k]!=item:
					verify(p.equip(k,item),"更换装备 %s" % Plants.NAMES[k])
			for k in range(12):
				_battle_stats(p,k,rank,item)
	var old := _duel(p)
	p.equip(Run.PODS,0)
	var current := _duel(p)
	verify(old.interval[Run.PODS]<current.interval[Run.PODS],"卸下疾风羽只影响新战局")

func _battle_stats(p: Profile, k: int, rank: int, item: int) -> void:
	var r := _duel(p)
	var title := "%s %d 级 装备 %d" % [Plants.NAMES[k],rank,item]
	# 不调用属性预览函数计算期望值，从实际种植、受击、收取和命中结果校验。
	var hp := roundi(Plants.HP[k]*(1.0+0.20*(rank-1))*(1.5 if item==2 else 1.0))
	var cd := snappedf(Plants.COOLDOWN[k]*(1.0-0.05*(rank-1))*(0.75 if item==3 else 1.0),0.01)
	var strength := roundi(Plants.POWER[k]*(1.0+0.15*(rank-1))*(1.3 if item==1 else 1.0))
	if not r.place(CELL,k):
		verify(false,"无法种植 "+title)
		return
	verify(r.plants[CELL].hp==hp and r.dew==5000-Run.COST[k],"种植生命值和费用 "+title)
	var new_cell := CELL+Vector2i(1,0)
	r.tick(cd-0.01)
	verify(not r.legal(new_cell,k),"冷却未结束 "+title)
	r.tick(0.02)
	verify(r.legal(new_cell,k),"种植冷却生效 "+title)
	r = _duel(p)
	r.place(CELL,k)
	var effect := 0
	if k==0 or k==Run.PEACH:
		var before := r.dew
		r._tick_plants(7.1)
		if not r.drops.is_empty():
			r.collect(r.drops[0].pos)
		effect = r.dew-before
	elif k==Run.COTTON:
		r.plants[CELL].hp = 1
		r._tick_plants(0.2)
		effect = int(r.plants[CELL].hp)-1
	else:
		var b := _enemy(r,CELL.y,Run.center(CELL).x+55.0,5000)
		if k==2:
			r._tick_bugs(0.01)
			verify(r.plants[CELL].hp==hp-35,"强化后实际承受一次攻击 "+title)
		else:
			r._tick_plants(0.8)
			_flight(r)
		effect = 5000-int(b.hp)
	var hits := 2 if k==Run.PODS or k==Run.MOON else 1
	verify(effect==strength*hits,"实际技能效果 %s，期望 %d，实际 %d" % [title,strength*hits,effect])
