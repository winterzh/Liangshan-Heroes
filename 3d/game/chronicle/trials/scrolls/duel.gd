extends "chapter.gd"

const CARDS:={
	"lin_chong":[
		["lin_thrust","雪下伏枪","突刺在前方八米布下枪阵。\n每秒刺伤至多六敌，连刺四轮。\n首轮定身一秒。","前路设伏"],
		["lin_sweep","拨箭还弓","架枪后四秒内受到远程攻击，\n向射手和沿途至多三敌还箭。\n每人一次，最多四名射手。","架枪还射"],
		["lin_predator","声东击西","普攻连中一人两次，\n三秒内换人，从旧敌处补枪。\n贯穿两敌，获两秒一成护盾。","转锋连刺"],
		["lin_chrono","回营护阵","点将在出发处留下六秒营圈。\n出圈再折返，自动架枪，\n闪避立刻可用。","突入折返"]
	],
	"hu_sanniang":[
		["hu_sanniang_q","收网擒兵","飞索打将落地半秒后收网。\n把外围小兵拉向落点，\n再震伤圈内至多六敌。","聚敌震击"],
		["hu_sanniang_w","绊马红绫","套索命中后，红绫连住双方。\n四秒内绊倒绳上的其他敌人，\n至多五人，每人一次。","牵线拦敌"],
		["hu_sanniang_e","双刀掠阵","闪避时斩伤沿途至多五敌。\n斩中三人以上，\n自己回复 8% 气血。","穿阵回血"],
		["hu_sanniang_r","连环换将","成功换位后三秒内，\n普攻击杀可刷新乾坤挪移。\n每十五秒限一次。","斩敌换位"]
	]
}

const TIMERS:={
	"lin_chong":[[5,"duel_bow_until",120,"duel_arrows"],[6,"duel_cross_until",90],[7,"duel_camp_until",180]],
	"hu_sanniang":[[5,"duel_rope_until",120,"duel_left"],[7,"duel_swap_until",90]]
}

func cast(g,_run,h:Dictionary,data:Dictionary)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	var a:Vector2=data.origin
	var p:Vector2=data.target
	match data.id:
		"lin_thrust":
			if not g._has(h,4):return
			p=u.map.limit_displacement(a,a.move_toward(p,128.),u.movement_profile)
			g._place(h,p,60.,120,true)
			for wave in range(1,5):g._after(30*wave,h,_spring.bind(u,p,wave))
		"lin_sweep":
			if g._has(h,5):_arm(g,s)
		"lin_chrono":
			if not g._has(h,7):return
			if s.has("duel_camp"):_fold(g,h)
			g._place(h,a,48.,180,true)
			g.markers.back().duel_camp=true
			s.duel_camp_until=g.time+180
			s.duel_camp={"at":a,"away":a.distance_to(u.position)>48.}
		"hu_sanniang_q":
			if not g._has(h,4) or not _open(u,a,p):return
			g._place(h,p,52.,15,true)
			g._after(15,h,_spring.bind(u,p,0))
		"hu_sanniang_w":
			# 天罗地网的四支副索也会延迟命中。只允许本次指向的对手成为红绫另一端。
			if g._has(h,5) and g._living(data.target_unit):s.duel_aim=data.target_unit.entity_id
		"hu_sanniang_r":
			if not g._has(h,7) or data.contacts.is_empty() or data.contacts[0].get("anchored",false):return
			if a.distance_to(u.position)>1. and g.time>=s.get("duel_swap_ready",0):s.duel_swap_until=g.time+90

func _open(u:SagaUnit,a:Vector2,p:Vector2)->bool:
	return u.map._segment_open(a,p,u.movement_profile)

func _spring(u:SagaUnit,p:Vector2,wave:int)->void:
	var g=u.encounter.glyphs
	var spear:=wave>0
	if not spear:g._pull(p,96.,56.,u,"stone")
	var radius:=60. if spear else 52.
	var victims:=[]
	for v in g._near(p,radius):
		if not _open(u,p,v.position):continue
		victims.append(v)
		if wave==1:v.apply_root(1.)
		if victims.size()==6:break
	g.b._do_echo(u,{"dmg":u.atk if spear else 26.,"echo":0.,"_ability_id":"rune"},1.,p,radius,1,victims)

func _arm(g,s:Dictionary)->void:
	s.duel_bow_until=g.time+120
	s.duel_arrows=4
	s.duel_shooters={}

func wounded(g,_run,h:Dictionary,attacker)->void:
	var s:Dictionary=h.state
	if g.time>=s.get("duel_bow_until",0) or not g._living(attacker):return
	var u:SagaUnit=h.unit
	if not attacker.is_ranged or attacker.faction==u.faction or s.duel_shooters.has(attacker.entity_id):return
	var a:=u.position
	var z:Vector2=attacker.position
	if not _open(u,a,z):return
	s.duel_shooters[attacker.entity_id]=true
	s.duel_arrows-=1
	if s.duel_arrows==0:s.duel_bow_until=0
	g._shot(u,attacker)
	var axis:=a.direction_to(z)
	var span:=a.distance_to(z)
	var count:=0
	for v in g._near(a,span,attacker):
		var offset:Vector2=v.position-a
		if offset.dot(axis)<=0. or absf(axis.cross(offset))>20.+v.radius or not _open(u,a,v.position):continue
		g._shot(u,v)
		count+=1
		if count==3:break

