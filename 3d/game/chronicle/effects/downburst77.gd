extends RefCounted
## Gongsun Sheng's storms. Positions are read from the revealed TimedFx,
## the blocked cells, the rendered pack and the actual summon, respectively.
## No timers, frame counters, simulation RNG or ownership of battle nodes.
const Craft = preload("res://chronicle/effects/craft.gd")
const Water = preload("res://chronicle/effects/downburst77.gdshader")
const Ice = preload("res://chronicle/effects/downburst77_ice.gdshader")
const TYPES := {"gong_blackrain":"BlackRainFx","gong_icewall":"IceWallFx","gong_slow":"BeastStampedeFx"}
const COLD := Color("68cfcf")
const FOAM := Color("c2e6f9")
const GOLD := Color("ffca61")
const EARTH := Color("ba9663")
const DROP := Color("374f72")
const WALL_SIGHTS := 16
var _owner:WeakRef
var _rain:Craft.Pool
var _waves:Craft.Pool
var _air:Craft.Pool
var _ice:CrystalBatch
var _standing:Array[Vector4]=[]
var _standing_count:=0
var _effects:Dictionary={}
var _dragons:Dictionary={}
var _showers:Dictionary={}
var pool85 := preload("res://chronicle/effects/rain_pool85.gd").new()

# A MultiMesh is sorted as one transparent object by the renderer. Submit
# the exposed prisms back-to-front inside that draw too. Ties use the input
# index, so a stationary or paused wall never shuffles its overlapping faces.
class CrystalBatch extends Craft.Pool:
	var eye_axis:=Vector3.BACK
	var order:Array[Vector2]=[]
	var parts:Array[Transform3D]=[]
	var hues:=PackedColorArray()
	var marks:=PackedVector2Array()

	func put(at:Vector3,axis:Basis,tint:Color,kind:float,heat:float)->void:
		if count>=maximum:return
		if parts.is_empty():
			parts.resize(maximum)
			hues.resize(maximum)
			marks.resize(maximum)
		var depth:=eye_axis.dot(at+axis.y*.42)
		order.append(Vector2(depth,float(count)))
		parts[count]=Transform3D(axis,at)
		hues[count]=tint
		marks[count]=Vector2(kind,heat)
		count+=1

	func commit()->void:
		if count>0:
			order.sort()
			count=0
			for index in order:
				var i:=int(index.y)
				super.put(parts[i].origin,parts[i].basis,hues[i],marks[i].x,marks[i].y)
			order.clear()
		super.commit()

# Each landing spot is fixed for one fall and its splash. Only cache geometry,
# never visibility. A camera move or a fog change can reveal part of the fall.
class Drop:
	var seed:float
	var speed:float
	var flight:float
	var offset:float
	var origin:float
	var cycle:=-1.
	var site:float
	var ray:Vector2
	var point:Vector2
	var base:=Vector3.INF
	var normal:=Vector3.INF
	var covered:=false
	var surface:=0
	var revision:=-1
	var bed:=.0

	static func sample(k:float)->float:
		return fposmod(sin(k*19.237+.317)*18673.177,1.)

	func _init(i:int,salt:float)->void:
		seed=sample(i+.31+salt)
		speed=14.7+5.1*seed
		flight=(7.3+2.52*sample(i+salt+5.7))/speed
		offset=sample(i+salt+17.4)
		origin=salt+i*3.17

func setup(art)->void:
	_owner=weakref(art)
	var rim:=TorusMesh.new()
	rim.inner_radius=.864
	rim.outer_radius=1.
	rim.rings=20
	rim.ring_segments=5
	_rain=Craft.Pool.new(art,Craft.streak(),Water,640)
	# About a third of each shower is in the impact phase. Leave room for
	# overlapping falls and the pack crossing the same patch of water.
	_waves=Craft.Pool.new(art,rim,Water,320)
	_air=Craft.Pool.new(art,art.bead,Water,704)
	_ice=CrystalBatch.new(art,_cleave(),Ice,340)
	_standing.resize(WALL_SIGHTS)

