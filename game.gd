extends "res://challenges.gd"
## 游戏入口。首页、战斗与暂停共用同一套鼠标和键盘操作。
@onready var garden: Node2D = $"../Garden"
@onready var orchard: Node2D = $"../Orchard"
@onready var sound: Node = $"../Sound"
var _was_hand := false
var win_delay := 0.0

func _ready() -> void:
	setup_type()
	_read_save()
	sound.set_enabled(music)
	pointer = get_global_mouse_position()
	var win := get_window()
	if win == get_tree().root and DisplayServer.get_name() != "headless":
		var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
		if win.size.y > usable.size.y-60 or win.size.x > usable.size.x:
			win.size = Vector2i(Vector2(1440,900)*minf((usable.size.y-65)/900.0,(usable.size.x-16)/1440.0))
			win.move_to_center()
		win.min_size = Vector2i(720,450)
	if OS.get_cmdline_user_args().has("--trainer"):
		_show_trainer()

func _read_save() -> void:
	var data := ConfigFile.new()
	if data.load(store.current) != OK:
		return
	if profile.read(data):
		var version := int(data.get_value("garden","version",2))
		if version<4:
			var backup := "user://orchard-v%d.cfg" % maxi(2,version)
			if not FileAccess.file_exists(backup):
				data.save(backup)
		_save()

func _save() -> void:
	if not store.save(profile):
		push_warning("无法保存关卡记录。")
		_tip("无法保存，请检查存档目录的写入权限。")

func _show_trainer() -> void:
	if popup not in ["","pause"] or (run and run.phase!=Run.Phase.ACTIVE):
		return
	trainer_origin = popup
	backup_stamp = store.backup_time()
	feedback_until = 0
	_set_panel("trainer")

func _apply_switches() -> void:
	if run:
		run.set_assists(assists[0],assists[1],assists[2],assists[3])
		if not run.free_dew and selected>=0 and selected<Run.SHOVEL and run.dew<Run.COST[selected]:
			selected = -1

func _protect_progress() -> bool:
	if not store.ensure_backup(profile):
		_tip(store.message)
		return false
	backup_stamp = store.backup_time()
	return true

func _gold_action(id: String) -> void:
	feedback_until = 0
	if id=="back":
		_set_panel(gold_origin)
	elif id.begins_with("num"):
		var digit := id.trim_prefix("num")
		if gold_replace:
			gold_text = ""
			gold_replace = false
		if gold_text.length()>=7:
			_tip("每次最多输入 7 位数字。")
		elif digit.length()==1 and digit.is_valid_int() and (digit!="0" or gold_text!=""):
			gold_text += digit
	elif id.begins_with("sum"):
		gold_text = id.trim_prefix("sum")
		gold_replace = true
	elif id=="erase_digit":
		gold_replace = false
		gold_text = gold_text.left(maxi(0,gold_text.length()-1))
	elif id=="reset_amount":
		gold_text = ""
		gold_replace = false
	elif id=="add_amount":
		var updated := store.change(profile,"coins",gold_text.to_int())
		if updated:
			# 仅更新余额，保留无尽挑战当前已结算的波次及战场状态。
			profile.coins = updated.coins
			backup_stamp = store.backup_time()
			sound.play_cue("dew")
			_set_panel(gold_origin)
		_tip(store.message)
	areas.clear()
	queue_redraw()

