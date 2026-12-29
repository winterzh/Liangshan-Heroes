extends "verse.gd"
var links_at:={}
var hot:={}
var cut_by:SagaUnit
var pursuing:=false
var compressed:=false
var fires:=0
var dir_last:=Vector2.ZERO
var home:={}
var burning:={}
var warming:=false

func _chained(v:SagaUnit)->bool:
	return marked(v,"火链") or fields(Q).any(func(z):return inside(v.position,z))

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==W and has("绕背抽刀"):
		for v in near(at,49.):
			if not _chained(v) or (at-v.position).dot(direction(p,v.position))<=.0:continue
			var desired=v.position+direction(p,v.position).rotated(.52)*28.
			if b.map.body_open(v.position,desired,u.movement_profile,u.radius):return desired
	return at

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		if has("焰心收绳"):
			var pack=near(at,r+21.).filter(infantry)
			pack.reverse()
			for v in pack.slice(0,3):pull(at,35.,v)
		if has("双环扣腕"):return {"at":at-direction(p,at)*29.,"r":r*.66}
	if slot==W:return {"at":point_for(slot,at)}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		var dot=fields(Q).back()
		var a=at-ray.orthogonal()*66.
		var end=at+ray.orthogonal()*66.
		if has("余焰系足"):
			for pt in [a,end]:zone("火结",pt,19.,90,"fire","orb")
			links_at=trail(a,end,"链",90,14.,"fire")
			links_at.old=ids(group)
		elif has("绳上分焰"):
			zone("火结",at,19.,60,"fire","orb")
		for v in group:mark(v,"火链",90,"fire")
		if has("锁定主将"):
			var captains=group.filter(chief)
			if captains.size()==1:
				mark(captains[0],"链头",90,"blood")
				burning={"target":captains[0],"origin":at,"until":now+90}
		if has("双环扣腕"):
			dot.burn_gate={}
			later(15,_second.bind(at+ray*58.,data.radius,ids(group),dot.burn_gate))
	if slot==W:
		if group.any(_chained):gift()
		if has("一斩挑灯"):
			var focus=pick(patches("火结"),p,58.)
			if focus and links_at:pierce(links_at.pos,links_at.end,20.,.71,5,null,"fire")
			else:burn(p,36.,1.66)
		if has("影落人前"):zone("影",data.origin,23.,60,"fire","mist")
		if take("护体还斩") and live(cut_by):
			beam(p,cut_by.position,13,"fire")
			strike(cut_by,.66)
	if slot==E:
		warming=true
		counters["焰击"]=0
		if has("绳上分焰"):
			hot=pick(patches("火结"),p,262.)
			if hot:
				hot.shield=true
				ink("ring",hot.pos,30.,hot.until-now,"gold")
		if has("护焰化刃"):offer(E,"护焰化刃",150,"影斩")
		elif has("破罩燎原"):offer(E,"破罩燎原",150,"散罩")
	if slot==R:
		fires=0
		pursuing=true
		compressed=false
		dir_last=u._charge_dir
		if has("残烬归家"):home=zone("烬标",p,17.,100,"fire","orb")
		if has("焚舟断路"):offer(R,"焚舟断路",ceili(u._charge_t*30.),"短蓄")

func _second(at:Vector2,r:float,hit_ids:Array,ticks:Dictionary)->void:
	var pack=near(at,r).filter(func(v):return v.entity_id not in hit_ids)
	variant(Q,at,{"rune_allow":ids(pack),"radius":r})
	var row=fields(Q).back()
	row.burn_gate=ticks
	for v in pack:mark(v,"火链",90,"fire")

func _remove()->void:
	warming=false
	take("护焰化刃")
	take("破罩燎原")

func guard(v,_amount:float,broken:bool,id:String)->void:
	if id!=skills[E]:return
	if has("护体还斩") and live(v):
		cut_by=v
		arm("护体还斩",30)
	if broken:_remove()

func recast(slot:int,at:Vector2)->void:
	if slot==R:
		if take("焚舟断路") and u._charge_t>0.:
			compressed=true
			u._charge_t+=.5
			u._charge_dash*=.58
		elif take("残烬归家"):
			if b.map.is_open_world(home.pos):
				beam(p,home.pos,14,"fire")
				drift(home.pos)
			remove(home)
	if slot==E and u._shield_ability==skills[E] and u._shield>0.:
		if take("护焰化刃"):
			var fraction=u._shield/maxf(u._shield_peak,1.)
			u._shield*=.5
			arc(p,direction(p,at),92.,.74*fraction,69.)
			if has("破罩燎原"):offer(E,"破罩燎原",floori(u._shield_t*30.),"散罩")
		elif take("破罩燎原"):
			drop_shield(skills[E])
			_remove()
			echo(p,91.,.61)
			for v in near(p,91.):push(v,v.position-p,46.)

func attack(v:SagaUnit,_amount:float)->void:
	var ray=direction(p,landed_at)
	for z in patches("影"):
		pierce(z.pos,p+ray*61.,17.,.56,3,null,"fire")
		remove(z)
	if take("煨火藏锋"):trail(landed_at+ray*59.,landed_at,"火痕",48,16.,"fire")
	if warming and has("煨火藏锋"):
		if previous_enemy!=v.entity_id:counters["焰击"]=0
		if count("焰击",3):arm("煨火藏锋",142)

func tick()->void:
	if warming and (u._shield<=0. or u._shield_ability!=skills[E]):_remove()
	if pursuing and u._charge_t<=0.:
		if has("带火撞营") and warming and fires<3 and p.distance_to(origins[R])>36.+fires*47.:
			fires+=1
			burn(p,23.,1.54)
		if u._charge_dash<=0.:
			pursuing=false
			if home:offer(R,"残烬归家",90,"归烬")
			if has("残红分身"):pierce(p,origins[R],15.,.65,1,null,"fire")
			if compressed:
				ink("sweep",p,98.,16,"fire",p+dir_last*51.,174.)
				for v in near(p,98.):
					if v.position.distance_to(p)>=38.:strike(v,.65)
	if now%3:return
	if burning and burning.until>now and live(burning.target) and now%9==0:beam(burning.origin,burning.target.position,10,"fire")
	if links_at and links_at.until>now:
		for v in line(links_at.pos,links_at.end,links_at.r):
			if infantry(v) and not v.entity_id in links_at.old:
				trip(v)
				remove(links_at)
				break
	for z in patches("火痕"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):strike(v,.5)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if hot and hot.until>now and hot.shield and distance(hot.pos,shot.position,to)<=33.:
		hot.shield=false
		return true
	return false
