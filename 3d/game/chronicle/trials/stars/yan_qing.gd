extends "verse.gd"
var cloak:=false
var hold:=0
var leaving:={}
var landing:={}
var ambush:=-1

func _inside(z:Dictionary,pt:Vector2)->bool:
	return inside(pt,z) and (not z.has("lane") or absf(z.lane.cross(pt-z.pos))>=9.)

func smoke(at:Vector2,r:float)->Dictionary:
	var pack=near(at,r)
	if has("孤灯藏客") and pack.size()==1:
		at=pack[0].position
		r*=.62
	return {"at":at,"r":r}

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==W and has("燕掠肩头"):
		var ray=direction(p,at)
		for v in near(at,49.):
			if ray.dot(at-v.position)>1.:return free_at(v.position,v.position+ray*31.)
	return at

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var place=smoke(at,r)
		at=place.at
		r=place.r
		var e=eff.duplicate()
		if has("燕子双巷"):
			var ray=direction(p,at)
			e.rune_allow=ids(near(at,r).filter(func(v):return absf(ray.cross(v.position-at))>=9.))
		return {"effect":e,"at":at,"r":r}
	if slot==W:return {"at":point_for(slot,at),"effect":eff.duplicate()}
	return {}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var z=zone("烟门",data.target,data.radius,75,"mist","mist")
		var pack=near(z.pos,z.r)
		z.entered=inside(p,z)
		if has("孤灯藏客") and pack.size()==1:z.following=pack[0]
		if has("燕子双巷"):
			z.lane=direction(p,z.pos)
			for s in [-1.,1.]:
				var line_at=z.pos+z.lane.orthogonal()*s*10.
				var fog=trail(line_at-z.lane*z.r,line_at+z.lane*z.r,"巷",75,6.,"mist")
				if not z.has("lanes"):z.lanes=[]
				z.lanes.append(fog)
		if has("烟门引客"):later(30,_collapse.bind(z))
	if slot==W:
		var origin:Vector2=data.origin
		if has("归燕回梁"):
			offer(W,"归燕回梁",60,"折回")
			landing=zone("燕影",origin,20.,60,"jade","mist")
		if cloak and u._invis_t>0.:
			cloak=false
			for z in patches("烟门"):
				if inside(p,z):
					data.effect.rune_hide=true
					for trace in z.get("lanes",[]):remove(trace)
					remove(z)
					break
		if has("错身解腕"):
			for shot in hostile_shots():
				if distance(shot.position,origin,p)<=21.:
					var enemy=closest(shot.position,161.)
					if enemy:
						shoot(shot.position,enemy,.61)
						shot.queue_free()
						break
		if has("燕尾穿针"):later(16,_return.bind(p,origin,ids(targets(W,data))))
	if slot==R:
		hold=0
		cloak=has("踏烟无声")
		if has("留衣脱身"):fake(p,1.,2,112.)

func _return(a:Vector2,z:Vector2,skip:Array)->void:
	beam(a,z,13,"steel")
	for v in line(a,z,23.):
		if v.entity_id not in skip:strike(v,.63)

func _collapse(z:Dictionary)->void:
	if z.until<=now:return
	var group=near(z.pos,z.r+15.).filter(infantry)
	group.reverse()
	for v in group.slice(0,3):pull(z.pos,28.,v)
	z.r*=.84
	ink("ring",z.pos,z.r,14,"mist")

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("归燕回梁"):
		beam(p,landing.pos,9,"jade")
		drift(landing.pos)
		remove(landing)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if has("反扯衣襟") and infantry(v):
		for z in patches("烟门"):
			if _inside(z,v.position) and not z.has("snatched"):
				z.snatched=true
				pull(z.pos,z.r,v)
				break
	if ally==u and has("浪子借力") and reason=="evade" and once("抛",120):arm("浪子借力",102)

func event(key:String,data:Dictionary)->void:
	if key=="ambush":ambush=data.target_unit.entity_id

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if take("过肩换剑"):
		beam(landed_at+ray*34.,landed_at,13,"blood")
		strike(v,.45)
	if has("背襟留红"):
		if ray.dot(facing(v))>.18:mark(v,"衣襟",140,"blood")
		elif ray.dot(facing(v))<-.18 and use_mark(v,"衣襟"):soften(v,4.,3.)
	if infantry(v) and take("浪子借力"):push(v,ray.orthogonal(),51.)
	if ambush==v.entity_id:
		leaving={"point":landed_at,"ray":ray,"until":now+130}
		ambush=-1
		if take("等风一剑"):pierce(p,p+ray*126.,12.,.75,4,v)
		if has("飞燕剪尾"):
			arc(p,ray,62.,.56,45.,v)
			ink("sweep",p,57.,13,"blood",p-ray*57.,51.)
			for other in cone(p,-ray,57.,51.):soften(other,3.,2.)
	if critical and not v.is_hero and v.hp<=0. and has("连环摘帽"):
		for other in near(landed_at,150.):
			if infantry(other) and under(other.position,"烟门"):
				beam(landed_at,other.position,9,"steel")
				strike(other,.68)
				break

func move(a:Vector2,d:float)->void:
	if d>.05:
		hold=0
		take("等风一剑")
		if leaving and leaving.until>now and leaving.ray.dot(p-leaving.point)>=32.:
			gift()
			leaving={}
	for z in patches("烟门"):
		if live(z.get("following")) and now-z.at<60:z.pos=z.following.position
		if z.get("left",false):continue
		if inside(p,z):z.entered=true
		elif z.entered or (d>.1 and distance(z.pos,a,p)<z.r):
			z.left=true
			if has("燕子双巷"):
				ink("mist",p,36.,33,"mist")
				for foe in near(p,36.):foe.apply_blind(.84)
			if has("过肩换剑"):arm("过肩换剑",116)

func tick()->void:
	if u._invis_t>0. and has("等风一剑"):
		hold+=1
		if hold==30:arm("等风一剑",ceili(u._invis_t*30.)+15)
	elif u._invis_strike_pending<=0. and u._invis_t<=0.:take("等风一剑")