func _trainer_action(id: String) -> bool:
	if id in ["fullscreen","music"]:
		return false
	if popup=="gold":
		_gold_action(id)
		return true
	if id=="tr_gold" and popup in ["trainer","shop"]:
		gold_origin = popup
		gold_text = ""
		gold_replace = false
		feedback_until = 0
		_set_panel("gold")
		return true
	if popup=="restore_check":
		if id=="back":
			_set_panel("trainer")
		elif id=="tr_restore" and not run:
			var restored := store.change(profile,"restore")
			if restored:
				profile = restored
				assists.fill(false)
				sound.set_enabled(music)
			backup_stamp = store.backup_time()
			_set_panel("trainer")
			_tip(store.message)
		return true
	if popup=="trainer" and id=="levels":
		_open_levels()
		return true
	if popup!="trainer":
		if id!="trainer":
			return false
		_show_trainer()
		return true
	if id=="back" or id=="trainer":
		_set_panel(trainer_origin)
		return true
	var action := id.trim_prefix("tr_")
	if action=="off":
		assists.fill(false)
		_apply_switches()
		_tip("所有战斗辅助已关闭。")
	elif action.begins_with("flag"):
		var index := action.trim_prefix("flag").to_int()
		if index>=0 and index<assists.size() and (assists[index] or _protect_progress()):
			assists[index] = not assists[index]
			_apply_switches()
			_tip(SWITCHES[index][0]+("已开启，退出游戏后自动关闭。" if assists[index] else "已关闭。"))
	elif run:
		match action:
			"resume": _set_panel("")
			"win":
				if not run.endless and run.mode!="lab" and _protect_progress() and run.instant_win():
					ultimate = false
					_set_panel("")
			"sweep":
				if run.bugs.is_empty():
					_tip("场上暂时没有僵尸。")
				elif _protect_progress():
					_tip("已清除 %d 只僵尸，后续波次照常出现。"%run.sweep())
			"fans":
				if run.fans.count(0.0)==Run.ROWS:
					_tip("六架风车都在岗。")
				elif _protect_progress():
					run.reset_fans()
					_tip("六架风车已全部恢复。")
	elif action=="check" and store.has_backup():
		_set_panel("restore_check")
	elif action in Store.ACTIONS and action!="restore":
		var updated := store.change(profile,action)
		if updated:
			profile = updated
			sound.play_cue("dew")
		backup_stamp = store.backup_time()
		_tip(store.message)
	areas.clear()
	queue_redraw()
	return true

func _prepare_mode(kind: String) -> void:
	pending_mode = kind
	deck_origin = popup
	pending_level = randi_range(0,profile.unlocked) if kind=="random" else 0
	pending_endless = false
	pending_weather = 0
	draft = profile.deck.duplicate()
	mode_title = Run.TITLES_BY_MODE[kind]
	var extra := 25 if profile.facilities[0]==1 else 0
	match kind:
		"random":
			draft = Run.random_hand()
			mode_tip = "第 %d 关 · %s · 6 张随机卡" % [pending_level+1,Run.TITLES[pending_level]]
			mode_detail = "可以换一组，未解锁的伙伴以 1 级借用。"
		"rush":
			mode_tip = "连战六位首领，最后迎战曜石皇帝"
			mode_detail = "开局 %d 露珠，守住六波首领和援军。"%(250+extra)
		"draft":
			draft.clear()
			offers = Run.draft_offer(draft)
			feedback_until = 0
			_set_panel("draft")
			return
		"fusion":
			draft = Run.fusion_hand()
			mode_tip = "每种首次融合返还 100 露珠"
			mode_detail = "合成至少三种并获胜，额外奖励 120 金币。"
		"tide":
			pending_weather = 1
			mode_tip = "每波淹没两列，水中不能新种"
			mode_detail = "已有植物照常战斗，也能融合。迎战风暴祭司！"
		"limit":
			mode_tip = "最多同时种下 12 株，融合只占一格"
			mode_detail = "守住五波，击败熔岩巨王。铲掉植物可腾出位置。"
		"lab":
			mode_tip = "借用全图鉴，阵容不写入存档"
			mode_detail = "按 T 投放僵尸，按 S 查看实时统计。"
		"custom":
			mode_tip = "共 %d 波，首波有 %d 只僵尸" % [custom.size(),custom[0].size()]
			mode_detail = "开局 %d 露珠，守住最后一波即可过关。"%(150+extra)
	focus_kind = draft[0]
	feedback_until = 0
	_set_panel("deck")

func _edit_wave(id: String) -> void:
	feedback_until = 0
	var group: Array = custom[editing]
	if id.begins_with("round"):
		editing = id.trim_prefix("round").to_int()
	elif id=="add_wave" or id=="copy_wave":
		if custom.size()<10:
			editing += 1
			custom.insert(editing,group.duplicate() if id=="copy_wave" else [])
	elif id=="del_wave" and custom.size()>1:
		custom.remove_at(editing)
		editing = mini(editing,custom.size()-1)
	elif id=="blank":
		group.clear()
	elif id.begins_with("minus"):
		var k := id.trim_prefix("minus").to_int()
		var at := group.rfind(k)
		if at>=0: group.remove_at(at)
	elif id.begins_with("plus"):
		var k := id.trim_prefix("plus").to_int()
		if group.size()>=30:
			_tip("这一波已满，最多放入 30 只僵尸。")
		elif Run.is_boss(k) and group.any(func(v): return Run.is_boss(v)):
			_tip("一波只能有一位首领。请移除原首领或另开一波。")
		else:
			group.append(k)
	elif id=="build" and _wave_valid():
		var old := profile.custom_waves
		if profile.set_custom_waves(custom) and store.save(profile):
			_prepare_mode("custom")
		else:
			profile.custom_waves = old
			_tip("关卡保存失败，请检查存档目录。")

