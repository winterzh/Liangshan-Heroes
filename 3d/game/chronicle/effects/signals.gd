extends Node3D
## Render signals may be dropped outside the view. Never advance simulation or consume battle RNG.
const Rupture=preload("res://chronicle/effects/fissure.gd")
const Halo=preload("res://chronicle/effects/halo.gd")
const Clod=preload("res://chronicle/effects/clods.gdshader")
const Brush=preload("res://chronicle/effects/strokes.gd")
const ContactSpark=preload("res://chronicle/effects/contact_spark79.gd")
const Flights=preload("res://chronicle/effects/flights.gd")
var flights:Flights
const Rituals=preload("res://chronicle/effects/rituals.gd")
var rituals:Rituals
const LIN:=Color("67c6f7")
const WHITE:=Color("eee6ff")
const MONK:=Color("ffb049")
const TALLY:=Color("ffe19c")
var pen:ArrayMesh
var stage
var region
var battle:SagaBattle
var quality:=1
var heights:ImageTexture
var halo_surfaces:=Halo.Surfaces.new()
var chip:Mesh
var chip_material:ShaderMaterial
var active:Dictionary={}
var labels:Dictionary={}
var pending:Array[Node]=[]
var staging:SubViewport
var preload_frames:=0

# 回音的主圈只依赖原点、半径、质量和本场地形。起手期分帧备好几何，
# 不入树、不点灯、不读取敌人。小圈仍然完全由命中结果决定。
class EchoTask:
	var actor:SagaUnit
	var serial:int
	var center:Vector2
	var radius:float
	var mesh:Rupture
	var ready:=false

var echo_jobs:Dictionary={}

func _exit_tree()->void:
	for job:EchoTask in echo_jobs.values():job.mesh.free()
	echo_jobs.clear()

func plan_echo(unit:SagaUnit,p:Vector2,radius:float)->void:
	if radius<96. or radius>640. or not in_sight(unit) or not seen(p):return
	if echo_jobs.has(unit.entity_id):
		echo_jobs[unit.entity_id].mesh.free()
		echo_jobs.erase(unit.entity_id)
	# 限制预备内存。没进入预备队列时，在实际出招帧走相同的完整生成路径。
	if echo_jobs.size()>=6:return
	var job:=EchoTask.new()
	job.actor=unit
	job.serial=unit._cast_serial
	job.center=p
	job.radius=radius
	job.mesh=Rupture.new()
	job.mesh.begin_echo(self,p,radius)
	echo_jobs[unit.entity_id]=job

func _advance_echoes()->void:
	var budget:=4
	for key:int in echo_jobs.keys():
		var job:EchoTask=echo_jobs[key]
		var actor:=job.actor
		if not is_instance_valid(actor) or actor.hp<=.0 or actor._cast_serial!=job.serial \
				or not battle.is_cast_pending(actor,-1) or actor.position!=job.center or quality!=job.mesh.quality \
				or not in_sight(actor) or not seen(job.center):
			job.mesh.free()
			echo_jobs.erase(key)
			continue
		if not job.ready and budget>0:
			job.ready=job.mesh.advance_echo(2)
			budget-=2

func _ready_echo(fx)->Rupture:
	for key:int in echo_jobs.keys():
		var job:EchoTask=echo_jobs[key]
		if job.center!=fx.position or job.radius!=fx.rad or job.mesh.quality!=quality or job.mesh.region!=region:continue
		# 只有真实的中心回音节点能领取。掉帧或高速播放时连同余下射线一起补齐。
		echo_jobs.erase(key)
		if not job.ready:job.mesh.advance_echo(16)
		return job.mesh
	return null

