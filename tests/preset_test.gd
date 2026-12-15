extends SceneTree
## godot --headless --script res://tests/preset_test.gd
## 除内存往返外，只在独立临时目录验证存档和修改器回滚。
const Profile := preload("res://profile.gd")
const Store := preload("res://trainer_store.gd")
const Selection := preload("res://adventure.gd")
var checks := 0
var failures := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	_presets()
	_draws()
	_skins()
	_waves()
	_compatibility()
	_interactions()
	print("Preset tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)

func _encode(p: Profile) -> String:
	var cfg := ConfigFile.new()
	p.write(cfg,false)
	return cfg.encode_to_text()

func _roundtrip(p: Profile) -> Profile:
	var data := ConfigFile.new()
	verify(data.parse(_encode(p))==OK and data.get_value("garden","version",0)==4,"存档保持版本 4")
	var result := Profile.new()
	result.read(data)
	verify(_encode(result)==_encode(p),"保存后可完整还原全部字段")
	return result

func _presets() -> void:
	var p := Profile.new()
	var ids := [3,0,2]
	verify(p.presets==[[],[],[]] and p.load_preset(0).is_empty(),"初始阵容槽为空")
	verify(p.save_preset(0,ids) and p.save_preset(1,[1]),"分别保存阵容")
	ids.clear()
	var loaded := p.load_preset(0)
	loaded.reverse()
	verify(p.presets==[[3,0,2],[1],[]] and p.deck==[0,1,2,3,4,5],"保存、取出和出战卡组互相独立")
	var original := _encode(p)
	for invalid in [[],[0,0],[7],[5,1,6],[20],[30],[-1],[1.0],["0"],[false],[null]]:
		verify(not p.save_preset(1,invalid) and _encode(p)==original,"拒绝无效或未解锁阵容 %s" % str(invalid))
	for slot in [-1,3]:
		verify(not p.save_preset(slot,[1]) and p.load_preset(slot).is_empty(),"阵容槽下标检查")
	p.ranks.fill(1)
	verify(p.save_preset(2,[8,7,6,5,4,3,2,1]) and not p.save_preset(2,[8,7,6,5,4,3,2,1,0]),"最多保存八种植物")
	var next := _roundtrip(p)
	verify(next.save_preset(1,[29,20,19,8,6]) and next.load_preset(0)==[3,0,2] and p.load_preset(1)==[1],"替换一个槽不影响另外两个槽和原始存档")
	next = _roundtrip(next)
	next.ranks[29] = 0
	verify(next.load_preset(1).is_empty(),"不能带已失去的植物上场")

func _draws() -> void:
	var p := Profile.new()
	p.coins = 1799
	p.pity = 9
	var state := p._rng.state
	var old := _encode(p)
	verify(p.chest_ten().is_empty() and _encode(p)==old and p._rng.state==state,"金币不足时不抽任何一箱、不扣金币、不推进保底")
	for seed_value in [321,9182,7,891,2406]:
		var many := Profile.new()
		many.coins = 1800
		many.pity = 9
		many.ranks[1] = 5
		var single := _roundtrip(many)
		many._rng.seed = seed_value
		single._rng.seed = seed_value
		var rewards := many.chest_ten()
		verify(rewards.size()==10 and many.coins==0,"一次十连消耗 1800 金币")
		verify(rewards[0].guaranteed and rewards[0].rarity>=2,"继承已有的第十箱保底")
		for gift in rewards:
			verify(gift==single.chest() and gift.kind not in [10,11],"每箱与逐次单抽相同，不抽商店专属")
		verify(_encode(many)==_encode(single) and many.daily_progress[1]==10,"十连和单抽最终状态完全相同")
		var before := _encode(many)
		verify(many.chest_ten().is_empty() and before==_encode(many),"无余额时重复点击不影响结果")
	var full := Profile.new()
	full.ranks.fill(5)
	full.coins = 1800
	full.chest_ten()
	verify(full.wild==30 and full.cards.count(0)==30,"全部满级时十连转换 30 张通用强化卡")

func _skins() -> void:
	var p := Profile.new()
	verify(p.skins.count(0)==30 and p.owned_skins.count(0)==30,"皮肤默认空库存")
	p.coins = 199
	verify(not p.buy_skin(0,1) and p.coins==199,"金币不足时不购买皮肤")
	p.coins = 600
	for pair in [[-1,1],[30,1],[20,1],[6,1],[1,-1],[1,3]]:
		verify(not p.buy_skin(pair[0],pair[1]) and not p.wear_skin(pair[0],pair[1]) and p.coins==600,"拒绝不存在的皮肤或未拥有的植物")
	verify(not p.buy_skin(2,0) and not p.wear_skin(2,1),"默认皮肤免费，未买的皮肤不能穿戴")
	verify(p.buy_skin(1,2) and p.coins==400 and p.skins[1]==2 and p.owned_skins[1]==2,"蜜糖单独解锁并穿戴")
	verify(not p.buy_skin(1,2) and not p.wear_skin(0,2) and p.coins==400,"不重复收费，不跨品种共享皮肤")
	verify(p.wear_skin(1,0) and p.skins[1]==0 and p.owned_skins[1]==2,"恢复默认外观不丢失皮肤")
	verify(p.buy_skin(1,1) and p.owned_skins[1]==3 and p.skins[1]==1,"两套皮肤同时保留")
	verify(p.buy_skin(0,1) and p.coins==0 and p.daily_progress[1]==3,"每次购买花费 200 金币并累计购买任务")
	var next := _roundtrip(p)
	verify(next.wear_skin(1,2) and next.wear_skin(1,1) and next.wear_skin(1,0) and next.coins==0,"购买后无金币也可反复切换")

func _waves() -> void:
	var p := Profile.new()
	var custom := [[4,3,2,10],[13],[14,5,5],[15],[16,1],[0,17]]
	verify(p.set_custom_waves(custom),"每波一个不同首领")
	custom[0].clear()
	verify(p.custom_waves[0]==[4,3,2,10],"自定义波次使用深复制")
	var cfg := ConfigFile.new()
	p.write(cfg)
	p.custom_waves[0].clear()
	var next := Profile.new()
	next.read(cfg)
	cfg.get_value("garden","custom_waves")[0].clear()
	verify(next.custom_waves==[[4,3,2,10],[13],[14,5,5],[15],[16,1],[0,17]],"读写独立复制嵌套数组，保留六种首领")
	var edge := []
	for i in range(10):
		var group := []
		for j in range(30):
			group.append(0)
		edge.append(group)
	verify(next.set_custom_waves(edge),"十波且每波三十个合法")
	_roundtrip(next)
	edge[0].append(1)
	var too_many := []
	for i in range(11): too_many.append([0])
	for invalid in [[],[[]],[0],[[1],[4,13]],[[14,14]],[[4,17]],[[15,16]],[[17,17]],[[18]],[[-1]],[[1.0]],[["3"]],edge,too_many]:
		verify(not next.set_custom_waves(invalid) and next.custom_waves.size()==10,"拒绝非法自定义波次")
		cfg.set_value("garden","custom_waves",invalid)
		var fallback := Profile.new()
		fallback.read(cfg)
		verify(fallback.custom_waves==[[0,0,0,0],[1,1,2,2],[4,0,0,0,0]],"非法存档回退到默认波次")

func _compatibility() -> void:
	var cfg := ConfigFile.new()
	cfg.parse("[garden]\nversion=4\ncoins=566\nwild=14\ndeck=[3,1]\n[score]\n0=3\n")
	var p := Profile.new()
	p.read(cfg)
	verify(p.coins==566 and p.wild==14 and p.deck==[3,1] and p.ranks[6]==1,"兼容无新字段的旧版 4.0 存档")
	verify(p.presets==[[],[],[]] and p.skins.count(0)==30 and p.owned_skins.count(0)==30,"旧档缺失的新字段采用默认值")
	cfg.set_value("presets","0",[6,1])
	cfg.set_value("presets","1",[19,19])
	cfg.set_value("presets","2","bad")
	cfg.set_value("owned_skins","0",1)
	cfg.set_value("skins","0",2)
	cfg.set_value("owned_skins","1",7)
	cfg.set_value("skins","1",7)
	var q := Profile.new()
	q.read(cfg)
	verify(q.presets==[[6,1],[],[]] and q.skins.count(0)==30 and q.owned_skins[1]==0,"损坏的槽或皮肤编号不影响其他进度")

func _interactions() -> void:
	var folder := "user://preset-test-%d-%d/" % [OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		verify(false,"创建独立测试目录")
		return
	var panel := Selection.new()
	panel.store = Store.new(folder)
	panel.profile.coins = 3600
	panel.profile.buy_skin(0,1)
	panel.profile.set_custom_waves([[4],[1,13],[3,14]])
	panel.popup = "deck"
	panel.draft = [3,1]
	verify(panel._collection_action("preset_save1") and panel.profile.presets[1]==[3,1],"阵容页保存")
	panel.draft = [0]
	for mode in ["lab","random"]:
		panel.pending_mode = mode
		panel._collection_action("preset_load1")
		panel._collection_action("preset_save1")
		verify(panel.draft==[0] and panel.profile.presets[1]==[3,1],"借用阵容模式不能改写预设")
	panel.pending_mode = ""
	verify(panel._collection_action("preset_load1") and panel.draft==[3,1] and panel.profile.deck.size()==6,"加载仅修改战前选择")
	var backup := _encode(panel.profile)
	var trained := panel.store.change(panel.profile,"coins")
	verify(trained!=null and trained.presets[1]==[3,1] and trained.skins[0]==1 and trained.custom_waves==panel.profile.custom_waves,"修改器保留新字段")
	panel.profile = trained
	panel.popup = "treasure"
	verify(panel._collection_action("draw_ten") and panel.ten_results.size()==10 and panel.profile.coins==11600,"界面十连显示十项奖励")
	panel._collection_action("draw_ten")
	verify(panel.profile.coins==11600,"动画期间不重复扣费")
	var cfg := ConfigFile.new()
	verify(cfg.load(panel.store.current)==OK and cfg.encode_to_text()==_encode(panel.profile),"十连抽自动持久化")
	var restored := panel.store.change(panel.profile,"restore")
	verify(restored!=null and _encode(restored)==backup,"修改器回滚恢复阵容、皮肤、自定义波次")
	for file in [panel.store.current,panel.store.original,panel.store.previous]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder.trim_suffix("/"))
	panel.free()