func _lab_action(id: String) -> void:
	feedback_until = 0
	if id.begins_with("target"):
		lab_kind = id.trim_prefix("target").to_int()
		if Run.is_boss(lab_kind): lab_amount = 1
	elif id.begins_with("lane"):
		lab_lane = id.trim_prefix("lane").to_int()-1
	elif id.begins_with("amount"):
		lab_amount = id.trim_prefix("amount").to_int()
	elif id=="wipe":
		var count := run.sweep()
		_tip("已移除 %d 只僵尸。"%count)
	elif id=="supply":
		run.dew += 1000
		run.cooldown.fill(0.0)
		run.special_cd.fill(0.0)
		_tip("露珠 +1000，种植与大招冷却已清除。")
	elif id=="spawn":
		var n := run.spawn_test(lab_kind,lab_lane,lab_amount)
		if n>0:
			_set_panel("")
			_message("已投放 %s × %d" % [Run.ENEMIES[lab_kind],n])
		else:
			_tip("请先移除现有首领。" if Run.is_boss(lab_kind) and not run.boss.is_empty() else "场上已有 60 只僵尸，请先清理一些。")

func _add_pair(index: int) -> void:
	var pair: Array = Run.RECIPES[index]
	var next := draft.duplicate()
	for k in pair:
		if not profile.ranks[k] and pending_mode not in ["lab","practice"]:
			return
		if k not in next: next.append(k)
	if next.size()>Profile.DECK_LIMIT:
		_tip("还差 %d 个卡位，请先从阵容中移除其他植物。"%(next.size()-Profile.DECK_LIMIT))
		return
	draft = next
	focus_kind = pair[0]
	plant_page = floori(focus_kind/15.0)
	_tip("已带齐"+Run.FUSION_NAMES[index]+"的两张材料卡。")

func _feature_action(id: String) -> bool:
	if id in ["music","fullscreen"]:
		return false
	if id=="back":
		match popup:
			"stats": _set_panel(stats_origin)
			"levels": _set_panel(level_origin)
			"recipes":
				feedback_until = 0
				_set_panel(recipe_origin)
			"design","draft": _set_panel("arcade")
			"target","arcade","skins": _set_panel("")
			_: return false
	elif popup in ["deck","upgrade","skins"] and id in ["seeds0","seeds1"]:
		plant_page = id.right(1).to_int()
		feedback_until = 0
	elif popup=="levels" and id=="locate":
		level_cursor = _current_level()
	elif popup=="levels" and id=="go_level":
		_prepare(level_cursor)
	elif popup=="recipes" and id in ["recipe_next","recipe_prev"]:
		recipe_page = posmod(recipe_page+(1 if id=="recipe_next" else -1),3)
		feedback_until = 0
	elif popup=="recipes" and id.begins_with("pair") and recipe_origin=="deck" and pending_mode not in ["random","fusion"]:
		_add_pair(id.trim_prefix("pair").to_int())
	elif popup=="draft" and id.begins_with("offer") and draft.size()<6:
		draft.append(offers[id.right(1).to_int()])
		if draft.size()<6:
			offers = Run.draft_offer(draft)
	elif popup=="draft" and id=="expedition" and draft.size()==6:
		_enter(pending_level)
	elif popup=="draft" and id=="rebuild":
		draft.clear()
		offers = Run.draft_offer(draft)
	elif popup=="design":
		_edit_wave(id)
	elif popup=="target":
		_lab_action(id)
	elif popup=="stats" and id.begins_with("sort"):
		report_column = id.trim_prefix("sort").to_int()
	elif id=="stats" and run:
		stats_origin = popup
		report_column = 0
		_set_panel("stats")
	elif id=="recipes":
		recipe_origin = popup
		feedback_until = 0
		_set_panel("recipes")
	elif id=="skins" and not run:
		feedback_until = 0
		_set_panel("skins")
	elif id=="arcade":
		if run: _home()
		_set_panel("arcade")
	elif popup=="arcade" and id=="custom":
		custom = profile.custom_waves.duplicate(true)
		editing = 0
		feedback_until = 0
		_set_panel("design")
	elif popup=="arcade" and Run.TITLES_BY_MODE.has(id):
		_prepare_mode(id)
	elif popup in ["deck","draft"] and id=="weather":
		pending_weather = (pending_weather+1)%3
		_tip(["晴天，按常规节奏迎战。","雨天，每颗天降露珠提供 40 点。","雪天，僵尸的步行速度降低 20%。"][pending_weather])
	elif popup=="deck" and pending_mode in ["random","fusion"] and id=="reroll":
		draft = Run.fusion_hand() if pending_mode=="fusion" else Run.random_hand()
		focus_kind = draft[0]
		plant_page = floori(focus_kind/15.0)
		_tip("已重新抽取 %d 张卡片。"%draft.size())
	elif id=="targets" and run and run.mode=="lab":
		feedback_until = 0
		_set_panel("target")
	else:
		return false
	areas.clear()
	queue_redraw()
	return true

