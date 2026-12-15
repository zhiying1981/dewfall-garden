extends SceneTree
## godot --headless --script res://tests/contribution_test.gd
const Run := preload("res://match.gd")
const CELL := Vector2i(2,2)
var checks := 0
var failures := 0

func verify(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_recipes()
	_fusion_attacks()
	_fusion_accounting()
	_attacks()
	_skills()
	_support()
	_weather()
	_waves()
	print("Contribution tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _run(evolved: bool = false, deck: Array = []) -> Run:
	var ranks := []
	var forms := []
	for k in range(Run.NAMES.size()):
		ranks.append(5 if evolved else 1)
		forms.append(evolved)
	var r := Run.new(0,723,ranks,[],forms,deck)
	r.dew = 5000
	return r

func _flight(r: Run) -> void:
	for i in range(300):
		if r.shots.is_empty():
			break
		r._tick_shots(1.0/60)

func _recipes() -> void:
	verify(Run.RECIPES==[[1,3],[0,2],[5,6],[8,16],[1,6],[3,14],[7,9],[11,17],[20,8],[21,16],[24,12],[29,18]] and Run.FUSION_NAMES.size()==12 and Run.FUSION_TRAITS.size()==12,"配方和图鉴一致")
	for index in range(Run.RECIPES.size()):
		for reverse in [0,1]:
			var first: int = Run.RECIPES[index][reverse]
			var second: int = Run.RECIPES[index][1-reverse]
			var r := _run()
			verify(r.fusion_for(CELL,first)==-1 and r.place(CELL,first),"先种底座")
			var p: Dictionary = r.plants[CELL]
			verify(not p.has("fusion") and r.fusion_for(CELL,first)==-1,"普通植物无融合标记，不可同种融合")
			p.hp *= 0.375
			p.ward = 12.5
			p.iced = 1.8
			r.dew = Run.COST[second]-1
			verify(r.fusion_for(CELL,second)==index and not r.place(CELL,second),"预览配方不跳过费用")
			r.dew += 1
			r.cooldown[second] = 0.25
			verify(not r.place(CELL,second) and r.dew==Run.COST[second],"冷却期间不能融合且不扣费")
			r.cooldown[second] = 0.0
			verify(r.place(CELL,second) and r.dew==0 and r.cooldown[second]==r.interval[second],"按第二株扣费并冷却")
			p = r.plants[CELL]
			verify(p.get("fusion",-1)==index and p.kind==Run.RECIPES[index][0],"正反顺序都生成同款融合植物")
			verify(r.plant_limit(p)==r.health[first]+r.health[second] and is_equal_approx(p.hp,0.375*r.plant_limit(p)),"生命上限叠加并保留比例")
			verify(p.ward==12.5 and p.iced==1.8,"保留护盾和冰封")
			r.set_assists(true,true,false,false)
			verify(not r.place(CELL,first) and not r.place(CELL,second),"已融合不能继续叠加")
			verify(r.place(CELL,Run.SHOVEL) and r.place(CELL,first) and r.place(CELL,second) and r.dew==25 and r.cooldown[second]==0,"铲除后可再次免费融合")
	var restricted := _run(false,[1,2])
	restricted.set_assists(true,true,false,false)
	restricted.place(CELL,1)
	verify(not restricted.place(CELL,2) and not restricted.place(CELL,3),"非配方和未出战植物不可融合")
	verify(restricted.fusion_for(CELL,Run.SHOVEL)==-1 and restricted.fusion_for(CELL,-1)==-1,"工具和空选项不可融合")

func _fused(recipe: int) -> Run:
	var r := _run()
	for k in Run.RECIPES[recipe]:
		r.place(CELL,k)
	return r

func _fusion_attacks() -> void:
	var r := _fused(0)
	var b := r._add_enemy(3,CELL.y,730)
	for i in range(3):
		r._tick_plants(1.4)
		_flight(r)
	verify(b.frozen>0 and b.slow>0 and r.stats[1].damage==3*(r.power[1]+r.power[3]) and r.stats[3].damage==0,"冰莓射手三击冻结，归入莓果手")
	verify(r.fusion_stats[0]==r.stats[1],"冰莓射手单独记录伤害")
	r = _fused(1)
	r._tick_plants(5.0)
	r._add_enemy(0,CELL.y,Run.center(CELL).x+45)
	r._tick_bugs(0.1)
	verify(r.drops[0].amount==roundi(1.5*r.power[0]) and r.stats[0].dew==r.drops[0].amount,"晶露堡垒强化产露")
	verify(r.stats[0].damage==r.power[2]*1.25 and r.stats[2].damage==0,"晶露堡垒强化反伤归入铃露花")
	verify(r.fusion_stats[1]==r.stats[0],"晶露堡垒单独记录产露与反伤")
	r = _fused(2)
	for lane in [1,2,3]:
		for x in [750,930]:
			r._add_enemy(3,lane,x)
	r._tick_plants(0.2)
	verify(r.shots.size()==6,"繁星连荚三行双发")
	_flight(r)
	verify(r.stats[5].damage==12*(r.power[5]+roundi(r.power[6]/3.0)) and r.stats[6].damage==0,"每颗花瓣穿透两个目标")
	verify(r.fusion_stats[2]==r.stats[5],"繁星连荚单独记录两轮穿透伤害")
	r = _fused(3)
	for i in range(5):
		r._add_enemy(3,CELL.y,700+i*74)
	r._tick_plants(0.2)
	_flight(r)
	verify(r.stats[8].damage==4*(r.power[8]+r.power[16]) and r.stats[16].damage==0,"霜雷藤四目标")
	verify(r.fusion_stats[3]==r.stats[8],"霜雷藤单独记录所有跳电目标伤害")
	for i in range(5):
		verify((r.bugs[i].slow>0)==(i<4),"只有实际命中者减速")

func _fusion_accounting() -> void:
	var r := _run(true)
	verify(r.fusion_stats.size()==12 and r.fusion_stats.all(func(s): return s=={"damage":0.0,"heal":0.0,"dew":0}),"每局独立初始化十二份融合统计")
	r.place(CELL,1)
	var target := r._add_enemy(Run.GUARD,CELL.y,870)
	r._tick_plants(0.2)
	r.place(CELL,3)
	_flight(r)
	verify(r.stats[1].damage==r.power[1] and r.fusion_stats[0].damage==0,"融合前发射的普通攻击不计入融合统计")
	target.guard = 12.5
	target.hp = 7.0
	r._tick_plants(0.2)
	r.place(CELL,Run.SHOVEL)
	_flight(r)
	verify(r.fusion_stats[0].damage==19.5 and r.stats[1].damage==19.5+r.power[1],"铲除后命中的融合攻击仍按含护盾的有效伤害入账")
	r._add_enemy(3,CELL.y,770)
	r.cast(1)
	verify(r.stats[1].damage==19.5+r.power[1]+650 and r.fusion_stats[0].damage==19.5,"主类型进化技不计入融合伤害")
	r.place(CELL,0)
	r._tick_plants(5.0)
	r.place(CELL,2)
	r._take_drop(0)
	r.cast(0)
	verify(r.stats[0].dew==350+r.power[0] and r.fusion_stats[1].dew==0,"融合前产露和进化技奖励不计入配方")
	r._tick_plants(5.0)
	verify(r.fusion_stats[1].dew==r.drops[0].amount and r.fusion_stats[0].dew==0,"只有晶露堡垒增加配方产露量")
	verify(r.fusion_stats[2].damage==0 and r.fusion_stats[3].damage==0,"配方之间不共享字典")

func _attacks() -> void:
	for k in [1,2,3,4,5,6,8,10,11,12,14,16,17,18,19]:
		var r := _run()
		r.place(CELL,k)
		var b := r._add_enemy(3,CELL.y,Run.center(CELL).x+45 if k in [2,4] else 720.0)
		b.hp = 5000.0
		r._tick_plants(1.0)
		if k==2:
			r._tick_bugs(0.1)
		_flight(r)
		for i in range(5):
			r._effects_tick(1.0)
		verify(r.stats[k].damage>0 and is_equal_approx(r.stats[k].damage,5000.0-b.hp),"普攻、反伤及持续伤害 %d" % k)
	var r := _run()
	var shield := r._add_enemy(Run.GUARD,CELL.y,650)
	shield.guard = 12.5
	shield.hp = 2.5
	r._damage(0,10,1)
	r._damage(0,500,3)
	verify(r.stats[1].damage==10 and r.stats[3].damage==5,"破盾计入有效伤害，扣除溢出伤害")
	r.one_hit = true
	shield = r._add_enemy(Run.GUARD,CELL.y,710)
	var cap: float = shield.guard + shield.hp
	r._damage(0,1,6)
	verify(r.stats[6].damage==cap,"秒杀只记录剩余生命与护盾")
	r = _run()
	r._add_enemy(3,0,150)
	r._tick_bugs(0.01)
	r._add_enemy(0,1,850)
	r.sweep()
	verify(r.kills==2 and r.stats.all(func(s): return s.damage==0),"风车和清场不伪造植物伤害")

func _skills() -> void:
	for k in range(Run.NAMES.size()):
		var r := _run(true)
		var b := r._add_enemy(3,CELL.y,930)
		b.hp = 5000.0
		verify(r.cast(k),"进化技能可发动 %d" % k)
		for i in range(8):
			r._effects_tick(1.0)
		verify(is_equal_approx(r.stats[k].damage,5000.0-b.hp),"技能与持续伤害 %d" % k)
		if k in [0,7,15,23]:
			verify(r.stats[k].dew=={0:350,7:250,15:180,23:220}[k],"技能产露按实际产量计算")
		if k in [12,17]:
			verify(r.stats[k].damage==(440 if k==12 else 425),"毒伤和灼烧逐秒记录")

func _support() -> void:
	var r := _run(true)
	r.place(CELL,0)
	r.place(CELL,2)
	r.place(CELL+Vector2i.RIGHT,9)
	var p: Dictionary = r.plants[CELL]
	p.hp -= 7.5
	r._tick_plants(0.2)
	verify(r.stats[9].heal==7.5 and p.hp==r.plant_limit(p),"暖绒棉按融合生命上限结算实际治疗")
	p.hp -= 600
	r.cast(2)
	verify(r.stats[2].heal==0,"护盾不等同于治疗")
	r.cast(7)
	r.cast(13)
	r.cast(9)
	verify(r.stats[7].heal==160 and r.stats[13].heal==400 and r.stats[9].heal==47.5 and p.hp==r.plant_limit(p),"三种治疗技能不重复计入溢出")
	verify(r.fusion_stats[1].heal==0,"接受治疗的融合植物不获得治疗贡献")
	r = _run()
	r.place(CELL,13)
	r.plants[CELL].hp -= 10
	r._tick_plants(0.2)
	verify(r.stats[13].heal==10,"自愈扣除溢出")
	for k in [0,7,15]:
		r = _run()
		r.place(CELL,k)
		r.weather = 1
		r._tick_plants(8.0)
		r._take_drop(0)
		r.place(CELL,Run.SHOVEL)
		r._add_enemy(Run.THIEF,2,610)
		r._tick_bugs(0.01)
		r.sweep()
		verify(r.stats[k].dew==r.power[k],"生产仅统计一次，铲除与盗贼返还不计入产露 %d" % k)

func _weather() -> void:
	var normal := 0.0
	for w in range(3):
		var r := _run()
		verify(r.weather==0,"默认晴天")
		r.weather = w
		r._tick_drops(Run.FIRST_DROP)
		verify(r.drops[0].amount==(40 if w==1 else 25),"仅雨天增加天降露珠")
		r._take_drop(0)
		verify(r.stats.all(func(s): return s.dew==0),"天降不计入产露")
		var b := r._add_enemy(0,5,1010)
		r._tick_bugs(0.1)
		if w==0:
			normal = 1010-b.x
		verify(is_equal_approx(1010-b.x,normal*(0.8 if w==2 else 1.0)),"同种子雪天步速八折")

func _waves() -> void:
	var r := _run()
	var pace: float = r._add_enemy(0,1,1100).pace
	for index in range(5):
		var trial := _run()
		trial.stage = Run.Stage.SMALL
		trial.small_wave = index
		var factor: float = [1.0,0.63,0.82,0.82,1.0][index]
		verify(is_equal_approx(trial._add_enemy(0,1,1100).pace,pace*factor),"只减速第一至第三小波，试验场第零波保持原速 %d" % index)
	r = _run()
	verify(r.total_waves==Run.WAVE_TOTAL[r.level],"普通冒险默认大波数")
	r.total_waves = 2
	r.stage = Run.Stage.MASS
	r.tick(0.01)
	verify(r.cleared==1 and r.progress()==0.5,"进度采用自定义大波数")
	r.stage = Run.Stage.MASS
	r.wave = 1
	r.tick(0.01)
	verify(r.phase==Run.Phase.WIN and r.progress()==1.0,"自定义末波正常结算")
	r = _run()
	r.total_waves = 7
	verify(r.instant_win() and r.cleared==7 and r.progress()==1.0,"直接通关按自定义大波数计算")
