extends "verse.gd"
## 宝刀的削甲有来源和截止时间。提前消耗时只撤去本次新增的部分。
var old:={}
var locked:=[]
var dash:=.0
var blades:=0
var streak:=0
var series:=[]
var last:=0
var pursuit:SagaUnit

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==R:
		old={}
		for v in near(at,r):old[v.entity_id]=[v._def_down,v._def_down_t]
	if slot==W and has("拦路震地"):
		var e=eff.duplicate()
		e.rune_allow=ids(cone(p,-forward(),r*1.5,90.))
		return {"r":r*1.5,"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		dash=.0
		if has("追贼无赦"):arm("追贼无赦",240)
		if has("十字坡前"):zone("镖旗",p,32.,90,"blood","stake").away=false
	if slot==W:
		if has("拦路震地"):ink("sweep",p,data.radius,21,"gold",p-forward()*100.,90.)
		var victims=targets(W,data)
		if has("碎甲震波"):
			for v in victims:
				if not is_instance_valid(v) or v._def_down_t<=0.:continue
				var chief_unit=leader_near(v.position,255.)
				var ray=direction(v.position,chief_unit.position) if chief_unit else forward()
				pierce(v.position,v.position+ray*129.,22.,.6,4,null,"gold")
				break
		if has("碎石拢路"):
			var n=0
			for v in victims:
				if infantry(v) and absf(forward().cross(direction(p,v.position)))>.55:
					pull(p+forward()*41.,42.,v)
					n+=1
					if n==3:break
		if has("肘底生风") and victims.size()==1 and live(victims[0]) and p.distance_to(victims[0].position)<63.:strike(victims[0],.69)
	if slot!=R:return
	var at:Vector2=data.target
	locked=targets(R,data).filter(live)
	locked.sort_custom(func(a,c):return at.distance_to(a.position)<at.distance_to(c.position))
	for v in locked:
		arm("破甲"+str(v.entity_id),450)
	if locked and has("破甲换锋"):offer(R,"破甲换锋",450,"换锋")
	if locked and has("吹毛断发"):mark(locked.front(),"甲缝",450)
	if has("画地为牢"):
		var circle=zone("甲圈",at,data.radius,120,"blood")
		for v in locked:enters(circle,v)
	if has("靠山碎甲") and wall(at,39.):arc(at,direction(at,p),112.,.54,63.)

func recast(slot:int,at:Vector2)->void:
	if slot!=R or not ready("破甲换锋"):return
	for v in locked.filter(live):
		if not take("破甲"+str(v.entity_id)) or v._def_down_t<=0.:continue
		var prior=old.get(v.entity_id,[.0,.0])
		if v._def_down<=8. and v._def_down_t<=15.-age(R)/30.+.1:
			v._def_down_t=maxf(.0,prior[1]-age(R)/30.)
			v._def_down=prior[0] if v._def_down_t>0. else .0
		take("破甲换锋")
		pierce(p,p+direction(p,at)*175.,21.,1.1,2)
		return

func move(_from:Vector2,d:float)->void:
	if has("疾步开刃") and age(Q)<240 and d<18.:
		dash+=d
		if dash>=64.:
			dash-=64.
			blades=mini(2,blades+1)
			show("疾步开刃",0,blades)

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if blades:
		arc(p,ray.rotated(.87 if blades==1 else -.87),94.,.55,43.,v)
		blades-=1
		if blades:show("疾步开刃",0,blades)
		else:icons.erase("疾步开刃")
	if take("斩铁无声"):pierce(landed_at,landed_at+ray*98.,21.,.6,2,v)
	if take("追贼无赦") and chief(v) and near(landed_at,72.,v).is_empty():
		pursuit=v
		arm("追踪",60)
	if use_mark(v,"甲缝"):
		var group=cone(landed_at,ray,134.,51.)
		group.erase(v)
		for other in group.slice(0,3):
			beam(landed_at,other.position)
			soften(other,4.,4.)
			strike(other,.45)
			arm("破甲"+str(other.entity_id),120)
	if has("护纲横刀"):
		if take("护纲横刀"):
			var group=cone(p,-ray,72.,74.).filter(infantry)
			if group:group[0].apply_disarm(.5)
			elif infantry(v):v.apply_disarm(.5)
		elif count("护",3):arm("护纲横刀",360)
	streak=streak+1 if previous_enemy==v.entity_id else 1
	if has("百炼成锋") and streak%3==0:arm("百炼成锋",270)
	if row_for(v).get("boss",false) or v.has_meta(&"trial_giant"):
		if last!=v.entity_id:series=[]
		last=v.entity_id
		series.append(now)
		while series[0]<now-120:series.pop_front()
		if series.size()>=3:
			series=[]
			gift(240)

func fallen(v:SagaUnit)->void:
	if v.faction!=u.faction and v._def_down_t>0. and ready("破甲"+str(v.entity_id)):gift(240)

func event(key:String,data:Dictionary)->void:
	if key!="bash":return
	if live(data.target_unit) and take("百炼成锋"):
		soften(data.target_unit,3.,4.)
		arm("破甲"+str(data.target_unit.entity_id),120)
	if not data.applied:return
	if has("斩铁无声"):arm("斩铁无声",150)
	if has("背负生辰"):
		for z in patches("刀背"):remove(z)
		snare_trace(p-forward()*29.,forward().orthogonal(),41.,96,"刀背")

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot_line(shot,to,"刀背"):return true
	if shot.target==u and has("刀随足动") and age(Q)<30 and origins[Q].distance_to(p)>16. and to.distance_to(p)<33.:
		var a:Vector2=origins[Q]
		if absf(direction(a,shot.launch_point).cross(direction(a,p)))>.48 and once("躲箭",30):
			arc(a,direction(a,shot.launch_point),87.,.58,70.)
			return true
	return false

func tick()->void:
	for z in patches("镖旗"):
		if p.distance_to(z.pos)>54.:z.away=true
		elif z.away and inside(p,z):
			for v in near(p,92.):push(v,v.position-p,45.)
			remove(z)
	for z in patches("甲圈"):
		for v in near(z.pos,z.r+90.):
			if inside(v.position,z):z.seen[v.entity_id]=true
			elif z.seen.erase(v.entity_id):slow(v,.48,1.1)
	if live(pursuit) and ready("追踪") and now%6==0:
		pierce(p,pursuit.position,11.,.26,2,null,"blood")