func _settle() -> void:
	if not prize.is_empty(): return
	if run.mode=="":
		prize = profile.award(run.level,run.rating())
	elif Run.PAYOUTS.has(run.mode):
		prize = run.challenge_reward()
		profile.coins += prize.coins
		profile.wild += prize.wild
	else:
		prize = {"coins":0,"wild":0}
		return
	_save()

func _current_level() -> int:
	if run and not run.endless and run.mode in ["","practice"]:
		return run.level
	return profile.unlocked

func _open_levels() -> void:
	# 只打开地图。确认另一局出战前，保留暂停中的战场和结算页。
	if popup=="deck":
		level_cursor = pending_level
		if deck_origin!="levels": level_origin = deck_origin
	else:
		level_origin = "pause" if run and popup=="" else popup
		level_cursor = _current_level()
	feedback_until = 0
	_set_panel("levels")

func _restart_battle() -> void:
	# 取消换关后，重开仍使用原局的卡组、玩法和天气。
	pending_mode = run.mode
	pending_level = run.level
	pending_endless = run.endless
	pending_weather = run.weather
	draft = run.hand.duplicate()
	_enter(run.level,run.endless)

func _prepare(index: int, infinite: bool=false) -> void:
	if index<0 or index>Profile.LAST:
		return
	var practice := not infinite and index>profile.unlocked
	if practice and popup!="levels": return
	if popup=="levels": level_cursor = index
	deck_origin = popup
	pending_mode = "practice" if practice else ""
	pending_weather = 0 if infinite else Run.level_weather(index)
	pending_level = index
	pending_endless = infinite
	draft = profile.deck.duplicate()
	focus_kind = draft[0]
	feedback_until = 0
	_set_panel("deck")

func _payout(count: int) -> void:
	var bonus := profile.endless_step(count)
	if bonus>0:
		_save()
		_message("守住第 %d 大波，金币 +%d" % [count,bonus])

func _toggle_super() -> void:
	selected = -1
	carrying = false
	if not run.evolved.has(true):
		_message("先把植物升到 5 级并进化，再带它出战。")
		return
	ultimate = not ultimate
	toast_time = 0.0

