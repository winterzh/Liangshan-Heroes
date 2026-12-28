extends "verse.gd"
var tip:=Vector2.INF
var start_dir:=Vector2.ZERO
var ranks:=0
var monkeys:=[]
var copies:=[]
var center:=Vector2.ZERO
var reach_steps:=0

func before(slot:int,_at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==Q and has("齐眉探海"):
		var e=eff.duplicate()
		e.rune_starts=e.len*.5
		return {"effect":e}
	if slot==W:start_dir=forward()
	return {}

func cast(slot:int,data:Dictionary)->void:
	var a:Vector2=data.origin
	var ray=direction(a,data.target)
	if slot==Q:
		tip=a+ray*data.effect.len
		var group=targets(Q,data)
		if has("齐眉探海"):
			var ankle=a.lerp(tip,.667)
			later(6,pierce.bind(ankle,tip,33.,.43,5))
		if has("飞来一棍"):later(14,_back.bind(tip,a,ids(group)))
		if has("长棍赶羊"):
			var sides=[]
			for v in line(a,tip,67.):
				var side=signf(ray.cross(v.position-a))
				if not infantry(v) or side in sides or side==0.:continue
				sides.append(side)
				var mid=Geometry2D.get_closest_point_to_segment(v.position,a,tip)
				push(v,mid-v.position,minf(26.,mid.distance_to(v.position)))
		if has("起手画龙") and group:mark(group.front(),"龙纹",90,"gold")
		if has("越棍升龙"):trail(a,tip,"棍路",90,14.,"gold")
	if slot==W:
		take("换气")
		if a.distance_to(p)>=4.*M:arm("换气",900)
		if has("撑棍退步") and start_dir.dot(ray)<.0:pierce(p,p+start_dir*126.,19.,.58)
		if has("猿回树梢"):
			zone("立棍",a,14.,60,"gold","stake")
			offer(W,"猿回树梢",60,"回棍")
		if has("翻身扫叶"):arm("翻身扫叶",90)
		if has("齐跃压阵"):
			var team=monkeys.filter(live)
			team.sort_custom(func(l,r):return l.position.distance_to(a)<r.position.distance_to(a))
			if team:
				team[0].position=free_at(p,p+ray*56.)
				pierce(p,team[0].position,21.,.49,4)
		for z in patches("棍路"):
			if crosses(a,p,z.pos,z.end,10.):
				remove(z)
				for v in arc(p,ray,91.,.53,69.):push(v,ray,17.)
				break
	if slot!=R:return
	monkeys=[]
	for row in data.contacts:
		if live(row.unit) and row.unit.summoner_entity==u.entity_id:monkeys.append(row.unit)
	if has("以假代真") and monkeys:offer(R,"以假代真",480,"换位")
	if has("拔纹作兵") and ranks:
		copies=monkeys.slice(0,ranks)
		ranks=0
		icons.erase("九纹开背")
		icons.erase("拔纹作兵")
	if not (has("独点将台") or has("四方棍门")):return
	center=tip if has("独点将台") and tip.is_finite() and b.map.is_open_world(tip) else p
	var nodes=[]
	for i in monkeys.size():
		var monkey:SagaUnit=monkeys[i]
		var at=free_at(center,center+Vector2.RIGHT.rotated(PI*.25+i*PI*.5)*66.)
		monkey.position=at
		monkey.order_stop()
		monkey.set_stance(SagaUnit.STANCE_HOLD)
		nodes.append(at)
	if has("四方棍门") and nodes.size()>=3:
		for i in nodes.size():zone("棍门",nodes[i],9.,180,"gold","rope",nodes[(i+1)%nodes.size()])
	later(180,_release.bind(monkeys.duplicate()))

func _release(group:Array)->void:
	for v in group.filter(live):
		v.set_stance(SagaUnit.STANCE_AGGRO)
		v.order_amove(p)

func _back(z:Vector2,a:Vector2,out:Array)->void:
	for v in pierce(z,a,32.,.47,8):
		if v.entity_id in out:slow(v,.39,.71)

func recast(slot:int,at:Vector2)->void:
	if slot==W and take("猿回树梢"):
		for z in patches("立棍"):
			if b.map.is_open_world(z.pos):
				beam(p,z.pos)
				u.position=z.pos
			remove(z)
	if slot==R and ready("以假代真"):
		var group=monkeys.filter(live)
		group.sort_custom(func(l,r):return at.distance_to(l.position)<at.distance_to(r.position))
		if not group:return
		take("以假代真")
		var a=p
		u.position=group[0].position
		group[0].position=a
		for spot in [p,a]:zone("棍影",spot,32.,15,"gold","mark")

func outgoing(_v:SagaUnit,amount:float,_source:String,basic:bool,crit:bool)->float:
	if basic and crit and ready("翻身扫叶"):return amount/maxf(1.,1.8+u.crit_mult_bonus)
	return amount

func attack(v:SagaUnit,_damage:float)->void:
	if take("换气"):gift()
	var ray=direction(p,landed_at)
	if critical:
		if take("翻身扫叶"):arc(p,ray,80.,.71,180.)
		if has("猴王指路") and live(v):
			mark(v,"金圈",60)
			for monkey in monkeys.filter(live):
				monkey.set_stance(SagaUnit.STANCE_AGGRO)
				monkey.order_attack(v)
			later(60,_release.bind(monkeys.duplicate()))
	if has("棍端挑灯"):
		if take("棍端挑灯"):push(v,ray,26.)
		elif p.distance_to(landed_at)>u.strike_reach(v)*.75:
			reach_steps+=1
			if reach_steps>=2:
				reach_steps=0
				arm("棍端挑灯",150)
		else:reach_steps=0
	if use_mark(v,"龙纹"):
		var next=closest(landed_at,109.,v)
		if next:
			beam(landed_at,next.position,11,"gold")
			strike(next,.44)
			mark(next,"龙纹",maxi(1,90-age(Q)),"gold")
	for monkey in copies.filter(live):
		beam(monkey.position,landed_at,11,"gold")
		strike(v,.5)
	copies=[]
	if not has("九纹开背") and not has("拔纹作兵"):return
	if ranks>=3 and has("九纹开背"):
		ranks=0
		icons.erase("九纹开背")
		for i in 3:later(2+i*4,pierce.bind(p,p+ray*103.,16.,.31,3))
	if count("纹",3):
		ranks=mini(ranks+1,3)
		show("九纹开背" if has("九纹开背") else "拔纹作兵",0,ranks)

func tick()->void:
	for z in patches("棍门"):
		var enemies=line(z.pos,z.end,z.r).filter(infantry)
		if enemies:
			trip(enemies[0],.6)
			remove(z)
	for z in patches("棍影"):
		for v in near(z.pos,z.r):
			if enters(z,v):strike(v,.46)
