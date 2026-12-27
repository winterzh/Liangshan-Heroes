extends RefCounted

## 公孙胜 E。敌人的位置由战斗层在命中那一拍裁到合法终点。
## 在两点之间重建地面滑行，所有标记跟人物共用落脚点。绝不写回单位。
const SCALE:=16.
const SETTLE:=.154
const TAIL:=.277
var stage
var tracks:Dictionary={}
var _trials:=false


class Slide:
	var victim:SagaUnit
	var id:int
	var start:Vector2
	var stop:Vector2
	var dir:Vector2
	var last:Vector2
	var born:float
	var age:=.0
	var duration:float
	var meters:float
	var amount:=.0
	var dead:=false
	var wet:=false
	var spot:Vector2

	# Initial impulse, short fast glide, then the feet take the weight.
	# No ballistic Y offset. The end derivative is zero even on short hits.
	func advance(now:float)->void:
		age=maxf(.0,now-born)
		var t:=clampf(age/duration,.0,1.)
		amount=t*(1.195+t*(.61-.805*t))
		if t>=1.:amount=1.
		spot=start.lerp(stop,amount)

	# While jammed backwards, slide sideways before resuming a walking turn.
	# A real wind-up, strike or forward cast always keeps its own heading.
	func steer()->float:
		return smoothstep(.466,.961,age/duration)

	func sample(live:Vector2)->Vector2:
		if amount>=1.:return live
		# A moving target can start a fresh order while travelling. Join its
		# ordinary interpolated step without dragging during the initial shove.
		var blend:=smoothstep(.435,1.,age/duration)
		var at:=spot.lerp(live,blend)
		if blend>.0 and is_instance_valid(victim) and victim.map and not at.is_equal_approx(spot):
			# In a corner, follow the legal two segments around the clipping
			# point instead of cutting a diagonal through a gate or a wall.
			if not victim.map.body_open(spot,at,victim.movement_profile,victim.radius):
				var a:=spot.distance_to(stop)
				var d:=a+stop.distance_to(live)
				at=spot.move_toward(stop,d*blend) if d*blend<a else stop.move_toward(live,d*blend-a)
		return at


func bind(host)->void:
	stage=host
	_trials=host.has_method("ford")
	stage.battle.stampede_contact.connect(_hit)


func _hit(unit:SagaUnit,origin:Vector2,endpoint:Vector2,dir:Vector2,speed:float)->void:
	var b=stage.battle
	if stage.released or not stage.in_sight(unit,true):return
	if b.fog and unit.faction==SagaUnit.FACTION_GUAN and not b.is_visible_world(origin):return
	var slide:=Slide.new()
	slide.victim=unit
	slide.id=unit.entity_id
	slide.start=origin
	var prev:Slide=tracks.get(slide.id)
	# Two independent lines may catch the same soldier. Begin at the
	# rendered point rather than showing the remainder of the first hit twice.
	if prev and prev.victim==unit and prev.amount<1.:
		var from:=prev.sample(origin)
		if unit.map.body_open(from,endpoint,unit.movement_profile,unit.radius):slide.start=from
	slide.stop=endpoint
	slide.last=endpoint
	slide.dir=dir
	slide.spot=slide.start
	slide.wet=unit.movement_profile=="water"
	slide.meters=slide.start.distance_to(endpoint)/SCALE
	slide.born=b.effect_clock
	slide.duration=clampf(.114+slide.meters*SCALE/clampf(speed*1.151,358.,542.),.14,.54)
	tracks[slide.id]=slide
	var fig=stage.people.get(slide.id)
	if is_instance_valid(fig) and fig.u==unit:
		fig.shoved(slide)


func tick(dt:float)->void:
	if tracks.is_empty():return
	var b=stage.battle
	var now:float=b.effect_clock
	if dt>.0 and b.phase==b.Phase.FIGHT:
		now+=Engine.get_physics_interpolation_fraction()*stage.get_physics_process_delta_time()
	for key in tracks.keys():
		var slide:Slide=tracks[key]
		if now+.0001<slide.born or now-slide.born>=slide.duration+TAIL:
			tracks.erase(key)
			continue
		var unit:=slide.victim
		if not slide.dead and is_instance_valid(unit) and unit.hp>.0:
			# Never pull a unit back out of a real blink, transport or fog.
			if not stage.in_sight(unit,true) or unit.position.distance_squared_to(slide.last)>64.*64.:
				tracks.erase(key)
				continue
			slide.last=unit.position
		else:slide.dead=true
		slide.advance(now)
		if b.fog and not b.is_visible_world(slide.spot):
			tracks.erase(key)


func active(unit:SagaUnit)->Slide:
	if tracks.is_empty():return null
	var slide:Slide=tracks.get(unit.entity_id)
	return slide if slide and slide.victim==unit and slide.amount<1. else null