# The fracture planes narrow towards a broken, off-centre crown. Keeping
# the sides in three bands gives each secondary splinter a different cut
# when turned, without displacing the real footprint in the shader.
static func _cleave()->ArrayMesh:
	const SIDES:=10
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_smooth_group(-1)
	var ribs:=[]
	for j in SIDES:
		var a:=TAU*float(j)/SIDES+.093*sin(j*3.65)
		var ray:=Vector3(cos(a),.0,sin(a))
		var radius:=.92+.11*sin(4.7*a+.47)
		var shoulder:=.69+.12*sin(a+1.1)+.074*sin(a*3.5)
		ribs.append([ray*radius-Vector3.UP*.074,
			ray*(radius*.98)+Vector3(.016,.34+.069*cos(4.7*a),-.027),
			ray*(radius*.79)+Vector3(.065,shoulder,.034),
			ray*(radius*.46)+Vector3(.108,.871+.084*sin(a+.4),-.018),
			Vector3(.216,1.,-.123)])
	for j in SIDES:
		var left:Array=ribs[j]
		var right:Array=ribs[(j+1)%SIDES]
		var u:=float(j)/SIDES
		var v:=float(j+1)/SIDES
		# Unwrap by arc and actual height. Projecting an oblique fracture
		# texture across a narrow sloping face can stretch it into stripes.
		for k in 3:
			Craft._quad(shape,[left[k],right[k],left[k+1],right[k+1]],
				[Vector2(u,left[k].y),Vector2(v,right[k].y),
				Vector2(u,left[k+1].y),Vector2(v,right[k+1].y)])
		shape.set_uv(Vector2(u,left[3].y))
		shape.add_vertex(left[3])
		shape.set_uv(Vector2(v,right[3].y))
		shape.add_vertex(right[3])
		shape.set_uv(Vector2((u+v)*.5,1.))
		shape.add_vertex(left[4])
	shape.generate_normals()
	return shape.commit()

func warmup(room:SubViewport,focus:Vector3)->void:
	for pool:Craft.Pool in [_rain,_waves,_air,_ice]:
		var test:=Craft.Pool.new(room,pool.mesh.mesh,Ice if pool==_ice else Water,1)
		test.put(focus,Basis.IDENTITY,COLD,0.,.3)
		test.commit()

func event(key:String,unit:SagaUnit,p:Vector2,data:Dictionary)->bool:
	if key!="ability" or not _owner or not is_instance_valid(unit) or unit.key!="gongsun_sheng":return false
	var id:=String(data.get("id",""))
	if not TYPES.has(id) and id!="gong_dragon":return false
	var art=_owner.get_ref()
	if not art or not art.host.in_sight(unit) or not art.host.seen(p):return false
	# The simulation adds the effect immediately before emitting "ability".
	# Binding to that object distinguishes rain from unrelated fire/poison
	# skills that also use BlackRainFx, even during simultaneous casts.
	if TYPES.has(id):
		var pending:Array=art.host.pending
		for j in range(pending.size()-1,-1,-1):
			var fx=pending[j]
			if not is_instance_valid(fx) or fx.is_queued_for_deletion():continue
			if fx.effect_name()!=TYPES[id]:continue
			_effects[fx.get_instance_id()]=id
			break
	else:
		var effect:Dictionary=data.get("effect",{})
		var lifetime:=float(effect.get("dur",15.))
		var units:Array=art.battle.units
		for j in range(units.size()-1,-1,-1):
			var dragon:SagaUnit=units[j]
			if not is_instance_valid(dragon) or not dragon.is_summon or dragon.hp<=.0 or dragon.summon_kind!="dragon":continue
			if dragon.faction!=unit.faction or dragon.stat_owner_key!=unit.key or dragon.stat_ability_id!=id:continue
			if dragon.summoner_entity>0 and dragon.summoner_entity!=unit.entity_id:continue
			if not is_equal_approx(dragon._summon_ttl,lifetime):continue
			if art.host.in_sight(dragon):
				_dragons[dragon.get_instance_id()]=[weakref(dragon),dragon._summon_ttl]
			break
	return false

