extends "chapter.gd"
## 宋江要挑旗位，吴用要挑落子和点杀时机。编号 4～7。

const CARDS:={
	"song_jiang":[
		["song_fire","烽火连营","火攻与十六米内最近的旗\n连成一道火路，持续三秒。\n旗阵仍然有效。","截断来路"],
		["song_banner","移营换寨","从亲手立下的旗阵中闪避，\n落脚处再立一面异色旗。\n每面原旗只可借用一次。","转守为攻"],
		["song_rally","军前赐酒","替天行道后原地留酒六秒。\n一秒后，圈内首位气血\n不足八成的好汉回复两成。","回身取酒"],
		["song_lead","令旗齐射","大招后八秒，亲手立旗射近敌，\n普攻可点名。目标十五米内\n忠义旗各射一箭，至多三轮。","双旗夹击"]
	],
	"wu_yong":[
		["wu_yong_q","隔岸迷津","智珠留印六秒。再放困雾，\n印上也起雾伤敌封法。\n两雾交叠，定住至多八名小兵。","远近夹击"],
		["wu_yong_e","空城诱敌","闪避时在原地设伏。\n一秒后将附近小兵\n拉回旧位，方便反打。","引敌入伏"],
		["wu_yong_w","草船借箭","困雾后三秒内普攻中招者，\n借箭射向其身边三敌，限一次。\n每箭获5%护盾，持续三秒。","借力打力"],
		["wu_yong_r","请君入瓮","普攻锁阵里的敌人，\n把四周小兵往他身边拉。\n拖入阵的援兵受伤，每阵三次。","围点打援"]
	]
}

const TIMERS:={
	"song_jiang":[[6,"yi_wine_until",180],[7,"yi_volley_until",240,"yi_volley_left"]],
	"wu_yong":[[4,"zhi_seal_until",180],[5,"zhi_lure_until",30],[6,"zhi_borrow_until",90],[7,"zhi_trap_until",120,"zhi_trap_left"]]
}

const WINE_RADIUS:=65.
const MIST_RADIUS:=96.
const LURE_RADIUS:=140.