func position(unit:SagaUnit,live:Vector2)->Vector2:
	if tracks.is_empty():return live
	var slide:Slide=tracks.get(unit.entity_id)
	if not slide or slide.victim!=unit:return live
	return slide.sample(live)


func draw(art,brush)->void:
	if tracks.is_empty():return
	for key in tracks:
		var slide:Slide=tracks[key]
		if not art.stage.eye.contains(slide.spot,181.):continue
		_trail(art,brush,slide)


# 闯关场地以贴图给水深，干地和甲板也可能是零高程。
func _water(p:Vector3,limit:float)->bool:
	if _trials:return stage.wading and stage.wet_steps.depth(Vector2(p.x,p.z))>.096
	return p.y<=limit

func _trail(art,brush,s:Slide)->void:
	var d:=Vector3(s.dir.x,.0,s.dir.y)
	var axis:=Vector3.UP.cross(d)
	var seed:=fposmod(s.id*.618034,1.)
	var home:Vector3=stage.region.world(s.spot,s.wet)
	var hit:=1.-smoothstep(.013,.142,s.age)
	var fading:=1.-smoothstep(.71,1.,s.amount)
	var wet:=s.wet or _water(home,.021)
	var ochre:=Color("ffdb8c") if not wet else Color("a2ebff")
	if hit>.0:
		# At contact three short ribs open away from the breastplate.
		# Place the glint on the struck side; it never arcs over the head.
		var flash:=home+Vector3.UP*(.94+.12*seed)-d*.246
		art._orb(flash,ochre,.234*hit,1.68,.8*hit)
		for i in 3:
			var start:=flash+Vector3.UP*(.192*(i-1))
			var delta:=(axis*(.32 if i%2==0 else -.3)+d*.44)*hit
			art._line(start-d*.157,start+delta,.034*hit,ochre,1.12,.81*hit)
	# Dust and wet heel marks remain where the boots crossed the ground.
	# No new nodes per victim and no gameplay random draws.
	var beam:=Vector3.ZERO
	if s.wet and is_instance_valid(s.victim) and is_instance_valid(stage.forts):
		var site=stage.forts.sites.get(s.id)
		if site and site.unit==s.victim:
			beam=Vector3(cos(site.heading),.0,-sin(site.heading))
	var count:=clampi(ceili(s.meters*.93),2,10)
	for i in count:
		var q:=float(i)/float(count-1)
		var u:=(s.age-q*s.duration)/TAIL
		if u<.0 or u>=1.:continue
		var f:=q*(1.195+q*(.61-.805*q))
		var center:=s.start.lerp(s.stop,f)
		var side:=1. if (i+s.id)%2 else -1.
		var off:=Vector2(axis.x,axis.z)*side*(.134+.348*u)*SCALE
		# A keel hides a foot-sized mark. Part the water outside both rails
		# while the boat keeps her previous heading during a broadside.
		if beam!=Vector3.ZERO:
			var hull_side:=Vector2(beam.x,beam.z)
			for port:float in [-1.,1.]:
				var crest:=center+hull_side*(port*(1.081+.48*u)*SCALE)+s.dir*(.427*SCALE)
				if not art.host.seen(crest):continue
				var wash:Vector3=stage.region.world(crest,true)
				var swell:=smoothstep(.0,.087,u)*(1.-smoothstep(.23,1.,u))
				brush._ring(wash,.13+.582*u,brush.FOAM,.518*swell,seed+port+i)
				var bow:=Vector3(-beam.z,.0,beam.x)
				brush.spray(art,wash,bow,beam*port,u,swell,seed+port+i,1.213)
			continue
		var point:=center+off
		if not art.host.seen(point):continue
		var floor_pos:Vector3=stage.region.world(point,s.wet)
		var slip:=smoothstep(.0,.077,u)*(1.-smoothstep(.19,1.,u))
		if s.wet or _water(floor_pos,.021):
			brush._ring(floor_pos,.092+u*.467,brush.FOAM,.76*slip,seed+i)
			continue
		var p:=floor_pos+Vector3.UP*(.099+.254*u)
		brush.skid(p,d,.768*slip,seed+i*.784,u,.715+.041*sin(seed*4.+i))
		if u<.713:
			var chip:=p+Vector3.UP*(.265*sin(PI*u/.713))
			var bits:=Basis(axis,seed*PI+u*11.).scaled_local(Vector3(.146,.065,.095)*slip)
			art.rocks.put(chip,bits,brush.EARTH,1.,.0)
	# Soft, asymmetric dust streaks behind whichever heel took the weight.
	if s.amount<1. and s.meters>.28:
		for flank:float in [-1.,1.]:
			var bearing:=.47+.443*flank*sin(seed*8.44)
			var back:=s.spot.move_toward(s.start,(12.+13.*bearing)*fading)
			var offset:=Vector2(axis.x,axis.z)*flank*(.141+.055*bearing)*SCALE
			if not art.host.seen(back+offset) or not art.host.seen(s.spot+offset):continue
			var a:Vector3=stage.region.world(back+offset,s.wet)
			var b:Vector3=stage.region.world(s.spot+offset,s.wet)
			var span:=(b-a)
			if span.length_squared()<.00021:continue
			var cross:=axis*(.191+.176*bearing)
			var smear:=Basis(cross.cross(span).normalized()*.01,cross,span)
			art.lines.put(a+Vector3.UP*.045,smear,Color(ochre,(.55+.41*bearing)*fading),-7.,seed*TAU+flank)


