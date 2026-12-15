extends SceneTree
## 从项目目录运行 godot --headless --script res://tests/combat_test.gd
## 使用固定种子和受控的敌人位置。不会读写玩家存档。
const Run := preload("res://match.gd")
var checks := 0
var failures := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	_grid()
	_resources()
	_projectiles()
	_defense()
	_explosion()
	_boss()
	_windmill()
	print("Combat tests: %d/%d passed" % [checks-failures,checks])
	quit(1 if failures else 0)

func _enemy(r: Run, lane: int, x: float, kind: int=0) -> Dictionary:
	r.orders.append({"lane":lane, "kind":kind, "gap":0.2})
	r._spawn()
	r.bugs.back().x = x
	return r.bugs.back()

func _flight(r: Run) -> void:
	for i in range(140):
		r._tick_shots(0.02)

func _grid() -> void:
	verify(Run.COLS==10 and Run.ROWS==6, "地图应有六行十列")
	var r := Run.new(0,100)
	r.dew = 60*Run.COST[0]
	for lane in range(6):
		for col in range(10):
			var cell := Vector2i(col,lane)
			var point := Run.center(cell)
			r.cooldown[0] = 0
			verify(Run.cell_at(point)==cell and r.place(cell,0) and not r.legal(cell,1), "种植或重复占用格子 %s" % cell)
	verify(r.plants.size()==60 and r.dew==0, "填满地图的消耗")
	verify(Run.cell_at(Run.BOARD.position)==Vector2i.ZERO and Run.cell_at(Run.BOARD.end-Vector2.ONE)==Vector2i(9,5), "地图两角")
	for cell in [Vector2i(-1,0),Vector2i(0,-1),Vector2i(10,0),Vector2i(0,6)]:
		verify(Run.cell_at(Run.center(cell)).x<0 and not r.legal(cell,Run.SHOVEL), "不可点到地图外 %s" % cell)
	verify(r.place(Vector2i(9,5),Run.SHOVEL) and r.dew==25 and r.plants.size()==59,"末格铲除和退款")

func _resources() -> void:
	var r := Run.new(0,101)
	verify(r.place(Vector2i.ZERO,0) and not r.place(Vector2i(1,0),1),"余额不足不能种植")
	r._tick_plants(5.0)
	verify(r.drops.size()==1 and r.dew==0 and not r.collect(Vector2.ZERO),"首次产露，点击范围外无效")
	verify(r.collect(r.drops.front().pos) and r.dew==25 and r.drops.is_empty(),"点击收取一次")
	r._tick_plants(11.0)
	r.next_drop = 100
	r._tick_drops(7.99)
	verify(r.dew==25 and r.drops.size()==1,"未点击时露珠可保留到第八秒")
	r._tick_drops(0.02)
	verify(r.dew==50 and r.drops.is_empty(),"超时自动收取")
	r = Run.new(0,102)
	r.dew = 2500
	for i in range(6):
		verify(r.place(Vector2i(i,1),i) and not r.legal(Vector2i(i,2),i) and r.cooldown[i]==Run.COOLDOWN[i],"独立种植冷却 %d" % i)
	r.tick(0.1)
	verify(r.cooldown[4]>15 and r.cooldown[1]<2.5,"不同技能同时冷却")

func _projectiles() -> void:
	var r := Run.new(0,103)
	r._add_plant(Vector2i(1,3),1)
	var far := _enemy(r,3,720)
	var near := _enemy(r,3,530)
	r._tick_plants(0.2)
	_flight(r)
	verify(near.hp==112 and far.hp==140 and r.shots.is_empty(),"莓果击中最近一只后消失")
	r = Run.new(0,104)
	r._add_plant(Vector2i(1,3),Run.PETAL)
	for lane in range(1,6):
		for x in [540,650,780]:
			_enemy(r,lane,x)
	r._tick_plants(0.2)
	verify(r.shots.size()==3,"三行齐射")
	_flight(r)
	for b in r.bugs:
		var damaged: bool = b.lane in [2,3,4] and b.x<780
		verify(b.hp==(122 if damaged else 140),"每行最多命中两个不同目标 %s" % b.id)
	for lane in [0,5]:
		r = Run.new(0,105)
		r._add_plant(Vector2i(0,lane),Run.PETAL)
		_enemy(r,lane,590)
		r._tick_plants(0.2)
		verify(r.shots.size()==2 and r.shots.front().lane>=0 and r.shots.back().lane<=5,"边行只射两行")
	r = Run.new(0,106)
	r._add_plant(Vector2i(0,2),3)
	var target := _enemy(r,2,610)
	for i in range(3):
		r._tick_plants(1.8)
		_flight(r)
		if i==0:
			r._tick_bugs(0.1)
			verify(is_equal_approx(target.x,610.0-34*target.pace*0.1*0.52) and target.frozen==0,"首次冰击仅减速")
	var x_before: float = target.x
	verify(target.frozen==1.6 and target.frost==0 and target.hp==86, "第三次命中触发冰冻")
	r._tick_bugs(0.1)
	verify(target.x==x_before,"冰冻时停止移动")

