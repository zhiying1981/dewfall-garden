extends SceneTree
## godot --headless --script res://tests/expansion_test.gd
const Run := preload("res://match.gd")
const Plants := preload("res://plants.gd")
const CELL := Vector2i(2,2)
var checks := 0
var failures := 0

func verify(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_catalog()
	_attacks()
	_specials()
	_recipes()
	_bosses()
	_upgrades()
	print("Expansion tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _run(evolved := false, deck: Array = []) -> Run:
	var ranks := []
	var gear := []
	var forms := []
	for k in range(30):
		ranks.append(5 if evolved else 1)
		gear.append(k%4 if evolved else 0)
		forms.append(evolved)
	var r := Run.new(0,760,ranks,gear,forms,deck)
	r.dew = 5000
	r.next_drop = 1000.0
	return r

func _target(r: Run, lane := 2, x := 800.0, kind := 0) -> Dictionary:
	var b := r._add_enemy(kind,lane,x)
	b.max_hp = 5000.0
	b.hp = b.max_hp
	return b

func _fire(r: Run, dt := 0.2) -> void:
	r._tick_plants(dt)
	for i in range(300):
		if r.shots.is_empty(): break
		r._tick_shots(1.0/60)
	verify(r.shots.is_empty(),"投射物正常消失")

func _catalog() -> void:
	for table in [Plants.NAMES,Plants.COST,Plants.HP,Plants.COOLDOWN,Plants.POWER,Plants.METRIC,Plants.UNLOCK,Plants.SKILL,Plants.SPECIAL,Plants.TRAITS,Run.ATTACK_TIME,Run.TITLES]:
		verify(table.size()==30,"植物和关卡表覆盖 30 项")
	for table in [Run.ENEMIES,Run.ENEMY_TRAITS,Run.BUG_HP,Run.BUG_BITE,Run.BUG_SPEED,Run.BITE_INTERVAL]:
		verify(table.size()==18,"敌人数据包含六位首领")
	for table in [Run.RECIPES,Run.FUSION_NAMES,Run.FUSION_TRAITS]:
		verify(table.size()==12,"融合图鉴包含十二种配方")
	verify(Run.SHOVEL==30 and Run.NAMES[29]=="日冕莲","铲子与植物编号独立")
	var r := _run(true,[20])
	verify(r.place(CELL,20) and r.place(CELL,Run.SHOVEL) and r.plants.is_empty(),"新增植物可铲除")
	for k in range(20,30):
		verify(Plants.UNLOCK[k]==k+1 and Plants.source(k)=="通关第 %d 关" % (k+1),"按首通顺序解锁 %d" % k)
		if k!=20:
			verify(not r.place(CELL,k) and not r.cast(k),"未出战新植物不允许使用 %d" % k)

func _attacks() -> void:
	for k in range(20,30):
		var r := _run()
		verify(r.place(CELL,k) and not r.cast(k),"普通植物可种植且技能未进化 %d" % k)
		var b := _target(r)
		var rear := _target(r,2,920)
		var side := _target(r,3,800)
		var far := _target(r,5,800)
		if k==25: b.guard = 180.0
		var old_guard: float = b.guard
		r._add_plant(CELL+Vector2i.RIGHT,2)
		var neighbor: Dictionary = r.plants[CELL+Vector2i.RIGHT]
		neighbor.hp -= 300
		_fire(r,7.0 if k==23 else 0.2)
		match k:
			20:
				verify(b.bubble>0 and b.hp==5000-r.power[k],"汽泡藻束缚命中者")
				r._tick_bugs(0.5)
				verify(b.x==800,"束缚时暂停行动")
				r._tick_bugs(0.5)
				r._tick_bugs(0.2)
				verify(b.x<800,"束缚解除后继续移动")
			21:
				verify(b.has("burn") and rear.has("burn") and side.hp==5000,"赤焰枫本行范围攻击")
			22:
				verify(neighbor.ward==r.power[k] and r.plants[CELL].ward==r.power[k],"琥珀瓜为九格添加护盾")
				r._hurt_plant(CELL+Vector2i.RIGHT,20)
				verify(neighbor.hp==r.health[2]-300 and neighbor.ward==r.power[k]-20,"护盾抵挡实际伤害")
				r._tick_plants(6.0)
				verify(neighbor.ward==r.power[k] and r.stats[k].heal==0,"护盾补充不叠加不计治疗")
			23:
				verify(r.drops[0].amount==r.power[k] and r.stats[k].dew==r.power[k] and r.stats[k].heal==r.power[k],"月露草产露兼治疗")
			24:
				verify(b.hp==side.hp and b.hp<5000 and rear.hp==5000,"刺球掌向三路散射")
			25:
				verify(b.guard==180-4*r.power[k] and b.hp==5000,"磁力菇四倍削盾")
			26:
				verify(b.hp==5000-3*r.power[k],"回声竹连续三次伤害")
			27:
				verify(b.slow==5 and side.slow==5 and rear.slow==5 and far.slow==0,"流沙梨三路范围缓速")
			28:
				verify(b.hp<5000 and r.stats[k].heal==roundi(0.65*r.power[k]) and neighbor.hp>r.health[2]-300,"极光蕊开火同时治疗")
			29:
				verify(b.hp==5000-r.power[k] and rear.hp==b.hp and side.hp==5000,"日冕莲本行贯穿")
		r._effects_tick(4.0)
		var dealt: float = old_guard-b.guard+20000-b.hp-rear.hp-side.hp-far.hp
		verify(is_equal_approx(dealt,r.stats[k].damage),"实战伤害与贡献一致 %d" % k)

func _specials() -> void:
	for k in range(20,30):
		var r := _run(true)
		r._add_plant(CELL,2)
		var p: Dictionary = r.plants[CELL]
		p.hp -= 900
		p.scorch = 3.0
		var b := _target(r)
		var rear := _target(r,2,920)
		var far := _target(r,5,810,Run.MAGMA)
		if k==25: b.guard = 75.5
		var old_guard: float = b.guard
		verify(r.cast(k) and r.dew==4900+(220 if k==23 else 0) and not r.cast(k),"进化技费用和冷却 %d" % k)
		r._effects_tick(3.0)
		match k:
			20: verify(b.bubble==4 and far.bubble==1.5 and b.hp==4860,"潮汐泡牢")
			21: verify(b.hp==4505 and rear.hp==4505 and far.hp==5000,"枫林烈火")
			22: verify(p.ward==520 and r.stats[k].heal==120,"琥珀结界")
			23: verify(not p.has("scorch") and r.stats[k].dew==220 and r.stats[k].heal==210,"月露净化")
			24: verify(b.hp==4600 and rear.hp==4780 and far.hp==4600,"万刺齐放")
			25: verify(b.guard==0 and b.hp==4815 and far.hp==4815,"磁暴瓦解")
			26: verify(b.hp==4580 and far.hp==4580 and not b.has("echo"),"三重回响")
			27: verify(b.slow==8 and b.x>800 and far.x==810,"沙海漩涡")
			28: verify(b.hp==4785 and r.stats[k].heal==260,"极光祈愿")
			29: verify(b.hp==4350 and rear.hp==4350 and far.hp==4760,"日冕耀斑")
		var dealt: float = old_guard-b.guard+15000-b.hp-rear.hp-far.hp
		verify(is_equal_approx(dealt,r.stats[k].damage),"大招实际伤害统计 %d" % k)
		var empty := _run(true)
		verify(empty.cast(k)==(k in [22,23,28]),"空场施放限制 %d" % k)

func _recipes() -> void:
	for index in range(4,12):
		var pair: Array = Run.RECIPES[index]
		for side in [0,1]:
			var r := _run(false,pair)
			verify(r.place(CELL,pair[side]) and r.fusion_for(CELL,pair[1-side])==index,"双向配方识别 %d" % index)
			verify(r.place(CELL,pair[1-side]) and r.dew==5000-Run.COST[pair[0]]-Run.COST[pair[1]],"双向融合及扣费 %d" % index)
			var p: Dictionary = r.plants[CELL]
			verify(p.kind==pair[0] and p.fusion==index and r.fusion_for(CELL,pair[0])==-1,"只允许融合一次 %d" % index)
			p.hp -= 120
			var b := _target(r)
			var rear := _target(r,2,920)
			var other := _target(r,3,800)
			_fire(r,5.0 if index==6 else 0.2)
			match index:
				4: verify(p.timer==1.0 and r.stats[1].damage>2*r.power[1],"绯红双星快速双发")
				5: verify(b.x>800 and b.frost==1 and b.slow>0,"寒风铃击退并减速")
				6: verify(p.timer==10 and r.stats[7].dew>r.power[7] and r.stats[7].heal>0,"蜜桃云产露治疗")
				7: verify(b.has("burn") and rear.has("burn") and b.hp<5000-2*r.power[11],"焰月兰往返灼烧")
				8: verify(b.bubble>0 and rear.bubble>0 and other.bubble>0,"电泡藻束缚三只")
				9: verify(b.has("burn") and other.has("burn") and other.slow>0,"冰火枫三路烧灼减速")
				10: verify(b.has("toxin") and other.has("toxin"),"毒刺球三路上毒")
				11: verify(b.hp==rear.hp and b.hp<other.hp and other.hp<5000,"七曜莲三路贯穿")
			r._effects_tick(4.0)
			var dealt: float = 15000-b.hp-rear.hp-other.hp
			verify(is_equal_approx(r.fusion_stats[index].damage,dealt) and r.fusion_stats[index]==r.stats[pair[0]],"融合含持续伤害、产露、治疗均按配方归属 %d" % index)
			verify(r.stats[pair[1]]=={"damage":0.0,"heal":0.0,"dew":0},"副植物无重复贡献 %d" % index)

func _bosses() -> void:
	for kind in [Run.MAGMA,Run.STORM,Run.EMPEROR]:
		var r := _run(true)
		var b := _target(r,2,1250,kind)
		var ally := _target(r,5,1100)
		verify(Run.is_boss(kind) and b==r.boss,"首领识别 %d" % kind)
		r._add_plant(CELL,2)
		r._add_plant(CELL+Vector2i.LEFT,1)
		var p: Dictionary = r.plants[CELL]
		r._use_skill(b,4.0)
		verify(b.skill>0,"首领主动技重置冷却 %d" % kind)
		match kind:
			Run.MAGMA:
				verify(p.scorch==4.0 and not r.plants[CELL+Vector2i.LEFT].has("scorch"),"熔岩巨王优先前排")
				for i in range(240): r._tick_plants(1.0/60)
				verify(p.hp==r.health[2]-72 and not p.has("scorch"),"持续灼伤四次后解除")
				r._boss_skill(b)
				r.safe_plants = true
				r._boss_skill(b)
				verify(not p.has("scorch"),"保护辅助清除并阻止灼伤")
			Run.STORM:
				verify(ally.boost>0 and b.boost>0,"风暴祭司全场加速")
				var x: float = ally.x
				r._tick_bugs(0.1)
				verify(x-ally.x>Run.BUG_SPEED[0]*ally.pace*0.1,"加速提高实际步速")
			Run.EMPEROR:
				verify(ally.guard>0 and b.guard>0,"曜石皇帝全场护盾")
				var initial: float = b.guard
				r._damage(0,10.0,1)
				verify(b.hp==5000 and b.guard==initial-10,"首领护盾实际吸收伤害")
		r.one_hit = true
		r._damage(0,1,20)
		verify(r.boss.is_empty() and r.kills==1,"一击击杀首领 %d" % kind)

func _upgrades() -> void:
	var plain := _run(true)
	var r := _run(true)
	r.apply_facilities([1,1,1,1,1,1])
	for k in range(20,30):
		verify(r.power[k]==roundi(1.1*Plants.power(k,5,k%4,true)) and r.health[k]==roundi(1.15*plain.health[k]),"装备进化叠加设施 %d" % k)
		verify(is_equal_approx(r.interval[k],snappedf(plain.interval[k]*0.9,0.01)) and r.special_interval==32,"设施冷却 %d" % k)
		r.set_assists(true,true,true,true)
		r.dew = 0
		r._add_enemy(0,2,900)
		verify(r.place(CELL,k) and r.cast(k) and r.special_cd[k]==0 and r.cooldown[k]==0,"免费和免冷却 %d" % k)
		r.place(CELL,Run.SHOVEL)
		r.sweep()
