extends "res://adventure.gd"
## 植物衣橱。预览只改变当前弹窗，按下购买或换装按钮才写入存档。
const Finery := preload("res://art/finery.gd")
const FABRICS := Profile.SKIN_NAMES
const FABRIC_CARD := ["d6edb7","d9daff","ffe4a3"]
const FABRIC_INK := ["286747","493977","87401f"]
var skin_kind := 0
var skin_style := 1
var _weather_far := PackedVector2Array()
var _weather_near := PackedVector2Array()
var _weather_accents := PackedVector2Array()


func _flower(kind: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	var s: int = profile.skins[kind] if kind>=0 and kind<profile.skins.size() else 0
	_outfit(kind,s,p,zoom,t,power)


func _outfit(k: int, s: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if k>=20:
		Eclipse.plant(self,k,p,zoom,t,power,s)
	elif s==0:
		super._flower(k,p,zoom,t,power)
	else:
		Finery.dressed(self,k,s,p,zoom,t,power)


func _fusion_flower(id: int, p: Vector2, zoom: float, t: float, power: float=0.0) -> void:
	if id>=4:
		Eclipse.fusion(self,id,p,zoom,t,power)
	else:
		Finery.fusion(self,id,p,zoom,t,power)


func _skin_shot(k: int, p: Vector2, t: float) -> void:
	if k<0 or k>=profile.skins.size():
		return
	var s: int = profile.skins[k]
	if s==0:
		return
	var tint := Color("bcd8ff") if s==1 else Color("ffe370")
	var phase := t*9+k
	var end := p+Vector2(-27,3*sin(phase))
	var spark := p+Vector2(-14,6*cos(phase))
	var tip := p-Vector2(6,0)
	draw_line(end,tip,Color("9466df99") if s==1 else Color("ff982eb3"),5.2,true)
	if s==1:
		draw_multiline(PackedVector2Array([end,tip,
			spark-Vector2(3,0),spark+Vector2(3,0),spark-Vector2(0,4.5),spark+Vector2(0,4.5),
			end-Vector2(2,0),end+Vector2(2,0),end-Vector2(0,3),end+Vector2(0,3)]),tint,1.9,true)
	else:
		draw_multiline(PackedVector2Array([end,tip,
			spark-Vector2(2.1,0),spark+Vector2(2.1,0),
			end-Vector2(1.8,0),end+Vector2(1.8,0)]),tint,3.1,true)


func _weather_fx(weather: int, t: float) -> void:
	if weather!=1 and weather!=2:
		return
	var rain := weather==1
	# 每帧分远近两层批量绘制，避免为每滴雨创建节点。位置由时间决定，暂停后保持静止。
	draw_rect(Rect2(0,210,1440,570),Color("32528620") if rain else Color("c5f0ff26"))
	var far_count := 82 if rain else 61
	var near_count := 36 if rain else 32
	_weather_far.resize(far_count*2)
	_weather_near.resize(near_count*2)
	for n in range(far_count+near_count):
		var near_view := n>=far_count
		var speed_y := (484.0 if near_view else 334.0) if rain else (67.0 if near_view else 37.0)
		var speed_x := -speed_y*0.23 if rain else 11.0
		var x := fposmod(n*157.19+speed_x*t+(0.0 if rain else 15.0*sin(t*1.3+n*2.1)),1440.0)
		var y := 216+fposmod(n*83.079+t*speed_y*(1+0.04*(n%5)),536.0 if rain else 558.0)
		var p := Vector2(x,y)
		var d := Vector2(-4.3,19.0) if near_view else Vector2(-2.5,10.5)
		if not rain:
			d = Vector2(0.15,1.8) if near_view else Vector2(0.1,1.2)
		if near_view:
			var j := 2*(n-far_count)
			_weather_near[j] = p
			_weather_near[j+1] = p+d
		else:
			_weather_far[n*2] = p
			_weather_far[n*2+1] = p+d
	draw_multiline(_weather_far,Color("caebff69") if rain else Color("f6ffff8c"),1.2 if rain else 1.85,true)
	draw_multiline(_weather_near,Color("deffff9b") if rain else Color("f5ffffdd"),1.8 if rain else 3.4,true)
	_weather_details(rain,t)


func _weather_details(rain: bool, t: float) -> void:
	if rain:
		_weather_accents.resize(9*12*2)
		for n in 9:
			var age := fposmod(t*1.6+n*0.618,1.0)
			var p := Vector2(40+fposmod(n*643+floorf(t*1.6+n*0.618)*93,1360.0),241+fmod(n*173.8,505.0))
			var radius := Vector2(2+age*10,0.6+age*3.2)
			var prev := p + Vector2(radius.x,0)
			for j in 12:
				var index := (12*n+j)*2
				var point := p+Vector2.RIGHT.rotated((j+1)*TAU/12.0)*radius
				_weather_accents[index] = prev
				_weather_accents[index+1] = prev.lerp(point,1.0-age*age)
				prev = point
	else:
		_weather_accents.resize(8*6)
		for n in 8:
			var p := _weather_near[n*8]
			var length := 3.6+sin(n+t*2.4)
			for j in 3:
				var axis := Vector2.UP.rotated(j*PI/3.0+t*0.5+n)*length
				var index := (n*3+j)*2
				_weather_accents[index] = p-axis
				_weather_accents[index+1] = p+axis
	draw_multiline(_weather_accents,Color("d9ffff88") if rain else Color("f6ffffbe"),1.2,true)



func _skin_action(id: String) -> bool:
	if popup!="skins" or not id.begins_with("skin_"):
		return false
	if id.begins_with("skin_pick_"):
		var n := id.trim_prefix("skin_pick_")
		if n.is_valid_int() and int(n)>=0 and int(n)<Plants.NAMES.size():
			skin_kind = int(n)
			feedback_until = 0
	elif id.begins_with("skin_style_"):
		var n := id.trim_prefix("skin_style_")
		if n.is_valid_int() and int(n)>=0 and int(n)<FABRICS.size():
			skin_style = int(n)
			feedback_until = 0
	elif id=="skin_apply":
		_equip_outfit()
	else:
		return false
	areas.clear()
	queue_redraw()
	return true


func _equip_outfit() -> void:
	var k := skin_kind
	var s := skin_style
	if not profile.ranks[k]:
		_tip("先解锁%s，再来换装。" % Plants.NAMES[k])
		return
	if profile.skins[k]==s:
		return
	var owned := profile.owns_skin(k,s)
	if not owned and profile.coins<Profile.SKIN_COST:
		_tip("还差 %d 金币，完成任务或通关后再来吧。" % (Profile.SKIN_COST-profile.coins))
		return
	profile.refresh_day()
	var coins_before: int = profile.coins
	var worn_before: int = profile.skins[k]
	var mask_before: int = profile.owned_skins[k]
	var progress_before: Array = profile.daily_progress.duplicate()
	var changed := profile.wear_skin(k,s) if owned else profile.buy_skin(k,s)
	if not changed:
		return
	if not store.save(profile):
		profile.coins = coins_before
		profile.skins[k] = worn_before
		profile.owned_skins[k] = mask_before
		profile.daily_progress = progress_before
		_tip("存档写入失败，本次更换已取消，金币已保留。")
		return
	if owned:
		_tip("%s 已换上「%s」。" % [Plants.NAMES[k],FABRICS[s]])
	else:
		_tip("已为%s解锁「%s」并换上，花费 %d 金币。" % [Plants.NAMES[k],FABRICS[s],Profile.SKIN_COST])


func _overlay() -> void:
	if popup!="skins":
		super._overlay()
		return
	areas.clear()
	draw_rect(Rect2(0,0,1440,900),Color("0c3027a9"))
	_panel(1320,790,"植物衣橱")
	wallet(104,87)
	var total := 0
	for mask in profile.owned_skins:
		total += int((mask&1)!=0)+int((mask&2)!=0)
	star(Vector2(1041,109),17)
	label("皮肤收藏   %d / %d" % [total,2*Plants.NAMES.size()],1152,108,21,TEAL)
	_wardrobe_grid()
	_wardrobe_preview()
	box(Rect2(104,757,1226,57),TEAL,19)
	var note := "选一株植物，再点右侧皮肤试穿。每款皮肤单独解锁，换装不会改变战斗属性。"
	label(feedback if feedback_until>clock else note,717,784,20,GOLD if feedback_until>clock else CREAM)


func _wardrobe_grid() -> void:
	_plant_tabs(106,157,616)
	for k in range(plant_page*15,plant_page*15+15):
		var x := 106+(k%5)*126
		var y := 239+floori((k%15)/5.0)*170
		var r := Rect2(x,y,112,130)
		areas["skin_pick_"+str(k)] = r
		var locked: bool = profile.ranks[k]==0
		var active := skin_kind==k
		if r.has_point(pointer):
			y -= 3
			r.position.y = y
		if active:
			box(r.grow(5),Color("f3a731"),21)
		var color := Color(PLANT_COLORS[k]).lerp(Color("e8e5d4"),0.71 if locked else 0.06)
		tile(r,color,Color("c5a062"),17,4,TEAL if active else INK)
		_flower(k,Vector2(x+56,y+91),0.88,clock+k)
		label(Plants.NAMES[k],x+56,y+108,19,INK)
		if locked:
			icon("lock",Vector2(x+16,y+17),0.48)
		elif active:
			ring(Vector2(x+16,y+17),11,TEAL)
			icon("check",Vector2(x+16,y+17),0.43,CREAM)
		for s in [1,2]:
			var p := Vector2(x+67+15*s,y+16)
			if profile.owns_skin(k,s):
				ring(p,5.8,Color("b08bff") if s==1 else Color("ffb336"),Color("49335a") if s==1 else BROWN,1.8)
				ring(p-Vector2(1,-0.5),1.7,CREAM)


func _wardrobe_preview() -> void:
	var k := skin_kind
	var s := skin_style
	var owned := profile.owns_skin(k,s)
	var locked: bool = profile.ranks[k]==0
	var worn: bool = profile.skins[k]==s and not locked
	var ready := not locked and not worn and (owned or profile.coins>=Profile.SKIN_COST)
	box(Rect2(746,149,585,585),Color("f5e5bc"),26,Color("cbaa68"),2)
	_preview_stage(k,s)
	for i in 3:
		var x := 764+186*i
		var r := Rect2(x,496,175,119)
		areas["skin_style_"+str(i)] = r
		if r.has_point(pointer):
			r = shift(r,-2)
		if i==s:
			box(r.grow(5),Color("ed9d36"),20)
		tile(r,Color(FABRIC_CARD[i]),Color("c49869"),16,4)
		_outfit(k,i,Vector2(x+88,r.position.y+82),0.88,clock+0.6*i)
		label(FABRICS[i],x+88,r.position.y+99,18,Color(FABRIC_INK[i]))
		if not locked and profile.skins[k]==i:
			ring(Vector2(x+22,r.position.y+20),12,TEAL)
			icon("check",Vector2(x+22,r.position.y+20),0.45,CREAM)
		elif i!=0 and not profile.owns_skin(k,i):
			icon("lock",Vector2(x+20,r.position.y+21),0.5,Color(FABRIC_INK[i]))
	var info := "已拥有，可随时切换" if owned else "仅解锁当前植物的皮肤"
	var caption := "换上皮肤" if owned else "解锁并换上"
	if locked:
		info = Plants.source(k)+"后可换装"
		caption = "植物未解锁"
	elif worn:
		caption = "已装备"
	elif not ready:
		caption = "金币不足"
	if owned or locked:
		label(Plants.NAMES[k]+" · "+FABRICS[s],887,663,21,INK)
	else:
		coin(Vector2(828,660),17.5)
		label("%d 金币" % Profile.SKIN_COST,905,660,23,BROWN)
	label(info,887,697,17,TEAL,false)
	option("skin_apply",Rect2(1023,648,285,58),caption,"check" if worn else "",ready,23,ready)


func _preview_stage(k: int, s: int) -> void:
	var night := s==1
	var sky := Color(["a1e5ef","373563","ffd387"][s])
	var turf := Color(["82bd69","6756a0","eaa354"][s])
	var light := Color(["cef0a5","9183ce","ffdc78"][s])
	var paper := CREAM if night else Color(FABRIC_INK[s])
	box(Rect2(760,163,557,311),sky,20,Color(FABRIC_INK[s]),2)
	# Distant trees at the sides leave the centre clear for the selected plant.
	for i in 4:
		var x := 826+126*i
		var y := 363+12*sin(4.3*i)
		var leaf_color := Color(["71c690","544b8b","f9b458"][s])
		ring(Vector2(x+4,y),55,leaf_color)
		ring(Vector2(x+30,y-31),35,leaf_color)
		ring(Vector2(x+66,y+4),41,leaf_color)
	box(Rect2(763,375,551,96),turf,17)
	for i in 6:
		var x := 791+i*87
		ring(Vector2(x,382),27,turf)
		ring(Vector2(x+31,393),35,turf)
		glint(Vector2(x+29,437+12*sin(i*3)),4,light)
	if night:
		ring(Vector2(866,251),37,Color("ffe68a"))
		ring(Vector2(878,238),34,sky)
		for i in 16:
			var p := Vector2(792+fmod(i*83.3,480.0),216+fmod(i*51.3,106.0))
			glint(p,2.9+1.45*sin(clock*2+i),Color("fff6c9"))
	else:
		ring(Vector2(856,249),40,Color("fff3b9"))
		for i in 2:
			var center := Vector2(853+351*i,268+i*10)
			ring(center,21,Color("fff9e1"))
			ring(center+Vector2(-22,5),16,Color("fff9e1"))
			ring(center+Vector2(23,6),14,Color("fff9e1"))
			box(Rect2(center-Vector2(36,1),Vector2(72,21)),Color("fff9e1"),10)
		if s==2:
			for i in 3:
				draw_set_transform(Vector2(1188+(i%2)*33,346+i*19))
				poly([-20,0,-10,-17,10,-17,20,0,10,17,-10,17],Color("ffdf86"),Color("bd6d32"),2)
				draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var left: bool = side==-1
		leaf(Vector2(1039+222*side,444),1.18,(-1.54 if left else -0.04),light)
		leaf(Vector2(1039+222*side,444),0.86,(0.23 if left else -1.93),light)
	draw_set_transform(Vector2(1039,433),0,Vector2(1,0.22))
	ring(Vector2.ZERO,143,light)
	draw_set_transform(Vector2.ZERO)
	label(Plants.NAMES[k]+" · "+FABRICS[s],1039,197,26,paper)
	var impulse := maxf(0.0,1.0-fposmod(clock,3.1)/0.46)
	_outfit(k,s,Vector2(1039,431),2.34,clock,impulse)