func tick()->void:
	if not _owner:return
	var art=_owner.get_ref()
	if not art:return
	if _effects.is_empty() and _dragons.is_empty() and art.fields.is_empty() and not pool85.active and art.stage.stampede.tracks.is_empty():return
	pool85.begin(art)
	for uid in _effects.keys():
		if not art.fields.has(uid) and not art.fleet.has(uid):
			_effects.erase(uid)
			_showers.erase(uid)
	var available:=_rain.maximum
	for uid in art.fields:
		var area=art.fields[uid]
		if area.name_fx!="BlackRainFx" or not area.active:continue
		if not _effects.has(uid):
			# Restored fields enter the tree without a cast event.
			if area.source.follow!=null:continue
			for dot in art.battle._ground_dots:
				if dot.get("ability_id","")=="gong_blackrain" and dot.pos==area.start and is_equal_approx(dot.r,area.source.rad):
					_effects[uid]="gong_blackrain"
					break
		if _effects.get(uid,"")!="gong_blackrain":continue
		var source=area.source
		pool85.add(uid,area.start/16.,source.rad/16.,source.dur-source.t,source.t)
		if not area.spray:continue
		# Keep the existing field's lamp, perimeter and quality budget. Reserve
		# complete showers so the overflow cannot flicker as drops hit the ground.
		var count:=mini(area.spray.amount,292)
		if count>available:
			area.spray.show()
			continue
		available-=count
		area.spray.hide()
		_shower(art,area,uid,count)
	pool85.finish(art.stage)
	for uid in _effects:
		if not art.fleet.has(uid):continue
		var pair:Array=art.fleet[uid]
		if pair[0]=="BeastStampedeFx":_pack(art,pair[1],uid)
	for uid in _dragons.keys():
		var link:Array=_dragons[uid]
		var dragon:SagaUnit=link[0].get_ref()
		if not is_instance_valid(dragon) or dragon.is_queued_for_deletion() or dragon.hp<=.0:
			_dragons.erase(uid)
			continue
		var age:float=link[1]-dragon._summon_ttl
		if age<.0 or age>1.23:
			_dragons.erase(uid)
		elif art.host.in_sight(dragon) and art.host.seen(dragon.position):
			_rise(art,dragon,age)
	art.stage.stampede.draw(art,self)
	_rain.commit()
	_waves.commit()
	_air.commit()
	if _ice.count>0:
		var ice_mat:=_ice.group.material_override as ShaderMaterial
		if _standing_count>0:ice_mat.set_shader_parameter("standing",_standing)
		ice_mat.set_shader_parameter("standing_count",_standing_count)
	_standing_count=0
	_ice.commit()

static func _point(pos:Vector3)->Vector2:
	return Vector2(pos.x,pos.z)*16.

func skid(pos:Vector3,dir:Vector3,alpha:float,phase:float,age:float,scale:float)->void:
	if alpha<.004:return
	var width:=(.37+age)*scale
	var size:=Vector3(1.163,.848,1.958)*width
	var axis:=Basis(Vector3.UP.cross(dir),Vector3.UP,dir).scaled_local(size)
	_air.put(pos,axis,Color(EARTH,alpha),4.,phase)

# Wind-turned wakes stay at the point of impact. Their crests split into
# two irregular sheets and a few falling droplets instead of round mist puffs.
func spray(art,at:Vector3,dir:Vector3,side:Vector3,t:float,lift:float,seed:float,span:float)->void:
	if lift<.009:return
	var run:=dir*(1.14+.473*t)*span
	var across:=(side*(.63+.364*t)+Vector3.UP*.156)*span
	var root:=at+Vector3.UP*.096+side*(.071+.149*t)*span
	var a:=root-run*.73
	if not art.host.seen(_point(a)) or not art.host.seen(_point(a+run)):return
	var stroke:=Basis(across.cross(run).normalized()*.01,across,run)
	art.lines.put(a,stroke,Color(FOAM,.973*lift),-8.,seed)
	if t>=.78:return
	for i in 3:
		var jitter:=.5+.5*sin(seed*3.14+float(i)*17.13)
		var u:=t/(.437+.31*jitter)
		if u>1.:continue
		var flight:=4.*u*(1.-u)
		var spot:=at+span*(side*(.063+.127*i+u*.373)+dir*(.127-.226*i+.165*u)+Vector3.UP*(.061+flight*(.134+.227*jitter)))
		var size:=span*(.035+.036*jitter)*sqrt(flight)
		if size<.008:continue
		_air.put(spot,Basis.from_scale(Vector3(size,size*1.45,size)),Color(FOAM,.896*lift),2.,seed+i)


