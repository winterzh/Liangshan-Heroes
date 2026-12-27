extends RefCounted
## 八方余震。伤害已经结清，受击处立即迸石，裂沟两边的土块随后依次翻起、回落。
## 没有碰撞体，也不修改既有裂沟或占格。全部随机量用本次落点派生的局部种子。
const Forms=preload("res://chronicle/trials/artifacts/storm_forms126.gd")
const SCALE:=float(GameMap.CELL)/2.
const STONE=preload("res://chronicle/trials/artifacts/storm_stone126.gdshader")
const UP:=Vector3.UP
const GRAVITY:=17.6
const DUST:=Color("ca9862")
const BROWN:=Color("b07b51")
const MAX_HITS:=48

class Clod:
	var at:Vector3
	var axis:Basis
	var spin:Vector3
	var velocity:Vector3
	var amplitude:float
	var start:float
	var span:float
	var seed:float
	var tone:Color

var _host
var _low:=false
var _clock:=.0
var _seed:=RandomNumberGenerator.new()
var _banks:Array[Clod]=[]
var _grit:Array[Clod]=[]
var _plumes:Array[Clod]=[]
var slabs:Forms.Batch
var shards:Forms.Batch
var dust:Forms.Batch

func _init(owner:Node3D,arena,low:bool)->void:
	_host=arena
	_low=low
	slabs=Forms.batch(owner,"翻土","rib",STONE,96 if low else 156)
	shards=Forms.batch(owner,"迸石","fleck",STONE,112 if low else 236)
	dust=Forms.mist(owner,arena,"尘锋",56 if low else 104)
	dust.group.material_override.render_priority=-1
	if not low:slabs.group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _foot(p:Vector2)->Vector3:
	var q:Vector3=_host.region.world(p)
	q.y=maxf(.0,q.y)
	return q

func _throw(at:Vector3,side:Vector3,delay:float,impact:bool)->void:
	if _grit.size()>=shards.maximum:return
	var chip:=Clod.new()
	chip.at=at+UP*.078
	var width:=_seed.randf_range(.094,.283)*(1.16 if impact else 1.)
	chip.axis=Basis(UP,_seed.randf_range(.0,TAU)).scaled_local(Vector3(width,width*.64,width*1.22))
	chip.spin=side.cross(UP).rotated(UP,_seed.randf_range(-.66,.66))
	var rise:=_seed.randf_range(2.05,3.98)+(.91 if impact else .0)
	var speed:=_seed.randf_range(.78,2.84)
	chip.velocity=UP*rise+side.rotated(UP,_seed.randf_range(-.53,.53))*speed
	chip.amplitude=_seed.randf_range(5.,14.6)
	chip.start=_clock+delay
	chip.span=2.*rise/GRAVITY
	chip.tone=Color.WHITE*_seed.randf_range(.79,1.22)
	_grit.append(chip)

func _plume(at:Vector3,side:Vector3,delay:float,scale:float)->void:
	if _plumes.size()>=dust.maximum:return
	var puff:=Clod.new()
	puff.at=at
	puff.velocity=side*_seed.randf_range(.49,1.38)+UP*_seed.randf_range(.37,.84)
	puff.axis=Basis(UP,_seed.randf_range(.0,TAU)).scaled_local(Vector3(1.84,1.47,2.69)*scale)
	puff.start=_clock+delay
	puff.span=_seed.randf_range(.41,.69)
	puff.amplitude=_seed.randf_range(.27,.49)
	puff.seed=_seed.randf()
	puff.tone=DUST.lerp(BROWN,puff.seed)
	_plumes.append(puff)

func _heave(at:Vector3,forward:Vector3,side:Vector3,delay:float,width:float,length:float,big:bool)->void:
	if _banks.size()>=slabs.maximum:return
	var bank:=Clod.new()
	bank.at=at
	# 开裂的一沿先翘起，另一沿仍贴着地。两边切口角度相反，不能在路中央垒出第二道墙。
	var across:=UP.cross(forward)
	var facing:=Basis(across,UP,forward).rotated(UP,_seed.randf_range(-.61,.53))
	var height:=_seed.randf_range(.31,.56) if big else _seed.randf_range(.16,.32)
	bank.axis=facing.scaled_local(Vector3(width,height,length))
	bank.velocity=side*_seed.randf_range(.045,.155)
	bank.spin=side.cross(UP)
	bank.amplitude=_seed.randf_range(.36,.91)
	bank.start=_clock+delay
	bank.span=_seed.randf_range(.28,.46)
	bank.seed=_seed.randf()
	bank.tone=Color.WHITE*lerpf(.78,1.15,bank.seed)
	_banks.append(bank)

