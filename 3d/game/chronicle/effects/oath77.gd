extends RefCounted
## 替天行道的号令从宋江脚下向外掠过。仁义只照到真正能受援的英雄，
## 不用一个以宋江为圆心的小范围图案表示全图技能。
const AMBER:=Color("ec9d39")
const SILK:=Color("fff1b6")
const JADE:=Color("59d2ae")
const FROST:=Color("beffe7")
const LIMIT:=32
const ANGLE:=2.39996323
var art
var host
var live:Array[Command]=[]

class Command:
	var caster:int
	var center:Vector2
	var r:float
	var rescue:bool
	var start:float
	var receivers:Array[SagaUnit]=[]

func setup(owner_fx)->void:
	art=owner_fx
	host=art.host

func release(unit:SagaUnit,p:Vector2,r:float,rescue:bool)->void:
	var cmd:=Command.new()
	cmd.caster=unit.entity_id
	cmd.center=p
	cmd.r=r
	cmd.rescue=rescue
	cmd.start=host.stage.clock
	cmd.receivers.append(unit)
	# In a crowd keep hero effects ahead of the small supporting sparks.
	for hero in [true,false]:
		if not hero and rescue:break
		if cmd.receivers.size()>=LIMIT:break
		for friend in host.battle.units:
			if not is_instance_valid(friend) or friend.faction!=unit.faction or friend.is_building or friend.is_resource:continue
			if friend==unit or friend.hp<=.0 or friend.is_hero!=hero or friend.garrisoned or friend.story_outcome!="":continue
			if not rescue and friend.position.distance_squared_to(p)>r*r*256.:continue
			if not host.in_sight(friend) or not host.stage.eye.contains(friend.position,76.):continue
			cmd.receivers.append(friend)
			if cmd.receivers.size()>=LIMIT:break
	if live.size()>=6:live.pop_front()
	live.append(cmd)
	if not rescue:host.halo(p,maxf(.7,r),AMBER,.84,1,.28)

func tick()->void:
	for i in range(live.size()-1,-1,-1):
		var cue:=live[i]
		var t:float=host.stage.clock-cue.start
		if t>=1.24:
			live.remove_at(i)
			continue
		if not cue.rescue and t<.683 and host.stage.eye.contains(cue.center,128.+cue.r*16.):_ripple(cue,t)
		for u in cue.receivers:
			if not is_instance_valid(u) or u.hp<=.0 or u.garrisoned or u.story_outcome!="":continue
			if not host.in_sight(u) or not host.stage.eye.contains(u.position,76.):continue
			_lift(cue,u,t)

func _ripple(cue:Command,t:float)->void:
	var phase:=t/.683
	var radius:=cue.r*(1.-pow(1.-phase,2.86))
	var width:=1.-smoothstep(.39,1.,phase)
	for j in 38:
		var a:=ANGLE*j
		var v:=Vector2.from_angle(a)
		var p:=cue.center+v*radius*(14.9+.91*sin(9.*j))
		if not host.seen(p):continue
		var y:=.16+.31*sin(j*17.114)*width
		var xyz:Vector3=art._at(p,maxf(.079,y))
		var run:=Vector3(v.x,.18*sin(a*4.6),v.y)
		art._line(xyz-run*minf(radius,.48+.29*sin(j*8.5)),xyz,.039,AMBER,.71,width*.68)
		art._orb(xyz,SILK,.096*width,1.36,.86*width)

func _lift(cmd:Command,u:SagaUnit,t:float)->void:
	var main:=cmd.caster==u.entity_id
	var seed:=fposmod(u.entity_id*.8713,1.)
	var elapsed:=t if main else t-.047-.11*seed
	var span:=1.16 if cmd.rescue else .91
	var k:=elapsed/span
	if k<=.0 or k>=1.:return
	var at:Vector3=art._at(u.position)
	var body=host.stage.people.get(u.entity_id)
	if is_instance_valid(body) and body.visible:at=body.position
	var w:=smoothstep(.0,.113,k)*(1.-smoothstep(.66,1.,k))
	var col:=JADE if cmd.rescue else AMBER
	var tint:=FROST if cmd.rescue else SILK
	var radius:float=.81 if u.is_hero else .52
	var zoom:=smoothstep(13.,39.,host.stage.eye.radius)
	var h:=2.36 if u.is_hero else 1.75
	var signum:=-1. if cmd.rescue else 1.
	var drift:=k*k*(3.-2.*k)
	if u.is_hero:
		if cmd.rescue:
			var bloom:=1.-smoothstep(.12,.56,k)
			# A pair of short, interleaved trails rises through the two shoulders.
			for side:float in [-1.,1.]:
				var aim:=Vector3(cos(seed*TAU),.0,sin(seed*TAU))*side
				var base:=at+aim*.46+Vector3.UP*.15
				var end:=base+Vector3.UP*(.57+drift*1.76)+aim*(.1+.14*drift)
				art._line(base,end,(.058+.048*zoom)*w,JADE,1.54,.63*w)
				art._orb(end,FROST,(.098+.054*zoom)*w,1.44)
				art._plume(at+Vector3.UP*.136,side*PI*.5+k*4.,1.11+.37*drift,FROST,.062,bloom*w*.81,.73)
		# Stagger the ribbons. The torso stays visible between the narrow edges.
		for side in 2:
			var f:=clampf((k-.12*side)*1.26,.0,1.)
			var y:=.077+(1.-pow(1.-f,2.38))*h*.85
			var a:=signum*f*4.7+seed+PI*side
			var scale_m:=radius*(1.53-.62*drift)*(1.+.24*zoom)
			var origin:=at+Vector3.UP*y
			var basis:=Basis(Vector3.UP,-a)*Basis(Vector3.RIGHT,signum*.44)*Basis.from_scale(Vector3.ONE*scale_m)
			var ink:=col if side==0 else (SILK if cmd.rescue else tint)
			art.ribbons.put(origin,basis,Color(ink,w*sin(f*PI)),4.,1.64)
		if main:
			var fist:Vector3=art._joint(u,"Hand.R")
			art._orb(fist,tint,(.101+.13*w)*w,1.38,.84)
			art._plume(fist,signum*t*6.,.43*w,col,.82,.83*w,.83)
	var n:=(22 if main else 12) if u.is_hero else 4
	for j in n:
		var life:=(k-.271*fposmod(j*.4376+seed,1.))/.736
		if life<=.0 or life>=1.:continue
		var a:=j*ANGLE+seed+signum*life*2.36
		var path:=Vector3(cos(a),.0,sin(a))
		var swirl:=Vector3(-path.z,.0,path.x)*signum
		var high:=life*h*(.76+.39*fposmod(j*.523,1.))
		var dir:=(Vector3.UP+swirl*.41).normalized()
		var p:=at+path*radius*(1.16-.49*life)+Vector3.UP*(.081+high)
		var heat:=sin(PI*life)
		var size:=(.076+.052*zoom)*heat
		art._line(p-dir*(.067+.226*heat),p,size*(.54+.14*cos(a)),col,1.39,.9*heat)
		if u.is_hero:art._orb(p,tint,size,1.12,heat)