func _cloud(pos:Vector3,span:Vector3,col:Color,alpha:float,phase:float)->void:
	if alpha<.006:return
	_air.put(pos,Basis.from_scale(span),Color(col,alpha),3.,phase)

func _ring(base:Vector3,radius:float,color:Color,alpha:float,phase:float,normal:=Vector3.UP)->void:
	if alpha<.01 or radius<.025:return
	var axes:=Basis(Quaternion(Vector3.UP,normal))*Basis.from_scale(Vector3(radius,.063,radius))
	# Offset vertically so a slope never slides the contact center across fog.
	_waves.put(base+Vector3.UP*(.054/maxf(.5,normal.y)),axes,Color(color,alpha),1.,phase)

func _shower(art,area,uid:int,count:int)->void:
	var fx=area.source
	var ahead:=Engine.get_physics_interpolation_fraction()*Engine.time_scale/float(Engine.physics_ticks_per_second)
	var age:float=clampf(fx.dur-fx.t+ahead,.0,fx.dur)
	var fade:=smoothstep(.0,.16,age)*smoothstep(.0,.41,fx.t)
	if fade<=.0:return
	if not _showers.has(uid):_showers[uid]=[]
	var drops:Array=_showers[uid]
	if drops.size()<count:
		var salt:float=fposmod(area.start.x*.079+area.start.y*.167,173.)
		for i in range(drops.size(),count):drops.append(Drop.new(i,salt))
	var host=art.host
	var far:=smoothstep(9.,49.,art.stage.eye.radius)
	var gale:float=art.stage.wind
	var chart=host.region.field
	var roof_revision:int=pool85._shelter.updates if pool85._shelter else 0
	for i in count:
		var drop:Drop=drops[i]
		var seed:=drop.seed
		var span:=drop.flight+.226
		var phase:=age/span+drop.offset
		var cycle:=floorf(phase)
		var strike:=(phase-cycle)*span-drop.flight
		if cycle!=drop.cycle:
			drop.cycle=cycle
			drop.site=drop.origin+cycle*37.13
			drop.ray=Vector2.from_angle(Drop.sample(drop.site)*TAU)
			drop.point=area.start+drop.ray*(sqrt(Drop.sample(drop.site+.7))*fx.rad*.981)
			drop.base=Vector3.INF
			drop.normal=Vector3.INF
		if not host.seen(drop.point):continue
		if not drop.base.is_finite() or drop.revision!=roof_revision:
			drop.revision=roof_revision
			var xz:=drop.point/16.
			drop.bed=chart.ground(xz)
			drop.base=Vector3(xz.x,drop.bed+.01,xz.y)
			drop.covered=pool85.sheltered(xz,drop.bed)
			var tile:int=chart.at_m(xz)
			drop.surface=1 if tile in [GameMap.T.TOWN,GameMap.T.PLAZA,GameMap.T.DOCK,GameMap.T.HALL] else 0
		if drop.covered:continue
		var base:=drop.base
		var over_water:=false
		var tilt:=Vector3.UP
		if drop.bed<.23:
			var crest:=pool85.swell(Vector2(base.x,base.z))
			if crest.z>drop.bed:
				over_water=true
				base.y=crest.z+.016
				tilt=Vector3(crest.x,1.,crest.y).normalized()
		var strength:=fade*(.61+.39*seed)
		if strike<.0:
			# The time remaining fixes both position and tangent. Stronger
			# gusts bend the trace upstream without moving the contact site.
			var drift:=Vector3(2.54+2.7*gale+.76*seed,-drop.speed,.91+.39*sin(drop.site))
			var tip:=base+drift*strike
			var length:=minf(.86,.029*drift.length()+.24*far)
			var axis:=drift.normalized()
			var tail:=tip-axis*length
			if not host.seen(_point(tip)) or not host.seen(_point(tail)):continue
			var width:=(.014+.011*seed)*(1.+1.08*far)
			var basis:=Basis.looking_at(axis,Vector3.UP,true).scaled_local(Vector3(width,width,length))
			var alpha:=strength*.84*smoothstep(.0,.059,strike+drop.flight)
			_rain.put(tail,basis,Color(DROP,alpha),0.,seed)
		else:
			var s:=strike/.226
			var radius:=.044+strike*(.87+.62*seed)
			if not over_water and not drop.normal.is_finite():
				drop.normal=host.region.normal_at(Vector2(base.x,base.z))
			var hue:=FOAM if over_water else (Color("a6ced9") if drop.surface==1 else Color("986e49"))
			var radius_scale:=1.17 if over_water else (.8 if drop.surface==1 else .59)
			var normal:=tilt if over_water else drop.normal
			_ring(base-Vector3.UP*.034,radius*radius_scale,hue,strength*(1.-s)*.78,drop.site,normal)
			if over_water and strike>.07:
				_ring(base-Vector3.UP*.037,(radius-.06)*.62,hue,strength*(1.-s)*.49,drop.site+.33,tilt)
			for side in [-1.,1.]:
				var dir:=Vector3(drop.ray.x,0.,drop.ray.y)*float(side)
				var pos:=base+dir*(strike*(.61+seed))
				var lift:=1.21 if over_water else (1.09 if drop.surface==1 else .84)
				pos.y+=strike*((1.12+.71*seed)*lift-4.9*strike)
				if not host.seen(_point(pos)):continue
				var size:=(.037+.037*seed)*(1.-.41*s)
				var spray:=FOAM if side>0. or over_water else hue
				_air.put(pos,Basis.from_scale(Vector3(size,size*1.52,size)),Color(spray,(1.-s)*strength),2.,seed)