# First rank runs just inside the leading arc of the real capsule. Project its
# cross section onto each lane, with room for a running tiger's head and nose.
# Spring out of the casting point, preserve the stagger between ranks, then
# dissolve where the front ended. Paws and their prints share the same clock.
func gallop(fx,index:int,travel:float)->Vector2:
	var spec:Dictionary=fx._pack[index]
	var side:float=spec.side*fx.width/120.
	var rim:=sqrt(maxf(.0,fx.width*fx.width*.25-side*side))
	var lane_delay:=.0 if index%3==1 else 16.
	var reach:=maxf(.0,rim+lane_delay-.209*float(spec.size)-5.7)
	var unfold:=1.-clampf(travel/maxf(46.,reach*1.17),.0,1.)
	var along:float=travel-spec.delay+reach*(1.-unfold*unfold)
	var finish:float=fx.length+reach
	var weight:=smoothstep(.0,43.,along)*(1.-smoothstep(finish-26.,finish+17.,along))
	return Vector2(along,weight)


# The rounded front is where the spell makes contact, including the very
# first step while the seven animals are emerging from the casting point.
func front(art,fx,travel:float)->void:
	var width:float=fx.width*.5
	var anchor:Vector2=fx.position+fx.dir*minf(fx.length,travel)
	if not art.stage.eye.contains(anchor,238.):return
	var force:=smoothstep(.0,9.,travel)*(1.-smoothstep(fx.length-8.,fx.length+23.,travel))
	if force<=.001:return
	var side:=Vector2(-fx.dir.y,fx.dir.x)
	var draft:=Vector3(-fx.dir.x*.882,.626,-fx.dir.y*.882)
	var last:=Vector3.ZERO
	var ready:=false
	for j in 23:
		var a:=PI*(float(j)/22.-.5)
		var point:Vector2=anchor+fx.dir*(cos(a)*width)+side*(sin(a)*width)
		if not art.host.seen(point):
			ready=false
			continue
		var foot:Vector3=stage.region.world(point)
		var water:=_water(foot,.024)
		var up:=.152+.1*cos(a)+.039*sin(a*3.+travel*.041)
		var at:=foot+Vector3.UP*up+draft*.5
		if ready:
			var pressure:=cos(a-.0714)*.818+.177
			var col:=Color("e7c89c") if not water else Color("b3dce4")
			var span:=at-last
			var axes:=Basis(draft.cross(span).normalized()*.013,draft,span)
			art.lines.put(last,axes,Color(col,force*pressure),-6.,j+travel*.0071)
		last=at
		ready=true


# Two narrow sheets peel away from the actual forelegs. A muted, wider
# slipstream runs aft when the legs stretch. The older straight streaks
# could appear to be two rigid rods hanging beneath the animal.
func stream(art,model,up:Vector3,forward:Vector3,side:Vector3,size:float,growth:float,age:float,index:int)->void:
	var rig:Skeleton3D=model.rig
	var phase:=float(index)*2.39996+age*11.6
	for flank:float in [-1.,1.]:
		var joint:=rig.find_bone(&"Fore0.L" if flank>.0 else &"Fore0.R")
		if joint<0:continue
		var bone:=rig.get_bone_global_pose(joint)
		var shoulder:Vector3=art.to_local(rig.to_global(bone.origin))
		var outside:=side*flank
		var time:=phase+flank*1.493
		var front:=shoulder+size*(outside*.118+forward*.114-up*.045)
		var back:=front+size*(outside*(.214+.048*sin(time))-forward*(1.274+.171*cos(time))-up*.145)
		if not art.host.seen(Vector2(back.x,back.z)*SCALE):continue
		var span:=front-back
		var arc:=(up*.382+outside*.299)*size
		var axis:=Basis(arc.cross(span).normalized()*.01,arc,span)
		art.lines.put(back,axis,Color(Color("ffdfa4"),.915*growth),-9.,time)
