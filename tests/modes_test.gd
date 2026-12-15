extends SceneTree
const Run := preload("res://modes.gd")
var total := 0
var errors := 0

func verify(value: bool, text: String) -> void:
	total += 1
	if not value:
		errors += 1
		push_error(text)

func _initialize() -> void:
	var sample := Run.new(0,513)
	sample.configure("",[0,1,2],0)
	verify(sample.total_waves==3 and sample.dew==50 and sample.weather==0,"普通关卡保持开局")
	for i in range(249):
		sample.tick(0.1)
	verify(sample.bugs.is_empty(),"开局发育")
	sample.tick(0.1)
	verify(sample.bugs.size()==1,"首只进场")
	var hands := {}
	for i in range(80):
		var hand := Run.random_hand()
		hands[str(hand)] = true
		verify(hand.size()==6 and hand[0] in [0,7,15,23] and hand[1] in [1,3,12,14,20],"随机卡组保留生产和火力")
		for k in hand:
			verify(hand.count(k)==1 and k>=0 and k<30,"随机卡唯一")
	verify(hands.size()>5,"随机变换")
	_new_challenges()
	_lab()
	_rounds("rush",Run.RUSH)
	_rounds("custom",[[1,2,1],[4,3],[13],[14],[7,6,9,5],[0],[12,10,11],[2,3],[8],[1]])
	_rounds("custom",[[0]])
	print("Mode tests: %d/%d passed" % [total-errors,total])
	quit(0 if errors==0 else 1)

func _new_challenges() -> void:
	for id in ["draft","fusion","tide","limit"]:
		var groups: Array = Run.TRIALS[id]
		verify(groups.size()==5 and Run.is_boss(groups[4][0]),"远征五波以首领收尾")
		_rounds(id,groups)
	for j in range(50):
		var picked := []
		for round_id in range(6):
			var offer := Run.draft_offer(picked)
			verify(offer.size()==3 and offer.all(func(k):return k not in picked and offer.count(k)==1),"三选一无重复")
			picked.append(offer[j%3])
		verify(picked[0] in Run.HARVESTERS and picked[1] in Run.SHOOTERS,"起手生产和输出")
		var pairs := Run.fusion_hand()
		verify(pairs.size()==8 and pairs.all(func(k):return pairs.count(k)==1),"四对融合卡不重复")
		for i in 4:
			verify(pairs.slice(2*i,2*i+2) in Run.RECIPES,"按顺序可融合")
	var ranks := []
	ranks.resize(30)
	ranks.fill(1)
	var r := Run.new(0,0,ranks)
	r.configure("fusion",Run.fusion_hand(),0)
	r.set_assists(false,true,false,false)
	r.dew = 5000
	for j in 4:
		var before := r.dew
		var a: int = r.hand[j*2]
		var b: int = r.hand[j*2+1]
		var cell := Vector2i(1,j)
		verify(r.place(cell,b) and r.place(cell,a) and r.dew==before+100-Run.COST[a]-Run.COST[b],"新配方返还 100")
		verify(r.challenge_reward().coins==(360 if j>=2 else 240),"三种不同配方才有奖金")
		before = r.dew
		verify(r.place(cell,Run.SHOVEL) and r.place(cell,a) and r.place(cell,b) and r.dew==before+25-Run.COST[a]-Run.COST[b],"同一配方只返还一次")
	var tide := Run.new(0)
	tide.configure("tide",[1,3],1)
	tide.set_assists(true,true,false,false)
	var covered := []
	for w in 5:
		tide.wave = w
		for col in Run.COLS:
			var cell := Vector2i(col,0)
			var open := not tide.flooded(col)
			if not open: covered.append(col)
			verify(tide.legal(cell,1)==open,"潮水只阻止新种植")
		verify(covered.size()==(w+1)*2,"每波两列")
	verify(covered.all(func(c):return covered.count(c)==1),"潮水遍历十列")
	tide.wave = 0
	verify(tide.place(Vector2i(2,1),1),"涨潮前可种")
	tide.wave = 1
	verify(tide.flooded(2) and tide.place(Vector2i(2,1),3) and tide.place(Vector2i(2,1),Run.SHOVEL),"水中能融合和铲除")
	var limit := Run.new(0)
	limit.configure("limit",[1,3],0)
	limit.set_assists(true,true,false,false)
	for n in 12:
		verify(limit.place(Vector2i(n/6,n%6),1),"占用一个格子")
	verify(not limit.place(Vector2i(3,0),1) and limit.place(Vector2i(0,0),3),"满额后可以融合，不能新增")
	verify(limit.place(Vector2i(0,0),Run.SHOVEL) and limit.place(Vector2i(3,0),1),"铲除释放名额")

func _lab() -> void:
	var lab := Run.new(0,513)
	lab.configure("lab",[1,2],1)
	for i in range(1800): lab.tick(0.1)
	verify(lab.phase==Run.Phase.ACTIVE and lab.bugs.is_empty() and not lab.instant_win(),"试验场没有自动来袭和胜利")
	verify(lab.spawn_test(18,1,1)==0 and lab.spawn_test(0,6,3)==0,"无效操作")
	verify(lab.spawn_test(0,-1,6)==6,"按行均分")
	var rows := []
	for b in lab.bugs: rows.append(b.lane)
	rows.sort()
	verify(rows==[0,1,2,3,4,5],"每行一只")
	verify(lab.spawn_test(4,1,6)==1 and lab.spawn_test(14,0,1)==0,"每次一个首领")
	verify(lab.spawn_test(0,0,80)==53 and lab.spawn_test(0,0,1)==0,"在场上限")
	lab.sweep()
	verify(lab.spawn_test(13,4,1)==1,"重置试验")
	lab.sweep()
	for i in range(3):
		lab.spawn_test(9,1,3)
		for f in range(450): lab.tick(0.1)
		verify(lab.phase==Run.Phase.ACTIVE and lab.bugs.is_empty(),"风车反复保护")
	verify(lab.cleared==0,"试验不计奖励")

func _rounds(mode: String, groups: Array) -> void:
	var r := Run.new(0,9)
	r.configure(mode,[0,1],2,groups)
	verify(r.total_waves==groups.size(),"波次数")
	for i in range(groups.size()):
		if i>0 and i%2==1: r.skip_rest()
		for t in range(260):
			if r.stage==Run.Stage.ALERT: break
			r.tick(0.1)
		verify(r.wave==i and r.stage==Run.Stage.ALERT and r.bugs.is_empty(),"预警")
		var ids := []
		for order in r.upcoming: ids.append(order.kind)
		verify(ids==groups[i],"自定义波表")
		for t in range(500):
			if r.sent==groups[i].size() and r.stage==Run.Stage.MASS: break
			r.tick(0.1)
		# 巫王在第一批出完前可能已召唤两只援军。
		var size_ok: bool = r.bugs.size()>=groups[i].size() if groups[i].has(Run.WIZARD) else r.bugs.size()==groups[i].size()
		verify(r.stage==Run.Stage.MASS and r.sent==groups[i].size() and size_ok,"完整放入")
		r.sweep()
		r.tick(0.05)
		verify(r.cleared==i+1 and is_equal_approx(r.progress(),float(i+1)/groups.size()),"进度正确")
	verify(r.phase==Run.Phase.WIN and r.progress()==1.0,"挑战结束")
