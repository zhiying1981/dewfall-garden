extends SceneTree
## godot --headless --script res://tests/enemy_test.gd
## 用静态站位验证各自技能，不加载主场景或写入存档。
const Run := preload("res://match.gd")
const CELL := Vector2i(4,2)
var checks := 0
var failures := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	_catalog()
	_jump()
	_medic_and_drummer()
	_split()
	_steal()
	_sprint()
	_guard()
	_snow()
	_thorns()
	_queen()
	_wizard()
	print("Enemy tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _catalog() -> void:
	var boss_count := 0
	for table in [Run.ENEMIES,Run.ENEMY_TRAITS,Run.BUG_HP,Run.BUG_SPEED,Run.BUG_BITE,Run.BITE_INTERVAL]:
		verify(table.size()==18,"图鉴和战斗参数需要覆盖全部十八种僵尸")
	for k in range(18):
		var r := Run.new(0,40+k)
		var b := r._add_enemy(k,2,850)
		verify(b.max_hp>0 and b.kind==k and b.hp==b.max_hp,"入场属性 %d" % k)
		verify(Run.is_boss(k)==(not r.boss.is_empty()),"首领识别 %d" % k)
		if Run.is_boss(k):
			boss_count += 1
		r._damage(0,50000)
		verify(r.boss.is_empty() and r.kills==1,"击败后血条清理 %d" % k)
	verify(boss_count==6,"应有六名首领和十二种普通僵尸")

func _jump() -> void:
	var r := Run.new(0,201)
	var behind := CELL-Vector2i(1,0)
	r._add_plant(CELL,2)
	r._add_plant(behind,2)
	var b := r._add_enemy(Run.JUMPER,2,Run.center(CELL).x+55)
	r._tick_bugs(0.01)
	verify(b.jump>0 and b.jumped,"触碰第一株开始跳跃")
	for i in range(120):
		r._tick_bugs(0.01)
	verify(b.jump==0 and b.x<Run.center(CELL).x and r.plants[CELL].hp==r.health[2],"第一株未被啃咬")
	verify(r.plants[behind].hp<r.health[2],"不能再次越过第二株")

func _medic_and_drummer() -> void:
	var r := Run.new(0,202)
	var patient := r._add_enemy(0,3,760)
	var far := r._add_enemy(0,0,760)
	var med := r._add_enemy(Run.MEDIC,2,812)
	patient.hp -= 3
	far.hp -= 15
	med.skill = 0
	r._tick_bugs(0.01)
	verify(patient.hp==patient.max_hp and far.hp==far.max_hp-15,"医生不能跨两行治疗，生命不能溢出")
	patient.hp -= 25
	r._tick_bugs(0.5)
	verify(patient.hp==patient.max_hp-25,"医生治疗冷却生效")
	var drum := r._add_enemy(Run.DRUMMER,2,800)
	drum.skill = 0
	var x: float = patient.x
	r._tick_bugs(0.05)
	verify(patient.boost>0 and far.boost==0,"鼓手只鼓舞身旁僵尸")
	verify(x-patient.x>Run.BUG_SPEED[0]*patient.pace*0.05,"鼓舞实际增加移动距离")
	for i in range(28):
		r._tick_bugs(0.1)
	verify(patient.boost==0,"鼓舞到期后恢复正常")

func _split() -> void:
	var r := Run.new(0,203)
	var b := r._add_enemy(Run.SPLITTER,1,710)
	b.batch = 42
	r._damage(0,900)
	verify(r.bugs.size()==2 and r.bugs[0].id!=r.bugs[1].id,"分裂产生两个独立目标")
	for child in r.bugs:
		verify(child.mini and child.lane==1 and child.batch==42 and child.hp<Run.BUG_HP[0],"小菌帽继承原波次并拥有较少的生命")
	while r.bugs.size()>0:
		r._damage(0,900)
	verify(r.kills==3,"小菌帽不会无限分裂")
	r._add_enemy(Run.SPLITTER,1,152)
	r._tick_bugs(0.01)
	verify(r.bugs.is_empty() and r.fans[1]>0,"风车可直接扫除分裂僵尸")

func _steal() -> void:
	var r := Run.new(0,204)
	r.dew = 19
	var thief := r._add_enemy(Run.THIEF,4,1240)
	r._tick_bugs(0.02)
	verify(r.dew==0 and thief.stolen==19,"偷取不会令露珠变负")
	r.dew += 10
	r._tick_bugs(0.1)
	verify(r.dew==10,"同一个盗贼只能偷一次")
	r._damage(0,500)
	verify(r.dew==29,"击退准确返还被偷的数量")

func _sprint() -> void:
	var r := Run.new(0,205)
	var b := r._add_enemy(Run.RUNNER,2,1200)
	b.skill = 0
	r._tick_bugs(0.1)
	verify(b.rush>0 and 1200-b.x>Run.BUG_SPEED[Run.RUNNER]*b.pace*0.17,"狂奔时短暂提速")
	for i in range(14):
		r._tick_bugs(0.1)
	var x: float = b.x
	r._tick_bugs(0.1)
	verify(b.rush==0 and is_equal_approx(x-b.x,Run.BUG_SPEED[Run.RUNNER]*b.pace*0.1),"冲刺停止后恢复原速")

func _guard() -> void:
	var r := Run.new(0,206)
	var b := r._add_enemy(Run.GUARD,1,720)
	var guard: float = b.guard
	r._damage(0,30)
	verify(b.hp==b.max_hp and b.guard==guard-30,"盾牌优先吸收伤害")
	r._damage(0,b.guard+8)
	verify(b.guard==0 and b.hp==b.max_hp-8,"破盾只扣溢出伤害")
	r._add_plant(CELL,1)
	r.plants[CELL].ward = 40.0
	r._add_enemy(0,2,Run.center(CELL).x+30)
	r._tick_bugs(0.02)
	verify(r.plants[CELL].hp==r.health[1] and r.plants[CELL].ward==5,"普通攻击先消耗植物护盾")

func _snow() -> void:
	var r := Run.new(0,207)
	var b := r._add_enemy(Run.SNOWCAP,3,720)
	b.frozen = 1.0
	b.slow = 3.0
	b.frost = 2
	r._tick_bugs(0.1)
	verify(b.frozen==0 and b.slow==0 and b.frost==0 and b.x<720,"雪帽僵尸免疫冻结与减速")

func _thorns() -> void:
	var r := Run.new(0,208)
	var b := r._add_enemy(Run.BOSS,2,1380)
	for row in range(6):
		r._add_plant(Vector2i(4,row),2)
		r._add_plant(Vector2i(1,row),1)
	r.plants[CELL].ward = 22.0
	b.skill = 0
	r._tick_bugs(0.02)
	verify(r.plants[CELL].ward==0 and r.plants[CELL].hp==r.health[2]-8,"荆棘能被护盾部分抵消")
	verify(r.plants[Vector2i(4,3)].hp==r.health[2]-30 and r.plants[Vector2i(4,4)].hp==r.health[2],"荆棘覆盖三行")
	verify(r.plants[Vector2i(1,2)].hp==r.health[1],"同一行只命中最前排")
	r._damage(0,b.max_hp*0.6)
	b.skill=0
	r._tick_bugs(0.02)
	verify(b.angry and r.plants[CELL].hp==r.health[2]-53,"狂暴后荆棘增强")

func _queen() -> void:
	var r := Run.new(0,209)
	var queen := r._add_enemy(Run.QUEEN,0,1380)
	queen.skill = 0
	for i in range(3):
		r._add_plant(Vector2i(2,i),1)
	r._add_plant(CELL,Run.PEPPER)
	r._tick_bugs(0.02)
	for i in range(3):
		verify(r.plants[Vector2i(2,i)].get("iced",0)>0,"冰封三个不同目标")
	verify(r.plants[CELL].get("iced",0)==0,"焰心椒不受冰封影响")

func _wizard() -> void:
	var r := Run.new(0,210)
	var boss := r._add_enemy(Run.WIZARD,5,991)
	boss.skill = 0
	boss.frozen = 0.1
	r._tick_bugs(0.02)
	verify(r.bugs.size()==1,"被冰冻时不能召唤")
	for i in range(8):
		r._tick_bugs(0.02)
	verify(r.bugs.size()==3 and r.bugs[1].kind==0 and r.bugs[2].kind==1,"解冻后召唤两名不同援军")
	verify(r.bugs[1].lane==4 and r.bugs[2].lane==0 and r.sent==0,"边行召唤不越界，且不挤占正常波次")
	r.stage = Run.Stage.MASS
	r.wave = Run.WAVE_TOTAL[0]-1
	r._damage(0,9999)
	r.tick(0.01)
	verify(r.boss.is_empty() and r.phase==Run.Phase.ACTIVE,"首领死亡后仍需清完援军")
	while r.bugs.size()>0:
		r._damage(0,9999)
	r.tick(0.01)
	verify(r.phase==Run.Phase.WIN,"全部援军被击退才能结算")
