extends "verse.gd"
## 盾撞和滚地沿用实墙与原冲刺，反弹共用原命中表。
var route:=[]
var paid:=false
var rolling:=false
var bounced:=false
var path:=[]
var last_sound:=-99

func pipes(at:Vector2)->Array:
	var ray=direction(p,at)
	var lanes=[]
	for angle in ([.0,-.27,.27] if has("三孔齐鸣") else [.0]):
		var dir=ray.rotated(angle)
		var z=_trace(p,dir,180. if angle==.0 else 135.,.0,[],{})
		lanes.append({"to":z.pos,"dir":dir,"wall":z.wall,"r":10. if has("三孔齐鸣") else 22.})
	return lanes

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q:
		route=pipes(at)
		if has("三孔齐鸣") or has("穿林回音"):
			e.rune_line=[]
			for l in route:e.rune_line.append_array(ids(line(p,l.to,l.r)))
	if slot==W:
		e.push_to_wall=true
		if has("顺坡推盾") and not heading.is_zero_approx():e.rune_push=heading
	if slot==R and has("长音破阵"):
		e.windup+=.5
		e.dist-=64.
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var group=targets(slot,data)
	if slot==Q:
		var axis=route.front()
		if not paid and group.any(func(v):return use_mark(v,"碰壁")):
			paid=true
			gift()
		for l in route:
			if l!=axis:beam(p,l.to,10,"steel")
		if has("穿林回音"):
			for screen in patches("盾立"):
				var cross=Geometry2D.segment_intersects_segment(p,axis.to,screen.pos,screen.end)
				if cross==null:continue
				var lane=direction(screen.pos,screen.end)
				# 盾牌作为一次性回音面，不写入地图碰撞，也不会给同一目标补第二次乱刺。
				remove(screen)
				for side in [-1.,1.]:
					var edge=free_at(cross,cross+lane*side*52.)
					beam(cross,edge,12,"steel")
					for target in line(cross,edge,12.):
						if target in group or not b.map._segment_open(cross,target.position):continue
						strike(target,.44)
						group.append(target)
						break
				break
		if has("穿林回音") and axis.wall:
			var normal=_normal(axis.to-ray,ray*5.)
			var flank=normal.orthogonal()
			for side in [-1.,1.]:
				var end=axis.to+flank*side*M
				beam(axis.to,end,12,"steel")
				for v in line(axis.to,end,11.):
					if infantry(v) and v not in group:
						strike(v,.44)
						group.append(v)
						break
		if has("笛声赶羊"):
			for v in side_pair(p,ray,175.):
				var foot=Geometry2D.get_closest_point_to_segment(v.position,p,axis.to)
				pull(foot,41.,v)
		if has("铁笛倒提"):later(10,_returning.bind(axis.to,p,ids(group)))
	if slot==W:
		paid=false
		for c in data.contacts:
			var v=c.unit
			if not live(v) or v.uninterruptible:continue
			if wall(v.position,29.) and c.origin.distance_to(v.position)<data.effect.push-.1:
				mark(v,"碰壁",170,"gold")
				if infantry(v) and has("磕盾碎石"):
					var side=direction(c.origin,v.position).orthogonal()
					for s in [-1.,1.]:pierce(v.position,v.position+side*s*49.,9.,.33,1,v)
		if has("鼓面记拍"):zone("记拍",at,data.radius*.58,60,"gold").taps=0
		if has("盾立人前"):snare_trace(at,ray.orthogonal(),52.,60,"盾立","gold").left=2
	if slot==R:
		bounced=false
		rolling=true
		path=[p]
		if has("停鼓横盾"):offer(R,"停鼓横盾",ceili((u._charge_dash+u._charge_t)*30.)+3,"刹停横盾")

func _returning(a:Vector2,z:Vector2,avoid:Array)->void:
	beam(a,z,11,"steel")
	for v in line(a,z,21.):
		if v.entity_id not in avoid:strike(v,.53)

func _normal(a:Vector2,delta:Vector2)->Vector2:
	if not b.map.body_open(a,a+Vector2(delta.x,0.),u.movement_profile,u.radius):return Vector2.RIGHT
	if not b.map.body_open(a,a+Vector2(0.,delta.y),u.movement_profile,u.radius):return Vector2.DOWN
	return delta.normalized()

func event(key:String,data:Dictionary)->void:
	if key=="wall" and rolling and not bounced and has("一壁翻身"):
		bounced=true
		u._charge_dir=u._charge_dir.bounce(_normal(p,data.step))
		u._charge_dash=data.left
		ink("ring",p,37.,14,"gold")
	if key!="bash":return
	var v=data.target_unit
	var dir=direction(p,data.target)
	if has("笛尾敲石") and marked(v,"碰壁"):echo(data.target,58.,.45)
	if last_sound<now and take("三叠清音"):pierce(p,p+dir*134.,22.,.47)
	if has("乱军借势") and infantry(v) and v._cd>v.atk_cd*.52 and once("拨开",120):push(v,dir,24.)
	if has("乘乱追音") and v.hp<=0. and not v.is_hero:shoot(data.target,closest(data.target,118.,v),.63)

func attack(_v:SagaUnit,_d:float)->void:
	for z in patches("记拍"):
		if inside(landed_at,z):
			z.taps+=1
			if z.taps==2:
				remove(z)
				pierce(landed_at,landed_at+direction(p,landed_at)*67.,12.,.66)
	if has("三叠清音") and count("笛",3):
		last_sound=now
		arm("三叠清音",242)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return sweep_shot(shot,to,"盾立")

func tick()->void:
	if not rolling:return
	if p.distance_to(path.back())>1.:path.append(p)
	if u._charge_t>0. or u._charge_dash>0.:return
	rolling=false
	take("停鼓横盾")
	if has("长音破阵"):
		for i in 3:later(1+i*6,echo.bind(p,39.+i*19.,.28))
	if has("风雷鼓影") and path.size()>1:
		var a=p
		var left=64.
		for i in range(path.size()-2,-1,-1):
			var z:Vector2=a.move_toward(path[i],left)
			beam(a,z,16,"thunder")
			left-=a.distance_to(z)
			a=z
			if left<.1:break
		later(15,_drum.bind(a,p))

func _drum(a:Vector2,z:Vector2)->void:
	var n=direction(a,z).orthogonal()
	var swept=[]
	for side in [-1.,1.]:
		var d=n*side*34.
		beam(a+d,z+d,11,"thunder")
		for v in line(a+d,z+d,28.):
			if v not in swept:
				strike(v,.45)
				swept.append(v)

func recast(slot:int,_at:Vector2)->void:
	if slot==R and take("停鼓横盾") and rolling:
		arc(p,u._charge_dir,28.+u._charge_dash*u.CHARGE_SPEED*.43,.54,58.)
		u._charge_t=.0
		u._charge_dash=.0