# 裂沟的阻路格可能在视野里，施法者却在几格外。原网格、地面高度和扫过时间
# 保持不变，沟底与岩块（含阴影）只共享这条裂沟自己的局部视野贴图。
class FogRidge:
	extends "res://chronicle/effects/fissure.gd"
	const CELL_M:=float(GameMap.CELL)/SCALE
	var window:=Rect2i()
	var texels:=PackedByteArray()
	var mask:ImageTexture
	var masked:=false

	func bind(host,fx)->void:
		source=fx
		var chart:GameMap=host.battle.map
		var a:=chart.world_to_cell(fx.position)
		var b:=chart.world_to_cell(fx.position+fx.dir.normalized()*fx.length)
		# 最长的两级侧缝伸出近六米，另留一格包住沟沿、土块和飞尘。
		var low:=a.min(b)
		var high:=a.max(b)
		for cell:Vector2i in fx.cells:
			low=low.min(cell)
			high=high.max(cell)
		window=Rect2i(low,high-low+Vector2i.ONE).grow(4).intersection(Rect2i(0,0,chart.w,chart.h))
		texels.resize(window.get_area())
		refresh_view(host)

	func refresh_view(host)->void:
		# 地面雾图还含探索过的旧格，并且异步刷新。此处直接用 seen() 同一帧的
		# 两组视野值，不读回 GPU，明暗分布未变便不重新上传。
		var world:SagaBattle=host.battle
		var sight:PackedByteArray=world._sight_now
		var reveals:PackedFloat32Array=world._reveal_t
		var stride:int=world.map.w
		var changed:=false
		var lit:=0
		var k:=0
		for y in range(window.position.y,window.end.y):
			var idx:=y*stride+window.position.x
			for x in window.size.x:
				var value:=255 if not world.fog or sight[idx]==1 or reveals[idx]>.0 else 0
				if value!=texels[k]:
					texels[k]=value
					changed=true
				if value!=0:lit+=1
				idx+=1
				k+=1
		visible=lit>0
		if not visible:return
		# 全暗时只保留来源，探亮后按当前剩余寿命建一次几何，读档也走同一路径。
		if not fissures:setup(host,source)
		else:sync()
		var partial:=lit<texels.size()
		if partial and (changed or not mask):
			var image:=Image.create_from_data(window.size.x,window.size.y,false,Image.FORMAT_R8,texels)
			if mask:mask.update(image)
			else:
				mask=ImageTexture.create_from_image(image)
				fissures.set_shader_parameter("ridge_sight",mask)
				stones.set_shader_parameter("ridge_sight",mask)
		if masked!=partial:
			masked=partial
			var box:=Vector4.ZERO
			if masked:
				box=Vector4(window.position.x*CELL_M,window.position.y*CELL_M,1./(window.size.x*CELL_M),1./(window.size.y*CELL_M))
			fissures.set_shader_parameter("ridge_box",box)
			stones.set_shader_parameter("ridge_box",box)
		# 这两组一次性粒子覆盖全线，无法只在部分格发射。先保留可见的沟和石脊。
		if dust:dust.visible=not partial
		if debris:debris.visible=not partial
		if leading and leading.visible and not host.seen(Vector2(leading.position.x,leading.position.z)*SCALE):
			leading.hide()

# A private viewport renders the real surface formats, particles, pipelines and lights.
# Never insert a mock effect into the simulation, consume its RNG, or touch blocking cells.
class Preview:
	extends RefCounted
	var position:=Vector2.ZERO
	var dir:=Vector2.RIGHT
	var length:=54.
	var width:=40.
	var cells:=[]
	var dur:=4.
	var t:=3.72
	func effect_name()->String:return "EarthCrackFx"

func setup(host,gate=null)->void:
	stage=host
	region=host.region
	battle=host.battle
	quality=host.quality
	heights=halo_surfaces.prepare(region.field)
	halo_surfaces.shape(1.28,true)
	# Warm the large command wave before units can cast it in combat.
	if battle.economy and battle._abilities.has("song_rally"):
		halo_surfaces.shape(clampf(float(battle._abilities.song_rally.radius)/16.,.43,30.),false)
	pen=Brush.strips()
	var stone:=SphereMesh.new()
	stone.radial_segments=5
	stone.rings=2
	chip=stone
	chip_material=ShaderMaterial.new()
	chip_material.shader=Clod
	flights=Flights.new()
	add_child(flights)
	flights.setup(self)
	rituals=Rituals.new()
	add_child(rituals)
	await rituals.setup(self,gate)
	battle.play_effect.connect(_effect)
	battle.strike_landed.connect(_landed)
	battle.fx_root.child_entered_tree.connect(_arrive)
	for fx in battle.fx_root.get_children():_arrive(fx)
	if gate:await gate.checkpoint(93,"预热技能特效")
	if DisplayServer.get_name()!="headless":await _prime(gate)

