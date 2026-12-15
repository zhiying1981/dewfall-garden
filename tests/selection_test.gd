extends SceneTree
## 用独立目录测试选关和试玩，确保不读写玩家存档。
const Main := preload("res://main.tscn")
const Store := preload("res://trainer_store.gd")
const Run := preload("res://modes.gd")
var checks := 0
var failures := 0

func verify(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var folder := "user://level-test-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(folder)!=OK:
		push_error("测试目录不可用")
		quit(1)
		return
	var scene := Main.instantiate()
	var g = scene.get_node("Game")
	g.store = Store.new(folder)
	root.add_child(scene)
	g.set_process(false)
	var original := ConfigFile.new()
	g.profile.write(original,false)
	for idx in range(1,30):
		g._act("levels")
		g._act("stage"+str(idx))
		verify(g.popup=="deck" and g.pending_level==idx and g.pending_mode=="practice","可试未解锁的第 %d 关"%(idx+1))
		g._act("empty")
		g._act("deck29")
		g._act("deploy")
		verify(g.run.mode=="practice" and g.run.level==idx and g.run.ranks[29]==1,"借用未解锁植物")
		verify(g.run.boss_kind()==Run.Waves.BOSSES[idx] and g.run.total_waves==Run.WAVE_TOTAL[idx],"使用正式波表")
		verify(g.run.instant_win(),"可模拟通关")
		g._process(1.0)
		verify(g.popup=="win" and g.prize.coins==0 and g.prize.wild==0,"试玩结算")
		g._act("home")
	var after := ConfigFile.new()
	g.profile.write(after,false)
	verify(original.encode_to_text()==after.encode_to_text() and not FileAccess.file_exists(g.store.current),"试玩不改进度、阵容或存档")
	g._keyboard(KEY_L)
	g._keyboard(KEY_DOWN)
	g._keyboard(KEY_RIGHT)
	verify(g.level_cursor==7,"键盘移动")
	g._act("locate")
	g._keyboard(KEY_ENTER)
	g._act("deploy")
	var battle = g.run
	g._process(0.1)
	var elapsed: float = battle.elapsed
	g._keyboard(KEY_L)
	g._act("stage29")
	g._process(0.1)
	g._act("back")
	g._act("back")
	verify(g.run==battle and g.popup=="pause" and battle.elapsed==elapsed,"取消换关时保留原战场")
	g._act("restart")
	verify(g.run.mode=="" and g.run.level==0 and g.run.hand==g.profile.deck,"重开保留原玩法")
	g.run.instant_win()
	g._process(1.0)
	verify(g.profile.stars[0]==3 and g.profile.unlocked==1 and g.profile.coins==260,"正式挑战有星级和奖励")
	g._act("levels")
	g._act("stage1")
	g._act("deploy")
	verify(g.run.mode=="" and g.run.level==1,"新解锁的关卡可以正式挑战")
	g.run.phase = Run.Phase.LOSS
	g._process(0.1)
	g._act("levels")
	g._act("stage0")
	g._act("deploy")
	g.run.instant_win()
	g._process(1.0)
	verify(g.profile.coins==370 and g.profile.unlocked==1,"失败后换关重玩正常结算")
	DirAccess.remove_absolute(g.store.current)
	DirAccess.remove_absolute(folder)
	scene.free()
	print("Selection tests: %d/%d passed" % [checks-failures,checks])
	quit(0 if failures==0 else 1)
