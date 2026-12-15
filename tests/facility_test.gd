extends SceneTree
## godot --headless --script res://tests/facility_test.gd
const Run := preload("res://modes.gd")
const ALL := [1,1,1,1,1,1]
const CELL := Vector2i(2,2)
var checks := 0
var failures := 0

func verify(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_defaults()
	_opening()
	_collect()
	_attributes()
	_combat()
	_specials()
	print("Facility tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _evolved() -> Run:
	var ranks := []
	var gear := []
	var forms := []
	for k in range(Run.NAMES.size()):
		ranks.append(Run.Plants.MAX_LEVEL)
		gear.append(k%4)
		forms.append(true)
	return Run.new(0,736,ranks,gear,forms)

func _defaults() -> void:
	var baseline := _evolved()
	for values in [[],[0],[2,2,2,2,2,2],[0,2,0,2,2,0,1],[-1,3,"1",null,false,true]]:
		var r := _evolved()
		r.apply_facilities(values)
		verify(r.dew==Run.START_DEW and r.special_interval==Run.Plants.SKILL_CD,"未购、关闭和缺失的设施不生效")
		verify(r.health==baseline.health and r.power==baseline.power and r.interval==baseline.interval,"无效值不改变植物属性")
		r._drop(Vector2.ZERO,Vector2.ZERO)
		r._tick_drops(3.0)
		verify(r.drops.size()==1 and r.dew==Run.START_DEW,"无效值不提前自动采露")

func _opening() -> void:
	for mode in ["","lab","rush","custom","random"]:
		var r := Run.new(0,736)
		r.configure(mode,[0,1],0,[[0,1]])
		var start := r.dew
		r.apply_facilities([1])
		r.apply_facilities([1])
		verify(r.dew==start+25 and r.stats[0].dew==0,"按玩法开局露珠额外加一次水壶，不计入产露 "+mode)
		verify(r.plants.is_empty() and r.elapsed==0.0 and r.bugs.is_empty(),"设施不自动布阵或跳过发育 "+mode)

func _collect() -> void:
	for enabled in [0,1,2]:
		var r := Run.new(0,736)
		r.configure("",[0,1],1)
		r.apply_facilities([0,enabled])
		r.next_drop = 0.0
		r._tick_drops(0.0)
		r._add_plant(CELL,0)
		r._tick_plants(5.0)
		# 天降和植物产露从各自生成帧开始计时，测试中让它们同龄。
		r.next_drop = 30
		var seconds := 3 if enabled==1 else 8
		for i in range(seconds*60-1):
			r._tick_drops(1.0/60)
		verify(r.drops.size()==2 and r.dew==Run.START_DEW,"到时前一帧不提前收取")
		r._tick_drops(1.0/60)
		verify(r.drops.is_empty() and r.dew==Run.START_DEW+40+r.power[0],"雨天与植株产露都按设定秒数收取")
		verify(r.stats[0].dew==r.power[0],"风铃不重复计入产露")
		r._drop(Vector2.ZERO,Vector2.ZERO)
		verify(r.collect(Vector2.ZERO) and r.drops.is_empty(),"保留手动采露")

func _attributes() -> void:
	var baseline := _evolved()
	var r := _evolved()
	r.apply_facilities(ALL)
	r.apply_facilities(ALL)
	for k in range(Run.NAMES.size()):
		verify(r.health[k]==roundi(baseline.health[k]*1.15),"进化与装备后只应用一次生命花冠 %d" % k)
		verify(r.power[k]==roundi(baseline.power[k]*1.10),"进化与装备后只应用一次勇气勋章 %d" % k)
		verify(is_equal_approx(r.interval[k],snappedf(baseline.interval[k]*0.9,0.01)),"进化与装备后只应用一次花盆 %d" % k)
	verify(r.dew==75 and r.special_interval==32.0,"开局露珠与技能冷却不重复叠加")
	var fresh := _evolved()
	verify(fresh.health==baseline.health and fresh.power==baseline.power and fresh.interval==baseline.interval,"设施增益不会污染下一局")
	for index in [2,3,4]:
		var flags := [0,0,0,0,0,0]
		flags[index] = 1
		r = _evolved()
		r.apply_facilities(flags)
		verify((r.interval!=baseline.interval)==(index==2) and (r.health!=baseline.health)==(index==3) and (r.power!=baseline.power)==(index==4),"独立设施只影响对应属性 %d" % index)

func _combat() -> void:
	var r := _evolved()
	r.apply_facilities(ALL)
	r.dew = 2000
	verify(r.place(CELL,1) and r.plants[CELL].hp==r.health[1] and r.cooldown[1]==r.interval[1],"实际种植使用花冠生命和花盆冷却")
	var target := r._add_enemy(3,2,740)
	r._tick_plants(0.2)
	verify(r.plants[CELL].timer==Run.ATTACK_TIME[1],"花盆不加快射击")
	for i in range(60):
		r._tick_shots(1.0/60)
	verify(target.max_hp-target.hp==r.power[1] and r.stats[1].damage==r.power[1],"勋章提升实际射击伤害")
	r.place(CELL,3)
	var fused: Dictionary = r.plants[CELL]
	verify(r.plant_limit(fused)==r.health[1]+r.health[3] and fused.hp==r.plant_limit(fused),"融合生命叠加花冠后的双方上限")
	fused.hp -= 300
	r.place(CELL+Vector2i.RIGHT,9)
	r.place(CELL+Vector2i.LEFT,0)
	r._tick_plants(5.0)
	verify(r.stats[9].heal==r.power[9] and fused.hp==r.plant_limit(fused)-300+r.power[9],"勋章提升治疗")
	verify(r.drops.size()==1 and r.drops[0].amount==r.power[0] and r.stats[0].dew==r.power[0],"勋章提升实际产露")

func _specials() -> void:
	for enabled in [1,2]:
		var r := _evolved()
		r.apply_facilities([0,0,1,1,1,enabled])
		var duration := 32.0 if enabled==1 else 40.0
		r.dew = 1000
		var target := r._add_enemy(3,2,740)
		verify(r.cast(1) and target.max_hp-target.hp==650,"勋章不提升固定大招伤害")
		verify(r.cast(0) and r.stats[0].dew==350 and r.dew==1000-2*Run.Plants.SKILL_COST+350,"大招费用和产露量固定")
		verify(r.special_interval==duration and r.special_cd[0]==duration and r.special_cd[1]==duration,"大招冷却显示与结算相同")
		r._effects_tick(duration-0.5)
		verify(not r.cast(0),"冷却未完成不能再次施放")
		r._effects_tick(0.5)
		verify(r.cast(0),"冷却结束允许施放")
		r.set_assists(true,true,true,true)
		r.dew = 0
		verify(r.place(CELL,1) and r.cooldown[1]==0 and r.cast(1) and r.special_cd[1]==0 and r.dew==0,"免费和即时冷却可覆盖设施后的限制")
		r.set_assists(false,false,false,false)
		r.dew = 500
		verify(r.cast(0) and r.special_cd[0]==duration and r.place(CELL,3) and r.cooldown[3]==r.interval[3],"辅助关闭后恢复设施冷却")