func _landed(attacker:SagaUnit,victim:SagaUnit,force:float,focused:bool,guarded:bool)->void:
	if stage.released or not stage.eye.contains(victim.position,26.):return
	var actor=stage.people.get(attacker.entity_id)
	var target=stage.people.get(victim.entity_id)
	if not attacker.is_ranged and actor and actor.visible and attacker._pending_target==victim:
		actor.lands(force,focused)
	if target and target.visible:
		target.struck(attacker.position-victim.position,force,focused,guarded)
		if focused and attacker.is_ranged and get_child_count()<40:
			# 箭矢飞行途中没有火星，命中才在箭尖落点飞出几粒短屑。
			var to_bow:=victim.position.direction_to(attacker.position)
			var dir:=Vector3(to_bow.x,.0,to_bow.y)
			var at:Vector3=preload("res://chronicle/effects/ordinary.gd").chest(self,victim.entity_id,
				region.world(victim.position)+Vector3.UP*(1.67 if victim.is_cavalry else 1.16))
			if not dir.is_zero_approx() and seen(Vector2(at.x,at.z)*16.):
				var glints:=Brush.new()
				add_child(glints)
				var span:=lerpf(.32,.64,smoothstep(6.,44.,stage.eye.radius))
				glints.start(self,Brush.CONTACT,at+dir*.16,Color("a5ebff") if guarded else Color("ffdb96"),
					.127,span,null,dir,1.14,6)
	if focused:
		stage.eye.strike(attacker.position,victim.position,force)

func _prime(gate=null)->void:
	staging=SubViewport.new()
	staging.own_world_3d=true
	# The Mobile glow prepass also reads mip 4 of a half-size color buffer.
	staging.size=Vector2i(128,128) if RenderingServer.get_current_rendering_method()=="mobile" else Vector2i(48,48)
	staging.msaa_3d=get_viewport().msaa_3d
	staging.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(staging)
	var camera:=Camera3D.new()
	staging.add_child(camera)
	if region.weather_env:camera.environment=region.weather_env.environment
	var focus:Vector3=stage.eye.focus
	camera.position=focus+Vector3(1.,5.,6.)
	camera.look_at(focus)
	var preview:=Preview.new()
	preview.position=Vector2(focus.x,focus.z)*16.
	preview.cells=[battle.map.world_to_cell(preview.position)]
	var fault:=Rupture.new()
	staging.add_child(fault)
	fault.setup(self,preview)
	var aura:=Halo.new()
	staging.add_child(aura)
	aura.setup(self,preview.position,1.5,Color.WHITE)
	var ribbon:=Brush.new()
	staging.add_child(ribbon)
	ribbon.start(self,Brush.THRUST,focus,LIN,.6,1.,null,Vector3(-2.,.1,.5))
	await rituals.warmup(staging,focus,gate)
	if battle.level.id()=="wind_exercise" and not DesktopHost.mobile:
		# Compile the ship's real plume and ember passes in the same private
		# preview. Never allocate a fire on a live hull before ignition.
		var flame:=preload("res://chronicle/terrain/signal_fire.gd").new()
		flame.position=focus+Vector3.DOWN*2.
		flame.texture=region.settlement.flow()
		staging.add_child(flame)
		flame.sync(.5,.4,.1,.94,1.,quality)
	preload_frames=4

func in_sight(u:SagaUnit)->bool:
	return stage.in_sight(u,true)

func seen(p:Vector2)->bool:
	return not battle.fog or battle.is_visible_world(p)

func halo(p:Vector2,r:float,tint:Color,life:=.85,count:=1,strength:=1.,target:Variant=null)->void:
	if not seen(p) or not stage.eye.contains(p,60.+r*32.):return
	var curve:=Halo.new()
	add_child(curve)
	curve.setup(self,p,r,tint,life,count,strength,target)

func paint(form:int,p:Vector2,tint:Color,seconds:float,size:float,target:Variant=null,offset:=.0,vector:=Vector3.FORWARD,power:=1.,count:=1):
	if not seen(p) or (form!=Brush.THRUST and not stage.eye.contains(p,132.+size*24.)):return null
	if form in [Brush.SPARK,Brush.SWELL] and get_child_count()>roundi(76.*Settings.decoration_density()):return null
	var ink:=Brush.new()
	add_child(ink)
	ink.start(self,form,region.world(p)+Vector3.UP*offset,tint,seconds,size,target,vector,power,count,offset)
	return ink

