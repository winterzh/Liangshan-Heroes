extends "verse.gd"
var scorch:={}
var burned:={}
var footprint:=Vector2.INF
var recent:={}
var first:=true
var fed:=0
var combined:=0
var sentence:={}
var stacks:=0

func _char(v:SagaUnit,life:=48,passable:=true)->void:
	if not live(v):return
	if has("热甲消箭") and not burned.has(v.entity_id):
		burned[v.entity_id]=true
		if burned.size()==3:
			burned.clear()
			arm("热甲消箭",240)
	if not recent.has(v.entity_id):ink("mark",v.position,13.,life,"fire",Vector2.INF,.0,v)
	recent[v.entity_id]=[now+life,passable]

func _hot(v)->bool:
	if not live(v):return false
	return recent.get(v.entity_id,[0])[0]>now or in_fire(v.position) or (sentence and inside(v.position,sentence.zone))

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		fed=0
		for title in ["噬地铺炭","夺命单书"]:
			if has(title):arm(title,360)
		if has("余焰护心"):
			for fire in b._ground_dots:
				if fire.caster!=u or fire.t<=0. or fire.pos.distance_to(p)>87. or not fire.get("ground_fire",false):continue
				fire.t=.0
				if is_instance_valid(fire.get("art")):fire.art.queue_free()
				shield(.072,2.5)
				break
	if slot==W:
		var active_fields=fields(W,b._orbit_zones)
		if not active_fields:return
		scorch=active_fields.back()
		first=true
		combined=0
		footprint=p
		scorch.original=scorch.r
		if has("油火反迎"):arm("油火反迎",300)
		if has("火圈收窄"):
			scorch.blades={"inner":scorch.r,"mute":[false,false]}
			if is_instance_valid(scorch.art):scorch.art.set_meta("blades",scorch.blades)
	if slot!=R:return
	var z=ability_zone(R,data.target,3.)
	if not z:return
	sentence={"zone":z,"judge":null,"joined":false}
	if has("判归炉心"):
		for v in near(z.pos,z.r+23.).filter(infantry):
			if z.pos.distance_to(v.position)>z.r*.6:pull(z.pos,10.,v)
	if has("朱批判斩"):
		sentence.judge=closest(z.pos,z.r)
		if sentence.judge:mark(sentence.judge,"朱批",360,"blood")
	if has("狱火临身") and p.distance_to(z.pos)<31.:
		for v in near(z.pos,z.r+10.):
			if v.position.distance_to(z.pos)>z.r*.6:push(v,direction(z.pos,v.position),26.)
	if has("回堂复判"):later(360,_return.bind(z.pos))
	for v in targets(R,data):
		if live(v) and v.uninterruptible:burn(v.position,41.,1.7)

func _return(at:Vector2)->void:
	if p.distance_to(at)>2.:pierce(at,p,17.,.68,12,null,"fire")

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==W or slot==R:_char(v)

func event(key:String,data:Dictionary)->void:
	if key!="bash" or not data.applied or not has("火星钻甲") or not _hot(data.target_unit):return
	var n=0
	for v in near(data.target,117.,data.target_unit):
		if _hot(v):continue
		beam(data.target,v.position,12,"fire")
		_char(v)
		strike(v,.49)
		n+=1
		if n==2:break

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	var close=p.distance_to(landed_at)
	if first and scorch and scorch.t>0. and close<=scorch.r and _hot(v):
		gift()
		first=false
	if take("噬地铺炭"):
		for side in [-1.,1.]:zone("炭",landed_at+ray.orthogonal()*side*22.,24.,91,"fire","stone")
	if take("夺命单书") and near(p,48.).size()==1:strike(v,.54)
	if has("咽火分刃") and age(Q)<360:
		fed+=1
		if fed==3:
			for angle in [-.63,.63]:pierce(p,p+ray.rotated(angle)*94.,19.,.5,3,v,"fire")
	combined=combined+1 if v.entity_id==previous_enemy else 1
	if has("狱吏勾名") and combined%3==0:
		stacks=stacks+1 if combined>3 else 1
		if stacks==3:
			burn(landed_at,48.,2.)
			stacks=0
			icons.erase("狱吏勾名")
		else:show("狱吏勾名",0,stacks)
	if has("火圈收窄") and scorch and scorch.t>0.:
		scorch.r=scorch.original-maxi(0,mini(4,combined-1))*9.
		scorch.blades.inner=scorch.r
		if is_instance_valid(scorch.art):scorch.art.rad=scorch.r
		if combined>=2 and close<scorch.r*.65:strike(v,.38)

func move(a:Vector2,d:float)->void:
	if not scorch or scorch.t<=0.:return
	if has("火鞋留印") and d>.1 and d<23. and footprint.distance_to(p)>=29.:
		zone("火路",a,27.,45,"fire","mist")
		footprint=p
	if has("火路续刑") and sentence and not sentence.joined and sentence.zone.t>0. and sentence.zone.pos.distance_to(p)<scorch.r+sentence.zone.r:
		sentence.joined=true
		var mid=p.move_toward(sentence.zone.pos,scorch.r)
		var side=direction(p,sentence.zone.pos).orthogonal()*57.
		trail(mid-side,mid+side,"火线",72,17.,"fire")
		for i in [-1.,.0,1.]:burn(mid+side*i,24.,2.4)

func fallen(v:SagaUnit)->void:
	if not has("刀火传刑") or v.faction==u.faction or v.is_hero:return
	var row=recent.get(v.entity_id,[0,false])
	if not row[1] or row[0]<=now:return
	var foe=first_other(v.position,v,92.)
	if foe:
		_char(foe,row[0]-now,false)
		beam(v.position,foe.position,13,"fire")
		b._add_ground_dot(foe.position,.0,u.atk*.31,(row[0]-now)/30.,u,1,foe,1.,.0,"rune")
		b._ground_dots.back().single_target=true

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and infantry(v) and not v.is_ranged and scorch and scorch.t>0. and p.distance_to(v.position)<=scorch.r and take("油火反迎"):
		push(v,v.position-p,31.)

func tick()->void:
	for z in patches("炭"):
		var v=closest(z.pos,z.r)
		if v:
			burn(z.pos,29.,1.36)
			_char(v,41)
			remove(z)
	if now%15==0:
		for z in patches("火路"):
			for v in near(z.pos,z.r):
				if scorch and scorch.t>0. and p.distance_to(v.position)<=scorch.r:continue
				if once("余烬"+str(v.entity_id),15):
					_char(v)
					strike(v,.37)
	if sentence and live(sentence.judge) and sentence.zone.t>0. and not inside(sentence.judge.position,sentence.zone):
		echo(sentence.judge.position,51.,.66)
		sentence.judge=null
	if now%120==0:
		for key in recent.keys():
			if recent[key][0]<=now:recent.erase(key)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and p.distance_to(to)<37. and take("热甲消箭")
