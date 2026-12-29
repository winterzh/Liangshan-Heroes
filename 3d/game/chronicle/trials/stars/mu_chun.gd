extends "verse.gd"
var caught
var pulled:=[]
var first:={}
var latch:={}
var last_foe
var assault:=false
var pole:=Vector2.RIGHT
var partner
var assist:=0
var pressures:={}
var streak:=0
var taps:=0
var elbows
var palm:=[]
var shared:={}

func point_for(slot:int,at:Vector2)->Vector2:
	if slot!=Q or not has("揽袖救场"):return at
	var friends=allies(p,201.,u)
	var pivot=p if not friends else friends.front().position
	for v in near(pivot,220. if not friends else 81.):
		if infantry(v) and p.distance_to(v.position)<217. and b.map._segment_open(p,v.position):return v.position
	return at

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	at=point_for(slot,at)
	pole=direction(p,at)
	var e=eff.duplicate()
	latch=_trace(p,pole,e.len,.0,[],{})
	if has("布带挂墙") and latch.wall:
		e.rune_line=ids(line(p,latch.pos,e.width*.5).filter(func(v):return b.map._segment_open(p,v.position)))
	return {"at":at,"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var group=targets(slot,data)
		caught=null
		pulled=[]
		streak=0
		for c in data.contacts:
			if not live(c.unit):continue
			if c.origin.distance_to(p)>c.at.distance_to(p)+.5:pulled.append(c.unit)
			if infantry(c.unit) and (not caught or c.origin.distance_to(p)<first.origin.distance_to(p)):
				caught=c.unit
				first=c
		if has("小擒拿手") and group.size()==1:mark(group.front(),"腕印",119,"gold")
		if caught and has("过肩翻身"):offer(Q,"过肩翻身",42,"背摔")
		elif caught and caught in pulled and has("迎身顶膝"):
			mark(caught,"落地",45,"jade")
		elif not group and latch.wall and has("布带挂墙"):
			ink("rope",p,5.,90,"jade",latch.pos)
			offer(Q,"布带挂墙",90,"收布")
	if slot==W:
		assault=true
		if has("布影架桥"):snare_trace(p,direction(p,data.target).orthogonal(),52.,83,"布影","jade","rope")
	if slot==E:
		assist=0
		palm=[]
		pressures={}
		var team=allies(p,187.,u)
		partner=team.front() if team else null
		if has("靠山短打") and not b.map.is_open_world(p-forward()*32.):arm("靠山短打",210)
		if has("两肋助拳"):arm("两肋助拳",210)
	if slot==R:
		taps=0
		shared={}
		last_foe=null
		arm("连拳",180)
		if has("扯回拳桩"):arm("扯回拳桩",180)
		if has("收拳一寸"):offer(R,"收拳一寸",179,"收势直拳")

func recast(slot:int,at:Vector2)->void:
	if slot==Q:
		if take("布带挂墙"):drift(p.move_toward(latch.pos,29.))
		if take("过肩翻身") and infantry(caught) and caught.position.distance_to(p)<83.:
			var dest=p-pole*32.
			if b.map.body_open(caught.position,dest,caught.movement_profile,caught.radius):
				ink("rope",caught.position,4.,17,"jade",dest)
				caught.position=dest
				mark(caught,"落地",75,"jade")
			else:ink("ring",caught.position,18.,12,"steel")
			strike(caught,.6)
	if slot==W and take("蹬壁再跃"):
		var side=u._charge_dir.orthogonal()
		if (at-p).dot(side)<0.:side=-side
		var dest=free_at(p,p+side*32.)
		pierce(p,dest,18.,.49)
		drift(dest)
	if slot==R and take("收拳一寸") and take("连拳"):
		var power=clampf(u._temp_atkspeed_t*.16,.3,1.)
		finish_fury(R)
		take("反身双肘")
		pierce(p,p+direction(p,at)*141.,22.,power)

func event(key:String,_data:Dictionary)->void:
	if key=="wall" and assault and has("蹬壁再跃"):offer(W,"蹬壁再跃",53,"沿墙再跃")

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==W and has("迎身顶膝") and use_mark(v,"落地"):
		for x in side_pair(v.position,u._charge_dir,72.,v):
			beam(v.position,x.position,11,"jade")
			strike(x,.49)

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and ready("连拳") and has("反身双肘") and live(v) and not v.is_ranged and forward().dot(v.position-p)<0. and once("背肘",60):
		elbows=v
		arm("反身双肘",63)

func _help(v:SagaUnit)->void:
	if take("两肋助拳"):pierce(p,v.position+direction(p,v.position)*64.,15.,.44,3)

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and actor==partner:_help(v)

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if pulled:
		streak=(streak+1 if v.entity_id==previous_enemy else 1) if v in pulled else 0
		if streak==2:
			pulled=[]
			gift()
	if use_mark(v,"腕印"):soften(v)
	if age(E)<210:
		assist+=1
		if assist==2 and not live(partner):_help(v)
		if take("靠山短打"):pierce(p,p+ray*112.,22.,.53,5)
		if take("缠布借劲"):
			var other=first_other(landed_at,v,89.)
			if other:
				pull(landed_at,47.,other)
				beam(landed_at,other.position,13,"jade")
				strike(other,.43)
		if has("缠布借劲") and assist<=3:
			if v not in palm:palm.append(v)
			if palm.size()==3:arm("缠布借劲",210-age(E))
		if has("拳眼认穴"):
			var id=v.entity_id
			var side=facing(v).cross(p-v.position)
			if side*pressures.get(id,.0)<0.:
				pressures.erase(id)
				echo(v.position,35.,.67)
			else:pressures[id]=side
	if not ready("连拳"):return
	taps+=1
	if last_foe!=v and infantry(last_foe) and take("扯回拳桩"):pull(p,27.,last_foe)
	last_foe=v
	if take("反身双肘") and live(elbows) and p.distance_to(elbows.position)<73.:strike(elbows,.61)
	if has("围布开阵") and taps<=3:
		var a=p+ray.rotated(taps*TAU/3.)*57.
		var z=p+ray.rotated((taps+1)*TAU/3.)*57.
		trail(a,z,"拳布",87,11.,"jade").seen=shared

func tick()->void:
	if assault and u._charge_t<=0. and u._charge_dash<=0.:
		assault=false
		if has("一进一退"):
			for v in cone(p,-u._charge_dir,78.,84.).filter(infantry):
				if not v in hits[W]:
					push(v,v.position-p,32.)
					strike(v,.54)
					break
	for z in patches("拳布"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):slow(v,.62,1.1)
