extends SceneTree
## godot --headless --script res://tests/assist_test.gd
## 只创建内存中的战局，不加载或写入玩家档案。
const Run := preload("res://match.gd")
const CELL := Vector2i(2,1)
const OTHER := Vector2i(2,2)
var checks := 0
var failures := 0

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	_free()
	_cooldowns()
	_protection()
	_lethal()
	_sweep()
	_windmills()
	_victory()
	print("Assist tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _run() -> Run:
	# 第 0 至 3 号已进化，4、5 号未进化。第 6 号不在出战卡组中。
	return Run.new(0,712,[5,5,5,5,1,1,1],[],[true,true,true,true],[0,1,2,3,4,5])

func _free() -> void:
	var r := _run()
	verify(not (r.free_dew or r.fast_cooldown or r.safe_plants or r.one_hit),"默认不开启任何辅助")
	r.dew = 0
	verify(not r.place(CELL,1) and not r.cast(2),"余额不足时遵守原来的种植和施放规则")
	r.set_assists(true,false,false,false)
	verify(r.legal(CELL,1) and r.place(CELL,1) and r.dew==0,"零露珠可种植")
	verify(r.cast(2) and r.dew==0 and r.plants[CELL].ward>0,"零露珠可施放已进化植物的技能")
	verify(not r.place(OTHER,1) and not r.cast(2),"免费模式不跳过冷却")
	verify(not r.place(CELL,5) and not r.place(OTHER,6) and not r.cast(5),"免费模式不跳过格子、卡组或进化限制")
	verify(not r.cast(1),"无目标仍不能施放攻击型进化技")
	verify(r.cast(0) and r.dew==350,"产露技能正常结算收益")
	r._drop(Vector2.ZERO,Vector2.ZERO,31)
	verify(r.collect(Vector2.ZERO) and r.dew==381,"免费期间仍正常收取露珠")
	r.free_dew = false
	verify(r.dew==381 and r.place(OTHER,3) and r.dew==381-Run.COST[3],"关闭后保留自然余额并恢复扣费")
	var fresh := _run()
	verify(not fresh.free_dew and fresh.dew==Run.START_DEW,"各局相互独立")

func _cooldowns() -> void:
	var r := _run()
	r.dew = 1500
	r.place(CELL,1)
	r.cast(2)
	verify(r.cooldown[1]>0 and r.special_cd[2]>0,"正常种植和施放产生独立冷却")
	r.fast_cooldown = true
	verify(r.cooldown[1]==0 and r.special_cd[2]==0,"直接开启时立即解除两种冷却")
	var before := r.dew
	verify(r.place(OTHER,1) and r.cast(2) and r.cast(2),"开启后可立即再次种植和施放")
	verify(r.dew==before-Run.COST[1]-2*Run.Plants.SKILL_COST,"无冷却不等于免除费用")
	verify(r.cooldown[1]==0 and r.special_cd[2]==0,"无冷却期间不产生新冷却")
	r._add_enemy(0,CELL.y,1030)
	r._tick_plants(0.2)
	r._tick_plants(1.2)
	verify(r.shots.size()==1,"无冷却不提高射速")
	r._tick_plants(0.11)
	verify(r.shots.size()==2,"正常射击周期保持不变")
	r.fast_cooldown = false
	verify(r.place(Vector2i(2,3),1) and r.cast(2) and r.cooldown[1]>0 and r.special_cd[2]>0,"关闭后重新按规则开始冷却")

func _protection() -> void:
	var r := _run()
	r.dew = 1000
	r.place(CELL,2)
	var target: Dictionary = r.plants[CELL]
	target.hp -= 20
	target.ward = 8.0
	var before: float = target.hp
	var queen := r._add_enemy(Run.QUEEN,CELL.y,1200)
	r._boss_skill(queen)
	verify(target.iced>0,"女王未被限制时能冰封")
	r.safe_plants = true
	verify(target.iced==0 and target.hp==before,"开启时解冻已有植物，不擅自回血")
	r._boss_skill(queen)
	verify(target.iced==0,"保护期间不能重新冰封")
	var attacker := r._add_enemy(0,CELL.y,Run.center(CELL).x+40)
	r._tick_bugs(0.1)
	verify(target.ward==8 and target.hp==before and attacker.hp<attacker.max_hp,"啃咬不消耗生命与护盾，反弹伤害仍生效")
	r._boss_skill(r._add_enemy(Run.BOSS,CELL.y,1360))
	verify(target.ward==8 and target.hp==before,"保护可抵挡首领主动攻击")
	r.place(OTHER,Run.PEPPER)
	r._tick_plants(0.8)
	verify(not r.plants.has(OTHER),"保护不阻止焰心椒引爆消耗")
	r.safe_plants = false
	r._hurt_plant(CELL,25)
	verify(target.ward==0 and target.hp==before-17,"取消保护后正常受伤")
	r._boss_skill(queen)
	verify(target.iced>0,"取消保护后冰封恢复")
	r.set_assists(false,false,true,false)
	verify(target.iced==0 and r.place(CELL,Run.SHOVEL),"批量开启同样立即解冻且可铲除")

func _lethal() -> void:
	var r := _run()
	r.set_assists(true,true,false,true)
	for kind in [0,Run.GUARD,Run.BOSS,Run.QUEEN,Run.WIZARD]:
		var b := r._add_enemy(kind,2,1020)
		r._damage(0,0.0)
		verify(r.bugs.size()==1 and b.hp==b.max_hp,"零伤害不触发秒杀 %d" % kind)
		r._damage(0,0.01)
		verify(r.bugs.is_empty() and r.boss.is_empty() and b.hp==0,"微量正伤害击败目标 %d" % kind)
	var guard := r._add_enemy(Run.GUARD,1,600)
	verify(r.cast(3) and guard.frozen>0 and r.bugs.size()==1,"纯控制不触发秒杀")
	r.place(CELL,1)
	r._tick_plants(0.2)
	for i in range(30):
		r._tick_shots(0.02)
	verify(r.bugs.is_empty(),"普通投射物一击破盾并击败")
	var b := r._add_enemy(Run.BOSS,0,980)
	r._afflict(b,true,1,2)
	r._afflict(b,false,1,2)
	r._effects_tick(1.0)
	verify(r.bugs.is_empty(),"双重持续伤害也只结算一次死亡")
	r._add_enemy(Run.QUEEN,0,980)
	verify(r.cast(1) and r.bugs.is_empty(),"正伤害进化技能击败首领")
	r.one_hit = false
	b = r._add_enemy(Run.GUARD,0,980)
	r._damage(0,1)
	verify(b.hp==b.max_hp and r.bugs.size()==1,"关闭后恢复护盾吸收")

func _sweep() -> void:
	var r := _run()
	verify(r.sweep()==0 and r.stage==Run.Stage.GROW,"空地清场不能跳过发育期")
	r.upcoming.append({"kind":Run.SPLITTER,"lane":1,"gap":0.5})
	r.upcoming.append({"kind":0,"lane":2,"gap":0.5})
	r._launch(false)
	r._add_enemy(Run.QUEEN,3,1100)
	var thief := r._add_enemy(Run.THIEF,4,1130)
	r._use_skill(thief,0.01)
	verify(r.sweep()==3 and r.kills==3 and r.bugs.is_empty(),"清除分裂体和首领，不生成子体")
	verify(r.boss.is_empty() and r.dew==Run.START_DEW,"清场后撤掉首领血条并归还偷走的露珠")
	verify(r.batch_id==1 and r.sent==1 and r.orders.size()==2 and r.next_spawn==0.5,"清场不跳波、不修改出怪队列")
	r.tick(0.51)
	verify(r.bugs.size()==1 and r.bugs[0].lane==2 and r.batch_id==1,"队列中的后续敌人照常出现")
	r.endless = true
	verify(r.sweep()==1 and r.cleared==0,"无尽清场不会提前发放大波奖励")

func _windmills() -> void:
	var r := _run()
	r.fans = [-1.0,520.0,0.0,-1.0,-1.0,1010.0]
	r.reset_fans()
	verify(r.fans.size()==6 and r.fans.count(0.0)==6 and r.rating()==3,"同时恢复使用过和正在出动的六行风车")
	r._add_enemy(0,5,153)
	r._tick_bugs(0.02)
	verify(r.fans[5]>0 and r.kills==1 and r.rating()==2,"恢复后仍可再次出动")

func _victory() -> void:
	var r := _run()
	var events := []
	r.sound.connect(func(id: String): events.append(id))
	r.fans[1] = -1.0
	r._add_enemy(Run.SPLITTER,1,800)
	r._add_enemy(Run.BOSS,3,1100)
	verify(r.instant_win() and r.phase==Run.Phase.WIN and r.progress()==1.0,"普通冒险可直接完成当前关")
	verify(r.rating()==2 and r.cleared==Run.WAVE_TOTAL[0],"保留实际风车评级与关卡进度")
	verify(r.bugs.is_empty() and r.boss.is_empty() and r.preview_lane()==-1,"胜利后不遗留敌人或首领")
	r.tick(5.0)
	r.reset_fans()
	verify(not r.instant_win() and r.sweep()==0 and events.count("win")==1 and r.rating()==2,"已结算关卡不能重复获胜或改写星级")
	r = Run.new(19,712)
	r.endless = true
	r._add_enemy(Run.WIZARD,0,1350)
	verify(not r.instant_win() and r.phase==Run.Phase.ACTIVE and r.bugs.size()==1 and r.cleared==0,"拒绝无尽直接胜利且不改动战场")
	r.endless = false
	r.phase = Run.Phase.LOSS
	verify(not r.instant_win() and r.phase==Run.Phase.LOSS,"失败后不可改写结算")