func _new_action(id: String) -> bool:
	if popup=="deck" and id.begins_with("deck"):
		var k := id.trim_prefix("deck").to_int()
		focus_kind = k
		feedback_until = 0.0
		if not profile.ranks[k] and pending_mode not in Run.LOAN_MODES:
			_tip(Plants.NAMES[k]+"   "+_plant_source(k)+"解锁")
		elif draft.has(k):
			draft.erase(k)
		elif draft.size()<Profile.DECK_LIMIT:
			draft.append(k)
		else:
			_tip("已带满 8 张，点一张已选卡即可移除。")
	elif popup=="deck" and id.begins_with("remove"):
		var index := id.trim_prefix("remove").to_int()
		if index<draft.size():
			draft.remove_at(index)
			feedback_until = 0
	elif popup=="quests" and id.begins_with("claim"):
		var index := id.trim_prefix("claim").to_int()
		var row: Dictionary = profile.tasks(daily)[index]
		if profile.claim(daily,index):
			_tip("领取成功    金币 +%d     强化卡 +%d" % [row.coins,row.wild])
			_save()
			sound.play_cue("dew")
	else:
		match id:
			"infinite": _prepare(Profile.LAST,true)
			"empty":
				draft.clear()
				feedback_until = 0
			"defaults":
				draft = [0,1,2,3,4,5]
				focus_kind = 0
				plant_page = 0
				feedback_until = 0
			"deploy":
				if popup=="deck" and pending_mode in Run.LOAN_MODES and not draft.is_empty():
					_enter(pending_level)
				elif popup=="deck" and profile.set_deck(draft):
					_save()
					_enter(pending_level,pending_endless)
			"super_mode": _toggle_super()
			"treasure":
				ten_results.clear()
				feedback_until = 0
				draw_result = {}
				drawn_at = -10
				_set_panel("treasure")
			"draw":
				if popup=="treasure" and clock-drawn_at>=0.65:
					var gift := profile.chest()
					if not gift.is_empty():
						ten_results.clear()
						draw_result = gift
						drawn_at = clock
						chosen_plant = gift.kind
						_save()
						sound.play_cue("dew")
			"quests","badges","dailies":
				daily = id!="badges"
				feedback_until = 0.0
				_set_panel("quests")
			"evolve":
				if popup=="upgrade" and profile.evolve(chosen_plant):
					_tip(Plants.NAMES[chosen_plant]+"进化成功！专属大招 · "+Plants.SKILL[chosen_plant])
					_save()
					sound.play_cue("win")
			_: return false
	areas.clear()
	return true

func _enter(idx: int, infinite: bool=false) -> void:
	if idx<0 or idx>Profile.LAST or (idx>profile.unlocked and not infinite and pending_mode!="practice"):
		return
	var cards := profile.deck
	var owned := profile.ranks.duplicate()
	if pending_mode in Run.LOAN_MODES:
		cards = draft
		for k in cards:
			owned[k] = maxi(1,owned[k])
	run = Run.new(idx,-1,owned,profile.equipped,profile.evolved,cards)
	run.configure(pending_mode,cards,pending_weather,custom)
	run.apply_facilities(profile.facilities)
	run.endless = infinite
	_apply_switches()
	if infinite:
		profile.begin_endless()
		run.endless_clear.connect(_payout)
	run.enemy_fx.connect(_enemy_fx)
	prize = {}
	ultimate = false
	return_panel = ""
	magic.clear()
	run.ability.connect(_ability)
	run.notice.connect(_message)
	run.sound.connect(sound.play_cue)
	run.particles.connect(_burst)
	run.reward.connect(_bonus)
	run.blast.connect(_explode_fx)
	run.defeated.connect(_fall_fx)
	win_delay = 0.0
	blasts.clear()
	fallen.clear()
	selected = -1
	carrying = false
	speed = 1
	fx_time = 0
	toast_time = 0
	money_flash = 0
	motes.clear()
	bonuses.clear()
	popup = ""
	areas.clear()
	garden.visible = true
	garden.set_level(Run.THEMES.get(pending_mode,idx))
	orchard.visible = false
	sound.set_paused(false)
	queue_redraw()

func _home() -> void:
	popup = ""
	pending_mode = ""
	pending_weather = 0
	run = null
	garden.visible = false
	orchard.visible = true
	sound.set_paused(false)
	selected = -1
	carrying = false
	areas.clear()
	queue_redraw()

func _set_panel(value: String) -> void:
	if value=="deck" and popup!="recipes":
		plant_page = floori(focus_kind/15.0)
	elif value=="skins":
		plant_page = floori(skin_kind/15.0)
	elif value=="upgrade":
		plant_page = floori(chosen_plant/15.0)
	popup = value
	carrying = false
	sound.set_paused(value in ["pause","guide","trainer","restore_check","stats","target","recipes","gold","levels","deck"])
	areas.clear()
	queue_redraw()

