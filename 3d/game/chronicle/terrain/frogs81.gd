extends Node3D
## 水边小动物只读战场。落点、演员和时间都不占用战斗对象、导航格或随机数。
## 脚下是提交给渲染的那一对三角面，不能用钳到水面的点击高度。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const ART:="res://models/frog81.glb"
const STILL:=&"Idle"
const TUCK:=&"Crouch"
const LEAP:=&"Jump"
const DIVE:=&"Dive"
const WAKING:=&"出水"
const SUBMERGED:=&"潜泳"
const SIZE:=.12
const TRIGGER:=2.1*Land.SCALE
const DROP_COUNT:=9
const SPLASH_SECS:=1.12
const NORTH_BAY:=Vector2(19.6,5.6)
const CREEK:=Vector2(33.,107.)
const WET:=[T.SHORE,T.MARSH,T.REEDS,T.GRASS,T.PLAIN,T.WATER]

class Pocket:
	var first:Transform3D
	var second:Transform3D
	var pool:Vector3
	var body:Node3D
	var player:AnimationPlayer
	var splash:MultiMeshInstance3D
	var center:Vector2
	var jump_from:Transform3D
	var jump_to:Transform3D
	var trick:=&"Idle"
	var elapsed:=.0
	var rest:=.0
	var pose:=.0
	var swims:=false
	var startled:=false
	var check_in:=.0
	var seed_phase:=.0
	var cycles:=0
	var ring:=-1.
	var kick:=1.
	var dive_count:=0
	var hop_count:=0
	var on_second:=false
	var shown:=false

var ponds:Array[Pocket]=[]
var _bank:Land
var _lake:ShaderMaterial
var _last_motion:=-1.
var _last_wake:=Vector4.ZERO
var _last_wake_b:=Vector4.ZERO

static func install(region):
	var land:Land=region.field
	# 祭风练习的原画岸线另有采样体系，水下也有人为的起火入水落点。
	if not land.humid or land.exercise_shore or DisplayServer.get_name()=="headless":return null
	if not region.geo.water_mat:return null
	var home:=new()
	home.name="野渡池蛙"
	home._bank=land
	home._lake=region.geo.water_mat
	home._sites()
	if home.ponds.is_empty():
		home.free()
		return null
	var rig:=load(ART) as PackedScene
	if not rig:
		home.free()
		return null
	region.add_child(home)
	for i in home.ponds.size():
		if not home._spawn(home.ponds[i],i,rig):
			home.free()
			return null
	return home

func _places(p:Vector2)->bool:
	return _bank.at_m(p) in WET and not _bank.walls.has(Vector2i((p*.5).floor()))

func _heel(p:Vector2)->Transform3D:
	var y:=_bank.sample(_bank.bed,p)
	# Dry, open and clear of dock edges. Check the bed under all four toes.
	if y<.031 or y>.182 or not _places(p):return Transform3D.IDENTITY
	var x:=Vector2(.084,0.)
	var z:=Vector2(0.,.084)
	var rim:=[p-x,p+x,p-z,p+z]
	var feet:=PackedFloat32Array()
	for point:Vector2 in rim:
		if not _places(point):return Transform3D.IDENTITY
		feet.push_back(_bank.sample(_bank.bed,point))
	var n:=Vector3(feet[0]-feet[1],.168,feet[2]-feet[3]).normalized()
	if n.y<.844 or absf(.5*(feet[0]+feet[1])-y)>.012 or absf(.5*(feet[2]+feet[3])-y)>.012:return Transform3D.IDENTITY
	return Transform3D(Basis(Quaternion(Vector3.UP,n)),Vector3(p.x,y+.001,p.y))

func _shore(centre:Vector2,n:Vector2)->Pocket:
	var edge:=centre+n
	var coast:=_bank.sample(_bank.bed,edge)
	var end:=edge+n*.84
	if coast<-.41 or coast>.42 or _bank.sample(_bank.bed,end)>-.106:return null
	var offset:=Vector2(-n.y,n.x)*.239
	for k:float in [.0,-.16,.14,-.3,-.43,.26]:
		var p:=edge+n*k
		var water:=p+.573*n
		if _bank.sample(_bank.bed,water)>-.096 or not _places(water):continue
		var a:=_heel(p-offset)
		if a==Transform3D.IDENTITY:continue
		var b:=_heel(p+offset)
		if b==Transform3D.IDENTITY:continue
		if absf(a.origin.y-b.origin.y)>.115 or _bank.sample(_bank.bed,p)>.218:continue
		var spot:=Pocket.new()
		spot.first=a
		spot.second=b
		spot.center=p
		spot.pool=Vector3(water.x,0.,water.y)
		return spot
	return null