# Called from Rituals._draw_fx in place of the opaque shared crystal pass.
# Unrelated ice users and saves lacking the blocked cells use that pass.
func draw_wall(uid:int,fx)->bool:
	if _effects.get(uid,"")!="gong_icewall":return false
	if _ice.count+fx.cells.size()*11>_ice.maximum:return false
	var art=_owner.get_ref()
	if not art:return false
	_ice.eye_axis=art.stage.eye.global_basis.z
	if not fx.cells.is_empty():_wall(art,fx)
	var age:float=fx.dur-fx.t
	if age<.66 and art.host.seen(fx.position) and art.stage.eye.contains(fx.position,234.):
		_rime(art,fx,age)
	# 已收到本次施法事件时，空数组表示整段未封格。旧存档没有事件，仍走上面的兼容路径。
	return true

# 伤害和减速扫过整段，仍有活兵的采样点可能留下通路。碎霜随霜锋贴地绽开，
# 半秒内从中间消融。只有 _wall 按真实封格竖起长时冰柱。
func _rime(art,fx,age:float)->void:
	var side:Vector2=fx.dir
	var across:=side.orthogonal()
	var span:float=fx.half_len
	var n:=clampi(roundi(span/13.),3,9)
	var yaw:=-side.angle()
	for i in range(-n,n+1):
		if _ice.count+2>_ice.maximum:return
		var seed:=Drop.sample(float(i+13)*2.97)
		var along:=(i+(seed-.5)*.24)*span/(n+.42)
		var t:=age-.126*absf(along)/span
		if t<=.0 or t>=.53:continue
		var site:Vector2=fx.position+side*along+across*(seed-.5)*6.
		if art.battle.map.world_to_cell(site) in fx.cells or not art.host.seen(site):continue
		var fade:=smoothstep(.0,.056,t)*(1.-smoothstep(.19+.11*seed,.53,t))
		if fade<.025:continue
		var scale:=sqrt(fade)
		var skew:=Basis(Vector3.UP,yaw+(seed-.5)*1.17)
		var size:=Vector3((.26+.17*seed)*scale,(.064+.043*seed)*fade,(.22-.065*seed)*scale)
		_ice.put(art._at(site,.018),skew.scaled_local(size),FOAM,seed*6.,1.25*fade)
		var splinter:=site+across*(5.7 if i%2 else -5.7)+side*(seed-.5)*6.4
		if not art.host.seen(splinter):continue
		skew=Basis(Vector3.UP,yaw+.89-seed*.32)
		size=Vector3(.178*scale,(.184-.073*seed)*fade,.094*scale)
		_ice.put(art._at(splinter,.009),skew.scaled_local(size),FOAM,seed*3.,fade)

