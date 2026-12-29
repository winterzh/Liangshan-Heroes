extends "verse.gd"
var mirror:={}
var work:={}
var tilted:=false
var stored:=false
var kinds:=[]
var focus:SagaUnit
var remembered:={}
var last:={}
var glyph:=0
var bolts:=0
var used:=[]

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[W] and has("火箭留膛"):
		tilted=false
		offer(W,"火箭留膛",ceili(data.duration*30.),"留膛")

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==Q and mirror and mirror.until>now and at.distance_to(mirror.pos)<=31.:return mirror.center
	if slot==W and has("追魂看门") and live(focus) and ready("越线"):return at.move_toward(focus.position,32.)
	return at

func muzzles(at:Vector2)->Array:
	var list=[]
	for angle in [-.41,.0,.41]:
		list.append(p+direction(p,at).rotated(angle)*maxf(55.,at.distance_to(p)))
	return list

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	at=point_for(slot,at)
	if slot==W:
		kinds=[]
		if tilted:return {"at":at,"r":r*.61}
		if has("三管火铳"):
			var e=eff.duplicate()
			kinds=muzzles(at)
			e.rune_allow=ids(near(at,r+at.distance_to(p)*.5+90.).filter(func(v):return kinds.any(func(pt):return v.position.distance_to(pt)<=r*.66)))
			return {"at":at,"effect":e,"r":r+at.distance_to(p)*.5+35.}
	return {"at":at}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var group=targets(slot,data)
	if slot==Q:
		if has("玉镜折光") and wall(at,41.):_reflect(at,group)
		if take("磨亮余光"):_reflect(at,group)
		if has("强光引信"):
			var z=pick(patches("药屑"),at,data.radius+22.)
			if z:
				remove(z)
				echo(z.pos,49.,.61)
		if has("镜闪避箭"):
			var arrows=hostile_shots()
			if arrows:
				var shot=arrows.front()
				ink("stake",shot.position,13.,14,"steel")
				trip(first_other(shot.position,null,71.))
				shot.queue_free()
		if has("校镜点灯") and group.size()==1:
			var v=group.front()
			if use_mark(v,"校准"):echo(v.position,54.,.74)
			else:mark(v,"校准",156,"gold")
		for v in group:
			if use_mark(v,"镀银"):
				slash_rays(v.position,ray,.75,107.,15.,.48,v,"steel")
				break
	if slot==W:
		if tilted:
			tilted=false
			stored=true
			show("火箭留膛",0,2)
		for pt in kinds:
			beam(p,pt,13,"fire")
			ink("ring",pt,44.,14,"gold")
		if has("强光引信"):zone("药屑",at,12.,97,"fire","orb")
		if has("火箭镀银") and group:
			group.sort_custom(func(x,y):return at.distance_to(x.position)<at.distance_to(y.position))
			mark(group.front(),"镀银",165,"steel")
		for v in group:
			if use_mark(v,"失手"):
				gift()
				break
	if slot==E:
		work=fields(E).back()
		work.last=ids(near(at,work.r))
		work.direction=ray
		if has("落地铜镜"):
			mirror=zone("铜镜",at+ray.orthogonal()*work.r*.71,16.,90,"gold","coin")
			mirror.center=at
		if has("急收机匣"):offer(E,"急收机匣",148,"收匣")
	if slot!=R:last={"slot":slot,"at":at}
	else:
		remembered=last
		bolts=0
		glyph=0
		used=[]
		if has("机匣代手"):zone("机匣",p,16.,180,"steel","stake").left=2
		if has("夜造新器") and remembered:arm("夜造新器",90)

func _reflect(at:Vector2,group:Array)->void:
	var shooter=nearest_shooter(at,168.)
	if not shooter:shooter=closest(at,161.,group[0] if group else null)
	if shooter:
		beam(at,shooter.position,17,"gold")
		strike(shooter,.56)

func recast(slot:int,_at:Vector2)->void:
	if slot==W and u._cast_t>0. and take("火箭留膛"):
		u._cast_t+=.5
		tilted=true
	if slot==E and take("急收机匣") and work and work.t>0.:
		work.t=.0
		if is_instance_valid(work.get("art")):work.art.queue_free()
		arm("飞齿",161)

func attack(v:SagaUnit,_amount:float)->void:
	var ray=direction(p,landed_at)
	if take("飞齿"):pierce(p,landed_at+ray*92.,14.,.63,1,v)
	if stored:
		stored=false
		icons.erase("火箭留膛")
		for i in 2:later(3*i+1,_spare_bolt.bind(v,p))
	if age(R)>=180:return
	glyph+=1
	if glyph==3:
		if has("磨亮余光"):arm("磨亮余光",244)
		if take("夜造新器"):
			match remembered.slot:
				Q:beam(p,remembered.at,14,"gold")
				W:ink("orb",remembered.at,17.,21,"fire")
				E:ink("ring",remembered.at,63.,19,"steel")
			echo(remembered.at,57.,.49)
	for z in patches("机匣"):
		shoot(z.pos,v,.47)
		z.left-=1
		if z.left==0:remove(z)
	if has("匠作连珠") and glyph%4==0 and bolts<3:
		for other in near(p,218.,v):
			if other.entity_id not in used:
				u.fire_followup(other,p,.53)
				bolts+=1
				used.append(other.entity_id)
				break

func _spare_bolt(v,origin:Vector2)->void:
	var goal=v if live(v) and v.position.distance_to(origin)<=252. else closest(origin,252.)
	if goal:u.fire_followup(goal,origin,.38)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if ally==u and reason=="blind" and v in hits[Q]:mark(v,"失手",110,"gold")

func tick()->void:
	if not work or work.t<=0. or now%3:return
	var pack=near(work.pos,work.r)
	if has("追魂看门"):
		for v in pack:
			if v.entity_id not in work.last:
				arm("越线",77)
				focus=v
				break
		work.last=ids(pack)
	if has("机括合围") and work.t<.56 and not work.has("closed"):
		work.closed=true
		for v in side_pair(work.pos,work.direction,work.r):pull(work.pos,44.,v)
	if has("踏簧回手") and not work.has("spring"):
		for v in pack:
			if infantry(v) and not v.is_ranged and live(v._pending_target):
				work.spring=true
				push(v,v.position-work.pos,34.)
				break