func _sites()->void:
	# 每个片区找最近的合格湿岸，不往码头、悬崖或硬质铺装上放。
	var anchors:=PackedVector2Array()
	if _bank.level=="shuibo_baijing":anchors.append(CREEK)
	if _bank.defense:anchors.append(NORTH_BAY)
	for frac:Vector2 in [Vector2(.28,.31),Vector2(.68,.76),Vector2(.08,.77),Vector2(.88,.18),Vector2(.5,.47),Vector2(.48,.95)]:
		anchors.append(_bank.extent*frac)
	var edges:=PackedVector4Array()
	for y in range(1,_bank.h-1):
		var row:=y*_bank.w
		for x in range(1,_bank.w-1):
			var tile:=_bank.grid[row+x]
			if tile==T.WATER or tile not in WET:continue
			var c:=Vector2i(x,y)
			for side:Vector2i in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
				if _bank.river(c+side):edges.append(Vector4(2*x+1,2*y+1,side.x,side.y))
	for anchor:Vector2 in anchors:
		if edges.is_empty() or ponds.size()>=6:break
		for attempt in mini(32,edges.size()):
			var nearest:=-1
			var distance:=INF
			for j in edges.size():
				var v:=edges[j]
				var d:=anchor.distance_squared_to(Vector2(v.x,v.y))
				if d<distance:
					distance=d
					nearest=j
			var mark:=edges[nearest]
			edges[nearest]=edges[-1]
			edges.resize(edges.size()-1)
			var p:=Vector2(mark.x,mark.y)
			var spaced:=true
			for spot in ponds:
				if p.distance_squared_to(spot.center)<17.*17.:
					spaced=false
					break
			if not spaced:continue
			var site:=_shore(p,Vector2(mark.z,mark.w))
			if site:
				ponds.append(site)
				break

func _spawn(site:Pocket,index:int,rig:PackedScene)->bool:
	site.body=rig.instantiate() as Node3D
	if not site.body:return false
	site.body.name="池蛙%d"%(index+1)
	add_child(site.body)
	site.player=site.body.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not site.player:return false
	for clip:StringName in [STILL,TUCK,LEAP,DIVE]:
		if not site.player.has_animation(clip):return false
	site.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	site.seed_phase=fposmod(site.center.dot(Vector2(.743,-.578)),1.)
	site.rest=3.7+3.5*site.seed_phase+index*.47
	site.pose=fmod(2.8*site.seed_phase+.43*index,3.6)
	site.check_in=.024*index
	site.first.basis=_face(site.first,site.second.origin)
	site.second.basis=_face(site.second,site.pool)
	site.body.transform=site.first
	site.body.hide()
	site.splash=MultiMeshInstance3D.new()
	site.splash.multimesh=MultiMesh.new()
	site.splash.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	site.splash.multimesh.mesh=_drop()
	site.splash.multimesh.instance_count=DROP_COUNT
	site.splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.splash.position=site.pool
	site.splash.hide()
	add_child(site.splash)
	return true

static func _face(surface:Transform3D,point:Vector3)->Basis:
	var forward:=(point-surface.origin).slide(surface.basis.y)
	return Basis.looking_at(forward.normalized(),surface.basis.y)

static func _drop()->SphereMesh:
	var bead:=SphereMesh.new()
	bead.radial_segments=6
	bead.rings=3
	bead.radius=.006
	bead.height=.016
	var glint:=StandardMaterial3D.new()
	glint.albedo_color=Color("a2c6bc")
	glint.roughness=.128
	glint.metallic=.09
	bead.material=glint
	return bead

static func _animate(site:Pocket,clip:StringName,t:float)->void:
	if site.player.assigned_animation!=clip:site.player.play(clip)
	site.player.seek(t,true,true)

func _shy(site:Pocket,stage)->bool:
	var point:=site.center*Land.SCALE
	for actor:SagaUnit in stage.battle.units_near(point,TRIGGER):
		if not is_instance_valid(actor) or actor.faction!=SagaUnit.FACTION_LIANG:continue
		if actor.is_resource or actor.is_building or actor.hp<=0. or not stage.in_sight(actor):continue
		if actor.position.distance_squared_to(point)<TRIGGER*TRIGGER:return true
	return false

static func _splash(site:Pocket,amplitude:float)->void:
	site.ring=.0
	site.kick=amplitude

static func _droplets(site:Pocket)->void:
	if site.ring<.0 or site.ring>.42 or not site.shown:
		if site.splash.visible:site.splash.hide()
		return
	site.splash.show()
	var cloud:=site.splash.multimesh
	for j in DROP_COUNT:
		var angle:=2.4*j+site.seed_phase*TAU
		var stride:=.21+.32*fposmod(j*.41,.97)
		var v:=Vector3(cos(angle)*stride,1.08+.86*fposmod(.354*j,.87),sin(angle)*stride)*site.kick
		var t:=site.ring-.012*(j%3)
		var p:=v*t-Vector3.UP*4.905*t*t
		var fade:=smoothstep(.0,.025,p.y)*(.75+.28*sin(.19+j*7.3))
		var basis:=Basis(Quaternion(Vector3.UP,(v-Vector3.UP*9.81*t).normalized()))
		# Keep a valid normal matrix even after the last bead falls underwater.
		if fade<=.0:p.y=-.27
		cloud.set_instance_transform(j,Transform3D(basis.scaled(Vector3.ONE*maxf(.01,fade)),p))