func ray(a:Vector2,z:Vector2,color:Color,size:float,seconds:float,height:=1.03)->void:
	if a.distance_to(z)<.4 or not seen(a):return
	var delta:Vector3=region.world(z)-region.world(a)
	paint(Brush.THRUST,a,color,seconds,size,null,height,delta,1.36)
	if seen(z):paint(Brush.SPARK,z,color,.38,.94*size,null,height*.88)

func _effect(key:String,p:Vector2,data:Dictionary)->void:
	if stage.released or not is_instance_valid(data.caster):return
	var u:SagaUnit=data.caster
	var body=stage.people.get(u.entity_id)
	var target:Vector2=data.target
	var id:=str(data.get("id",""))
	if key=="windup":
		if body:body.prepare(data)
		rituals.windup(u,data)
		if rituals.company.notice(key,u,p,data):return
		# 百步穿杨 uses the two palms and the live aim marker. A generic
		# body-wide cast would cover both the hero and his draw.
		if id=="hua_blade" or not in_sight(u):return
		var tint:Color=MONK if u.key=="lu_zhishen" else (LIN if u.key=="lin_chong" else data.color)
		if id=="lin_chrono":tint=TALLY
		paint(Brush.PREPARE,p,tint,float(data.duration)+.06,1.15 if id=="lu_zhishen_r" else 1.,u)
		return
	if key=="ability" and body and not data.get("repeat",false):body.impact(id)
	if key=="ability" and data.get("kind")=="fissure":
		# 同一击的裂隙已进 pending。只标记本次同源的几路，单道地裂和回音沿用原尘量。
		var rays:=int(data.effect.get("rays",1))
		if rays>1:
			var left:=rays
			for i in range(pending.size()-1,-1,-1):
				var fx=pending[i]
				if not is_instance_valid(fx) or fx.effect_name()!="EarthCrackFx" or fx.position!=p:continue
				fx.set_meta("_art_fissure_rays",rays)
				left-=1
				if left==0:break
	var drawn:=false
	if key in ["ability","volley"]:
		if key=="ability" and u.faction==SagaUnit.FACTION_GUAN and data.get("kind") in ["blink","blink_shot"]:
			# 落点侦察可能同时照亮原在雾里的起点。兼顾起手时视野及本次释放的破隐。
			var start:Vector2=data.get("origin",p)
			var cast=rituals.company.casting.get(u.entity_id)
			var unseen:bool=cast!=null and cast.id==id and cast.serial==u._cast_serial and cast.hidden_at_start
			if unseen or data.get("revealed",false) or not seen(start):
				data=data.duplicate()
				data.origin=p
				data["landing_only"]=true
				# 花荣仍使用旧双端箭带，不能在稍后探开迷雾时补画隐秘路径。
				for i in range(pending.size()-1,-1,-1):
					var fx=pending[i]
					if is_instance_valid(fx) and fx.effect_name()=="BlinkShotFx" and fx.start_w==start and fx.end_w==p:
						fx.set_meta("_art_concealed",true)
						fx.hide()
						break
		drawn=rituals.company.notice(key,u,p,data)
	if not in_sight(u):return
	if drawn and not rituals.company.native_pair(u.key,id):
		# The actor still receives the original release signal. Only the
		# placeholder brushwork is replaced by the skill's own performance.
		if id=="zhang_qing_e" and is_instance_valid(body):body.rush(data.get("origin",p),.19)
		# 可移植的旧火石、军令和箭技需配对处理 windup 与 release，
		# 不进入原武将的专属姿势或按效果类型补画通用光环。
		if key=="ability" and id in ["song_fire","song_rally","song_lead","hua_blink","hua_rain","hua_pin","hua_blade"]:
			rituals.release(u,p,data)
		return
	match u.key:
		"lin_chong":
			if rituals.spear.event(key,u,p,data):return
		"gongsun_sheng":
			if rituals.downburst.event(key,u,p,data):return
		"wu_song":
			if rituals.outrider.event(key,u,p,data):return
	match key:
		"volley":
			rituals.volley(p,data)
			return
		"heavy":
			if battle.level.id()=="level7":
				rituals.company.boss("mengzhou_heavy",u,p,target,battle.level.HEAVY_RADIUS)
				return
			paint(Brush.SWELL,target,Color("ff7946"),.39,2.42)
			paint(Brush.SPARK,target,Color("ffb774"),.38,1.83,null,.2)
			halo(target,float(battle.level.HEAVY_RADIUS)/16.,Color("ff7748"),.34,1,.88)
			return
		"duel_hit":
			if rituals.company.handles(id):
				rituals.company.chapter_hit(key,u,p,data)
				return
			var gold:Color=TALLY if data.counter else Color("e7cfac")
			ray(p,target,gold,1.48 if data.signature else .93,.34,.92)
			paint(Brush.SPARK,target,gold,.37,1.9 if data.counter else .99,null,1.36)
			if data.signature:paint(Brush.SWELL,target,TALLY,.52,2.31)
			return
		"footwork":
			if body and not (body._duel and body._duel.step):body.rush(p,.19)
			if rituals.company.handles("mengzhou_step"):
				rituals.company.chapter_hit(key,u,p,data)
				return
			ray(p,target,Color("69efd0"),.74,.27,.22)
			halo(target,1.49,Color("61e2ce"),.43,1,.77)
			return
		"steady":
			if body:body.impact(id)
			if rituals.company.notice("ability",u,p,data):return
			halo(p,1.48,Color("7cee9f"),.94,2,.82,u)
			paint(Brush.EMPOWER,p,Color("d9ffd3"),1.6,.82,u)
			return
		"rush":
			if body:body.rush(p,.16)
			ray(p,data.end,TALLY,1.23,.42)
			halo(data.end,2.7,TALLY,.39,1,1.14)
			return
		"counter":
			if body:body.counter("lin_counter",target)
			ray(p,target,LIN,1.04,.39)
			paint(Brush.SWELL,p,LIN,.43,1.84)
			return
		"spear_stack":
			if data.proc:
				if body:body.counter("lin_finish",target)
				ray(p,target,WHITE,1.08,.33)
				paint(Brush.SPARK,target,WHITE,.44,1.52,null,.91)
				halo(p,.86,Color("a3ffe2"),.55,1,.67,u)
			else:paint(Brush.STACK,target,LIN,.66,.9,data.victim,1.58,Vector3.FORWARD,1.,data.stacks)
			return
		"bash":
			if not data.get("applied",true) or rituals.company.handles(id):return
			if not rituals.company.visible_mark(data.get("target_unit"),target):return
			paint(Brush.SPARK,target,MONK,.46,1.37,null,.16)
			halo(target,2.33,MONK,.45,2,.81)
			return
	if key!="ability":return
	if rituals.release(u,p,data):return
	var tint:Color=data.color
	var radius:=float(data.radius)/16.
	match String(data.kind):
		"fissure","echo":
			var d:Vector2=p.direction_to(target)
			if id=="lu_zhishen_r" and body:d=Vector2(sin(body.heading),cos(body.heading))
			var hit:=p+d*(22.4 if id=="lu_zhishen_r" else 14.9)
			paint(Brush.SPARK,hit,TALLY,.53,1.61,null,.13)
			paint(Brush.SWELL,hit,MONK,.44,2.43)
			if data.kind=="echo":halo(target,radius,Color("edb361"),1.07,3,.86)
			else:halo(hit,2.26,Color("fdba59"),.45,1,1.16)
		"line_nuke":
			var dir:=p.direction_to(target)
			if dir.is_zero_approx():dir=Vector2.LEFT if u.face_left else Vector2.RIGHT
			var dst:=p+dir*float(data.effect.get("len",data.radius))
			ray(p,dst,LIN if id=="lin_thrust" else tint,1.28 if id=="lin_thrust" else .89,.51)
			if id=="lin_thrust":
				paint(Brush.SPARK,p+dir*21.,WHITE,.3,1.1,null,1.13)
				halo(p+dir*17.,1.86,LIN,.4,1,.66)
		"lin_guard":
			paint(Brush.STAND,p,LIN,maxf(.01,u._lin_guard_t),1.31,u)
			halo(p,2.39,LIN,.42,1,.51)
		"lin_duel":
			paint(Brush.SPARK,p,TALLY,.46,1.43,null,.36)
		"self_buff","guard","rally","haste","shield","heal","heal_wave":
			halo(p,1.12,tint,.97,1,.8,u)
			if id=="lu_zhishen_w":
				paint(Brush.EMPOWER,p,TALLY,float(data.effect.get("dur",5.)),1.,u)
				paint(Brush.SWELL,p,TALLY,.7,1.82)
			if radius>1.:halo(target,radius,tint,.82,1,.68)
		_:
			halo(target,maxf(1.36,radius),tint,.68,1,.72)