# 只记录已经显示的角色。脚底和胸口投到同一深度，供迎向镜头的冰晶透出站位。
# 按真实模型插值后的位置计算，切换镜头、读档或重新入雾均不沿用上一帧位置。
func _wall_sight(art,fx)->void:
	if _standing_count>=WALL_SIGHTS:return
	var view:Transform3D=art.stage.eye.get_camera_transform().affine_inverse()
	for unit:SagaUnit in art.battle.units_near(fx.position,fx.half_len+80.):
		if not is_instance_valid(unit) or unit.is_building or unit.is_resource or unit.hp<=.0:continue
		var offset:Vector2=unit.position-fx.position
		if absf(offset.cross(fx.dir))>80. or absf(offset.dot(fx.dir))>fx.half_len+80.:continue
		var person=art.stage.people.get(unit.entity_id)
		if not is_instance_valid(person) or person.u!=unit or not person.is_visible_in_tree():continue
		if not art.host.in_sight(unit) or not art.host.seen(unit.position):continue
		var foot:Vector3=view*person.global_position
		var top:=foot+view.basis.y*(1.85 if unit.is_cavalry else 1.27)
		if foot.z>=-.12 or top.z>=-.12:continue
		var shape:=Vector4(foot.x,foot.y,foot.z,maxf(.0,top.y*foot.z/top.z-foot.y))
		var found:=_standing.find(shape)
		if found>=0 and found<_standing_count:continue
		_standing[_standing_count]=shape
		_standing_count+=1
		if _standing_count==WALL_SIGHTS:break