static func _arc(a:Transform3D,b:Transform3D,f:float,clearance:=SIZE)->Transform3D:
	var pose:=a.interpolate_with(b,smoothstep(.0,1.,f))
	pose.origin=a.origin.lerp(b.origin,f)+Vector3.UP*(4.*f*(1.-f)*clearance)
	return pose

static func _start(site:Pocket,dive:bool)->void:
	site.trick=TUCK
	site.elapsed=.0
	site.swims=dive
	site.jump_from=site.body.transform
	if dive:
		site.jump_to=Transform3D(Basis.looking_at((site.pool-site.jump_from.origin).slide(Vector3.UP).normalized(),Vector3.UP),site.pool+Vector3.UP*.025)
	else:
		site.jump_to=site.second

static func _water_exit(site:Pocket)->void:
	site.elapsed=.0
	site.trick=WAKING
	site.jump_to=site.first
	site.jump_from=Transform3D(Basis.looking_at((site.first.origin-site.pool).slide(Vector3.UP).normalized(),Vector3.UP),site.pool-Vector3.UP*.115)
	site.body.transform=site.jump_from

func _motion(site:Pocket,dt:float,stage)->void:
	site.elapsed+=dt
	if site.ring>=.0:
		site.ring+=dt
		if site.ring>SPLASH_SECS:site.ring=-1.
	if site.trick==STILL or site.trick==SUBMERGED:
		site.check_in-=dt
		if site.check_in<=.0:
			site.check_in=.117
			site.startled=_shy(site,stage)
	if site.trick==STILL:
		site.pose=fmod(site.pose+dt,3.6)
		if site.startled or site.elapsed>=site.rest:_start(site,site.startled or site.on_second)
	site.body.visible=site.shown and site.trick!=SUBMERGED
	if site.trick==TUCK:
		var face:=_face(site.jump_from,site.jump_to.origin)
		site.body.basis=site.jump_from.basis.slerp(face,smoothstep(.0,.3,site.elapsed))
		if site.elapsed>=.4:
			site.jump_from.basis=face
			site.trick=DIVE if site.swims else LEAP
			site.elapsed-=.4
		else:
			if site.shown:_animate(site,TUCK,site.elapsed)
			return
	if site.trick==SUBMERGED:
		if site.elapsed<site.rest or site.startled:
			return
		_water_exit(site)
		site.body.visible=site.shown
	if site.trick==STILL:
		if site.shown:_animate(site,STILL,site.pose)
		return
	var t:=site.elapsed
	var diving:=site.trick==DIVE
	var leaving:=site.trick==WAKING
	var u:=clampf((t-.16)/(.40 if diving else .48),.0,1.)
	if diving and t>=.56:
		if t-dt<.56:_splash(site,1.)
		var slip:=clampf((t-.56)/.24,.0,1.)
		site.body.transform=site.jump_to.translated_local(Vector3(0.,-.271*slip,-.181*slip))
	else:
		# When climbing back onto the bank the frog turns only as it lands.
		site.body.transform=_arc(site.jump_from,site.jump_to,u,.169 if leaving else SIZE)
		if leaving and t>=.204 and t-dt<.204:_splash(site,.69)
	if site.shown:_animate(site,DIVE if diving else LEAP,minf(t,.799))
	if t<.8:return
	site.elapsed-=.8
	site.pose=.0
	if diving:
		site.trick=SUBMERGED
		site.dive_count+=1
		site.rest=3.45+site.seed_phase*4.13
		site.body.hide()
	else:
		site.trick=STILL
		site.on_second=not leaving
		if leaving:site.cycles+=1
		else:site.hop_count+=1
		site.rest=3.8+4.1*fposmod(.46*site.cycles+site.seed_phase+(.0 if leaving else .59),1.)

func tick(stage,now:float)->void:
	var dt:=clampf(now-_last_motion,.0,.18) if _last_motion>=.0 else .0
	_last_motion=now
	var a:=Vector4.ZERO
	var b:=Vector4.ZERO
	var eye:Vector3=stage.eye.global_position
	for site in ponds:
		# Ground and water have the same visibility rule. Do not reveal a unit
		# through ripples, a shadow or a reflected silhouette in the fog.
		site.shown=not stage.battle.fog or (stage.battle.is_visible_world(site.center*Land.SCALE) and stage.battle.is_visible_world(Vector2(site.pool.x,site.pool.z)*Land.SCALE))
		_motion(site,dt,stage)
		_droplets(site)
		if not site.shown or site.ring<.0:continue
		var reach:=1.-smoothstep(19.,35.,site.pool.distance_to(eye))
		if reach<=.0:continue
		var wake:=Vector4(site.pool.x,site.pool.z,site.ring,reach*site.kick)
		if wake.w>a.w:
			b=a
			a=wake
		elif wake.w>b.w:b=wake
	if a!=_last_wake:
		_last_wake=a
		_lake.set_shader_parameter("shore_wake81",a)
	if b!=_last_wake_b:
		_last_wake_b=b
		_lake.set_shader_parameter("shore_wake_b81",b)
