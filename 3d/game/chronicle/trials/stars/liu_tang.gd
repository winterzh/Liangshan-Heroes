extends "verse.gd"
var combo:=0
var swings:=0
var gained:=false
var named:=-1
var scars:=0
var press:=false
var enemy:SagaUnit
var last_line:=[]
var chasing:=-1
var ran:=.0
var carrying:=false

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[R]:
		press=false
		if has("压腕重斫"):offer(R,"压腕重斫",ceili(data.duration*30.),"压腕")

func recast(slot:int,_at:Vector2)->void:
	if slot==R and u._cast_t>0. and take("压腕重斫"):
		press=true
		u._cast_t+=.5
		ink("sweep",p,52.,15,"blood",p+forward()*52.,36.)

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==W and has("让肩分水"):return {"at":free_at(p,p-forward()*M)}
	if slot==R and press:
		var e=eff.duplicate()
		e.dmg*=1.38
		return {"at":free_at(p,p+forward()*22.),"r":r*.69,"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=forward()
	if slot==Q:
		combo=0
		swings=0
		gained=false
		scars=0
		named=-1
		icons.erase("血帖追名")
		arm("抢攻",270)
		carrying=has("传报义信")
		if has("倒持等刀"):arm("倒持等刀",270)
	if slot==W:
		var group=targets(W,data)
		last_line=ids(group)
		if has("兜头横抹"):
			var n=0
			for v in group:
				if infantry(v) and at.distance_to(v.position)>data.radius*.55:
					pull(p+ray*50.+ray.orthogonal()*23.,32.,v)
					n+=1
					if n==4:break
		if has("反手割阵"):arm("反手割阵",90)
		if has("错刃迎击"):arm("错刃迎击",13)
		if has("割袍取记") and group.size()==1:mark(group[0],"赤记",144,"blood")
	if slot==R:
		if press and scars>=3 and ready("抢攻"):
			for v in targets(R,data):
				if v.entity_id!=named:continue
				scars=0
				named=-1
				icons.erase("血帖追名")
				ink("mark",v.position,47.,16,"blood")
				later(15,echo.bind(v.position,47.,.62))
				break
		press=false
		take("压腕重斫")
		if has("顺坡劈竹"):
			for v in hits[R]:
				if is_instance_valid(v) and v.hp<=0. and not v.is_hero:
					later(7,_chop.bind(v.position,ray,2))
					break
		if has("伏刃听雷"):trail(at-ray*29.,at+ray*61.,"雷痕",60,12.,"blood")
		if has("回头救急"):later(30,_return.bind(p,-ray))

func _return(at:Vector2,ray:Vector2)->void:
	ink("sweep",at,71.,12,"steel",at+ray*71.,68.)
	for v in cone(at,ray,71.,68.):slow(v,.53,1.)

func _chop(a:Vector2,ray:Vector2,n:int)->void:
	var z=a+ray*32.
	var group=pierce(a,z,16.,.68,3)
	if n>1 and group.any(func(v):return v.hp<=0. and not v.is_hero):later(7,_chop.bind(z,ray,n-1))

func attack(v:SagaUnit,_damage:float)->void:
	var ray=direction(p,landed_at)
	if take("三步不舍"):
		u.rune_reach=.0
		beam(p,landed_at,10,"steel")
	if take("传报义信"):
		u.apply_atkspeed(1.5,2.,skills[Q])
	if ready("抢攻"):
		swings+=1
		combo=combo+1 if previous_enemy==v.entity_id else 1
		if combo>=3 and not gained:
			gift()
			gained=true
		if swings==3 and has("赤发催刀"):
			ink("sweep",p,81.,12,"blood",landed_at,95.)
			var sides=cone(p,ray,81.,95.).filter(func(other):return other!=v and absf(ray.cross(direction(p,other.position)))>.28)
			for other in sides.slice(0,2):strike(other,.64)
		if take("倒持等刀") and age(Q)>=30 and infantry(v):v.apply_disarm(.5)
		if has("血帖追名"):
			if swings==1:named=v.entity_id
			if named==v.entity_id:
				scars=mini(3,scars+1)
				show("血帖追名",270-age(Q),scars)
				soften(v,scars,2.)
			else:
				named=-1
				scars=0
				icons.erase("血帖追名")
	if take("反手割阵"):
		var group=cone(p,ray,88.,105.).filter(func(other):return other!=v and other.entity_id not in last_line)
		ink("sweep",p,85.,12,"steel",landed_at,105.)
		for other in group.slice(0,2):strike(other,.55)
	if take("听风辨刃") and live(enemy) and enemy.position.distance_to(p)<81.:
		pierce(enemy.position+ray.orthogonal()*29.,enemy.position,11.,.63,1)
	if use_mark(v,"赤记"):
		var rear=cone(v.position,ray,93.,65.)
		rear.erase(v)
		for other in rear.slice(0,2):push(other,ray,35.)
	if has("并肩守刀") and count("并肩",3) and (allies(p,64.,u) or wall(p,39.)):
		var other=first_other(p,null,59.)
		if other:push(other,other.position-p,33.)

func miss(ally:SagaUnit,v:SagaUnit,_reason:String)->void:
	if ally==u and has("听风辨刃") and once("听风",120):
		enemy=v
		arm("听风辨刃",99)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if to.distance_to(p)<=47. and take("错刃迎击"):
		pierce(p,shot.launch_point,19.,.57,2)
		return true
	return false

func move(_from:Vector2,d:float)->void:
	if not has("三步不舍") or d>19. or ready("三步不舍"):return
	var id=int(h.directive.focus.get("id",-1))
	if id!=chasing:ran=.0
	chasing=id
	if id<0:return
	ran+=d
	if ran>=48. and once("追",90):
		u.rune_reach=M
		arm("三步不舍",105)
		ran=.0

func tick()->void:
	if not ready("三步不舍"):u.rune_reach=.0
	if carrying and not ready("抢攻"):
		carrying=false
		var team=allies(p,295.,u)
		if team:
			team[0].apply_atkspeed(1.5,2.,skills[Q])
			beam(p,team[0].position,16,"blood")
		else:arm("传报义信",360)
	for z in patches("雷痕"):
		for v in line(z.pos,z.end,z.r):
			strike(v,.75)
			beam(z.pos,z.end,11,"blood")
			remove(z)
			break
