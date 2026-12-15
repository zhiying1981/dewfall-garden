extends SceneTree
## godot --headless --script res://tests/trainer_test.gd
## 每次运行只在新建的测试子目录读写模拟存档。
const Store := preload("res://trainer_store.gd")
const Profile := preload("res://profile.gd")
const LIVE := "orchard.cfg"
const BEFORE := "orchard-before-trainer.cfg"
const UNDO := "orchard-before-restore.cfg"
var checks := 0
var failures := 0
var folder := ""
var store: Store

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	folder = "user://trainer-test-%d-%d/" % [OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		push_error("无法创建独立测试目录，测试中止")
		quit(1)
		return
	store = Store.new(folder)
	_fresh()
	_existing()
	_max_first()
	_old_backup()
	_midnight()
	_amounts()
	_reject()
	print("Trainer tests: %d/%d passed" % [checks-failures,checks])
	if failures==0:
		for file in [LIVE,BEFORE,UNDO,"blocked"]:
			if FileAccess.file_exists(folder+file):
				DirAccess.remove_absolute(folder+file)
		DirAccess.remove_absolute(folder.trim_suffix("/"))
	quit(0 if failures==0 else 1)

func _state(p: Profile) -> Array:
	return [p.stars,p.unlocked,p.ranks,p.evolved,p.cards,p.coins,p.wild,p.bag,p.equipped,
		p.music,p.deck,p.day,p.daily_progress,p.daily_claims,p.achievements,p.pity,p.best,p.skins,
		p.owned_skins,p.facilities,p.presets,p.custom_waves].duplicate(true)

func _disk(name: String) -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(folder+name)!=OK:
		return []
	var p := Profile.new()
	p.read(cfg)
	return _state(p)

func _change(p: Profile, action: String) -> Profile:
	var original := _state(p)
	var next := store.change(p,action)
	verify(_state(p)==original,action+" 不改写输入对象")
	verify(next!=null and next!=p,action+" 返回独立档案")
	if next==null:
		return p
	verify(_disk(LIVE)==_state(next),action+" 写入可重新载入的进度")
	return next

func _unchanged(p: Profile, action: String) -> void:
	var before := _state(p)
	var saved := _disk(LIVE)
	verify(store.change(p,action)==null,action+" 无变化时返回空")
	verify(_state(p)==before and _disk(LIVE)==saved,action+" 失败或重复点击不动原档")

func _fresh() -> void:
	var p := Profile.new()
	verify(not store.has_backup(),"空目录没有修改备份")
	verify(store.save(p) and _disk(LIVE)==_state(p),"首次普通存档")
	verify(not store.has_backup(),"普通存档不创建修改器备份")
	_unchanged(p,"restore")
	var q := _change(p,"clear")
	verify(q.unlocked==29 and q.stars.count(3)==30,"30 关全部三星")
	verify(q.coins==23025 and q.wild==60,"首次全通的金币和通用卡总额")
	for k in range(30):
		verify(q.cards[k]==2*Profile.CARDS.count(k),"专属首通卡按关卡结算 %d" % k)
		verify(q.ranks[k]==(0 if k in [10,11] else 1),"通关不会赠送商店专属植物 %d" % k)
	verify(q.daily_progress==p.daily_progress and q.daily_claims==p.daily_claims,"快捷通关不影响每日任务")
	verify(store.has_backup() and _disk(BEFORE)==_state(p),"自动备份首次修改之前的存档")
	_unchanged(q,"clear")
	var again := _change(q,"restore")
	verify(_state(again)==_state(p) and _disk(UNDO)==_state(q),"新档可还原，保留恢复前状态")
	verify(not store.has_backup() and not FileAccess.file_exists(folder+BEFORE),"恢复后消耗原备份")
	_unchanged(again,"restore")

func _existing() -> void:
	var p := Profile.new()
	p.award(0,1)
	p.award(1,2)
	p.award(2,3)
	p.claim(true,0)
	p.claim(false,0)
	p.coins = 1357
	p.wild = 31
	p.music = false
	p.best = 14
	p.pity = 8
	p.ranks[6] = 5
	p.cards[6] = 0
	p.evolved[6] = true
	p.ranks[10] = 4
	p.cards[10] = 7
	p.set_deck([7,6,10,1,3,0])
	p.bag = [0,3,4,1]
	p.equip(1,1)
	p.equip(3,1)
	p.equip(6,2)
	var original := _state(p)
	verify(store.save(p) and store.ensure_backup(p),"保留已有进度")
	verify(store.has_backup() and _disk(BEFORE)==original,"新一轮修改备份当前档案")
	var q := _change(p,"clear")
	verify(q.stars.count(3)==30 and q.coins==p.coins+23025-260-295-330,"已通关的一星二星只补星，不补发首通或重玩奖励")
	verify(q.cards[0]==p.cards[0] and q.cards[7]==p.cards[7] and q.cards[6]==0 and q.wild==p.wild+56,"只奖励后二十七关，满级双荚豆卡转通用")
	verify(q.daily_progress==p.daily_progress and q.daily_claims==p.daily_claims and q.achievements==p.achievements,"保留日常进度和成就领取状态")
	verify(q.ranks[10]==4 and q.evolved[6] and q.cards[10]==7,"全通不覆写商店植物和进化记录")
	_unchanged(q,"clear")
	q = _change(q,"unlock")
	verify(q.ranks.count(0)==0 and q.ranks[11]==1 and q.ranks[10]==4 and q.evolved[6],"解锁补齐缺失品种，不降级")
	_unchanged(q,"unlock")
	var expected_wild := q.wild
	for count in q.cards:
		expected_wild += count
	var coins := q.coins
	q = _change(q,"max")
	verify(q.ranks.count(5)==30 and q.evolved.count(true)==30,"全部进化到最高等级")
	verify(q.wild==expected_wild and q.cards.count(0)==30 and q.coins==coins,"现有专属卡全部等值转回通用卡且不扣费")
	_unchanged(q,"max")
	q = _change(q,"gear")
	verify(q.equipped==p.equipped and q.bag==[0,28,29,30],"补齐道具时扣除已穿戴件数")
	_unchanged(q,"gear")
	for i in range(2):
		q = _change(q,"coins")
		q = _change(q,"cards")
		verify(q.coins==coins+10000*(i+1) and q.wild==expected_wild+100*(i+1),"金币和通用卡重复添加")
	verify(q.pity==8 and q.best==14 and not q.music and q.deck==p.deck,"保留保底、无尽纪录、声音、出战顺序")
	verify(_state(p)==original,"后续修改未污染首次传入的档案")
	store.ensure_backup(q)
	verify(store.save(q) and _disk(BEFORE)==original,"多次修改和普通保存不覆盖最早备份")
	store = Store.new(folder)
	verify(store.has_backup(),"重新建立存档服务后仍能发现备份")
	var restored := _change(q,"restore")
	verify(_state(restored)==original and _disk(UNDO)==_state(q),"还原修改前的所有数据，保留修改后副本")
	verify(not store.has_backup(),"恢复后备份不再可用")

func _max_first() -> void:
	var p := Profile.new()
	verify(store.save(p),"建立新档测试先满级再通关")
	var maxed := _change(p,"max")
	verify(maxed.evolved.count(true)==30 and maxed.ranks.count(5)==30,"无需先解锁，直接全体进化")
	verify(maxed.stars.count(0)==30 and maxed.unlocked==0 and maxed.coins==0 and maxed.wild==0,"全进化不会自动通关、改变余额")
	var cleared := _change(maxed,"clear")
	verify(cleared.cards.count(0)==30 and cleared.wild==120 and cleared.coins==23025,"先满级后通关，奖励全部转通用卡")
	_unchanged(cleared,"clear")
	_unchanged(cleared,"max")
	verify(_state(_change(cleared,"restore"))==_state(p),"下一轮备份恢复正常")

func _old_backup() -> void:
	var old := ConfigFile.new()
	old.parse("[garden]\nversion=4\ncoins=206\nwild=9\nfacilities=[2,0,1,0,2,1]\n[achievements]\n5=true\n[items]\n2=20\n")
	for i in range(20):
		old.set_value("score",str(i),3)
	old.set_value("backup","sha256",old.encode_to_text().sha256_text())
	old.set_value("backup","time","2026-05-01 13:00:00")
	verify(old.save(folder+BEFORE)==OK,"创建二十关版本的修改器备份")
	var p := Profile.new()
	for i in range(30):
		p.award(i,2)
	p.set_deck([29,28,20])
	p.buy_skin(29,1)
	p.save_preset(0,[29,28,20])
	p.set_custom_waves([[17],[16],[15]])
	verify(store.save(p) and store.ensure_backup(p),"旧版备份在新版本仍通过校验")
	var q := _change(p,"restore")
	verify(not store.has_backup() and _disk(UNDO)==_state(p),"旧备份恢复前完整保存新进度")
	verify(q.unlocked==20 and q.stars.count(3)==20 and q.ranks.slice(20).count(0)==10,"恢复二十关进度并开放第 21 关")
	verify(q.coins==206 and q.wild==9 and q.bag[2]==20 and q.achievements[5] and not q.achievements[6],"还原原有资源和成就")
	var unlocked := _change(q,"unlock")
	verify(unlocked.ranks.count(1)==30 and unlocked.stars==q.stars,"补齐新伙伴不改变冒险进度")
	var cleared := _change(unlocked,"clear")
	verify(cleared.coins==206+11175 and cleared.wild==29 and cleared.cards.slice(20).count(2)==10,"只给十个新增关卡发放首通奖励")
	_unchanged(cleared,"clear")
	verify(_state(_change(cleared,"restore"))==_state(q),"旧档升级后可再次备份和恢复")

func _midnight() -> void:
	var p := Profile.new()
	p.day = "2000-01-01"
	p.daily_progress[0] = 2
	p.daily_claims[0] = true
	p.achievements[0] = true
	var q := _change(p,"coins")
	verify(q.day==Time.get_date_string_from_system() and q.daily_progress[0]==0 and not q.daily_claims[0],"跨日改档刷新新档的每日任务")
	var before := _change(q,"restore")
	verify(before.achievements[0] and not before.daily_claims[0] and before.coins==0,"跨日恢复保留永久成就，按今天刷新每日任务")

func _amounts() -> void:
	var p := Profile.new()
	p.coins = 6
	verify(store.save(p),"建立金币测试档")
	for n in [-50,0,10000000]:
		verify(store.change(p,"coins",n)==null and not store.has_backup() and _disk(LIVE)==_state(p),"非法金额不改档")
	var q := store.change(p,"coins",1)
	verify(q.coins==7 and p.coins==6 and _disk(BEFORE)==_state(p),"最小金额为 1，备份原余额")
	var rich := store.change(q,"coins",9999999)
	verify(rich.coins==10000006 and _disk(LIVE)==_state(rich),"单次可加 9999999，累计支持更大余额")
	verify(_state(_change(rich,"restore"))==_state(p),"多次操作仅保留初始备份")
	p.coins = 9223372036854775807
	verify(store.change(p,"coins",1)==null and not store.has_backup(),"防止金币溢出")

func _reject() -> void:
	var p := Profile.new()
	p.coins = 29
	verify(store.save(p),"建立异常场景的模拟存档")
	_unchanged(p,"unknown")
	_unchanged(p,"restore")
	verify(store.ensure_backup(p) and not store.backup_time().is_empty(),"备份包含可显示的时间")
	var bad := ConfigFile.new()
	verify(bad.load(folder+BEFORE)==OK,"打开仅供破坏测试的临时备份")
	bad.set_value("garden","coins",123456)
	verify(bad.save(folder+BEFORE)==OK,"模拟备份内容损坏但格式仍合法")
	var damaged := FileAccess.get_file_as_string(folder+BEFORE)
	verify(not store.ensure_backup(p),"拒绝覆盖损坏备份")
	_unchanged(p,"restore")
	_unchanged(p,"coins")
	verify(FileAccess.get_file_as_string(folder+BEFORE)==damaged,"保留损坏备份供检查")
	# 用普通文件占住一个模拟子目录，确保写入失败时不返回成功档案。
	var block := FileAccess.open(folder+"blocked",FileAccess.WRITE)
	verify(block!=null,"建立不可写入的目录路径")
	if block==null:
		return
	block.store_string("test")
	block.close()
	var broken := Store.new(folder+"blocked/")
	var original := _state(p)
	verify(not broken.save(p) and not broken.ensure_backup(p),"无法写入时报告失败")
	verify(broken.change(p,"coins")==null and _state(p)==original,"无法备份时不修改内存")
	verify(_disk(LIVE)==original,"保存失败不影响已有存档")
	# 单独模拟已备份成功、后续提交失败的两条路径。
	verify(DirAccess.remove_absolute(folder+BEFORE)==OK,"移除刚才模拟的损坏备份")
	var staged := Store.new(folder)
	verify(staged.ensure_backup(p),"为写回失败场景创建有效备份")
	staged.current = folder+"blocked/"+LIVE
	verify(staged.change(p,"cards")==null and _state(p)==original,"提交修改失败不向界面返回新档案")
	verify(_disk(BEFORE)==original and _disk(LIVE)==original,"修改失败时两份档案完好")
	var q := _change(p,"coins")
	var changed := _state(q)
	staged = Store.new(folder)
	staged.previous = folder+"blocked/"+UNDO
	verify(staged.change(q,"restore")==null and _state(q)==changed,"无法保存恢复前副本时中止还原")
	verify(_disk(BEFORE)==original and _disk(LIVE)==changed,"还原失败时两份档案完好")
	verify(_state(_change(q,"restore"))==original,"消除故障后仍可还原")
