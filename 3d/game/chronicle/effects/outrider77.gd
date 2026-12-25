extends RefCounted
## 行者的双戒刀、酒葫芦与虎爪。只取当前可见的骨架与战斗事件。
## 酒滴、火星、土块使用 rituals 原池。刀风及尘烟各自合为一批。
const Craft=preload("res://chronicle/effects/craft.gd")
const Willow=preload("res://chronicle/effects/willow.gdshader")
const Dust=preload("res://chronicle/effects/breath.gdshader")
# The inset opening in defense_details.wine_flask ends 4.5 mm above the rim mark.
const LIP:=Vector3(-.274,1.1315,-.052)
const MOUTH:=Vector3(-.015,1.608,.121)
const STEEL:=Color("d5edf3")
const STRAW:=Color("f6d794")
const EARTH:=[Color("785134"),Color("a07b54"),Color("604830")]
enum { PAW, FLASK, CUT, GUARD, CALL, SOIL, SPILL, PARRY }

class Cue:
	var who:SagaUnit
	var kind:int
	var start:float
	var life:float
	var origin:=Vector3.ZERO
	var forward:=Vector3.FORWARD
	var value:=.0
	var ground_y:=.0
	var step:=0
	var planted:=false
	var serial:=0
	var right:Array[Vector4]=[]
	var left:Array[Vector4]=[]

var _owner:WeakRef
var _live:Array[Cue]=[]
var _time:=.0
var _pairs:Dictionary={}
var _wind:Craft.Pool
var _dust:Craft.Pool
var _zoom:=.0

func setup(art)->void:
	_owner=weakref(art)
	_live.clear()
	_pairs.clear()
	_wind=Craft.Pool.new(art,_filaments(),Willow,16)
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(2.14,1.51)
	_dust=Craft.Pool.new(art,sheet,Dust,64)

## Two fine cutting lines and a broken edge. The broadest section is less
## than 3% of the current radius. The strip bends in height and in plan.
static func _filaments()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=32
	for band in 3:
		for i in N:
			for k:int in Craft.TRIS:
				var u:=float(i+k%2)/N
				var v:=float(k>>1)
				var bulge:=sin(PI*u)
				var angle:=-1.91*(1.-u)
				var breadth:=.014*bulge+.0004
				var r:=.73+.27*sqrt(u)
				var lift:=.057*sin(u*PI-.93)
				if band==1:
					r-=.028+.043*bulge
					angle-=.053+.12*u
					breadth*=.29
					lift-=.022
				elif band==2:
					r+=.029-.012*bulge
					angle*=.61
					breadth*=.23*(.58+.4*cos(u*20.))
					lift+=.016
				var edge:=(2.*v-1.)*breadth
				var point:=Vector2.from_angle(angle)*(r+edge)
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(point.x,lift+edge*.61,point.y))
	st.generate_normals()
	st.index()
	return st.commit()

# The ability signal precedes the armor and whirl nodes. Reserve just the
# next pair in Signals.pending, without keeping a reference to either node.
# Other heroes, ordinary hit sparks and the ground radius pass through.
func replaces(fx)->bool:
	if _pairs.is_empty() or not is_instance_valid(fx):return false
	var art=_owner.get_ref()
	if not art:return false
	var queue:Array=art.host.pending
	for i:int in _pairs:
		if i+1>=queue.size() or (queue[i]!=fx and queue[i+1]!=fx):continue
		var armor=queue[i]
		var whirl=queue[i+1]
		if not is_instance_valid(armor) or not is_instance_valid(whirl):return false
		if armor.effect_name()!="ArmorCrackFx" or whirl.effect_name()!="WhirlFx":return false
		var hit:Array=_pairs[i]
		return armor.position==hit[0] and whirl.position==hit[0] \
			and is_equal_approx(armor.rad,hit[1]) and is_equal_approx(whirl.rad,hit[1]) \
			and armor.col==hit[2] and whirl.col==hit[2]
	return false

func _visible(art,u:SagaUnit)->bool:
	return is_instance_valid(u) and not u.is_queued_for_deletion() and u.hp>.0 \
		and art.host.in_sight(u) and art.host.seen(u.position) and art.stage.eye.contains(u.position,96.)

func _seen(art,p:Vector3)->bool:
	return art.host.seen(Vector2(p.x,p.z)*16.)

func _cue(who:SagaUnit,kind:int,life:float)->Cue:
	var cue:=Cue.new()
	cue.who=who
	cue.kind=kind
	cue.start=_time
	cue.life=life
	cue.serial=who._cast_serial
	if _live.size()>=40:_live.pop_front()
	_live.append(cue)
	return cue

