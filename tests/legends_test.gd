extends SceneTree
## godot --headless --script res://tests/legends_test.gd
## 用固定位置的靶子隔离种植、普通攻击和进化技。所有数据仅保存在内存。
const Run := preload("res://match.gd")
const Plants := preload("res://plants.gd")
const Profile := preload("res://profile.gd")
const CELL := Vector2i(1,2)
const DT := 1.0/60
var checks := 0
var failures := 0

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	_lineup()
	_attacks()
	for k in range(20):
		_special(k)
	_interaction()
	_status_expiry()
	print("Legends tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _status_expiry() -> void:
	for k in [12,17]:
		var r := _game([k],true)
		var b := _target(r,1,850)
		var seconds := 8 if k==12 else 5
		var dps := 55 if k==12 else 85
		var status := "toxin" if k==12 else "burn"
		verify(r.cast(k),"持续伤害技能成功施放")
		for j in range(seconds):
			r._afflict(b,k==12,10,4)
			r._effects_tick(1.0)
		verify(not b.has(status) and b.hp==3000-seconds*dps,"普通伤害不会延长大招的持续时长")
		r._afflict(b,k==12,10,4)
		r._effects_tick(1.0)
		verify(b.hp==2990-seconds*dps,"大招结束后恢复普通伤害")

func _game(deck: Array, evolved := false) -> Run:
	var p := Profile.new()
	p.ranks.fill(5 if evolved else 1)
	p.evolved.fill(evolved)
	verify(p.set_deck(deck),"建立测试卡组 %s" % str(deck))
	var r := Run.new(0,987,p.ranks,p.equipped,p.evolved,p.deck)
	r.dew = 5000
	r.next_drop = 100.0
	return r

func _target(r: Run,lane: int,x: float,hp := 3000,kind := 0) -> Dictionary:
	var b := r._add_enemy(kind,lane,x)
	b.hp = hp
	b.max_hp = hp
	return b

func _fire(r: Run) -> void:
	r._tick_plants(.14)
	for i in range(180):
		if r.shots.is_empty():
			break
		r._tick_shots(DT)
	verify(r.shots.is_empty(),"投射物最终消失")

func _lineup() -> void:
	var p := Profile.new()
	p.ranks.fill(5)
	p.evolved.fill(true)
	var chosen := [19,3,10,4,2,9,5,15]
	verify(p.set_deck(chosen),"允许八个已解锁伙伴")
	var r := Run.new(0,964,p.ranks,p.equipped,p.evolved,p.deck)
	r.dew = 5000
	_target(r,2,800)
	p.evolved.fill(false)
	p.ranks.fill(0)
	p.deck.clear()
	for k in range(Run.NAMES.size()):
		verify(r.legal(CELL,k)==chosen.has(k) and r.evolved[k]==chosen.has(k),"只允许队内植物，且战斗不受档案后续修改影响 %d" % k)
		if k not in chosen:
			verify(not r.place(CELL,k) and not r.cast(k) and r.dew==5000,"队外植物既不能种植也不能施放 %d" % k)
	verify(r.place(CELL,19) and r.place(CELL,Run.SHOVEL),"铲子操作与第 20 号卡片分开")
	verify(not r.cast(-1) and not r.cast(Run.SHOVEL),"无效的技能编号")
	var plain := _game([0,1])
	verify(not plain.cast(0) and plain.dew==5000,"未进化时不能施放")
	var submax := Run.new(0,10,[4],[],[true],[0])
	submax.dew = 250
	verify(not submax.cast(0) and submax.dew==250,"不满级不能使用进化标记")

func _attacks() -> void:
	for k in [12,17]:
		var r := _game([k])
		verify(r.place(CELL,k),"种植 "+Plants.NAMES[k])
		var b := _target(r,2,530)
		var key := "toxin" if k==12 else "burn"
		var ticks := 3 if k==12 else 4
		var amount := 10 if k==12 else 14
		_fire(r)
		verify(b.has(key) and b.hp==3000-Plants.POWER[k],"命中时造成直接伤害并附加 "+key)
		r._effects_tick(.99)
		verify(b.hp==3000-Plants.POWER[k],"不提前结算 "+key)
		r._effects_tick(.01)
		verify(b.hp==3000-Plants.POWER[k]-amount,"首秒持续伤害 "+key)
		for i in range(ticks):
			r._effects_tick(1.)
		verify(not b.has(key) and b.hp==3000-Plants.POWER[k]-amount*ticks,"持续伤害按期结束 "+key)
	var tank := _game([13])
	tank.place(CELL,13)
	tank._hurt_plant(CELL,95)
	tank._tick_plants(.14)
	verify(tank.plants[CELL].hp==1335,"岩甲薯首次自愈")
	tank._tick_plants(3.99)
	verify(tank.plants[CELL].hp==1335,"自愈未到四秒")
	tank._tick_plants(.02)
	verify(tank.plants[CELL].hp==1350,"四秒后自愈不超过生命上限")
	for kind in [0,Run.BOSS,Run.QUEEN,Run.WIZARD]:
		var wind := _game([14])
		wind.place(CELL,14)
		var target := _target(wind,2,737,3000,kind)
		_fire(wind)
		verify(target.hp==2970 and target.x==(760 if kind==0 else 737),"风铃竹击退且首领抵抗 %d" % kind)
	var sun := _game([15])
	sun.place(CELL,15)
	sun._tick_plants(7.99)
	verify(sun.drops.is_empty(),"熠星葵种下八秒前不产露")
	sun._tick_plants(.02)
	verify(sun.drops.size()==1 and sun.drops[0].amount==65,"熠星葵初次产露")
	sun._tick_plants(13.99)
	verify(sun.drops.size()==1,"熠星葵间隔十四秒")
	sun._tick_plants(.02)
	verify(sun.drops.size()==2 and sun.drops[1].amount==65,"熠星葵第二次产露")
	var ice := _game([16])
	ice.place(CELL,16)
	var cluster := [_target(ice,2,600),_target(ice,1,490),_target(ice,3,711)]
	var outside := [_target(ice,4,600),_target(ice,2,730)]
	_fire(ice)
	for b in cluster:
		verify(b.hp==2975 and b.slow>3,"雪绒球命中附近三行")
	for b in outside:
		verify(b.hp==3000 and b.slow==0,"雪绒球存在横纵范围限制")
	var beam := _game([18])
	beam.place(CELL,18)
	var other := _target(beam,1,800)
	var behind := _target(beam,2,234)
	var row := [_target(beam,2,550),_target(beam,2,750),_target(beam,2,1350)]
	_fire(beam)
	verify(other.hp==3000 and behind.hp==3000,"彩虹莲不伤及身后和邻行")
	for b in row:
		verify(b.hp==2966,"彩虹莲同一轮贯穿整行")
	var meteor := _game([19])
	meteor.place(CELL,19)
	var front := _target(meteor,2,500)
	var primary := _target(meteor,2,900,4000)
	var nearby := _target(meteor,3,1000,5000)
	var distant := _target(meteor,4,900)
	_fire(meteor)
	verify(primary.hp==3875 and nearby.hp==4931,"星陨树锁定同排最强目标，并波及邻排")
	verify(front.hp==3000 and distant.hp==3000,"陨石不击中远处目标")

func _special(k: int) -> void:
	var title: String = Plants.SKILL[k]
	var r := _game([k,2] if k!=2 else [2],true)
	verify(r.place(CELL,2),title+" 布置受伤的刺栗盾")
	var plant: Dictionary = r.plants[CELL]
	r._hurt_plant(CELL,500)
	var old_hp: float = plant.hp
	plant.iced = 4.
	var balance := r.dew
	if k not in [0,2,7,9,13,15]:
		verify(not r.cast(k) and r.dew==balance and r.special_cd[k]==0,title+" 没有目标不扣费")
	# 行 2 前锋离园最近，行 2 第三只生命值最高，行 1 是首领。
	var b := [_target(r,2,500),_target(r,2,605,3200),_target(r,2,900,5000),
		_target(r,3,540,2500),_target(r,3,970,2900),_target(r,5,552,3001),
		_target(r,1,610,4200,Run.BOSS),_target(r,0,1000,3100)]
	r.dew = Plants.SKILL_COST-1
	verify(not r.cast(k) and r.special_cd[k]==0 and r.dew==Plants.SKILL_COST-1,title+" 露珠不足不进入冷却")
	r.dew = balance
	verify(r.cast(k),title+" 首次施放")
	var gain: int = {0:350,7:250,15:180}.get(k,0)
	verify(r.dew==balance-100+gain and r.special_cd[k]==40.,title+" 结算费用、产露和技能冷却")
	verify(not r.cast(k) and r.dew==balance-100+gain,title+" 不可重复施放")
	var damage := [0,0,0,0,0,0,0,0]
	match k:
		1: damage = [650,650,650,0,0,0,0,0]
		2:
			r._hurt_plant(CELL,400)
			verify(plant.hp==old_hp-20 and plant.ward==0,"荆棘铁壁抵挡 380 点伤害")
		3,16:
			verify(b[0].frozen==(6 if k==3 else 3) and b[6].frozen==(2 if k==3 else 1),title+" 首领冻结时间缩短")
			if k==16: damage.fill(130)
		4: damage = [1350,1350,0,1350,0,0,1350,0]
		5: damage.fill(185)
		6: damage = [340,340,0,340,340,340,340,340]
		7: verify(plant.hp==old_hp+160,"蜜桃盛宴治疗")
		8: damage = [420,420,420,0,0,420,420,420]
		9: verify(plant.hp==r.health[2] and plant.iced==0,"春风复苏解除冰封并回满生命")
		10: damage = [630,630,0,420,0,210,420,210]
		11: damage = [380,380,380,380,380,0,380,0]
		12,17:
			for i in range(9): r._effects_tick(1.)
			damage.fill(440 if k==12 else 425)
			verify(not b[0].has("toxin") and not b[0].has("burn"),title+" 持续伤害到期清除")
		13: verify(plant.hp==old_hp+400 and plant.ward==200,"大地回春治疗并增加护盾")
		14: verify(b[0].slow==7 and b[6].slow==7 and b[0].x==785 and b[6].x==610,"飓风过境击退与减速")
		15: verify(r.cooldown[2]==0 and r.special_cd[15]>0,"灿烂星光只重置种植冷却")
		18: damage = [0,0,600,0,600,600,600,600]
		19: damage = [0,0,1600,0,400,0,0,0]
	for i in range(b.size()):
		verify(b[i].max_hp-b[i].hp==damage[i],"%s 对目标 %d 的实际伤害" % [title,i])

func _interaction() -> void:
	var r := _game([0,1,15],true)
	verify(r.cast(0),"无目标时可使用支援技能")
	r.tick(1.)
	verify(r.special_cd[0]==39 and r.special_cd[1]==0 and r.cast(15),"每张卡有独立技能冷却")
	verify(r.special_cd[0]==39 and r.special_cd[15]==40,"重置种植冷却不影响其他技能冷却")
	r._effects_tick(39.)
	verify(r.cast(0) and not r.cast(15),"不同卡片依次冷却完毕")
	r.phase = Run.Phase.WIN
	r._effects_tick(40.)
	verify(not r.cast(0),"战斗结束后不能再施放")