func _select(kind: int) -> void:
	if kind==Run.SHOVEL:
		ultimate = false
	if ultimate:
		if not run.evolved[kind]:
			_message("这株植物还未进化。")
		elif run.special_cd[kind]>0:
			_message("大招尚未冷却。")
		elif not run.free_dew and run.dew<Plants.SKILL_COST:
			_message("大招需要 100 点露珠。")
		elif run.cast(kind):
			ultimate = false
		else:
			_message("场上还没有敌人。")
		return
	if selected == kind:
		selected = -1
		return
	if kind<Run.SHOVEL and run.ranks[kind]==0:
		_message(Plants.NAMES[kind]+"   "+Plants.source(kind)+"解锁")
		selected = -1
		return
	if kind < Run.SHOVEL and not run.free_dew and run.dew < Run.COST[kind]:
		_message("露珠还差 %d 点" % (Run.COST[kind]-run.dew))
		selected = -1
		return
	if kind < Run.SHOVEL and run.cooldown[kind] > 0:
		_message("这株植物还在冷却")
		selected = -1
		return
	selected = kind
	toast_time = 0
	sound.play_cue("click")

func _try_place(at: Vector2) -> void:
	var cell := Run.cell_at(at)
	if selected < 0 or cell.x < 0:
		return
	var fusion := run.fusion_for(cell,selected)
	if run.place(cell,selected):
		selected = -1
		toast_time = 0
		if fusion>=0:
			_message("融合成功  ·  "+Run.FUSION_NAMES[fusion])
			_burst(Run.center(cell),GOLD,23)
			sound.play_cue("dew")
	elif selected == Run.SHOVEL:
		_message("请选择一株植物")
	elif run.block_reason(cell,selected)!="":
		_message(run.block_reason(cell,selected))
	elif run.plants.has(cell):
		_message("这块草地已经有伙伴了")
	else:
		_message("僵尸挡住了，换个位置吧")

func _toggle_fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _trade(id: String) -> void:
	var switching := id.begins_with("switch_facility")
	var i := id.trim_prefix("switch_facility").to_int()+6 if switching else id.trim_prefix("buy").to_int()
	var before := ConfigFile.new()
	profile.write(before,false)
	var changed := profile.toggle_facility(i-6) if switching else profile.buy(i)
	if not changed:
		_tip("暂时无法购买，请检查金币、库存或解锁状态。")
	elif not store.save(profile):
		profile = Profile.new()
		profile.read(before)
		_tip("存档写入失败，交易已取消，金币和商品均未改变。")
	elif i>=6 and i<=11:
		var verb := "已启用" if profile.facilities[i-6]==1 else "已停用"
		_tip(Profile.GOODS[i]+verb+"，下次战斗生效。")
	elif Profile.SHOP_PLANTS.has(i):
		chosen_plant = Profile.SHOP_PLANTS[i]
		_tip("已永久解锁"+Profile.GOODS[i]+"！下次选卡时可以带它出战。")
	elif Profile.SHOP_PACKS.has(i):
		_tip("获得 %d 张通用强化卡，当前共 %d 张。"%[Profile.SHOP_PACKS[i],profile.wild])
	else:
		_tip("获得"+Profile.GOODS[i]+"，请在强化页选择植物并点击道具装备。")
	if changed and not switching and profile.coins<before.get_value("garden","coins"):
		sound.play_cue("dew")
	areas.clear()
	queue_redraw()

func _hub(id: String) -> void:
	if popup not in ["upgrade","shop"]:
		shop_page = 0
		return_panel = "win" if popup=="win" else ""
		if return_panel=="win":
			chosen_plant = prize.kind
	feedback_until = 0.0
	_set_panel(id)

