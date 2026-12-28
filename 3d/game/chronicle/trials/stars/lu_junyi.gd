extends "verse.gd"
## 旋枪以原生 0.5 秒脉冲计次。主副桩分摊同一次治疗，不另造一份治疗。
var recent:={}
var recovered:=false
var posts:=[]
var turns:=0
var swats:=0
var medicine:=false
var orbit:={}
var rail:={}
var walk:=.0
var lifts:=0
var focus:=-1
var solo:=-1

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:
			recent.clear()
			recovered=false
			turns=0
			swats=0
			arm("盘枪",roundi(data.effect.dur*30))
			if has("枪随步转"):
				var peg:=pick(wards("heal"),p,99.)
				if peg and p.distance_to(peg.pos)>21.:
					orbit={"center":peg.pos,"offset":p-peg.pos,"start":now}
					arm("枪随步转",45)
			if has("回马点睛"):later(90,_last)
		W:
			if not b._wards.is_empty():_plant(b._wards.back())
		R:
			var at:Vector2=data.target
			if has("一柱擎天"):
				var peg:=pick(wards("heal"),at,data.radius)
				if peg:
					var amount:=minf(.1*u.max_hp,peg.heal*ceilf(peg.t/peg.pulse))
					u.apply_shield(amount,4.,skills[W])
					peg.t=0.
					ink("ring",p,23.,21)
			if has("孤锋取帅"):
				var generals:=near(at,data.radius).filter(chief)
				if generals.size()==1:
					solo=generals[0].entity_id
					arm("孤锋取帅",90)
			if has("麒麟残势"):
				ink("stake",data.origin,14.,16,"steel")
				later(15,_shadow.bind(data.origin))
			if has("一棍压营"):
				for v in near(at,data.radius*1.56):
					if at.distance_to(v.position)>data.radius*.7:pull(at,34.,v)

func _plant(primary:Dictionary)->void:
	if primary.caster!=u or primary.mode!="heal":return
	var old:=wards("heal")
	old.erase(primary)
	for peg in old:
		if peg.pos.distance_to(primary.pos)<22.:primary.t=minf(peg.t,primary.t)
		peg.t=0.
	posts=[primary]
	medicine=false
	if has("子午双桩"):
		var other:=plant(W,free_at(p,p-forward()*54.))
		other.t=primary.t
		primary.heal*=.5
		other.heal=primary.heal
		posts.append(other)
		if is_instance_valid(primary.get("art")):primary.art.set_meta(&"ring_opacity",.68)
		if is_instance_valid(other.get("art")):other.art.set_meta(&"ring_opacity",.38)
		beam(primary.pos,other.pos,ceili(primary.t*30.),"jade")
	if has("擎桩挡关"):
		var ray:=direction(p,primary.pos)
		var anchor:Vector2=primary.pos+ray*16.
		if rail:remove(rail)
		rail=zone("桩盾",anchor-ray.orthogonal()*49.,5.,ceili(primary.t*30.),"gold","wall",anchor+ray.orthogonal()*49.)
		rail.left=3
		rail.parent=primary
		show("擎桩挡关",ceili(primary.t*30.),3)

func hit(slot:int,foe:SagaUnit,_damage:float)->void:
	if slot!=Q:return
	var id:=foe.entity_id
	if not recovered and now-recent.get(id,-500) in [14,15,16]:
		recovered=true
		gift()
	recent[id]=now

func _last()->void:
	var caught:=pierce(p,p+forward()*148.,22.,.82,12)
	if caught:mark(caught.back(),"枪尖",90,"steel")

func _shadow(at:Vector2)->void:
	pierce(at,at+(forward() if heading.is_zero_approx() else heading)*94.,18.,.74)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if rail and rail.until>now and rail.parent.t>0. and crosses(shot.position,to,rail.pos,rail.end):
		rail.left-=1
		if rail.left==0:
			remove(rail)
			icons.erase("擎桩挡关")
		else:show("擎桩挡关",rail.until-now,rail.left)
		return true
	if has("旋枪拨矢") and shot.target==u and ready("盘枪") and swats<3 and to.distance_to(p)<=54. and (shot.position-p).dot(forward())>0. and once("拨",30):
		swats+=1
		beam(p,to,9,"steel")
		return true
	return false

func attack(foe:SagaUnit,_damage:float)->void:
	var at:=foe.position
	if solo==foe.entity_id and take("孤锋取帅"):soften(foe,5.,3.)
	if lifts>0:
		lifts-=1
		if lifts:show("走棍带花",0,lifts)
		else:icons.erase("走棍带花")
		strike(foe,.58)
		daze(foe,.22)
	if ready("一棍开门"):
		if focus==foe.entity_id:strike(foe,.34)
		return
	if not critical:return
	if has("棍打浮头") and once("推"+str(foe.entity_id),90):
		var post:=pick(wards("heal"),at)
		if post:pull(post.pos,96.,foe)
	if has("一棍开门"):
		arc(at,direction(p,at),58.,.68,57.,foe)
		arm("一棍开门",60)
		focus=foe.entity_id
	if has("借壁弹棍") and wall(at):
		for signum in [-1.,1.]:pierce(at,at+direction(p,at).orthogonal()*62.*signum,14.,.55,2,foe,"gold")

func evade(_origin:Vector2)->void:
	if not medicine:return
	medicine=false
	icons.erase("随身金创")
	for post in posts:post.t=0.
	var peg:=plant(W,p)
	peg.t=3.
	peg.carried=true
	posts.append(peg)

func order(_name:String,_arg)->void:
	orbit={}
	take("枪随步转")

func move(_before:Vector2,d:float)->void:
	if not has("走棍带花") or not ready("盘枪") or d>=20.:return
	walk+=d
	if walk>=M*4.:
		walk-=M*4.
		lifts=mini(2,lifts+1)
		show("走棍带花",0,lifts)

func tick()->void:
	if orbit and ready("枪随步转"):
		var dest:Vector2=orbit.center+orbit.offset.rotated(PI*minf(1.,float(now-orbit.start)/44.))
		if p.distance_to(dest)>18.:order("",null)
		else:drift(dest)
	if has("盘龙绕柱") and ready("盘枪") and turns==0:
		var peg:=pick(wards("heal"),p,last_cast[Q].radius)
		if peg:
			turns+=1
			ink("ring",peg.pos,3.*M,28,"steel")
			echo(peg.pos,3.*M,.62)
	if rail and rail.parent.t<=0.:
		remove(rail)
		rail={}
		icons.erase("擎桩挡关")
	if posts.size()==2 and posts[0].t>0. and posts[1].t>0. and now%5==0:
		for v in line(posts[0].pos,posts[1].pos,14.):slow(v,.64,.34)
	for i in range(posts.size()-1,-1,-1):
		var post:Dictionary=posts[i]
		if post.t<=0.:
			if has("桩下留痕"):zone("枪环",post.pos,48.,90,"steel")
			posts.remove_at(i)
		elif has("随身金创") and not post.get("carried",false):
			if p.distance_to(post.pos)<96.:post.visited=true
			elif post.get("visited",false) and not medicine:
				medicine=true
				show("随身金创",0,1)
	for hoop in patches("枪环"):
		for v in near(hoop.pos,hoop.r):
			if infantry(v):
				trip(v,.9)
				remove(hoop)
				break