func _defense() -> void:
	var r := Run.new(0,107)
	var cell := Vector2i(9,5)
	r._add_plant(cell,2)
	var b := _enemy(r,5,Run.center(cell).x+58)
	r._tick_bugs(0.02)
	verify(b.hp==120 and r.plants[cell].hp==845,"第十列拦截并反伤")
	r._tick_bugs(0.5)
	verify(b.hp==120 and r.plants[cell].hp==845,"攻击间隔内不重复伤害")
	b.hp = 20
	r._tick_bugs(0.5)
	verify(r.kills==1 and r.bugs.is_empty(),"刺栗盾反伤击败目标")
	var giant := _enemy(r,5,Run.center(cell).x+70,3)
	r._tick_bugs(0.02)
	verify(giant.hp==670 and r.plants[cell].hp==666,"巨木僵尸重击与反伤")

func _explosion() -> void:
	for cell in [Vector2i(4,3),Vector2i(9,5),Vector2i(0,0)]:
		var r := Run.new(0,108)
		r.dew = 150
		var expected := 0
		for row in range(6):
			for col in range(10):
				_enemy(r,row,Run.center(Vector2i(col,row)).x)
				if absi(row-cell.y)<=1 and absi(col-cell.x)<=1:
					expected += 1
		verify(not r.legal(cell,1) and r.place(cell,Run.PEPPER),"允许种在僵尸脚下 %s" % cell)
		r._tick_plants(0.71)
		verify(r.plants.has(cell) and r.kills==0,"引爆延迟")
		r._tick_plants(0.02)
		verify(not r.plants.has(cell) and r.kills==expected and r.bugs.size()==60-expected,"九格伤害和边界 %s" % cell)

func _boss() -> void:
	var r := Run.new(0,109)
	var boss := _enemy(r,4,780,Run.BOSS)
	var pace: float = boss.pace
	r._add_plant(Vector2i(5,4),Run.PEPPER)
	r._tick_plants(0.75)
	verify(boss.hp==870 and not boss.angry and r.boss.id==boss.id,"爆炸扣除 820 生命值")
	r._damage(0,25)
	verify(boss.angry and is_equal_approx(boss.pace,pace*1.32),"半血狂暴")
	r._damage(0,10)
	verify(is_equal_approx(boss.pace,pace*1.32),"狂暴只生效一次")
	r._add_plant(Vector2i(0,4),3)
	for i in range(3):
		r._tick_plants(1.8)
		_flight(r)
	verify(boss.frozen==0.65,"首领有冰冻抗性")
	r._damage(0,boss.hp)
	verify(r.boss.is_empty() and r.bugs.is_empty() and r.kills==1,"首领死亡后不保留血条")

func _windmill() -> void:
	var r := Run.new(0,110)
	_enemy(r,5,153)
	_enemy(r,5,372)
	_enemy(r,4,372)
	r._tick_bugs(0.01)
	verify(r.fans[5]>0 and r.fans.count(0.0)==5 and r.rating()==2,"第六行风车独立触发")
	for i in range(100):
		r._tick_bugs(0.02)
	verify(r.fans[5]<0 and r.kills==2 and r.bugs.size()==1 and r.bugs[0].lane==4,"风车清空本行且不影响相邻行")
	_enemy(r,5,83)
	r._tick_bugs(0.01)
	verify(r.phase==Run.Phase.LOSS,"风车仅可使用一次")