func _hub_action(id: String) -> bool:
	if id in ["upgrade","shop","shop_for"]:
		_hub("upgrade" if id=="upgrade" else "shop")
		if id=="shop_for":
			shop_page = 0 if chosen_plant in [10,11] else 2
	elif popup=="shop" and id.begins_with("shop_tab"):
		shop_page = clampi(id.trim_prefix("shop_tab").to_int(),0,2)
		feedback_until = 0
		areas.clear()
	elif popup=="shop" and (id.begins_with("buy") or id.begins_with("switch_facility")):
		_trade(id)
	elif popup=="upgrade" and id.begins_with("pick"):
		chosen_plant = id.trim_prefix("pick").to_int()
		feedback_until = 0
	elif popup=="upgrade" and id=="level_up":
		if profile.upgrade(chosen_plant):
			_tip("%s 已升至 Lv.%d，下次战斗自动生效！" % [Plants.NAMES[chosen_plant],profile.ranks[chosen_plant]])
			sound.play_cue("plant")
			_save()
		areas.clear()
	elif popup=="upgrade" and id.begins_with("gear"):
		var j := id.trim_prefix("gear").to_int()
		var slot := 0 if profile.equipped[chosen_plant]==j else j
		if profile.equip(chosen_plant,slot):
			_tip(("已装备" if slot>0 else "已卸下")+Plants.GEAR[j]+"，属性已更新。")
			sound.play_cue("plant")
			_save()
		else:
			_tip(Plants.GEAR[j]+"库存不足，请先从其他植物卸下，或前往商店购买。")
	else:
		return false
	return true

func _act(id: String) -> void:
	if not id:
		return
	if _trainer_action(id) or _feature_action(id) or _collection_action(id) or _skin_action(id) or _new_action(id) or _hub_action(id):
		sound.play_cue("click")
		return
	if id.begins_with("plant"):
		_select(id.trim_prefix("plant").to_int())
		return
	if popup=="levels" and id.begins_with("stage"):
		_prepare(id.trim_prefix("stage").to_int())
		sound.play_cue("click")
		return
	match id:
		"music":
			music = not music
			sound.set_enabled(music)
			_save()
		"fullscreen": _toggle_fullscreen()
		"begin": _prepare(0 if profile.stars[Profile.LAST]>0 else profile.unlocked)
		"pause": _set_panel(id)
		"guide":
			guide_page = 0
			_set_panel(id)
		"flip_guide": guide_page = (guide_page+1)%6
		"levels": _open_levels()
		"restart": _restart_battle()
		"next": _prepare(mini(run.level+1,Profile.LAST))
		"home": _home()
		"back","resume":
			if popup=="deck":
				_set_panel(deck_origin)
			elif popup in ["shop","upgrade"]:
				_set_panel(return_panel)
			elif popup in ["win","loss"]:
				_home()
			else:
				_set_panel("")
		"speed": speed = 3-speed
		"skip_rest":
			run.skip_rest()
			selected = -1
			areas.erase("skip_rest")
			return
	sound.play_cue("click")

func _keyboard(key: int) -> void:
	if popup=="gold":
		if key>=KEY_0 and key<=KEY_9:
			_act("num"+str(key-KEY_0))
		elif key>=KEY_KP_0 and key<=KEY_KP_9:
			_act("num"+str(key-KEY_KP_0))
		elif key==KEY_BACKSPACE: _act("erase_digit")
		elif key==KEY_DELETE: _act("reset_amount")
		elif key in [KEY_ENTER,KEY_KP_ENTER]: _act("add_amount")
		elif key in [KEY_F2,KEY_ESCAPE]: _act("back")
		elif key==KEY_F11: _act("fullscreen")
		return
	if key==KEY_L and popup in ["","pause","win","loss","trainer"]:
		_act("levels")
		return
	if popup=="levels":
		var movement := {KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-6,KEY_DOWN:6}
		if movement.has(key):
			var dest: int = level_cursor+movement[key]
			if dest>=0 and dest<=Profile.LAST:
				level_cursor = dest
			queue_redraw()
			return
		if key in [KEY_ENTER,KEY_KP_ENTER]:
			_act("go_level")
			return
	if key in [KEY_LEFT,KEY_RIGHT]:
		var dir := 1 if key==KEY_RIGHT else -1
		match popup:
			"deck","upgrade","skins": _act("seeds"+str(1-plant_page))
			"recipes": _act("recipe_next" if dir>0 else "recipe_prev")
			"guide": guide_page = posmod(guide_page+dir,6)
	if popup=="shop" and key in [KEY_LEFT,KEY_RIGHT]:
		_act("shop_tab"+str(posmod(shop_page+(1 if key==KEY_RIGHT else -1),3)))
		return
	match key:
		KEY_F2:
			if popup in ["trainer","restore_check"]:
				_act("back")
			elif popup in ["","pause"]:
				_act("trainer")
			return
		KEY_F11:
			_act("fullscreen")
			return
		KEY_M:
			_act("music")
			return
	if popup in ["pause","win","loss"] and key==KEY_S:
		_act("stats")
		return
	if (popup=="stats" and key==KEY_S) or (popup=="target" and key==KEY_T):
		_act("back")
		return
	if popup:
		if key == KEY_ESCAPE or (key == KEY_SPACE and popup=="pause"):
			_act("back")
		elif key in [KEY_ENTER,KEY_KP_ENTER]:
			if popup=="win" and run.mode=="practice": _act("levels")
			elif popup=="win" and run.mode!="": _act("arcade")
			elif popup=="win": _act("levels" if run.level==Profile.LAST else "next")
			elif popup=="loss": _act("restart")
			elif popup=="deck": _act("deploy")
			elif popup=="draft":
				if draft.size()==6: _act("expedition")
			elif popup=="target": _act("spawn")
			else: _act("back")
		return
	if not run:
		if key==KEY_SPACE: _act("begin")
		elif key in [KEY_ENTER,KEY_KP_ENTER]: _act("levels")
		return
	match key:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:
			if key-KEY_1<run.hand.size():
				_select(run.hand[key-KEY_1])
		KEY_S: _act("stats")
		KEY_T:
			if run.mode=="lab": _act("targets")
		KEY_Q: _toggle_super()
		KEY_X,KEY_9:
			_select(Run.SHOVEL)
		KEY_ESCAPE:
			if selected>=0 or ultimate:
				ultimate = false
				selected = -1
				carrying = false
			else:
				_act("pause")
		KEY_SPACE,KEY_ENTER:
			_act("pause")
		KEY_F:
			_act("speed")

