extends RefCounted
## 修改器事务。只在校验、备份和原子写入均成功后，界面才会切换存档对象。
const Profile := preload("res://profile.gd")
const Plants := preload("res://plants.gd")
const MAX_ADD := 9999999
const ACTIONS := ["clear","unlock","max","coins","cards","gear","restore"]
var current: String
var original: String
var previous: String
var message := ""

func _init(folder: String = "user://") -> void:
	current = folder.path_join("orchard.cfg")
	original = folder.path_join("orchard-before-trainer.cfg")
	previous = folder.path_join("orchard-before-restore.cfg")

func _encode(p: Profile, refresh: bool=false) -> ConfigFile:
	var data := ConfigFile.new()
	# 快照和比较不更改输入对象。读入副本时再按本地日期刷新任务。
	p.write(data,refresh)
	return data

func _commit(file: String, data: ConfigFile) -> bool:
	var path := ProjectSettings.globalize_path(file)
	var temp := path+".tmp"
	if data.save(temp)!=OK:
		return false
	var check := ConfigFile.new()
	if check.load(temp)!=OK or check.encode_to_text()!=data.encode_to_text():
		return false
	return DirAccess.rename_absolute(temp,path)==OK

func save(p: Profile) -> bool:
	return _commit(current,_encode(p,true))

func has_backup() -> bool:
	return FileAccess.file_exists(original)

func _snapshot(file: String, p: Profile) -> bool:
	var data := _encode(p)
	var code := data.encode_to_text().sha256_text()
	data.set_value("backup","sha256",code)
	data.set_value("backup","time",Time.get_datetime_string_from_system(false,true))
	return _commit(file,data)

func _verified() -> ConfigFile:
	var data := ConfigFile.new()
	if data.load(original)!=OK or not data.has_section_key("backup","sha256"):
		return null
	var code := str(data.get_value("backup","sha256"))
	data.erase_section("backup")
	if data.encode_to_text().sha256_text()!=code or data.get_value("garden","version",0)!=4:
		return null
	return data

func backup_time() -> String:
	var data := ConfigFile.new()
	if has_backup() and data.load(original)==OK:
		return str(data.get_value("backup","time","")).left(16)
	return ""

func ensure_backup(p: Profile) -> bool:
	# 首次启用辅助也保护进度，因为战斗结算会自动记录奖励。
	if has_backup():
		if _verified()!=null:
			return true
		message = "备份未通过校验，操作已取消。原文件已保留。"
		return false
	if FileAccess.file_exists(current):
		var existing := ConfigFile.new()
		if existing.load(current)!=OK or not existing.has_section("garden"):
			message = "无法读取原存档，操作已取消。"
			return false
	if not _snapshot(original,p):
		message = "备份写入失败，请检查存档目录的写入权限。"
		return false
	return true

func _restore(p: Profile) -> Profile:
	var source := _verified()
	if source==null:
		message = "未找到可用备份，当前存档未变。"
		return null
	var restored := Profile.new()
	restored.read(source)
	if not _snapshot(previous,p) or not save(restored):
		message = "恢复失败，当前存档和原备份均已保留。"
		return null
	# 恢复后下一次使用重新备份，避免回退到更早的一轮进度。
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(original))!=OK:
		message = "已恢复，但旧备份无法移除。请检查存档目录。"
	else:
		message = "已恢复原进度并关闭战斗辅助。"
	return restored

func change(p: Profile, action: String, amount: int=10000) -> Profile:
	if action=="coins" and (amount<1 or amount>MAX_ADD or p.coins>9223372036854775807-amount):
		message = "金额超出范围，金币未改变。"
		return null
	if action not in ACTIONS:
		message = "没有此操作。"
		return null
	if action=="restore":
		return _restore(p)
	var before := _encode(p)
	var next := Profile.new()
	next.read(before)
	match action:
		"clear":
			var progress := next.daily_progress.duplicate()
			var first := 0
			for i in range(Profile.LAST+1):
				if next.stars[i]==0:
					next.award(i,3)
					first += 1
				else:
					next.stars[i] = 3
			next.unlocked = Profile.LAST
			next.daily_progress = progress
			message = "%d 关已全部三星！补发 %d 关首通奖励，金币 +%d。" % [next.stars.size(),first,next.coins-p.coins]
		"unlock":
			for k in range(next.ranks.size()):
				next.ranks[k] = maxi(next.ranks[k],1)
			message = "已解锁全部 %d 种植物，战前选卡时可以自由搭配。" % next.ranks.size()
		"max":
			next.ranks.fill(Plants.MAX_LEVEL)
			next.evolved.fill(true)
			for n in next.cards:
				next.wild += n
			next.cards.fill(0)
			message = "%d 种植物已满级进化，剩余专属卡已转为通用强化卡。" % next.ranks.size()
		"coins":
			next.coins += amount
			message = "金币 +%d，当前余额 %d。" % [amount,next.coins]
		"cards":
			next.wild += 100
			message = "通用强化卡 +100，可在强化页升级或进化植物。"
		"gear":
			for j in range(1,next.bag.size()):
				next.bag[j] = maxi(next.bag[j],next.ranks.size()-next.equipped.count(j))
			message = "三种装备已各补齐 %d 件，包含已穿戴的装备。" % next.ranks.size()
	if _encode(next).encode_to_text()==before.encode_to_text():
		message = "已经达成，存档和奖励均未改变。"
		return null
	if not ensure_backup(p):
		return null
	if not save(next):
		message = "存档写入失败，当前进度未变。"
		return null
	return next