func event(key:String,unit:SagaUnit,p:Vector2,data:Dictionary)->bool:
	if key!="ability" or not _owner:return false
	var id:String=data.get("id","")
	if id not in ["wu_tigers","wu_wine","wu_blades","wu_drunkgod"]:return false
	var art=_owner.get_ref()
	if not art:return false
	if id=="wu_blades" and unit.key=="wu_song":
		_pairs[art.host.pending.size()]=[data.target,float(data.radius),data.color]
	if not _visible(art,unit) or not art.host.seen(p):return false
	_time=art.stage.clock
	match id:
		"wu_tigers":
			_cue(unit,CALL,.4)
			# _do_summon has already appended the replacements in spawn order.
			# Never guess their cells from the caster or animate another tiger.
			var effect:Dictionary=data.get("effect",{})
			var left:=int(effect.get("count",2))
			var lifetime:=float(effect.get("dur",16.))
			for i in range(art.battle.units.size()-1,-1,-1):
				var tiger:SagaUnit=art.battle.units[i]
				if not is_instance_valid(tiger) or not tiger.is_summon or tiger.summon_kind!="tiger":continue
				if tiger.faction!=unit.faction or tiger.stat_owner_key!=unit.key or tiger.stat_ability_id!=id:continue
				if tiger.summoner_entity>0 and tiger.summoner_entity!=unit.entity_id:continue
				if not is_equal_approx(tiger._summon_ttl,lifetime):continue
				if _visible(art,tiger):_cue(tiger,PAW,.82)
				left-=1
				if left<=0:break
		"wu_wine":
			_cue(unit,FLASK,.36)
		"wu_blades":
			var cut:=_cue(unit,CUT,.46)
			cut.origin=art._at(data.target)
			cut.value=float(data.radius)/16.
			return false # smite 的范围提示与受击点保留在原系统。
		"wu_drunkgod":
			var guard:=_cue(unit,GUARD,maxf(.52,unit._phys_immune_t+.1))
			guard.value=unit._absorbed_phys
			guard.step=unit._drunk_god_stacks
	return true

func tick()->void:
	if not _pairs.is_empty():_pairs.clear()
	if _live.is_empty():return
	var art=_owner.get_ref()
	if not art or art.stage.released:
		_live.clear()
		_wind.commit()
		_dust.commit()
		return
	_time=art.stage.clock
	_zoom=smoothstep(8.,37.,art.stage.eye.radius)
	# Resolve contacts from the current pose first. The second pass includes
	# newly dislodged dirt on the exact frame that a paw touches the ground.
	for i in range(_live.size()-1,-1,-1):
		var cue:=_live[i]
		var t:=_time-cue.start
		if t<.0 or t>=cue.life or not is_instance_valid(cue.who) or not _visible(art,cue.who):
			_live.remove_at(i)
			continue
		if cue.kind>=SOIL:continue
		if cue.kind==PAW:
			_paws(art,cue)
			continue
		var fig=art.stage.people.get(cue.who.entity_id)
		if not is_instance_valid(fig) or fig.u!=cue.who or not fig.visible or not is_instance_valid(fig.body):continue
		var rig:Skeleton3D=fig.body.rig
		if not rig:continue
		if cue.kind==GUARD:
			_guard(art,cue,fig,t)
		elif cue.serial==cue.who._cast_serial:
			if cue.kind==FLASK and fig.body.clip=="WineBowl":_drink(art,cue,rig,t)
			elif cue.kind==CUT and fig.body.clip=="TwinBlades":_sweep(art,cue,fig,t)
			elif cue.kind==CALL and fig.body.clip=="TigerCall":
				var pulse:=1.-smoothstep(.09,.4,t)
				_blade(art,rig,-1.,cue.right,pulse,STRAW)
				_blade(art,rig,1.,cue.left,pulse,STRAW)
	for cue in _live:
		if cue.kind>=SOIL:_scatter(art,cue,_time-cue.start)
	_wind.commit()
	_dust.commit()

func _spray(u:SagaUnit,kind:int,p:Vector3,dir:Vector3,size:float,ground_y:=.0)->void:
	if _live.size()>=40:return
	var cue:=_cue(u,kind,.67 if kind==SOIL else (.87 if kind==SPILL else .29))
	cue.origin=p
	cue.forward=dir.normalized()
	cue.value=size
	cue.ground_y=ground_y

func _scuff(art,u:SagaUnit,p:Vector3,dir:Vector3,size:float)->void:
	var ground:Vector3=art._at(Vector2(p.x,p.z)*16.)
	if _seen(art,ground):_spray(u,SOIL,ground,dir,size)