func cast(g,_run,h:Dictionary,data:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	var at:Vector2=data.target
	match data.id:
		"song_fire":
			if g._has(h,4):
				var banner:=_nearest(g,u,at,256.)
				if not banner.is_empty():_fire_road(g,u,banner.pos,at,data.radius)
		"song_banner":
			if g.b._wards.is_empty():return
			# 实际立旗先于本次施法通知。记编号，不保存带有施法者引用的旗对象。
			var flag:Dictionary=g.b._wards.back()
			if flag.caster!=u or flag.mode!="banner":return
			if g._has(h,5):
				if not s.has("yi_posts"):s.yi_posts={}
				s.yi_posts[flag.aura_id]=g.time+roundi(flag.t*30.)
			if g._has(h,7) and s.get("yi_volley_until",0)>g.time:
				for enemy in g._near(flag.pos,240.):
					if _open(u,flag.pos,enemy.position) and _volley(g,u,s,enemy):break
		"song_rally":
			if not g._has(h,6):return
			s.yi_wine_at=u.position
			s.yi_wine_until=g.time+180
			_sign(g,h,"yi_wine",u.position,WINE_RADIUS,180,true)
		"song_lead":
			if not g._has(h,7):return
			s.yi_volley_until=g.time+240
			s.yi_volley_left=3
		"wu_yong_q":
			if not g._has(h,4):return
			# 点击远处只在本体智珠实际射程内留印，不在水上或隔墙埋伏。
			var origin:Vector2=data.origin
			at=u.map.limit_displacement(origin,origin.move_toward(at,data.effect.len))
			if not _open(u,origin,at):return
			s.zhi_seal_at=at
			s.zhi_seal_until=g.time+180
			_sign(g,h,"zhi_seal",at,MIST_RADIUS,180)
			if g.scene:g.scene.manifest("stone",at,{"caster":u,"contacts":[]})
		"wu_yong_w":
			var victims:={}
			for row in data.contacts:
				if g._living(row.unit):victims[row.unit.entity_id]=true
			if g._has(h,4) and s.get("zhi_seal_until",0)>g.time:
				s.zhi_seal_until=0
				_unsign(g,h,"zhi_seal")
				_mist(g,u,s.zhi_seal_at,data,victims)
			if g._has(h,6):
				s.zhi_victims=victims
				s.zhi_borrow_until=g.time+90 if not victims.is_empty() else 0
		"wu_yong_r":
			if not g._has(h,7):return
			s.zhi_trap_at=at
			s.zhi_trap_radius=data.radius
			s.zhi_trap_until=g.time+roundi(data.effect.dur*30.)
			s.zhi_trap_left=3
			s.zhi_recruits={}

func hit(g,_run,h:Dictionary,foe:SagaUnit,_damage:float,_id:String,basic:bool)->void:
	if not basic:return
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	var at:=foe.position
	if h.key=="song_jiang":
		if g._has(h,7) and s.get("yi_volley_until",0)>g.time and g._living(foe):_volley(g,u,s,foe)
		return
	if g._has(h,6) and s.get("zhi_borrow_until",0)>g.time and s.zhi_victims.has(foe.entity_id):
		var sent:=0
		for other in g._near(at,160.,foe):
			if not _open(u,at,other.position):continue
			_arrow(g,u,at,other,.95)
			sent+=1
			if sent>=3:break
		if sent>0:
			s.zhi_borrow_until=0
			s.zhi_victims.clear()
			u.apply_shield(u.max_hp*.05*sent,3.,"wu_yong_w")
	if g._has(h,7) and s.get("zhi_trap_until",0)>g.time and at.distance_to(s.zhi_trap_at)<=s.zhi_trap_radius:
		s.zhi_trap_left-=1
		if s.zhi_trap_left<=0:s.zhi_trap_until=0
		_tighten(g,u,s,at)

func _tighten(g,u:SagaUnit,s:Dictionary,at:Vector2)->void:
	# 点在阵缘能收援军。原已入阵者不补伤，同一敌人一阵只受一次入阵伤。
	var entrants:=[]
	for pawn in g._near(at,136.):
		if pawn.is_hero or pawn.uninterruptible or pawn.has_meta(&"trial_giant"):continue
		if pawn.position.distance_to(s.zhi_trap_at)<=s.zhi_trap_radius or s.zhi_recruits.has(pawn.entity_id):continue
		entrants.append(pawn)
	g._pull(at,136.,69.,u,"stone")
	var struck:=0
	for pawn in entrants:
		if not g._living(pawn) or pawn.position.distance_to(s.zhi_trap_at)>s.zhi_trap_radius:continue
		s.zhi_recruits[pawn.entity_id]=true
		pawn.take_damage(u.atk*2.,u,false,false,"rune")
		g.b.spawn_impact(pawn.position,true,pawn)
		struck+=1
		if struck>=4:break

func evade(g,_run,h:Dictionary,p:Vector2)->void:
	if not g._has(h,5):return
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="wu_yong":
		s.zhi_lure_until=g.time+30
		s.zhi_lure_at=p
		_sign(g,h,"zhi_lure",p,LURE_RADIUS,30)
		return
	if not s.has("yi_posts"):return
	var flag:=_nearest(g,u,p,130.,"",s.yi_posts)
	if flag.is_empty():return
	s.yi_posts.erase(flag.aura_id)
	# 只读原版旗序。借旗不消耗充能，也不改变下次亲手立旗的颜色。
	var next:=1 if flag.banner_kind=="loyalty" else 0
	g._repeat(u,1,u.position,null,Vector2.INF,(u.slot_cast_sequence(1)+next)%2)
	if g._has(h,3):
		g._flame(u,u.position,92.,2.)
		g._reduce(u,2,2.)

func tick(g,run,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="wu_yong":
		if s.get("zhi_lure_until",0)==g.time:
			s.zhi_lure_until=0
			g._pull(s.zhi_lure_at,LURE_RADIUS,92.,u,"stone")
		return
	if s.has("yi_posts") and g.time%30==0:
		for id in s.yi_posts.keys():
			if s.yi_posts[id]<=g.time:s.yi_posts.erase(id)
	var left:int=s.get("yi_wine_until",0)-g.time
	if left<=0 or left>150:return
	for ally in run.living(run.heroes):
		var hero:SagaUnit=ally.unit
		if hero.hp>=hero.max_hp*.8 or hero.position.distance_to(s.yi_wine_at)>WINE_RADIUS:continue
		if not _open(u,s.yi_wine_at,hero.position):continue
		s.yi_wine_until=0
		_unsign(g,h,"yi_wine")
		hero.heal(hero.max_hp*.2,u,"rune")
		if g.scene:
			g.scene.manifest("jar",s.yi_wine_at,{"caster":u,"phase":"burst","radius":WINE_RADIUS,"delay":.0,"target":null,"healed":[hero],"struck":[]})
		break

func _open(u:SagaUnit,a:Vector2,b:Vector2)->bool:
	return u.map.is_open_world(a) and u.map.is_open_world(b) and u.map._segment_open(a,b)

func _nearest(g,u:SagaUnit,p:Vector2,r:float,kind:="",posts=null)->Dictionary:
	var closest:={}
	for flag in g.b._wards:
		if flag.mode!="banner" or flag.caster!=u or flag.t<=0.:continue
		if not kind.is_empty() and flag.banner_kind!=kind:continue
		if posts!=null and not posts.has(flag.aura_id):continue
		var d:=p.distance_to(flag.pos)
		if d>r or not _open(u,flag.pos,p):continue
		r=d
		closest=flag
	return closest

func _fire_road(g,u:SagaUnit,start:Vector2,end:Vector2,r:float)->void:
	# 每灶直径 68，间距 62。抵达原火场边沿即止，不把四灶堆叠在落点上。
	var length:=start.distance_to(end)
	for i in 4:
		g._flame(u,start.move_toward(end,i*62.),34.,3.)
		if i*62.+34.>=length-r:break

func _volley(g,u:SagaUnit,s:Dictionary,foe:SagaUnit)->bool:
	var fired:=false
	for kind in ["loyalty","righteous"]:
		var flag:=_nearest(g,u,foe.position,240.,kind)
		if flag.is_empty():continue
		# 与原战场 WardFx 的两根旗杆对齐，重叠立旗也能看清两支箭的来路。
		var pole:Vector2=flag.pos+(Vector2(-10.,10.) if kind=="loyalty" else Vector2(10.,-10.))
		if not _open(u,pole,foe.position):continue
		_arrow(g,u,pole,foe,1.)
		fired=true
	if fired:
		s.yi_volley_left-=1
		if s.yi_volley_left<=0:s.yi_volley_until=0
	return fired

func _arrow(g,u:SagaUnit,origin:Vector2,foe:SagaUnit,scale:float)->void:
	# 草船借箭是射手的追射。宋江的旗阵自行放箭，不替旗主触发武器。
	if u.is_ranged:
		u.fire_followup(foe,origin,scale)
		return
	var shot:=SagaProjectile.new()
	g.b.fx_root.add_child(shot)
	shot.position=origin
	shot.setup(u,foe,u.atk*scale)
	if u.key=="song_jiang":shot.launch_height=2.67
	shot.damage_ability_id="rune"
	shot.trait_slots_at_launch=0
	shot.hit_bonus=0.
	shot.hit_slow=0.

func _mist(g,u:SagaUnit,at:Vector2,data:Dictionary,victims:Dictionary)->void:
	# 印放在主雾外可远封敌兵，放在主雾内则定身，不二次结算伤害。至多八名，守将只受伤。
	var contacts:=[]
	for enemy in g._near(at,MIST_RADIUS):
		if not _open(u,at,enemy.position):continue
		var overlap:=victims.has(enemy.entity_id)
		var soldier:bool=not enemy.is_hero and not enemy.uninterruptible and not enemy.has_meta(&"trial_giant")
		if overlap and not soldier:continue
		contacts.append({"unit":enemy,"at":enemy.position})
		if overlap:enemy.apply_root(1.5)
		else:
			if soldier:enemy.apply_silence(1.5)
			enemy.take_damage(float(data.effect.dmg)*(.3+.2*data.rank),u,false,false,"rune")
			if g._living(enemy):victims[enemy.entity_id]=true
		if contacts.size()>=8:break
	if g.scene:
		var echo:=data.duplicate()
		echo.merge({"origin":at,"target":at,"radius":MIST_RADIUS,"contacts":contacts,"repeat":true},true)
		g.b.play_effect.emit("ability",at,echo)

func _sign(g,h:Dictionary,tag:String,at:Vector2,r:float,span:int,jar:=false)->void:
	if not g.scene:return
	_unsign(g,h,tag)
	g._place(h,at,r,span,true,jar)
	var mark:Dictionary=g.markers.back()
	mark.strategist=tag
	# 金绿己方圈压在守将红区之下，交叠时保留危险提示的外缘与倒数。
	mark.ring.shader.render_priority=8

func _unsign(g,h:Dictionary,tag:String)->void:
	for mark in g.markers:
		if mark.get("strategist","")==tag and mark.owner.unit==h.unit:mark.span=0
