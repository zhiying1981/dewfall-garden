extends SceneTree
## 从项目目录运行 godot --headless --script res://tests/waves_test.gd
## 只检查波次和计时，不打开主场景，不修改玩家存档。
const Run := preload("res://match.gd")
const STEP := 1.0 / 30.0
const EXPECTED := [3,4,5,4,4,5,5,5,6,4,5,5,5,5,5,5,6,6,6,6,6,6,6,6,6,6,7,7,7,7]
var failures := 0
var checks := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	var unique := {}
	for i in range(20):
		var plan := Run.Waves.new(1)
		var sequence := []
		for j in range(1,11):
			for item in plan.roll(0,j):
				sequence.append([item.lane,item.kind])
		unique[hash(sequence)] = true
	verify(unique.size() >= 18,"重复开局未产生足够多的不同阵容")
	verify(Run.WAVE_TOTAL==EXPECTED and Run.TITLES.size()==30,"三十关的大波总数与设计不一致")
	for level in range(EXPECTED.size()):
		_check_curve(level)
		_check_economy(level)
		_first_defense(level, true)
		_first_defense(level, false)
		_check_stage(level)
	_check_regions()
	_check_timeout()
	_check_endless()
	print("Wave tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures == 0 else 1)

func _check_curve(lvl: int) -> void:
	var plan := Run.Waves.new(lvl,256)
	var hp := 0.0
	var pace := 0.0
	for group in range(EXPECTED[lvl]):
		var h := plan.health_factor(group)
		var s := plan.speed_factor(group)
		verify(h>hp and s>pace and h<=(2.81 if lvl<20 else 3.11) and s<=(1.63 if lvl<20 else 1.68),"第 %d 关成长曲线异常" % (lvl+1))
		if lvl<3:
			verify(is_equal_approx(h,1.0+lvl*0.18+group*(0.15+lvl*0.025)) and is_equal_approx(s,1.0+lvl*0.07+group*0.08),"原有关卡的成长曲线发生变化")
		hp = h
		pace = s
	if lvl>=20:
		var previous := Run.Waves.new(lvl-1,256)
		var end: int = EXPECTED[lvl-1]-1
		verify(hp>previous.health_factor(end) and hp-previous.health_factor(end)<0.031,"新关卡末波血量平缓递增")
		verify(pace>previous.speed_factor(end) and pace-previous.speed_factor(end)<0.006,"新关卡末波速度平缓递增")

func _kinds(lvl: int, group: int, slot: int, mass: bool = false) -> Array:
	var plan := Run.Waves.new(lvl,721+lvl)
	var result := []
	for order in plan.roll(group,slot,mass):
		result.append(order.kind)
	return result

func _check_regions() -> void:
	verify(_kinds(3,0,6).has(1),"薄荷溪谷应有飞翼突袭")
	verify(_kinds(4,1,6).size()>=7 and _kinds(4,1,6).has(0),"蜜糖花坡应有成群的普通僵尸")
	verify(_kinds(5,1,8).has(3),"萤石林地应有巨木")
	verify(_kinds(6,1,6).has(2),"霜雪庭院应有重甲护卫")
	verify(_kinds(7,1,5).has(1) and _kinds(7,1,6).has(2),"夕照枫林应有交替突袭")
	verify(_kinds(8,5,10,true).count(3)==2,"星月花园最后一波应有双巨木护卫")
	var seen := {}
	for lvl in range(EXPECTED.size()):
		var last := _kinds(lvl,EXPECTED[lvl]-1,10,true)
		verify(last.front()==Run.Waves.BOSSES[lvl],"第 %d 关末波的首领错误" % (lvl+1))
		if lvl>=3:
			verify(last.has(Run.Waves.FEATURED[lvl]),"终局大波缺少关卡特色僵尸")
		if lvl>=20:
			verify(last.front() in [15,16,17] and last.count(3)==2,"新关最后一波由新首领和双巨木领队")
		for kind in last:
			seen[kind] = true
	verify(seen.size()==18,"三十关应覆盖所有十八种僵尸")

func _check_economy(lvl: int) -> void:
	var r := Run.new(lvl,1212)
	verify(r.phase==Run.Phase.ACTIVE and r.elapsed==0 and r.plants.is_empty(),"进入关卡后可直接种植")
	r.skip_rest()
	verify(r.stage==Run.Stage.GROW and r.bugs.is_empty() and r.batch_id==0 and r.progress()==0.0,"每关必须从发育期开始且不能跳过")
	verify(r.dew==50 and r.drops.is_empty(),"开局应只有 50 点露珠")
	var times := []
	var first_spawn := -1.0
	for i in range(60*30):
		r.tick(STEP)
		if i==25*30-2:
			verify(r.bugs.is_empty() and r.small_wave==0 and r.dew==100 and r.preview_lane()>=0,"发育期可收取露珠，预告首行时尚未出怪")
		if first_spawn<0 and not r.bugs.is_empty():
			first_spawn = r.elapsed
			verify(r.bugs.size()==1 and r.bugs[0].kind==0 and r.batch_id==1 and r.small_wave==1,"发育结束后第一小波应为单只菌帽僵尸")
		while not r.bugs.is_empty():
			r._kill(r.bugs.size()-1)
		if not r.drops.is_empty():
			times.append(roundi(r.elapsed))
			r.collect(r.drops[0].pos)
	verify(is_equal_approx(first_spawn,25.0),"第一只僵尸必须在第 25 秒出现")
	verify(times == [6,16,26,36,46,56] and r.dew==200,"第一分钟应只掉落 6 颗天降露珠")

func _first_defense(lvl: int, manual: bool) -> void:
	var r := Run.new(lvl,7700+lvl)
	var lane := -1
	var attacker := Vector2i(-1,-1)
	var enough_at := 0.0
	var fired_at := 0.0
	for i in range(45*30):
		if i==60:
			verify(r.place(Vector2i(0,2),0),"发育期间可种铃露花")
		r.tick(STEP)
		if i==300:
			verify(r.cooldown[0]==0 and r.bugs.is_empty(),"冷却应在发育期间正常结束")
		if manual:
			while not r.drops.is_empty():
				r.collect(r.drops[0].pos)
		if enough_at==0 and r.dew>=Run.COST[1]:
			enough_at = r.elapsed
		if lane<0 and not r.bugs.is_empty():
			lane = r.bugs[0].lane
			attacker = Vector2i(1,lane)
		if lane>=0 and fired_at == 0 and r.place(attacker,1):
			fired_at = r.elapsed
		if r.kills>0:
			break
	verify(enough_at>0 and enough_at<(19.0 if manual else 27.0),"发育期间应能正常产露和收取")
	verify(fired_at>=25.0-STEP and fired_at<27.0,"看到第一只僵尸后应能及时种下莓果手")
	verify(lane>=0 and r.kills==1 and r.fans[lane]==0 and r.plants.has(attacker),"第 %d 关首敌应能被单个莓果手击退而不消耗风车" % (lvl+1))

func _check_stage(lvl: int) -> void:
	var r := Run.new(lvl, 14327+lvl)
	var prev := 0
	var small := 0
	var big := 0
	var alert := -1.0
	var last_time := 0.0
	for frame in range(30000):
		r.tick(STEP)
		if r.stage == Run.Stage.ALERT and alert < 0:
			alert = r.elapsed
			r.skip_rest()
			verify(r.stage == Run.Stage.ALERT and small == 10,"大波预警顺序错误或可以跳过")
		if prev != r.batch_id:
			prev = r.batch_id
			if r.stage == Run.Stage.SMALL:
				small += 1
				verify(r.small_wave==small and r.orders.size()<=13,"小波编号错误或人数超限")
				var valid := true
				for order in r.orders:
					if order.lane<0 or order.lane>=Run.ROWS or order.kind<0 or order.kind>=Run.ENEMIES.size() or Run.is_boss(order.kind) or order.gap<=0:
						valid = false
				verify(valid,"普通波路线、类型或出怪间隔异常")
				if prev <= 3:
					verify(r.orders.size()==1 and r.orders[0].kind==0,"前三小波应各一名普通敌人")
					if prev != 1:
						var gap := r.elapsed-last_time
						verify(gap >= 13.0-STEP and gap <= 16.0+STEP,"早期间隔错误")
				last_time = r.elapsed
			else:
				verify(r.stage == Run.Stage.MASS and small == 10,"应先有十个小波再进入大波")
				verify(absf(r.elapsed-alert-7.5) < STEP,"大波预警时长错误")
				var lanes := {}
				var bosses := 0
				for order in r.orders:
					lanes[order.lane] = true
					if Run.is_boss(order.kind):
						bosses += 1
				var final_wave: bool = big+1==Run.WAVE_TOTAL[lvl]
				verify(lanes.size()==6 and r.orders.size()<=28, "每次大波都要覆盖六行且不超过人数上限")
				verify(bosses==int(final_wave) and (not final_wave or r.orders.front().kind==r.boss_kind()), "每关只有最终波由一位领主带队")
				alert = -1
				small = 0
				big += 1
		# 模拟秒清，以最快可能的节奏验证每一波都能正确出现。
		while not r.bugs.is_empty():
			r._kill(r.bugs.size()-1)
		if r.phase != Run.Phase.ACTIVE:
			break
	verify(r.phase==Run.Phase.WIN and big==EXPECTED[lvl],"结算大波数错误")
	verify(r.batch_id == 11*big and is_equal_approx(r.progress(),1.0),"进度条未到终点")

func _check_timeout() -> void:
	var r := Run.new(0,363)
	for i in range(1800):
		r.tick(STEP)
		if r.batch_id == 2:
			break
	verify(r.elapsed >= 50.0-STEP and r.elapsed <= 55.0+STEP,"首敌到场后未按超时推进")
	verify(r.bugs.size() == 2 and r.bugs[0].batch != r.bugs[1].batch,"波次衔接时应保留上一波敌人")

func _check_endless() -> void:
	var r := Run.new(19,967)
	r.endless = true
	var events := []
	r.endless_clear.connect(func(count: int): events.append(count))
	var bosses := []
	var prev := 0
	for i in range(30000):
		r.tick(STEP)
		if prev!=r.batch_id:
			prev = r.batch_id
			if r.stage==Run.Stage.MASS:
				bosses.append(r.orders.front().kind)
				verify(r.batch_id==11*bosses.size(),"无尽的每一个大波也需要十个小波")
		while not r.bugs.is_empty():
			r._kill(r.bugs.size()-1)
		if r.stage==Run.Stage.REST:
			verify(r.progress()==1.0 and events.size()==r.cleared,"无尽休整时进度及结算事件一致")
			r.skip_rest()
			verify(r.progress()==0.0,"下一组重置组内进度")
			if r.cleared==8:
				break
	verify(r.phase==Run.Phase.ACTIVE and r.wave==8,"达到原关卡的长度后，无尽模式应继续")
	verify(bosses==[4,13,14,15,16,17,4,13],"无尽每大波轮换一位首领")
	verify(events==[1,2,3,4,5,6,7,8],"通关事件应按顺序且只发一次")