func _paws(art,cue:Cue)->void:
	var entry=art.stage.beasts.herd.get(cue.who.entity_id)
	if not entry or entry.u!=cue.who or not entry.sight or not is_instance_valid(entry.model):return
	var animal=entry.model
	if not animal.visible or animal.kind!="tiger":return
	# Fore3 is the last foreleg control. Sample each forepaw on its first
	# grounded pose, accounting for the larger scale of the summoned pair.
	for side in 2:
		if cue.step & (1<<side):continue
		var paw:Vector3=animal.joint("Fore3.L" if side==0 else "Fore3.R").origin
		var ground:Vector3=art._at(Vector2(paw.x,paw.z)*16.)
		if paw.y-ground.y>.146*animal.scale.y:continue
		cue.step|=1<<side
		var dir:Vector3=animal.global_basis.x*(.74 if side==0 else -.74)-animal.global_basis.z
		if _seen(art,ground):_spray(cue.who,SOIL,ground,dir,1.44)
	if cue.step==3:cue.life=.0

func _skin(rig:Skeleton3D,i:int)->Transform3D:
	return rig.global_transform*rig.get_bone_global_pose(i)*rig.get_bone_global_rest(i).affine_inverse()

func _drink(art,cue:Cue,rig:Skeleton3D,t:float)->void:
	# WineBowl holds the flask to the lips through frames 10..17, then
	# withdraws it. Only loose drops keep moving after the neck tilts up.
	var hilt:=rig.find_bone(&"Hilt")
	var head:=rig.find_bone(&"Head")
	if hilt<0 or head<0:return
	var neck:=_skin(rig,hilt)
	var lip:=neck*LIP
	var mouth:=_skin(rig,head)*MOUTH
	if not _seen(art,lip) or not _seen(art,mouth) or lip.distance_squared_to(mouth)>.024:return
	if neck.basis.y.y<.0:
		art._line(lip,mouth,.007+.018*_zoom,STRAW,.35,.66)
		art._orb(lip,Color("ffdf9e"),.025+.047*_zoom,.47,.44)
		if cue.step<2 and t>=cue.step*.158:
			var away:=Vector3(neck.basis.y.x,.0,neck.basis.y.z)+rig.global_basis.x*.68
			var ground:Vector3=art._at(Vector2(lip.x,lip.z)*16.)
			_spray(cue.who,SPILL,lip,-away,.94 if cue.step==0 else 1.22,ground.y)
			cue.step+=1

## Station along the blade and outer bevel offset in metres, sampled from
## shape77_arms.Workshop.dao across the three meshes. The left dao is shorter.
func _edge(pose:Transform3D,side:float,v:=1.,offset:=.085325)->Vector3:
	var axis:=Vector3(side*.11,-.48,.87).normalized()
	var across:=axis.cross(Vector3.RIGHT).normalized()
	return pose*(Vector3(side*.37,.85,.142)+axis*(.141+.643*v*(.9 if side>.0 else 1.))+across*offset)

func _blade(art,rig:Skeleton3D,side:float,path:Array[Vector4],pulse:float,tint:Color)->void:
	var bone:=rig.find_bone(&"Ritual" if side<.0 else &"Hand.L")
	if bone<0:return
	var pose:=_skin(rig,bone)
	var base:=_edge(pose,side,.03,.0327)
	var mid:=_edge(pose,side,.48,.049435)
	var bend:=_edge(pose,side,.92,.08856)
	var tip:=_edge(pose,side)
	if not _seen(art,tip) or not _seen(art,base) or not _seen(art,mid) or not _seen(art,bend):
		path.clear()
		return
	var width:=.039+.034*_zoom
	art._line(base,mid,width,tint,.87,pulse*.91)
	art._line(mid,bend,width*.87,tint,1.03,pulse*.95)
	art._line(bend,tip,width*.78,Color("fff8df"),1.31,pulse)
	art._orb(tip,tint,(.107+.089*_zoom)*pulse,1.57,.91)
	# A bounded history of actual sword points. Drop discontinuities after
	# visibility or pose changes rather than drawing through the battlefield.
	while not path.is_empty() and _time-path[0].w>.143:path.pop_front()
	var end:=tip
	for i in range(path.size()-1,-1,-1):
		var h:=path[i]
		var start:=Vector3(h.x,h.y,h.z)
		if start.distance_squared_to(end)>.72 or not _seen(art,start):
			path.clear()
			break
		var fade:=1.-smoothstep(.0,.143,_time-h.w)
		art._line(start,end,width*1.44*fade,tint,.92,pulse*fade)
		end=start
	if path.is_empty() or _time-path[-1].w>=.011:
		path.append(Vector4(tip.x,tip.y,tip.z,_time))