func _arrive(node:Node)->void:
	if node is SagaProjectile:flights.track(node)
	elif node.has_method("effect_name"):
		# 瞬时火花、伤害飘字、双端残影和脚下回音没有可供读档后追溯的目标。
		# 只用节点已有的 visible 保留遮蔽，不把临时标记写入存档。
		if node.has_meta("_art_concealed"):
			node.hide()
			return
		if not node.visible and node.effect_name() in ["HitSpark","FloatLabel","BlinkShotFx","EchoSlamFx"]:return
		pending.append(node)

func _install(fx)->void:
	if fx.has_meta("_art_concealed"):return
	var key:String=fx.effect_name()
	var id:int=fx.get_instance_id()
	rituals.track(fx,key)
	match key:
		"EarthCrackFx","EchoSlamFx":
			if key=="EarthCrackFx" and battle.fog:
				var ridge:=FogRidge.new()
				add_child(ridge)
				ridge.bind(self,fx)
				active[id]=ridge
				return
			if not seen(fx.position):return
			if key=="EchoSlamFx" and fx.rad<96. and (active.size()>=8 or not stage.eye.contains(fx.position,125.)):return
			var fault:Rupture
			if key=="EchoSlamFx" and fx.rad>=96. and not echo_jobs.is_empty():fault=_ready_echo(fx)
			if fault:
				add_child(fault)
				fault.install_geometry(self,fx)
			else:
				fault=Rupture.new()
				add_child(fault)
				fault.setup(self,fx)
			active[id]=fault
		"LinDuelFx":
			if rituals.spear.duel(fx):return
			if is_instance_valid(fx.source) and is_instance_valid(fx.target):
				paint(Brush.DUEL,fx.source.position,TALLY,fx.dur,1.36,fx.source)
				paint(Brush.DUEL,fx.target.position,Color("f38559"),fx.dur,1.43,fx.target)
		"LinDuelResolveFx":
			paint(Brush.SWELL,fx.position,TALLY,.61,2.57)
			halo(fx.position,1.25,Color("aaffdf"),.72,1,.73)
		"FloatLabel":
			labels[id]=fx
		"HitSpark":
			var priority:bool=fx.has_meta("_art_melee") and fx.get_meta("_art_melee").get("focused",false)
			if get_child_count()>=roundi(28.*Settings.decoration_density())+(10 if priority else 0):return
			if fx.has_meta("_art_melee"):
				ContactSpark.new().show(self,fx)
			elif stage.eye.contains(fx.position,38.):
				paint(Brush.SPARK,fx.position+Vector2(0,6),Color("ffcf85"),fx.dur+.043,.85 if fx.heavy else .52,null,.89)

func tick(_dt:float)->void:
	if preload_frames>0:
		preload_frames-=1
		if preload_frames==0:
			staging.queue_free()
			staging=null
	quality=stage.quality
	flights.tick()
	for id in active.keys():
		var node=active[id]
		if not is_instance_valid(node.source) or node.source.is_queued_for_deletion():
			active.erase(id)
			node.queue_free()
		elif node is FogRidge:
			node.refresh_view(self)
		else:
			node.visible=seen(node.source.position)
			node.sync()
	for id in labels.keys():
		if not is_instance_valid(labels[id]) or labels[id].is_queued_for_deletion():labels.erase(id)
	for fx in pending:
		if is_instance_valid(fx) and not fx.is_queued_for_deletion():_install(fx)
	pending.clear()
	if not echo_jobs.is_empty():_advance_echoes()
	rituals.tick()