func hit(g,run,h:Dictionary,foe:SagaUnit,_damage:float,id:String,basic:bool)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="lin_chong":
		if not basic or not g._has(h,6):return
		# 主击的连续计数随后才更新。起点取上次命中的位置，旧敌已阵亡也能转锋。
		if s.target==foe.entity_id and s.streak>0:
			s.duel_old=foe.position
			s.duel_cross_until=g.time+90
		elif g.time<s.get("duel_cross_until",0):
			s.duel_cross_until=0
			g._after(1,h,_cross.bind(u,s.duel_old,foe.position))
		return
	if id=="hu_sanniang_w" and foe.entity_id==s.get("duel_aim",-1):
		s.erase("duel_aim")
		if foe.hp<=0.:return
		if s.has("duel_rope"):_hide_rope(s.duel_rope)
		s.duel_rope_until=g.time+120
		s.duel_left=5
		s.duel_rope={"id":foe.entity_id,"caught":{}}
	elif basic and foe.hp<=0. and g.time<s.get("duel_swap_until",0):
		s.duel_swap_until=0
		s.duel_swap_ready=g.time+450
		g._reduce(u,3)
		if h==run.leader:run.events.append(["note","连环换将，乾坤挪移可再用"])

func _cross(u:SagaUnit,a:Vector2,p:Vector2)->void:
	if a.distance_to(p)<1. or a.distance_to(p)>260. or not _open(u,a,p):return
	var g=u.encounter.glyphs
	var axis:=a.direction_to(p)
	var skip:={}
	var count:=0
	for v in g._near(a,340.):
		if not g.b._in_capsule(a,axis,260.,24.+v.radius,v.position):continue
		if count>=6 or not _open(u,a,v.position):skip[v.entity_id]=true
		else:count+=1
	# 直线技会把本次真正命中的编号写回。预先屏蔽的隔墙目标不能帮忙凑盾。
	var excluded:=skip.size()
	g._repeat(u,0,p,null,a,0,skip)
	if skip.size()-excluded>=2:u.apply_shield(u.max_hp*.10,2.,"lin_predator")

func evade(g,_run,h:Dictionary,p:Vector2)->void:
	if h.key!="hu_sanniang" or not g._has(h,6):return
	var u:SagaUnit=h.unit
	var z:=u.position
	var span:=p.distance_to(z)
	if span<1. or not _open(u,p,z):return
	var axis:=p.direction_to(z)
	var count:=0
	_beam(g,p,z)
	for v in g._near(p,span+48.):
		if not g.b._in_capsule(p,axis,span,12.+v.radius,v.position) or not _open(u,p,v.position):continue
		v.take_damage(u.atk*.55,u,false,false,"rune")
		g.b.spawn_impact(v.position,true,v)
		count+=1
		if count==5:break
	if count>=3:u.heal(u.max_hp*.08,u,"rune")

func _beam(g,a:Vector2,z:Vector2)->SagaBattle.AbilityBeamFx:
	var beam:=SagaBattle.AbilityBeamFx.new()
	beam.start_w=a
	beam.end_w=z
	beam.position=a
	beam.col=Color("ef557e")
	g.b.fx_root.add_child(beam)
	return beam

func tick(g,run,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if s.has("duel_camp"):
		if g.time>=s.duel_camp_until:
			_fold(g,h)
		elif u.position.distance_to(s.duel_camp.at)>48.:
			s.duel_camp.away=true
		elif s.duel_camp.away:
			_fold(g,h)
			h.dash=0
			g._repeat(u,1,u.position)
			if g._has(h,2):s.wind=g.time+120
			if g._has(h,5):_arm(g,s)
	elif s.has("duel_rope"):
		var rope:Dictionary=s.duel_rope
		var anchor=run._by_id.get(rope.id,{}).get("unit")
		if g.time<s.duel_rope_until and g._living(anchor):_trip(g,u,anchor,s,rope)
		else:s.duel_left=0
		if s.duel_left==0:
			_hide_rope(rope)
			s.erase("duel_rope")
			s.duel_rope_until=0

func _fold(g,h:Dictionary)->void:
	for mark in g.markers:
		if mark.get("duel_camp",false) and mark.owner.unit==h.unit:
			mark.span=0
	h.state.erase("duel_camp")
	h.state.duel_camp_until=0

func _hide_rope(rope:Dictionary)->void:
	if not rope.has("art"):return
	var beam=rope.art.get_ref()
	if is_instance_valid(beam):beam.queue_free()
	rope.erase("art")

func _trip(g,u:SagaUnit,anchor:SagaUnit,s:Dictionary,rope:Dictionary)->void:
	var a:=u.position
	var z:=anchor.position
	var span:=a.distance_to(z)
	if span<1. or not _open(u,a,z):
		_hide_rope(rope)
		return
	var axis:=a.direction_to(z)
	# 同一条红绫随双方移动，不在换位前的位置留下还会绊人的假索。
	var beam=rope.art.get_ref() if rope.has("art") else null
	if not is_instance_valid(beam) or beam.is_queued_for_deletion():
		beam=_beam(g,a,z)
		beam.chain=true
		rope.art=weakref(beam)
	beam.position=a
	beam.start_w=a
	beam.end_w=z
	beam.t=beam.dur*.55
	for v in g.b.units:
		if v==anchor or not g._living(v) or v.faction!=1 or v.uninterruptible or rope.caught.has(v.entity_id):continue
		var offset:Vector2=v.position-a
		var along:=offset.dot(axis)
		if along<=0. or along>=span or absf(axis.cross(offset))>v.radius+3. or not _open(u,a,v.position):continue
		rope.caught[v.entity_id]=true
		v.apply_stun(.8)
		g.b.spawn_impact(v.position,true,v)
		s.duel_left-=1
		if s.duel_left==0:break