func _sweep(art,cue:Cue,fig,t:float)->void:
	if cue.step==0:
		_scuff(art,cue.who,fig.joint("Foot.R"),-fig.body.global_basis.x,.81)
		cue.step=1
	var pulse:=1.-smoothstep(.16,.46,t)
	_blade(art,fig.body.rig,-1.,cue.right,pulse,STEEL)
	_blade(art,fig.body.rig,1.,cue.left,pulse,Color("b6dce9"))
	if not cue.right.is_empty():_wake(art,cue,cue.right[-1],t,true)
	if not cue.left.is_empty():_wake(art,cue,cue.left[-1],t-.041,false)

func _wake(art,cue:Cue,sample:Vector4,t:float,high:bool)->void:
	if t<=.0 or t>=.417 or cue.value<=.0:return
	var arm:=Vector3(sample.x,sample.y,sample.z)-cue.origin
	var along:=Vector3(arm.x,.0,arm.z)
	if along.length_squared()<.05:return
	var reach:=smoothstep(.0,.334,t)
	var radius:=lerpf(along.length(),cue.value*(.78 if high else .67),reach)
	var a:=atan2(along.z,along.x)+reach*(.88 if high else .36)
	var tilt:=.076 if high else -.066
	var center:=cue.origin+Vector3.UP*lerpf(arm.y,1.02 if high else .63,reach)
	var basis:=Basis(Vector3.UP,-a)*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(Vector3.ONE*radius)
	# Suppress distant filaments when the blade crosses the fog boundary.
	# Visibility of each short, close steel trace is checked separately.
	if art.battle.fog:
		for i in 14:
			var u:=float(i)/13.
			var arc:=Vector2.from_angle(-1.91*(1.-u))*(.73+.27*sqrt(u))
			if not _seen(art,center+basis*Vector3(arc.x,.0,arc.y)):return
	var alpha:=smoothstep(.0,.086,t)*(1.-smoothstep(.219,.417,t))
	var hue:=Color("d0edf3") if high else Color("92c7da")
	_wind.put(center,basis,Color(hue,.77*alpha),.0,.36)

func _guard(art,cue:Cue,fig,t:float)->void:
	var u:=cue.who
	if t<.44 and fig.body.clip=="DrunkenGod":
		if not cue.planted:
			_scuff(art,u,fig.joint("Foot.L"),fig.body.global_basis.x,1.44)
			_scuff(art,u,fig.joint("Foot.R"),-fig.body.global_basis.x,1.)
			cue.planted=true
		var pulse:=1.-smoothstep(.14,.44,t)
		_blade(art,fig.body.rig,-1.,cue.right,pulse,STRAW)
		_blade(art,fig.body.rig,1.,cue.left,pulse,Color("f1af5f"))
	if u._phys_immune_t<=.0:
		cue.life=.0
		return
	# The defender owns both counters. No need to inspect a hidden attacker.
	if u._absorbed_phys>cue.value:
		var fore:Vector3=fig.joint("Forearm.L").lerp(fig.joint("Hand.L"),.44)
		_spray(u,PARRY,fore,fig.body.global_basis.x+fig.body.global_basis.z*.68,1.19)
		cue.value=u._absorbed_phys
	if u._drunk_god_stacks>cue.step:
		cue.step=u._drunk_god_stacks
		var right:=cue.step%2==1
		var blade:Vector3=fig.joint("Hand.R" if right else "Hand.L")
		var bone:int=fig.body.rig.find_bone("Ritual" if right else "Hand.L")
		if bone>=0 and fig.body.clip in ["BasicStrike","DrunkenGod"]:
			blade=_edge(_skin(fig.body.rig,bone),-1. if right else 1.,.72,.070334)
		_spray(u,PARRY,blade,fig.body.global_basis.z,.95+.073*cue.step)

func _puff(pos:Vector3,t:float,seed:float,scale:float)->void:
	if _dust.count>=_dust.maximum:return
	var u:=clampf(.065+t/.67,.0,1.)
	var index:=_dust.count
	var amber:=clampf(.44+.32*scale+.11*sin(seed),.44,.99)
	var alpha:=.98*(1.-smoothstep(.4,1.,u))
	_dust.put(pos,Basis.IDENTITY,Color(.82,amber,.37,alpha),u,seed)
	_dust.mesh.set_instance_custom_data(index,Color(u,seed,1.,.0))