func _wall(art,fx)->void:
	if not art.host.seen(fx.position) or not art.stage.eye.contains(fx.position,234.):return
	_wall_sight(art,fx)
	var age:float=maxf(.0,fx.dur-fx.t)
	var along:=Vector3(fx.dir.x,0.,fx.dir.y)
	var face:=Vector3.UP.cross(along)
	for cell:Vector2i in fx.cells:
		var center:Vector2=art.battle.map.cell_to_world(cell)
		if not art.host.seen(center):continue
		var distance:float=absf((center-fx.position).dot(fx.dir))/maxf(12.,fx.half_len)
		var local:=age-distance*.126
		if local<=.0:continue
		var growth:=smoothstep(.0,.18,local)*smoothstep(.0,.37,fx.t)
		var base:Vector3=art._at(center)
		var seed:=Drop.sample(cell.x*73.+cell.y*.47)
		var hot:=1.-smoothstep(.02,.59,local)+.72*(1.-smoothstep(.0,.49,fx.t))
		if growth>.012:
			var radial:=sqrt(growth)
			# The heaved central slab and the five fractured flanks all
			# follow this cell's own growth, not the artist's target line.
			for j in 6:
				var number:=Drop.sample(seed*19.35+float(j))
				var angle:=seed*TAU+float(j)*TAU*.2+(number-.5)*.37
				var spoke:=Vector3(cos(angle),.0,sin(angle))
				var height:=1.02+number*.98 if j else 2.14+seed*.49
				var breadth:=.30+number*.095 if j else .806
				var root:=spoke*.014
				var lean:=spoke*(seed*.114*height)
				if j:
					# 每个真阻挡格宽两米。沿方格边折回斜牙，保留朝角落伸展的余地。
					# 下两层最宽约 1.05 倍半径，肩部收窄，故只给上沿多让出少许空间。
					var heel:=.965-1.065*breadth
					var lip:=.965-.90*breadth
					root=(spoke*(.56+.19*number)).clampf(-heel,heel)
					var crown:=root+spoke*(.16+.32*number)+Vector3.UP.cross(spoke)*(.23-.46*number)
					lean=crown.clampf(-lip,lip)-root
				var site:=base+root
				if not art.host.seen(_point(site)):continue
				var skew:=Basis(Quaternion(Vector3.UP,(Vector3.UP*height+lean).normalized()))
				var axis:=skew*Basis(Vector3.UP,angle+.31*number)
				var size:=Vector3(breadth*radial,height*growth,breadth*radial*(.66+.31*number))
				_ice.put(site,axis.scaled_local(size),COLD,number*6.,hot)
		for signum in [-1.,1.]:
			var side:=face*float(signum)
			var pos:=base+side*.46+along*((seed-.5)*.46)
			if not art.host.seen(_point(pos)):continue
			var cycle:=local*.91+seed*5.+float(signum)*.21
			var u:=fposmod(cycle,1.)
			var mist:=pos+side*(.18+.46*u)+along*(.27*sin(cycle*1.7))
			mist.y+=.12+.26*u
			if art.host.seen(_point(mist)):
				_cloud(mist,Vector3(1.62,.56,.97)*(.56+.78*u),FOAM,(.27+.37*hot)*sin(PI*u)*growth,cycle)
		# Splinters leave the wall during the initial thrust and when the
		# obstruction retracts. Their paths terminate at the local surface.
		var collapse:bool=fx.t<.47
		var burst:float=.47-fx.t if collapse else local
		if burst>.52:continue
		for i in 5:
			var h:=Drop.sample(seed*23.+i)
			var t:=burst-h*.066
			if t<=.0:continue
			var dir:=Vector3(cos(i*2.4+seed),0.,sin(i*2.4+seed))
			var pos:=base+dir*(.23+t*(1.1+1.42*h))
			if not art.host.seen(_point(pos)):continue
			pos.y+=(.98+h*.59 if collapse else .18)+t*((-.87 if collapse else 1.4+1.3*h)-4.9*t)
			if pos.y<art._at(_point(pos)).y:continue
			var size:=(.074+.089*h)*(1.-smoothstep(.24,.44,t))
			if size<.009:continue
			var spin:=Basis(dir,seed+i+t*9.7)*Basis(Vector3.UP,t*12.1)
			# 飞离墙体的碎片不参与站位透视。
			_ice.put(pos,spin.scaled_local(Vector3(size,size*2.71,size*.71)),Color(FOAM,.0),h*6.,.72)
	if fx.cells.size()>1:_seams(art,fx,age)

# 仅在同一面墙内、两侧均可见的共边处长出低矮晶脊。相隔一格或只碰到角的柱子不能连。
func _seams(art,fx,age:float)->void:
	var chart=art.battle.map
	for tile:Vector2i in fx.cells:
		var a:Vector2=chart.cell_to_world(tile)
		if not art.host.seen(a):continue
		for step:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not fx.cells.has(tile+step):continue
			if _ice.count+2>_ice.maximum:return
			var b:Vector2=chart.cell_to_world(tile+step)
			if not art.host.seen(b):continue
			var reach:=maxf(absf((a-fx.position).dot(fx.dir)),absf((b-fx.position).dot(fx.dir)))
			var local:=age-.126*reach/maxf(12.,fx.half_len)
			var rise:float=smoothstep(.0,.18,local)*smoothstep(.0,.37,fx.t)
			if rise<.015:continue
			var edge:=(a+b)*.5
			var seed:=Drop.sample(edge.x*.43+edge.y*1.37)
			var glare:=1.-smoothstep(.0,.49,local)+.6*(1.-smoothstep(.0,.41,fx.t))
			var scale:=sqrt(rise)
			var yaw:=-Vector2(step).angle()
			var size:=Vector3(.64*scale,(.4+.22*seed)*rise,.48*scale)
			var skew:=Basis(Vector3.UP,yaw+.39*(seed-.5))
			_ice.put(art._at(edge),skew.scaled_local(size),COLD,seed*6.,glare)
			var lip:=edge+Vector2(step).orthogonal()*(6.2 if seed<.5 else -6.2)
			skew=Basis(Vector3.UP,yaw+.67)*Basis(Vector3.BACK,.49*(seed-.5))
			size=Vector3(.235*scale,(.81-.27*seed)*rise,.21*scale)
			_ice.put(art._at(lip),skew.scaled_local(size),FOAM,seed*3.,glare)

