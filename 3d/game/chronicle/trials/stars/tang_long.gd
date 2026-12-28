extends "verse.gd"
## 钩人沿飞行轨迹逐步碰撞；钩地按身体半径截断。余轮、沿墙转角与钩点消费均只认本人。
var wheel:={}
var hooks:={}
var return_to:=Vector2.INF
var rigid:=false
var anchor:=Vector2.INF
var ratio:=1.
var stash:=0
var last_rope:=-1
var forger
var scraped:={}
var bend:=Vector2.INF
var trailhead

func landing(at:Vector2)->Dictionary:
	var goal=p.move_toward(at,200.)
	var end=free_at(p,goal)
	var middle=end
	if has("壁上走索") and goal.distance_to(end)>2.:
		var turn=direction(p,at)
		var tangent=Vector2.DOWN if not b.map.body_open(end,end+Vector2(signf(turn.x)*3.,.0),u.movement_profile,u.radius) else Vector2.RIGHT
		if tangent.dot(turn)<0.:tangent=-tangent
		end=free_at(middle,middle+tangent*minf(43.,goal.distance_to(middle)))
	return {"middle":middle,"to":end}

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=W:return {}
	var path=landing(at)
	var e=eff.duplicate()
	e.clear_path=true
	bend=path.to
	return {"at":path.middle,"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var a:Vector2=data.origin
	if slot in [Q,W] and has("索下藏甲"):
		if last_rope>=0 and last_rope!=slot and once("炼甲",30):arm("索下藏甲",135)
		last_rope=slot
	if slot==Q:
		hooks={}
		if has("长钩运轮"):trailhead=ink("coin",p,14.,25,"steel")
	if slot==W:
		if u.encounter!=null and p.distance_to(bend)>1.:
			var team=targets(slot,data)
			for v in line(p,bend,18.):
				if v not in team:strike(v,.47)
			beam(p,bend,11,"steel")
			u.position=bend
		if has("穿扣回身"):
			return_to=p.move_toward(a,M)
			for z in patches("铁扣"):
				if minf(distance(z.pos,a,data.target),distance(z.pos,data.target,p))<27.:
					return_to=z.pos
					remove(z)
					break
			offer(W,"穿扣回身",55,"穿扣回身")
		if has("熔铁拖痕"):
			trail(a,data.target,"熔铁",60,16.,"fire")
			if p!=data.target:trail(data.target,p,"熔铁",60,16.,"fire")
		if has("脱架余轮") and _works():
			zone("余轮",a,63.,42,"steel","ring")
			arm("缩轮",42)
		if a.distance_to(p)>=3.*M and take("收索"):gift(180)
	if slot==R:
		wheel=b._orbit_zones.back()
		wheel.full=wheel.r
		anchor=Vector2.INF
		rigid=false
		scraped={}
		if has("卸轮离轴"):offer(R,"卸轮离轴",ceili(wheel.t*30.),"放锯定转")
		if has("铁屑满炉") and stash:
			for i in stash:
				var end=p+direction(a,data.target).rotated((i-(stash-1)*.5)*.61)*149.
				pierce(p,end,14.,.47,2)
		if has("甲片入轮") and stash:
			arm("甲片入轮",55,stash)
			ratio=1.+.09*stash
		stash=0
		icons.erase("铁屑满炉")

func _works()->bool:
	return not wheel.is_empty() and wheel.t>0.

func _center()->Vector2:
	return anchor if rigid else p

func hook_step(shot:Dictionary,delta:float)->SagaUnit:
	var span=minf(shot.len-shot.traveled,delta*shot.speed)
	var start=shot.pos
	var hit=_trace(start,shot.dir,span,shot.width*.5,near(start,span+67.),{})
	shot.pos=hit.pos
	shot.traveled+=hit.d
	if is_instance_valid(trailhead):trailhead.position=g.scene.region.world(hit.pos)
	if _works() and has("链锯试锋") and not shot.get("cut",false):
		var at=_center()
		if distance(at,p,hit.pos)<=wheel.r and hit.pos.distance_to(at)>=wheel.r:
			shot.cut=true
			pierce(hit.pos,hit.pos+shot.dir*67.,17.,.51,1,null,"steel")
	if hit.wall:
		if has("钩嵌石缝") and not shot.get("slid",false):
			shot.slid=true
			shot.pos-=shot.dir*1.
			shot.dir=shot.dir.orthogonal()
			shot.len=shot.traveled+M
		else:shot.traveled=shot.len
	if hit.foe:
		hooks[hit.foe.entity_id]=hit.foe.position
		if has("试锋留扣"):zone("铁扣",hit.foe.position,15.,120,"gold","coin")
		if has("长钩运轮"):
			ink("ring",hit.pos,53.,22,"steel")
			for v in near(hit.pos,53.,hit.foe):strike(v,.51)
	elif shot.traveled>=shot.len and has("折钩格矢"):trail(hit.pos,p,"铁匣",19,14.,"steel")
	return hit.foe

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==Q and v.entity_id in hooks and hooks[v.entity_id].distance_to(v.position)>.5:arm("收索",157)
	if slot==R and has("独锯开甲") and _works() and near(_center(),wheel.r).size()==1:
		scraped[v.entity_id]=scraped.get(v.entity_id,0)+1
		if scraped[v.entity_id]%3==0:soften(v,3.,2.5)

func recast(slot:int,at:Vector2)->void:
	if slot==W and take("穿扣回身"):
		beam(p,free_at(p,return_to),11,"steel")
		drift(return_to)
	if slot==R and _works() and ready("卸轮离轴"):
		rigid=not rigid
		anchor=free_at(p,p+direction(p,at)*2.*M) if rigid else Vector2.INF
		offer(R,"卸轮离轴",ceili(wheel.t*30.),"收回锯轮" if rigid else "放锯定转")
		_track()

func _track()->void:
	wheel.shift=_center()-p
	wheel.r=wheel.full*(.67 if ready("缩轮") else 1.)*(ratio if ready("甲片入轮") else 1.)
	if is_instance_valid(wheel.get("art")):
		wheel.art.rad=wheel.r
		wheel.art.set_meta(&"orbit_offset",wheel.shift)
		wheel.art.set_meta(&"saw",true)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot_line(shot,to,"铁匣"):
		stash=mini(3,stash+1)
		show("铁屑满炉",0,stash)
		return true
	return shot.target==u and take("索下藏甲")

func hurt(v,_value:float,_id:String,basic:bool)->void:
	if basic and live(v) and not v.is_ranged and has("以锤当砧") and count("挨刀",3):
		forger=v
		arm("以锤当砧",109)

func attack(v:SagaUnit,_d:float)->void:
	if (has("铁屑满炉") or has("甲片入轮")) and count("炉火",3):
		stash=mini(stash+1,3)
		show("铁屑满炉",0,stash)
	if take("以锤当砧") and live(forger):shoot(v.position,forger,.54)
	if take("靠炉磨甲"):arc(landed_at,direction(p,landed_at),63.,.52,53.,v)
	if has("靠炉磨甲") and wall(p,31.) and p.distance_to(landed_at)<52. and count("炉旁",3):arm("靠炉磨甲",129)

func tick()->void:
	if _works():_track()
	else:take("卸轮离轴")
	for z in patches("熔铁"):
		var enemies=line(z.pos,z.end,z.r).filter(infantry)
		if enemies:
			venom(enemies[0],1.2,.55)
			b._ground_dots.back().ignited=true
			ink("orb",enemies[0].position,12.,14,"fire")
			for part in patches("熔铁"):remove(part)
			break
	for z in patches("余轮"):
		for v in near(z.pos,z.r):
			if enters(z,v):strike(v,.5)
