extends "verse.gd"
var beads:=0
var victim:SagaUnit
var contacts:=[]
var extended:=false
var streak:=0
var returning:={}

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[R] and has("平地惊雷"):
		extended=false
		offer(R,"平地惊雷",ceili(data.duration*30.),"蓄雷")

func point_for(slot:int,at:Vector2)->Vector2:
	if slot!=R or not has("雷球归穴"):return at
	for z in patches("电径"):
		if distance(at,z.pos,z.end)>21.:continue
		var best=at
		var total=0
		var people=near(at,119.)
		for candidate in people:
			var amount=people.filter(func(v):return v.position.distance_to(candidate.position)<67.).size()
			if amount>total:
				best=candidate.position
				total=amount
		return at.move_toward(best,M)
	return at

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q and has("对心引爆"):
		var outs=near(p,r+24.).filter(infantry)
		outs.reverse()
		for v in outs.slice(0,3):pull(p,32.,v)
	if slot==W and has("左右引雷"):
		var e=eff.duplicate()
		e.rune_line=[]
		for s in [-1.,1.]:
			var end=p+direction(p,at).rotated(s*.28)*144.
			var n=0
			for v in line(p,end,17.):
				if v.entity_id not in e.rune_line and b.map._segment_open(p,v.position):
					e.rune_line.append(v.entity_id)
					n+=1
					if n==2:break
		return {"effect":e}
	if slot==R:
		var e=eff.duplicate()
		if extended:e.dist+=32.
		return {"at":point_for(slot,at),"effect":e,"r":r*(.74 if extended else 1.)}
	return {}

func _power()->void:
	if not has("剑下存雷"):return
	if count("雷",3):
		beads=mini(3,beads+1)
		show("剑下存雷",0,beads)

func hit(_slot:int,_v:SagaUnit,_d:float)->void:_power()

func _leave()->void:
	for z in patches("残影"):
		if not z.get("shell",false):continue
		echo(z.pos,63.,.61)
		remove(z)

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		if has("电影待发") or has("空影挡箭") or has("摄魂引影"):
			var z=zone("残影",p,33.,60,"thunder","orb")
			z.shell=has("电影待发")
			z.absorb=has("空影挡箭")
		if has("电剑烙印"):
			var v=closest(p,data.radius)
			if v:
				mark(v,"雷印",177,"thunder")
				counters[str(v.entity_id)]=0
	if slot==W:
		contacts=ids(group) if group.size()>=2 else []
		var tip=free_at(p,p+ray*data.effect.len)
		for s in [-1.,1.] if data.effect.has("rune_line") else [.0]:
			var end=tip if s==.0 else free_at(p,p+ray.rotated(s*.28)*144.)
			if has("雷球归穴") or s!=.0:trail(p,end,"电径",85,12.,"thunder")
		if has("摄魂引影"):
			for line_hit in data.contacts:
				for z in patches("残影"):
					if distance(z.pos,line_hit.origin,line_hit.at)<z.r and once("亮弧",16):
						beam(z.pos,line_hit.at,16,"thunder")
						strike(line_hit.unit,.6)
		if has("近身夺械") and group.size()==1 and data.contacts[0].origin.distance_to(p)<61.:later(46,strike.bind(group[0],.7))
		if has("沿墙取势") and wall(tip,31.):
			for v in near(tip,82.):
				if infantry(v) and not v in group and b.map._segment_open(tip,v.position):
					beam(tip,v.position,13,"thunder")
					pull(tip,56.,v)
					strike(v,.48)
					break
	if slot==R:
		extended=false
		_leave()
		if beads:
			beam(data.origin,p,15,"thunder")
			for i in beads:later(i*4+1,home_attack.bind(null,data.origin,400.,.44))
		if has("负荷倾泻"):
			var people=near(p,144.)
			for i in maxi(1,beads):
				if people:shoot(p,people[i%people.size()],.66 if beads else .41)
		beads=0
		icons.erase("剑下存雷")
		if has("来去无踪"):
			returning=zone("原点",data.origin,20.,60,"thunder")
			offer(R,"来去无踪",60,"回点")

func recast(slot:int,_at:Vector2)->void:
	if slot!=R:return
	if take("平地惊雷") and u._cast_t>0.:
		extended=true
		u._cast_t+=.5
	elif take("来去无踪"):
		if b.map.is_open_world(returning.pos) and b.map._segment_open(p,returning.pos):
			beam(p,returning.pos,14,"thunder")
			drift(returning.pos)
		remove(returning)

func attack(v:SagaUnit,_amount:float)->void:
	_power()
	if v.entity_id in contacts:
		gift()
		contacts=[]
	if has("跨步带电") and live(victim) and v!=victim and p.distance_to(victim.position)<235.:
		var z=trail(victim.position,landed_at,"雷线",60,12.,"thunder")
		z.old=ids(line(z.pos,z.end,z.r))
	streak=streak+1 if victim==v else 1
	victim=v
	if has("雷鸣识将") and chief(v) and streak==2:mark(v,"落雷",120,"thunder")
	if has("三尺惊雷") and streak%3==0:
		var next=closest(landed_at,104.,v)
		if next:
			beam(landed_at,next.position,12,"thunder")
			strike(next,.59)
	if marked(v,"雷印") and count(str(v.entity_id),2):
		use_mark(v,"雷印")
		zap(landed_at,.59)

func evade(_origin:Vector2)->void:_leave()

func tick()->void:
	if now%2:return
	for z in patches("雷线"):
		for v in line(z.pos,z.end,z.r):
			if v.entity_id not in z.old and enters(z,v):trip(v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	for z in patches("残影"):
		if z.absorb and distance(z.pos,shot.position,to)<=z.r:
			z.absorb=false
			return true
	return false