func _sparks(art,cue:Cue,t:float)->void:
	var point:=cue.origin
	var heat:=1.-smoothstep(.0,.14,t)
	var eye:=.93+.72*_zoom
	if heat>.0:
		art._orb(point,Color("fff2bd"),.193*eye*heat,2.16,.92)
		art._orb(point,Color("ec812e"),.441*eye*heat,.64,.19)
	var side:=cue.forward.cross(Vector3.UP)
	for i in (6 if art.host.quality==0 else 11):
		var seed:=float(i)*2.39996+float(cue.who.entity_id%19)
		var hot:=.5+.5*cos(3.72*seed)
		var life:=.123+.167*hot
		if t>=life:continue
		var speed:=(cue.forward*(1.34+hot*2.53)+side*3.38*sin(seed)+Vector3.UP*(1.26+2.09*cos(seed)))*cue.value
		var age:=t+.008
		var tip:=point+speed*age+Vector3.DOWN*(4.905*age*age)
		var back:=tip-(speed+Vector3.DOWN*(9.81*age))*minf(age,.033+.036*hot)
		if not _seen(art,tip) or not _seen(art,back):continue
		var fade:=1.-smoothstep(.01,life,t)
		var tint:=Color("e27330").lerp(Color("ffe7a1"),fade)
		art._line(back,tip,eye*(.018+.013*hot),tint,1.97,fade)
		if i%2==0:art._orb(tip,STRAW,.057*eye*fade,1.43,.86)

func _scatter(art,cue:Cue,t:float)->void:
	if not _seen(art,cue.origin):return
	if cue.kind==PARRY:
		_sparks(art,cue,t)
		return
	var scale:=cue.value
	var soil:=cue.kind==SOIL
	var count:=5 if art.host.quality==0 else (9 if soil else 7)
	var fade:=1.-smoothstep(cue.life*.47,cue.life,t)
	for i in count:
		var seed:=float(i)*2.39996+float(cue.who.entity_id%19)
		var dir:=cue.forward.rotated(Vector3.UP,sin(seed)*(1.29 if soil else .81))
		if soil and i<(3 if art.host.quality==0 else 4):
			var center:=cue.origin+dir*(.062+scale*(1.-exp(-t*6.))*.62)+Vector3.UP*(.079+.52*t)
			if _seen(art,center):_puff(center,t,seed,scale)
			continue
		var v:=dir*(1.6+cos(seed))+Vector3.UP*(1.46+.53*sin(seed))
		if not soil:v=dir*(1.16+.38*cos(seed))+Vector3.UP*(cos(seed*2.)*.69+.13)
		v*=scale
		if not soil:
			var hit:=(v.y+sqrt(v.y*v.y+19.62*maxf(.0,cue.origin.y-cue.ground_y)))/9.81
			if t>=hit:
				_splash(art,cue.origin+v*hit,dir,t-hit)
				continue
		var point:=cue.origin+v*t+Vector3.DOWN*(4.905*t*t)
		if not _seen(art,point):continue
		if soil:
			if point.y<cue.origin.y:continue
			var size:=(.073+.026*cos(seed))*fade*scale
			art.rocks.put(point,Basis(Vector3.RIGHT,seed+t*16.)*Basis.from_scale(Vector3(size,.65*size,1.3*size)),EARTH[i%3],1.,.0)
		else:
			var tail:=point-(v+Vector3.DOWN*(9.81*t))*minf(t,.043+.009*sin(seed))
			if not _seen(art,tail):continue
			# 酒珠刚离开壶嘴时七条轨迹仍重叠，先分开再出高光。
			var shine:=smoothstep(.014,.092,t)*fade
			var size:=(.021+.046*_zoom+.006*sin(seed))*fade
			art._line(tail,point,size*.26,Color("dca448"),.38,shine*.73)
			art._orb(point,Color("de9c3e"),size,.34,.54*shine)
			art._orb(point+Vector3.UP*size*.26,Color("ffebbb"),size*.53,.79,.62*shine)

func _splash(art,landing:Vector3,dir:Vector3,t:float)->void:
	if t>=.105 or not _seen(art,landing):return
	# Sample relief once per landing point, independent of the display rate.
	var ground:Vector3=art._at(Vector2(landing.x,landing.z)*16.)
	var drop:=ground+dir*(.76*t)+Vector3.UP*(.008+t*(.51-4.905*t))
	var width:=(.018+.031*_zoom)*(1.-smoothstep(.04,.105,t))
	if _seen(art,drop):art._orb(drop,Color("ffd697"),width,.45,.78)