func _pack(art,fx,uid:int)->void:
	var models:Array=art.herd.get(uid,[])
	var age:float=maxf(.0,fx.dur-fx.t)+art.ahead
	var dir:=Vector3(fx.dir.x,0.,fx.dir.y)
	var side:=Vector3.UP.cross(dir)
	for i in models.size():
		var model=models[i]
		if not is_instance_valid(model) or not model.visible:continue
		var point:Vector3=model.position
		if not art.host.seen(_point(point)):continue
		var path:Vector2=art.stage.stampede.gallop(fx,i,age*fx.travel_speed)
		var run:=path.x
		var fade:=path.y
		for j in 4:
			# Once a print is laid down its world position no longer follows
			# the animal. The stride spacing follows the live travel speed.
			var stride:=run/57.+float(j)*.25+.131*i
			var u:=fposmod(stride,1.)
			var hit:=point-dir*(u*57./16.+.44)+side*(.24 if j%2==0 else -.24)
			var chart:=_point(hit)
			if not art.host.seen(chart):continue
			var floor_pos:Vector3=art._at(chart)
			if floor_pos.y<=.026:
				var gleam:=fade*smoothstep(.0,.102,u)*(1.-smoothstep(.28,1.,u))
				_ring(floor_pos,.086+u*.538,FOAM,.56*gleam,stride)
				spray(art,floor_pos,dir,side*(1. if j%2==0 else -1.),u,.891*gleam,floorf(stride)*4.355+i*.93+j,.648)
				continue
			var pos:=floor_pos+Vector3.UP*(.12+.37*u)+side*(.19*u*sin(i*2.5+j))
			if not art.host.seen(_point(pos)):continue
			var gain:=fade*smoothstep(.0,.13,u)*(1.-smoothstep(.28,1.,u))
			skid(pos,dir,gain*.614,stride,u,1.03+.18*sin(i*4.6+j))
			if u<.62 and gain>.012:
				var chip:=pos+Vector3.UP*(.16*sin(PI*u/.62))
				art.rocks.put(chip,Basis(Vector3.RIGHT,stride*9.).scaled_local(Vector3(.14,.086,.19)*gain),EARTH,1.,.0)

func _rise(art,dragon:SagaUnit,age:float)->void:
	var entry=art.stage.beasts.herd.get(dragon.entity_id)
	if not entry or entry.u!=dragon or not entry.sight or not entry.model.visible:return
	var base:Vector3=entry.model.position
	if not art.host.seen(_point(base)):return
	var gain:=smoothstep(.0,.11,age)*(1.-smoothstep(.69,1.23,age))
	for strand in 2:
		var prior:=Vector3.INF
		for j in 15:
			var h:=age*.97-j*.031
			if h<=.0:break
			var a:=strand*PI+8.7*h
			var radius:=1.37-.87*smoothstep(.0,1.13,h)
			var q:=base+Vector3(cos(a)*radius,.13+h*2.84,sin(a)*radius)
			if not art.host.seen(_point(q)):
				prior=Vector3.INF
				continue
			var strength:=gain*(1.-j/15.)
			if prior.is_finite():art._line(q,prior,.074*strength,GOLD,1.22,.9*strength)
			if j%3==0:art._orb(q,FOAM if j==0 else GOLD,.18*strength,1.84,.82*strength)
			prior=q
		var wake:=base+Vector3(.52 if strand else -.52,.11+.37*age,.0)
		if art.host.seen(_point(wake)):
			_cloud(wake,Vector3(1.75,.78,1.65)*(.75+age),GOLD,.37*gain,age+strand)