func _input(event: InputEvent) -> void:
	if run and run.phase==Run.Phase.WIN and popup=="":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_keyboard(event.keycode)
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		pointer = event.position
		if popup=="levels":
			var hovered := action_at(pointer)
			if hovered.begins_with("stage"):
				level_cursor = hovered.trim_prefix("stage").to_int()
	if event is InputEventMouseButton:
		pointer = event.position
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if popup in ["pause","guide","levels","shop","upgrade","treasure","quests","deck","trainer","restore_check","gold","recipes","skins","arcade","draft","design","stats","target"]:
				_act("back")
			else:
				ultimate = false
				selected = -1
				carrying = false
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var id := action_at(pointer)
				if id:
					_act(id)
					carrying = id.begins_with("plant") and selected>=0
				elif run and popup == "":
					if run.collect(pointer):
						return
					if selected>=0:
						_try_place(pointer)
					elif Run.BOARD.has_point(pointer):
						var cell := Run.cell_at(pointer)
						if run.plants.has(cell):
							var p: Dictionary = run.plants[cell]
							_message("%s   生命 %d / %d" % [Run.FUSION_NAMES[p.fusion] if p.has("fusion") else Run.NAMES[p.kind],ceili(p.hp),run.plant_limit(p)])
						else:
							_message("先从上方选一株植物吧")
			elif carrying:
				carrying = false
				if run and not popup and Run.BOARD.has_point(pointer):
					_try_place(pointer)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if run and popup=="" and run.phase==Run.Phase.ACTIVE:
			_set_panel("pause")

func _process(delta: float) -> void:
	clock += delta
	if run and not popup:
		var dt := minf(delta,0.16)*speed
		_tick_fx(dt)
		garden.advance(dt)
		# 短步推进，避免低帧率及倍速时投射物穿过目标。
		while dt > 0.00001:
			var step := minf(dt,1.0/45.0)
			run.tick(step)
			dt -= step
		if run.phase==Run.Phase.WIN:
			if win_delay==0.0:
				selected = -1
				areas.clear()
				toast_time = 0.0
			win_delay += delta
			if win_delay < 0.84:
				queue_redraw()
				return
			_settle()
			_set_panel("win")
		elif run.phase==Run.Phase.LOSS:
			_set_panel("loss")
	var hand := action_at(pointer)!="" or (run!=null and not popup and selected>=0 and Run.BOARD.has_point(pointer))
	if run and not popup and not hand:
		for d in run.drops:
			if d.pos.distance_squared_to(pointer)<1600:
				hand = true
				break
	if hand != _was_hand:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
		_was_hand = hand
	queue_redraw()

func _draw() -> void:
	areas.clear()
	if run:
		_board()
	else:
		_home_art()
	if popup:
		_overlay()