func _ray(row:Dictionary,lead:bool,lean:bool)->void:
	var a:Vector2=row.start
	var b:Vector2=row.end
	var reach:=a.distance_to(b)/SCALE
	if reach<.16:return
	var width:=clampf(float(row.width)/SCALE,.56,3.5)
	if not _host.eye.contains_effect(_foot(a),_foot(b),width,8.,2.5):return
	var d:=a.direction_to(b)
	var f:=Vector3(d.x,.0,d.y)
	var step:=1.48 if lean else 1.08
	var count:=maxi(1,ceili((reach-.9)/step))
	var spacing:=minf(step,maxf(.25,(reach-.71)/count))
	# 按实际长度跑完八条裂沟，主裂的面积和速度不受镜头远近影响。
	var sign_side:=-1. if _seed.randf()<.5 else 1.
	for i in count:
		var distance:=minf(reach*.99,.71+(i+_seed.randf_range(.09,.93))*spacing)
		var center:=a+d*(distance*SCALE)
		if not _host.cues.seen(center):continue
		if _seed.randf()<.64:sign_side=-sign_side
		var side:=d.orthogonal()*sign_side
		var out:=Vector3(side.x,.0,side.y)
		var beat:=distance*.012+_seed.randf_range(.0,.024)
		var spot:=_foot(center+side*width*_seed.randf_range(.052,.14)*SCALE)
		var block:=width*_seed.randf_range(.115,.269)
		_heave(spot,f,out,beat,block,spacing*_seed.randf_range(.44,1.11),true)
		if not lean and _seed.randf()<(.61 if lead else .36):
			var other:=_foot(center-(side*_seed.randf_range(.095,.17)*width+d*.29*spacing)*SCALE)
			_heave(other,f,-out,beat+.018,block*.66,spacing*_seed.randf_range(.34,.86),false)
		if not lean or i%2==1:_throw(spot,out,beat+.019,false)
		if i%(3 if lean else 2)==0:_plume(spot,out,beat+.038,.89 if lead else .7)

func strike(center:Vector2,data:Dictionary)->void:
	var rays:Array=data.get("rays",[])
	if rays.is_empty():return
	_seed.seed=hash([center,data.get("dir",Vector2.RIGHT)])
	var lean:bool=_low or _host.eye.radius>49. or _host.battle.units.size()>=82
	var n:=0
	# 命中先于尘带分配预算。只看结算快照，已倒下或已移动的敌人也在原处扬石。
	for hit in data.get("contacts",[]):
		var point:Vector2=hit.at
		if not _host.cues.seen(point):continue
		var at:=_foot(point)
		if not _host.eye.contains_effect(at,at,1.36,5.):continue
		var side:=Vector3.RIGHT.rotated(UP,_seed.randf_range(.0,TAU))
		_throw(at,side,.0,true)
		if not lean:
			_throw(at,-side,.0,true)
			_throw(at,side.cross(UP),.032,true)
		if not lean or n%2==0:_plume(at,side,.0,.58)
		n+=1
		if n>=MAX_HITS:break
	for i in rays.size():_ray(rays[i],i==0,lean)

func _ridges()->void:
	for i in range(_banks.size()-1,-1,-1):
		var part:=_banks[i]
		var t:=(_clock-part.start)/part.span
		if t>=1.:
			_banks.remove_at(i)
			continue
		if t<.0:continue
		var pulse:=1.-smoothstep(.25,.92,t)
		var up:=smoothstep(.0,.181,t)*pulse
		var sway:=sin(minf(t*5.1,PI))*.157
		var rise:=up+sway
		var at:=part.at+part.velocity*up-UP*(.109+(1.-up)*.65)
		var axis:=part.axis.rotated(part.spin,-rise*part.amplitude)
		slabs.put(at,axis,part.tone,up,up*pulse*pulse)

func _chips()->void:
	for i in range(_grit.size()-1,-1,-1):
		var part:=_grit[i]
		var age:=_clock-part.start
		if age<.0:continue
		var time:=age/part.span
		if time>=1.32:
			_grit.remove_at(i)
			continue
		# 首跳按抛物线。触地后水平速度降到四成，反弹高度按恢复系数的平方衰减。
		var flight:=minf(age,part.span)
		var rebound:=maxf(.0,age-part.span)
		var at:=part.at+part.velocity*(flight+rebound*.4)
		at.y=part.at.y+part.velocity.y*(flight+rebound*.32)-GRAVITY*.5*(flight*flight+rebound*rebound)
		var weight:=1.-smoothstep(.97,1.32,time)
		var axis:=part.axis.rotated(part.spin,part.amplitude*(flight+rebound*.49))
		shards.put(at,axis*maxf(.018,weight),part.tone,weight,1.-smoothstep(.04,.52,time))

func _clouds()->void:
	for i in range(_plumes.size()-1,-1,-1):
		var part:=_plumes[i]
		var u:=(_clock-part.start)/part.span
		if u>=1.:
			_plumes.remove_at(i)
			continue
		if u<.0:continue
		var at:=part.at+part.velocity*(u*(1.48-.48*u))
		var fade:=part.amplitude*(1.-smoothstep(.22,1.,u))
		dust.stamp(at,part.axis*(.26+u*1.12),part.tone,Color(fade,u,part.seed,.0))

func tick(dt:float)->void:
	if not (_banks or _grit or _plumes):return
	_clock+=dt
	_ridges()
	_chips()
	_clouds()
	for tray in [slabs,shards,dust]:tray.commit()
	if not (_banks or _grit or _plumes):_clock=.0
