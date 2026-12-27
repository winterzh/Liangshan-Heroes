extends Node3D
## The visual layer follows TimedFx, never the other way round. A checkpoint
## may replace every unit and TimedFx, so presentation caches use local ids only.
const Craft=preload("res://chronicle/effects/craft.gd")
const Area=preload("res://chronicle/effects/field_aura.gd")
const Animal=preload("res://chronicle/fauna/body.gd")
const Brush=preload("res://chronicle/effects/strokes.gd")
const Facets=preload("res://chronicle/effects/crest.gdshader")
const Halo=preload("res://chronicle/effects/arts/halo.gdshader")
const Ink=preload("res://chronicle/effects/willow.gdshader")
const Clod=preload("res://chronicle/effects/fissure.gd")
const GOLD:=Color("ffcf70")
const BERYL:=Color("61e4ca")
const RED:=Color("fb6f4c")
const WINTER:=Color("97d9fb")
const EVENTS:=[
	"IceWallFx","BeastStampedeFx","HuaSnipeAimFx","HuaLockMarkFx","HuaSnipeMarkFx",
	"ArrowRainFx","HuaTargetArrowFx","ArrowShotFx","BlinkShotFx","OrbitAxesFx","LiBrawnAxesFx",
	"BoltFx","AbilityProjectileFx","StoneFx","MeteorFx","FireLineFx","FireflyFx",
	"LightningFx","AbilityBeamFx","SlashArcFx","WhirlFx","SpearSweepFx","IronStaffSweepFx",
	"AbilitySweepFx","StompFx","BloodFx","ArmorCrackFx","SilenceFx","PinFx","SplitMirrorFx",
	"WaterSplashFx","FlameburstFx","ShadowWaveFx","AmpCastFx","AbilityImpactFx"]
const LEFT_HAND:=["gong_blackrain","gong_slow","hua_pin","hua_blade","hua_rain","hua_blink",
	"guan_barrage","wei_dingguo_r","shan_tinggui_w","shan_tinggui_r","ling_zhen_w","ling_zhen_r",
	"gong_wang_w","gong_wang_e","gong_wang_r"]
const HEAVY:=["song_lead","gong_dragon","wu_drunkgod","hua_blade","tong_drums","lin_chrono","li_fury"]
var host
var stage
var battle:SagaBattle
var crystals:Craft.Pool
var ribbons:Craft.Pool
var orbs:Craft.Pool
var _halo_size:=.0
var lines:Craft.Pool
var rocks:Craft.Pool
var bead:Mesh
var sheet:Mesh
var standard:Mesh
var fields:Dictionary={}
var fleet:Dictionary={}
var herd:Dictionary={}
var casters:Dictionary={}
# Captured on the cast event. This is visual state only, never serialized
# back into the simulation or used to choose a target.
var farshot_origins:Dictionary={}
var farshot_launches:Dictionary={}
const ShotClock=preload("res://chronicle/ensemble/shot_clock.gd")
const FarshotModel:=preload("res://models/effects/farshot.glb")
const ArrowMesh=preload("res://chronicle/effects/ordinary.gd")
var shaft_material:ShaderMaterial
var farshot_models:Dictionary={}
var farshot_visible:=0
var lights:=0
var sprays:=0
var ticks:=0
var company:=preload("res://chronicle/effects/arts/company.gd").new()
var oath:=preload("res://chronicle/effects/oath77.gd").new()
var bolide:=preload("res://chronicle/effects/bolide77.gd").new()
var axes:=preload("res://chronicle/effects/axes77.gd").new()
var fletching:=preload("res://chronicle/effects/fletching77.gd").new()
var ahead:=.0
var spear:=preload("res://chronicle/effects/spear77.gd").new()
var downburst:=preload("res://chronicle/effects/downburst77.gd").new()
var outrider:=preload("res://chronicle/effects/outrider77.gd").new()

class PrimeTest:
	extends RefCounted
	var position:=Vector2.ZERO
	var center:=Vector2.ZERO
	var rad:=33.
	var col:=Color("e4bc55")
	var dur:=1.
	var t:=.67
	var banner_kind:="righteous"
	func effect_name()->String:return "WardFx"

func setup(presenter,gate=null)->void:
	host=presenter
	stage=host.stage
	battle=host.battle
	bead=Craft.bead()
	sheet=Craft.sheet()
	standard=Craft.standard()
	crystals=Craft.Pool.new(self,Craft.shard(),Facets,272)
	ribbons=Craft.Pool.new(self,Craft.crescent(),Ink,156)
	orbs=Craft.Pool.new(self,bead,Halo,512)
	lines=Craft.Pool.new(self,Craft.streak(),Ink,620)
	rocks=Craft.Pool.new(self,bead,Facets,164)
	oath.setup(self)
	bolide.setup(self)
	axes.setup(self)
	if gate:await gate.checkpoint(91,"预热技能特效")
	fletching.setup(self)
	spear.setup(self)
	downburst.setup(self)
	outrider.setup(self)
	if gate:await gate.checkpoint(92,"预热技能特效")
	company.setup(self)
	battle.defense_event.connect(_notice)

func warmup(room:SubViewport,focus:Vector3,gate=null)->void:
	var mock:=PrimeTest.new()
	mock.position=Vector2(focus.x,focus.z)*16.
	mock.center=mock.position
	var area:=Area.new()
	room.add_child(area)
	area.setup(self,mock,true,false)
	area.show()
	if gate:await gate.checkpoint(94,"预热技能特效")
	Area.warm_fire(room,self,focus)
	company.warmup(room,focus)
	bolide.warmup(room,focus)
	axes.warmup(room,focus)
	fletching.warmup(room,focus)
	downburst.warmup(room,focus)
	for shader in [Facets,Ink,Halo]:
		var strip:=Craft.Pool.new(room,bead,shader,1)
		strip.put(focus,Basis.IDENTITY,Color.WHITE,.0,.0)
		strip.commit()

func track(fx,key:String)->void:
	if fx.has_meta("_art_replaced"):return
	if key=="FireLineFx" and fx.has_meta(&"ignition") and not battle.fog:
		company.ignitions.append(fx)
		return
	if not fx.visible and (key in company.TEMPLATES or key in ["GroundFireFx", "FlameburstFx"]):return
	if key=="IceWallFx" and company.ground.track_wall(company,fx):return
	if key in ["ArmorCrackFx","WhirlFx"] and outrider.replaces(fx):return
	if key=="BlinkShotFx" and spear.claim_blink(fx):return
	var k:int=fx.get_instance_id()
	if key=="LiBrawnAxesFx":axes.track(fx,k)
	fletching.track(key,fx,k)
	if Area.MODES.has(key):
		var field:=Area.new()
		add_child(field)
		fields[k]=field
		field.setup(self,fx,sprays<roundi([5.,10.,18.][host.quality]*Settings.decoration_density()),lights<([1,3,6][host.quality]))
		if field.spray:sprays+=1
		if field.illumination:lights+=1
	if key=="HuaSnipeAimFx" and is_instance_valid(fx.caster):
		fleet[k]=[key,fx,fx.caster,fx.target,fx.caster._cast_serial]
	elif key in EVENTS:fleet[k]=[key,fx]
	if key=="HuaTargetArrowFx" and fx.snipe:
		var start:Vector2=fx.position+Vector2(0.,10.)
		if farshot_launches.has(start):
			farshot_origins[k]=farshot_launches[start]

func tick()->void:
	ticks+=1
	ahead=Engine.get_physics_interpolation_fraction()*get_physics_process_delta_time()
	oath.tick()
	bolide.tick(ahead)
	axes.begin(ahead)
	fletching.begin(ahead)
	company.tick(ahead)
	if not farshot_launches.is_empty():farshot_launches.clear()
	farshot_visible=0
	for prop in farshot_models.values():prop.hide()
	for k in fields.keys():
		var field:Area=fields[k]
		if is_instance_valid(field.source) and not field.source.is_queued_for_deletion():
			field.refresh()
		else:
			if field.illumination:lights-=1
			if field.spray:sprays-=1
			fields.erase(k)
			field.queue_free()
	for k in fleet.keys():
		var pair:Array=fleet[k]
		var fx=pair[1]
		var shooting:bool=pair[0]=="HuaSnipeAimFx"
		if shooting and _show_draw(k,pair):continue
		if shooting or not is_instance_valid(fx) or fx.is_queued_for_deletion():
			if herd.has(k):
				for model in herd[k]:
					if is_instance_valid(model):model.queue_free()
				herd.erase(k)
			if farshot_models.has(k):
				farshot_models[k].queue_free()
				farshot_models.erase(k)
			axes.clear(k)
			fletching.clear(k)
			farshot_origins.erase(k)
			fleet.erase(k)
		else:_draw_fx(pair[0],fx,k)
	_buffs()
	for k in casters.keys():
		var unit=casters[k][0]
		if not is_instance_valid(unit) or unit.hp<=.0 or (unit._cast_t<=.0 and unit._channel_t<=.0 and not unit.dashing() and unit._charge_t<=.0):
			casters.erase(k)
		elif host.in_sight(unit) and stage.eye.contains(unit.position,82.):
			_hands(unit,casters[k])
	axes.finish()
	fletching.finish()
	spear.tick()
	downburst.tick()
	outrider.tick()
	crystals.commit()
	ribbons.commit()
	_commit_orbs()
	lines.commit()
	rocks.commit()

func until_release(unit:SagaUnit,substep:float)->float:
	# The battle processes pending casts before the unit ticks its wind-up.
	# Keep the last pre-contact frame even when that unit clock reaches zero.
	var dt:=get_physics_process_delta_time()
	return maxf(.00001,dt*(1.+ceilf(maxf(.0,unit._cast_t)/dt-.00001))-substep)

func _at(p:Vector2,lift:=.0)->Vector3:
	var place:Vector3=host.region.world(p)
	place.y=maxf(.018,place.y)+lift
	return place

func _joint(unit:SagaUnit,label:String)->Vector3:
	var figure=stage.people.get(unit.entity_id)
	if is_instance_valid(figure) and figure.visible:return figure.joint(label)
	return _at(unit.position,1.36)

func _orb(p:Vector3,tint:Color,size:float,heat:=1.,alpha:=1.)->void:
	if size<.008:return
	_halo_size=maxf(_halo_size,size)
	orbs.put(p,Basis.from_scale(Vector3.ONE*size),Color(tint,alpha),2.,heat)

func _commit_orbs()->void:
	# halo.gdshader 对直径不超过 1.1 米的小光团最多放大 2.35 倍，单侧
	# 多出不到 .75 米。大光团按 1.41 倍留边。岩屑也用 bead，不改共享球。
	if orbs.count>0:
		var extra:=maxf(.75,(1.41-1.)*.5*_halo_size)
		var pad:=ceilf(extra*4.)*.25
		if orbs.group.extra_cull_margin!=pad:orbs.group.extra_cull_margin=pad
	_halo_size=.0
	orbs.commit()

func _curve(center:Vector3,angle:float,r:float,tint:Color,tilt:float,alpha:=1.,heat:=1.)->void:
	if r<.08:return
	var axis:=Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(Vector3.ONE*r)
	ribbons.put(center,axis,Color(tint,alpha),.0,heat)

func _line(a:Vector3,b:Vector3,width:float,tint:Color,heat:=1.,alpha:=1.)->void:
	var z:=b-a
	var length:=z.length()
	if length<.01 or width<.002:return
	z=z/length
	var x:=z.cross(Vector3.RIGHT if absf(z.y)>.96 else Vector3.UP).normalized()
	lines.put(a,Basis(x*width,z.cross(x)*width,z*length),Color(tint,alpha),1.,heat)

func _jet(a:Vector3,b:Vector3,power:float,col:Color,phase:float)->void:
	var prev:=a
	var count:=clampi(ceili(a.distance_to(b)*1.74),5,21)
	for i in range(1,count+1):
		var t:=float(i)/count
		var q:=a.lerp(b,t)
		var tremor:=power*sin(t*PI)*.37
		q+=Vector3(cos(phase+5.04*i),sin(phase*.8+i*23.12)*.4,sin(i*19.5+phase*13.5))*tremor
		_line(prev,q,power*.074,col,1.61)
		_line(prev,q,power*.024,Color.WHITE,2.1)
		if i%5==3:_line(q,q+Vector3(sin(i*7.)*.67,-.64,cos(i*5.)*.62),.033,col,1.)
		prev=q

func windup(unit:SagaUnit,data:Dictionary)->void:
	bolide.windup(unit,data)
	fletching.windup(unit,data)
	casters[unit.entity_id]=[unit,data.id,data.color,data.target]

func _hands(unit:SagaUnit,row:Array)->void:
	var id:String=row[1]
	if id=="li_charge" and (unit._charge_t>.0 or unit.dashing()):
		axes.charge(unit)
		return
	# 孟州首领动作由战役事件接管，不能再叠一次通用的手边冲锋线。
	if id in company.Directors.Chapter.BOSS or company.handles(id):return
	if id=="hua_blade":return # Both hands are animated by the aim event.
	var col:Color=row[2]
	var t:float=stage.clock
	var phase:=1.-clampf(unit._cast_t/maxf(.03,unit._cast_dur),.0,1.)
	var q:=_joint(unit,"Hand.L" if id in LEFT_HAND else "Hand.R")
	var radius:float=(.062+.203*phase)*(1.27 if id in HEAVY else 1.)
	_orb(q,col,radius,1.64)
	if id in ["li_axes","li_charge","wu_blades","hu_yanzhuo_q","hu_yanzhuo_r"]:_orb(_joint(unit,"Hand.L"),col,radius,1.23)
	if unit._charge_t>0.:
		var origin:=_at(unit.position,.052)
		var dir:=Vector3(unit._charge_dir.x,.0,unit._charge_dir.y)
		var perp:=Vector3(dir.z,.0,-dir.x)
		for side:float in [-1.,1.]:
			var base:=origin+perp*(side*.48)
			_line(base-dir*1.3,base+dir*.95,.083,col,1.5)
			_curve(q,side*PI+8.*t,.44,col,.46)
	elif unit.dashing():
		var d:=Vector3(unit._charge_dir.x,.0,unit._charge_dir.y)
		for j in 3:
			var start:=q+Vector3.UP*(j-1)*.16
			_line(start-d*(2.3-j*.27),start,.086,col,1.35)
	elif unit._channel_t>0.:
		_curve(q,6.*t,.41,col,.21)
	elif id.begins_with("gong_") or id in HEAVY:
		_curve(q,10.*t,.23+.2*phase,col,.49)

func _ice(fx,age:float)->void:
	var color:Color=fx.col
	var dir:Vector2=fx.dir
	var span:float=fx.half_len
	var list:Array=fx.cells
	if list.is_empty():
		# Older checkpoints predate the visual copy of blocked cells.
		for row in battle._ice_walls:
			if row.get("center",Vector2(-1.,-1.))==fx.position and row.get("dir",Vector2.ZERO)==dir:
				list=row.cells
				break
	if age<.47:
		var reach:=span*smoothstep(.0,.16,age)
		var bloom:=1.-smoothstep(.18,.47,age)
		for signum:float in [-1.,1.]:
			var target:Vector2=fx.position+dir*reach*signum
			_line(_at(fx.position,.25),_at(target,.33),.123*bloom,color,1.7)
			_orb(_at(target,.37),color,.86*bloom,2.)
	for cell:Vector2i in list:
		var center:Vector2=battle.map.cell_to_world(cell)
		if not host.seen(center):continue
		var offset:float=absf((center-fx.position).dot(dir))/maxf(12.,span)
		var k:=smoothstep(offset*.126,offset*.126+.173,age)*smoothstep(.0,.39,fx.t)
		var hot:float=1.-smoothstep(.0,.66,age)+.6*(1.-smoothstep(.0,.55,fx.t))
		if k<.009:continue
		for j in 6:
			var a:=j*2.39996+cell.x*3.97+cell.y*1.831
			var wave:=sin(a*2.93)
			var reach:=k*(1.2+.56*wave if j else 2.26+.42*wave)
			var pos:=center+Vector2.from_angle(a)*(11.6 if j else 1.)
			var radius:float=(.38+.133*cos(a*.87) if j else .72)*sqrt(k)
			var basis:=Basis(Vector3.UP,a)*Basis(Vector3.FORWARD,.22*wave)*Basis.from_scale(Vector3(radius,reach,radius*.92))
			crystals.put(_at(pos),basis,color,0.,hot)
		if k<.999:
			for i in 4:
				var a:=i*1.58+cell.x
				_orb(_at(center+Vector2.from_angle(a)*15.,(.66+.28*sin(a))*k),WINTER,.118,1.9)

func _pack(fx,uid:int,age:float)->void:
	var count:=mini(12,fx._pack.size())
	var models:Array=herd.get(uid,[])
	if models.is_empty():
		models.resize(count)
		herd[uid]=models
	var dir:Vector2=fx.dir
	var cross:=Vector2(-dir.y,dir.x)
	var distance:float=age*fx.travel_speed
	stage.stampede.front(self,fx,distance)
	for i in count:
		var spec:Dictionary=fx._pack[i]
		var stride:Vector2=stage.stampede.gallop(fx,i,distance)
		var along:=stride.x
		var point:Vector2=fx.position+dir*along+cross*float(spec.side)*fx.width/120.
		var model=models[i]
		if stride.y<.001 or not host.seen(point) or not stage.eye.contains(point,43.):
			if is_instance_valid(model):model.hide()
			continue
		if not is_instance_valid(model):
			model=Animal.new()
			add_child(model)
			model.summon_style("gong_slow",i)
			model.setup(stage.beasts._model("tiger"),"tiger",0,0,false,.41,stage.beasts.materials)
			models[i]=model
		var u:Vector3=_at(point)
		var ground_normal:Vector3=host.region.normal_at(Vector2(u.x,u.z))
		var forward:=Vector3(dir.x,0.,dir.y).slide(ground_normal).normalized()
		var side:=ground_normal.cross(forward).normalized()
		var growth:=stride.y
		var scale_m:=float(spec.size)/70.
		model.transform=Transform3D(Basis(side,ground_normal,forward).scaled_local(Vector3.ONE*scale_m),u)
		model.show()
		var dist:float=stage.eye.global_position.distance_to(u)
		model.detail(0 if dist<10. else (1 if dist<44. else 2))
		model.gust((1.-growth)*(1. if along<fx.length*.5 else -1.))
		model.sample("Run",age*1.83+i*.144)
		stage.stampede.stream(self,model,ground_normal,forward,side,scale_m,growth,age,i)

# The charge reads as two unfurling feather strokes from the shoulders.
# At command distance a normal palm is only a few pixels wide. Widen the
# ink there, while preserving the physical joint positions in close views.
const IVORY:=Color("fff4cb")
const MALACHITE:=Color("62d8ce")
func _plume(center:Vector3,angle:float,r:float,tint:Color,tilt:float,alpha:float,heat:float)->void:
	var basis:=Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(Vector3.ONE*r)
	ribbons.put(center,basis,Color(tint,alpha),3.,heat)

# GLB coordinates are unit length, tail at zero, leading point at local +Z.
# A distinct root per TimedFx keeps overlapping casts and load/re-entry separate.
func _arrow_model(uid:int,start:Vector3,axis:Vector3,extent:float,roll:float,quarrel:=false)->void:
	if extent<.035 or axis.length_squared()<.98:return
	var item:Node3D=farshot_models.get(uid)
	if not item:
		item=Node3D.new()
		item.name="CloudFeather_"+str(uid)
		if quarrel:
			var bolt:=MeshInstance3D.new()
			bolt.mesh=host.flights.shafts.mesh
			if not shaft_material:
				shaft_material=ShaderMaterial.new()
				shaft_material.shader=ArrowMesh.SHADE
			bolt.material_override=shaft_material
			item.add_child(bolt)
		else:
			item.add_child(FarshotModel.instantiate())
		for part in item.find_children("*","MeshInstance3D",true,false):
			part.layers=2
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(item)
		farshot_models[uid]=item
	var up:=Vector3.UP if absf(axis.y)<.98 else Vector3.RIGHT
	var pose:=Basis.looking_at(axis,up,true)*Basis(Vector3.BACK,roll)
	var scale_m:=Vector3(3.2,3.2,extent/ArrowMesh.LENGTH) if quarrel else Vector3.ONE*extent
	item.global_transform=Transform3D(pose.scaled_local(scale_m),start)
	item.show()
	farshot_visible+=1

func _arrow_size(span:float)->float:
	var size:=2.12+1.19*smoothstep(4.,14.,stage.eye.radius)+2.38*smoothstep(14.,46.,stage.eye.radius)
	return minf(size,maxf(.87,span*.78))

# A TimedFx can expire a tick before the simulation checks a completed
# wind-up. Retain its identity only while the exact same order is pending.
func _show_draw(k:int,pair:Array)->bool:
	if pair.size()!=5 or not is_instance_valid(pair[2]) or not is_instance_valid(pair[3]):return false
	var unit:SagaUnit=pair[2]
	var victim:SagaUnit=pair[3]
	if unit._cast_serial!=pair[4] or unit.hp<=0. or victim.hp<=0. or victim.garrisoned \
			or not victim.story_outcome.is_empty() or not battle.is_cast_pending(unit,-1):return false
	if host.in_sight(unit) and host.in_sight(victim):
		var timing:=ShotClock.phase(unit._cast_t,unit._cast_dur)
		var age:=maxf(.0,unit._cast_dur-unit._cast_t)
		_draw_farshot(unit,victim.position,stage.dimensions(victim).y,age,timing.x,timing.y,k)
	return true

func _draw_farshot(unit:SagaUnit,point:Vector2,y:float,age:float,k:float,flight:float,uid:int)->void:
	var wide:=smoothstep(8.,46.,stage.eye.radius)
	var scale:=.88+.95*wide
	var start:=_joint(unit,"Hand.L")
	var anchor:=_joint(unit,"Hand.R")
	var foot:=_at(unit.position,.09)
	var end:=_at(point,clampf(y*.67,.8,1.61))
	var axis:=start.direction_to(end)
	var side:=Vector3.UP.cross(axis).normalized()
	var draw:=smoothstep(.0,.82,k)
	var force:=smoothstep(.47,.99,k)
	var head:=start+axis*.14
	var growth:=smoothstep(.125,.71,k)
	var extent:=_arrow_size(start.distance_to(end))*growth
	var nock:=head.lerp(end-axis*extent,flight)
	_arrow_model(uid,nock,axis,extent,.21+.82*growth+flight*.82)
	var point_of_light:=nock+axis*extent
	if flight>.001:
		_line(head,nock,.072*scale,GOLD,1.3,.63)
		_line(head,nock,.024*scale,IVORY,1.94,.87)
	var inside:=anchor.lerp(head,.08)
	_line(inside,head,.027*scale,IVORY,1.47,draw*.8)
	_orb(head,IVORY,(.084+.087*force)*scale,2.05)
	_line(point_of_light,end,(.008+.012*draw)*scale,GOLD,1.32,.26+.47*draw)
	for signum:float in [-1.,1.]:
		var phase:=PI if signum<0. else .0
		_plume(foot,-age*3.9+phase,(1.12+.43*draw)*scale,MALACHITE,.14,.55+.35*draw,1.11)
		_plume(foot,age*4.5+phase,(1.58-.58*draw)*scale,GOLD,.05,.74+.26*draw,1.27)
		# Along the line of sight, a tapered V closes over the marked unit.
		var gap:=1.43-.93*draw
		var focus:=end+side*(signum*gap*scale)
		_line(focus+side*(signum*.45*scale)+Vector3.UP*.59,focus,.057*scale,IVORY,1.94,.9)
		_line(focus+side*(signum*.45*scale)-Vector3.UP*.59,focus,.057*scale,GOLD,1.4,.95)
		_plume(_at(point,.14),phase-age*3.9,(1.81-.79*draw)*scale,GOLD,.03,.84,1.54)
		var back:=head-axis*(.72+.33*draw)*scale
		for i in 3:
			var f:=fposmod(age*1.61+float(i)/3.,1.)
			var tip:=back.lerp(head,f)+side*(signum*scale*(1.-f)*(.46+draw*.48))
			tip.y+=sin(f*PI)*(.083+.046*i)-.29*(1.-f)
			var tail:=tip-(axis-side*signum*.5)*(.13+.23*f)*scale
			_line(tail,tip,.018*scale,IVORY if i==1 else GOLD,1.41,sin(PI*f)*(.42+.36*wide))
	if point_of_light.distance_squared_to(end)>3.:
		var flow:=fposmod(age*2.34,1.)
		_line(point_of_light.lerp(end,maxf(.0,flow-.24)),point_of_light.lerp(end,flow),.026*scale,IVORY,1.47,(.48+.40*wide)*draw)

func _pierce(fx,age:float,initial:Vector2,target:Vector2)->void:
	var near_caster:bool=host.seen(initial) and stage.eye.contains(initial,112.)
	var near_mark:bool=host.seen(target) and stage.eye.contains(target,117.)
	var mid:=initial.lerp(target,.5)
	if not near_caster and not near_mark and not (host.seen(mid) and stage.eye.contains(mid,92.)):return
	if not host.seen(target) or not host.seen(initial):return
	var wide:=smoothstep(8.,46.,stage.eye.radius)
	var scale:=.85+1.14*wide
	var hit:Vector4=farshot_origins.get(fx.get_instance_id(),Vector4.ZERO)
	var end:=_at(target,hit.w if hit.w>.0 else 1.12)
	var lift:=_at(initial,1.48)
	var start:=Vector3(hit.x,hit.y,hit.z) if hit.w>.0 else lift+lift.direction_to(end)*.69
	var axis:=start.direction_to(end)
	var cross:=Vector3.UP.cross(axis).normalized()
	var accent:=1.-smoothstep(.08,.39,age)
	var echo:=1.-smoothstep(.18,.66,age)
	var bloom:=smoothstep(.0,.48,age)
	var width:=_arrow_size(start.distance_to(end))
	# A confirmed shot starts exactly at the marked body. Only the tail
	# contracts into the impact. No second flight after damage is applied.
	var extent:=width*(1.-smoothstep(.039,.232,age))
	var base:=end-axis*extent
	_arrow_model(fx.get_instance_id(),base,axis,extent,1.85+age*6.1)
	_line(start,base,.086*scale,GOLD,1.3,accent*.63)
	_line(start,base,.024*scale,IVORY,1.94,accent*.89)
	if accent>.01:
		_orb(base,GOLD,.156*scale*accent,1.54)
	for signum:float in [-1.,1.]:
		var phase:=PI if signum<0. else .0
		var bend:=cross*signum*scale*(.077+.35*bloom)
		_line(start.lerp(base,.09)+bend*.42,base+bend,.033*scale,GOLD,1.39,accent*.76)
		_plume(start,phase+age*6.,(.39+bloom*.98)*scale,MALACHITE,.21,.82*accent,1.34)
		_plume(_at(target,.12),phase+age*6.,(.54+bloom*1.64)*scale,GOLD,.08,echo*.91,1.81)
		_plume(end,phase+age*8.,(.42+bloom*1.12)*scale,IVORY,.96,echo*.76,1.56)
	_orb(end,IVORY,(.32+.13*bloom)*scale*echo,2.51)
	for i in 9:
		var a:=i*2.39996
		var ray:Vector3=(axis*.63+cross*cos(a)+Vector3.UP*sin(a)).normalized()
		var tip:=end+ray*((.47+1.46*bloom)*scale*(.83+.24*sin(a*7.)))
		_line(end.lerp(tip,.23+.62*bloom),tip,.049*scale,IVORY if i%3 else GOLD,1.43,echo*.85)
		_orb(tip,GOLD,.064*scale*echo,1.75)

func _archer_mark(fx,key:String,age:float)->void:
	var target=fx.target
	if not is_instance_valid(target) or not host.in_sight(target):return
	var point:Vector2=target.position
	var y:float=stage.dimensions(target).y
	var above:=_at(point,y+.46)
	if key=="HuaLockMarkFx":
		if not is_instance_valid(fx.source) or not host.in_sight(fx.source):return
		if fx.source._hua_lock_target!=target or fx.source._hua_lock_shots<=0:return
		var shots:int=mini(fx.source._hua_lock_shots,9)
		fletching.locks(above,shots,fx.pulse)
	else:
		for signum:float in [-1.,1.]:
			var edge:Vector3=above+stage.eye.global_basis.x*(signum*.24)
			_line(edge+Vector3.UP*.31,above,.074,RED,1.7)
			_curve(_at(point,.18),age*6.+signum*PI*.5,.87,RED,.136,.96,1.4)

func _shot(fx,key:String,age:float)->void:
	var travel:=float(fx.travel) if key!="AbilityProjectileFx" else .29
	var k:=clampf(age/maxf(.01,travel),.0,1.)
	var initial:Vector2=fx.position
	if key in ["HuaTargetArrowFx","ArrowShotFx"]:initial.y+=10.
	var target:Vector2=fx.end_w
	if key=="HuaTargetArrowFx" and fx.snipe:
		_pierce(fx,age,initial,target)
		return
	var where:=initial.lerp(target,k)
	if not host.seen(where) or not stage.eye.contains(where,83.):return
	var start:=_at(initial,1.23)
	var end:=_at(target,.97)
	if key=="ArrowShotFx" and fx.has_meta(&"quarrel"):
		# 弩机复用普攻箭实体。沿抛物线落入弩槽，尾羽在撞地时颤动，随后沉入地面。
		var order:=float(fx.get_meta(&"quarrel"))
		start.y+=2.6+.58*sin(order*1.78)
		end.y-=.91
		var sunk:=maxf(.0,age-travel)
		var heading:=end-start+Vector3.UP*(1.-k*2.)*.71
		heading.z+=.32*cos(order*1.37)+.53*sin(sunk*79.)*exp(-sunk*20.)
		var tip:=start.lerp(end,k)+Vector3.UP*(.71*k*(1.-k)-1.5*smoothstep(.31,.58,sunk))
		var extent:=1.52+.17*cos(order*1.59)
		var nock:=tip-heading.normalized()*extent
		_arrow_model(fx.get_instance_id(),nock,heading.normalized(),extent,order*2.48,true)
		if k<1.:_line(nock-heading.normalized()*1.7,nock,.026,Color("ffc472"),1.2,.72)
		return
	var pos:=start.lerp(end,k)
	var dir:=start.direction_to(end)
	var c:Color=fx.col
	if key=="StoneFx" or (key=="AbilityProjectileFx" and fx.lob):
		pos.y+=sin(k*PI)*2.21
		if k<1.:rocks.put(pos,Basis(Vector3.RIGHT,age*21.)*Basis.from_scale(Vector3(.47,.39,.51)),Color("b19376"),1.,.0)
	if k<1.:
		_line(pos-dir*1.94,pos,.068,c,1.51)
		_line(pos-dir*3.91,pos,.069,c,.76,.4)
		_orb(pos,c,.23,2.37)
		if key=="HuaTargetArrowFx":
			for i in 2:_curve(pos,age*13.+PI*i,.38,c,1.26,.96,1.15)
	else:
		var f:=clampf((age-travel)/.33,.0,1.)
		for i in 5:
			var a:=float(i)*TAU/5.+.329
			var p:=end+Vector3(cos(a),cos(i*19.)*.53,sin(a))*(.35+f*.83)
			_line(end.lerp(p,f),p,.061,c,1.3,1.-f)
		if key=="HuaTargetArrowFx":_curve(end,age*8.,.35+f*.88,c,.68,1.-f,1.79)

func _bolt(fx)->void:
	if not host.seen(fx.position) or not stage.eye.contains(fx.position,151.):return
	var p:=_at(fx.position,1.15)
	var col:Color=fx.col
	var spin:float=fx._t*16.
	var trail:Array=fx._trail
	var end:=p
	for i in mini(9,trail.size()):
		var q:Vector2=trail[trail.size()-1-i]
		if not host.seen(q):break
		var start:=_at(q,1.15)
		_line(start,end,.069+.039*sin(i*.42),col,.89,1.-i*.097)
		end=start
	if fx.chain and is_instance_valid(fx.chain_from) and host.in_sight(fx.chain_from):
		var hand:=_joint(fx.chain_from,"Hand.R")
		var m:=clampi(int(p.distance_to(hand)/.34),1,38)
		for i in m:
			var a:=float(i)/m
			var b:=(i+.86)/m
			var h:=Vector3.UP*sin(a*PI)*.215
			_line(hand.lerp(p,a)-h,hand.lerp(p,b)-h,.058,col,1.37)
	match str(fx.art):
		"lasso","axe":
			_curve(p,spin,.52,col,.62,.95,2.1)
			_curve(p,spin+PI,.52,col,.58,.97,1.6)
		"stone":
			rocks.put(p,Basis(Vector3.RIGHT,spin*3.)*Basis.from_scale(Vector3(.44,.4,.48)),Color("967f69"),1.,.0)
		"ice":
			crystals.put(p,Basis(Vector3.FORWARD,spin)*Basis.from_scale(Vector3(.17,.78,.23)),WINTER,.0,.58)
		_:
			_orb(p,col,.46,1.17)
			_curve(p,spin,.33,col,.29,.73,1.8)

# 火舌可以由暗处射入明处，也能穿过两片互不相连的视野。两端都在明处
# 的斜线仍可能擦过一格暗区，按实际经过的格子截断，连续明段保持原来的宽度和采样。
func _fire_span(a:Vector2,b:Vector2,width:float,col:Color)->void:
	var cell:=float(GameMap.CELL)
	var p:=a/cell
	var delta:=(b-a)/cell
	var dx:=1./absf(delta.x) if delta.x!=.0 else INF
	var dy:=1./absf(delta.y) if delta.y!=.0 else INF
	var tx:=(floorf(p.x)+1.-p.x)*dx if delta.x>.0 else (p.x-ceilf(p.x)+1.)*dx
	var ty:=(floorf(p.y)+1.-p.y)*dy if delta.y>.0 else (p.y-ceilf(p.y)+1.)*dy
	var lo:=.0
	var start:=-1.
	while lo<1.:
		var hi:=minf(1.,minf(tx,ty))
		if host.seen(a.lerp(b,(lo+hi)*.5)):
			if start<.0:start=lo
		elif start>=.0:
			_fire_run(a,b,start,lo,width,col)
			start=-1.
		lo=hi
		if tx<=hi:tx+=dx
		if ty<=hi:ty+=dy
	if start>=.0:_fire_run(a,b,start,1.,width,col)

func _fire_run(a:Vector2,b:Vector2,start:float,end:float,width:float,col:Color)->void:
	# 边界本身可能归相邻暗格，略收端点，避免把隐蔽起手位置当作首个明点。
	var left:=a.lerp(b,start)
	var right:=a.lerp(b,end)
	if not host.seen(left):
		left=a.lerp(b,start+.0002)
		if not host.seen(left):return
	if not host.seen(right):
		right=a.lerp(b,end-.0002)
		if not host.seen(right):return
	if left.distance_squared_to(right)<.0256:return
	_line(_at(left,.15),_at(right,.15),width,col,1.44)

func _fire_line(fx,done:float,f:float)->void:
	var prev:Vector2=fx.position
	var tip:Vector2=fx.dir*minf(1.,done*1.98)*fx.length
	var last:=_at(prev,.15)
	for i in 13:
		var q:Vector2=fx.position+tip*(i+1.)/13.
		var next:=_at(q,.15)
		if battle.fog:_fire_span(prev,q,.31*f,fx.col)
		else:_line(last,next,.31*f,fx.col,1.44)
		if host.seen(q):
			var rise:=Vector3(.17,1.79*f,.23)
			if battle.fog:
				# 短焰向右前方倾斜，贴近格角时即使首尾皆明也可能掠过侧面的暗格。
				var bend:=q+Vector2(rise.x,rise.z)*16.
				if not host.seen(bend) or not host.seen(Vector2(q.x,bend.y)) or not host.seen(Vector2(bend.x,q.y)):
					rise=Vector3.UP*rise.y
			_line(next,next+rise,.17*f,GOLD,1.52)
		prev=q
		last=next

# 有明确左右止点的挥砍沿预告扇面扫过。外刃、内侧的风痕与迸出的铜屑
# 共用同一个弧段，不再向施法者背后画一整圈。
func _sector(base:Vector3,extent:float,limits:Vector2,elapsed:float)->void:
	# 扇形实际角度驱动共用刀光。刀锋向外展开，尾迹收拢后消散，不另画半径线。
	var u:=1.-pow(1.-elapsed,2.12)
	var wave:=maxf(.0,sin(elapsed*PI))
	var reach:=extent*(.45+.55*smoothstep(.0,.65,elapsed))
	var axis:=limits.x+limits.y*(2.*u-1.)
	var high:=base+Vector3.UP*(.67+.94*wave)
	var tail:=minf(u,.87)*(1.-.49*smoothstep(.71,1.,elapsed))
	var sweep:=2.*limits.y*tail
	if sweep>.006:
		var basis:=Basis(Vector3.UP,-axis)*Basis.from_scale(Vector3.ONE*reach)
		ribbons.put(high,basis,Color(Color("ff8732"),wave),6.+sweep,1.54)
		basis=Basis(Vector3.UP,-axis+.089*sweep)*Basis.from_scale(Vector3.ONE*reach*.824)
		ribbons.put(high-Vector3.UP*.24,basis,Color(Color("ffc063"),.65*wave),6.+.76*sweep,1.21)
		var tip:=Vector3(cos(axis),.0,sin(axis))
		_orb(high+tip*reach*.963-Vector3.UP*reach*.031,Color("ffdda1"),.39*wave,1.5)
	for j in 23:
		var m:=float(j)/23.
		var d:=Vector2.from_angle(limits.x+limits.y*(2.*m-1.))
		var t:=clampf((elapsed-.44*m)*1.76,.0,1.)
		if t<=.0 or t>=1.:continue
		var dir:=Vector3(d.x,.0,d.y)
		var flank:=Vector3(-d.y,.0,d.x)
		var drift:=(dir*.22+flank*.27)*extent
		var point:=base+dir*extent*(.27+.36*m+.125*sin(j*17.3))+drift*t
		point.y+=.21+t*(1.-t)*(3.2+1.98*cos(j*2.1))
		_line(point-drift*(.088-.062*t),point,.046,Color("ffb143"),1.5,sin(t*PI))
		if j%3==0:_orb(point,Color("fff099"),.104*sin(t*PI),1.18)

func _draw_fx(key:String,fx,uid:int)->void:
	# A few contact effects have no independent running clock.
	match key:
		"LiBrawnAxesFx":axes.brawn(fx,uid);return
		"BoltFx":
			if not company.flights.live.has(uid):_bolt(fx)
			return
		"HuaLockMarkFx":_archer_mark(fx,key,fx.pulse);return
	var age:float=maxf(.0,fx.dur-fx.t)
	var done:float=clampf(age/maxf(.028,fx.dur),.0,1.)
	var f:=sin(PI*done)
	match key:
		"OrbitAxesFx":
			# 回旋兵器由本次技能决定。仅无签名的老档沿用李逵的旧默认。
			if not is_instance_valid(fx.target):return
			var signature:=str(fx.get_meta("_art_signature",""))
			if signature=="li_axes" or (signature.is_empty() and fx.target.key=="li_kui"):
				axes.orbit(fx,age)
				return
			if company.ground.replaces_orbit(fx):return
		"BeastStampedeFx":_pack(fx,uid,age+ahead);return
		"HuaSnipeMarkFx":_archer_mark(fx,key,age);return
		"HuaTargetArrowFx":
			if fx.snipe:_shot(fx,key,age)
			else:fletching.pin(uid,fx,age+ahead)
			return
		"ArrowShotFx","AbilityProjectileFx","StoneFx":_shot(fx,key,age);return
		"AbilityBeamFx","BlinkShotFx":
			if key=="BlinkShotFx" and fletching.steps.has(uid):
				fletching.blink(fx,age+ahead)
				return
			if not host.seen(fx.start_w) or not host.seen(fx.end_w):return
			var start:=_at(fx.start_w,1.09)
			var end:=_at(fx.end_w,.93)
			if key=="AbilityBeamFx" and fx.chain:_jet(start,end,.91*f,fx.col,floor(age*30.))
			else:
				var q:=start.lerp(end,minf(1.,done*1.93))
				_line(start.lerp(q,done*done),q,.093*f,fx.col,1.77)
				_orb(q,fx.col,.56*f,1.73)
				if key=="BlinkShotFx":
					_curve(start,age*11.,1.11,fx.col,.36,1.-done)
					_curve(end,age*11.,1.11,fx.col,-.36,f)
			return
		"FireLineFx":
			_fire_line(fx,done,f)
			return
	var p:Vector2=fx.position
	if not host.seen(p) or not stage.eye.contains(p,234.):return
	var base:=_at(p)
	var col:Color=fx.col
	var rot:=TAU*done
	match key:
		"IceWallFx":
			if not downburst.draw_wall(uid,fx):_ice(fx,age)
		"ArrowRainFx":fletching.rain(uid,fx,age+ahead)
		"OrbitAxesFx":
			if not is_instance_valid(fx.target) or not host.in_sight(fx.target):return
			var r:=maxf(.51,fx.rad/16.)*clampf(age*5.+.104,.0,1.)
			var height:=.92+.28*sin(age*8.)
			var heat:=smoothstep(.0,.27,fx.t)
			for i in 2:
				var a:float=fx._spin+PI*i
				var q:=_at(p+Vector2.from_angle(a)*r*16.,height)
				_curve(base+Vector3.UP*height,a,r,col,.046,.84*heat,.62)
				_curve(q,age*16.,.689,GOLD,.85,heat,1.36)
				_curve(q,age*16.+PI,.689,col,.85,heat,1.36)
				_orb(q,col,.34,1.1,heat)
		"MeteorFx":
			var h:float=sin(done*PI)*6.75+2.78*(1.-done)
			var at:=base+Vector3.UP*(h+.33)
			rocks.put(at,Basis(Vector3.RIGHT,fx._roll)*Basis.from_scale(Vector3.ONE*.91),Color("83513b"),1.,.0)
			_orb(at,col,1.21,1.2,.67)
			_curve(at,age*11.,.77,GOLD,.67,.98,1.64)
			var target:=_at(fx.end_w,.147)
			if host.seen(fx.end_w):
				_curve(target,rot,fx.rad/16.,RED,.0,.88,1.3)
				_curve(target,rot+PI,fx.rad/16.,RED,.0,.88,1.3)
		"LightningFx":
			if age<.327:
				var flash:=maxf(.06,1.-age*2.72)
				_jet(base+Vector3(.29,11.3,.81),base+Vector3.UP*.21,1.84*flash,col,floor(age*27.))
				_orb(base+Vector3.UP*.71,col,flash*1.78,2.2,.68)
		"FireflyFx":
			if not is_instance_valid(fx.follow) or not host.in_sight(fx.follow):return
			for m in fx._motes:
				var a:float=m.a+age*m.sp
				var q:=base+Vector3(cos(a)*m.r/16.,1.14+sin(a+m.ph)*.587,sin(a)*m.r/16.)
				_orb(q,col,.161,1.49)
				_line(q-Vector3(-sin(a),.36,cos(a))*.328,q,.051,col,1.15)
		"WhirlFx","SpearSweepFx","IronStaffSweepFx","AbilitySweepFx","SlashArcFx":
			var both:bool=key in ["WhirlFx","SpearSweepFx"]
			var radius:float=maxf(1.46,fx.rad/16.)
			if fx.has_meta(&"strike_sector"):
				_sector(base,radius,fx.get_meta(&"strike_sector"),clampf((age+ahead)/maxf(.028,fx.dur),.0,1.))
				return
			var facing:float=p.direction_to(fx.end_w).angle() if key=="AbilitySweepFx" else .0
			var k:=1.-pow(1.-done,2.)
			var reach:float=lerpf(.68,radius,smoothstep(.0,.59,k))
			var arc:float=facing+lerpf(-1.08,TAU if both else 3.44,k)
			_curve(base+Vector3.UP*.83,arc,reach,col,-.157,f,1.78)
			if both:_curve(base+Vector3.UP*1.05,arc+PI,reach*.91,Color("fff0c4"),.193,f,1.13)
		"StompFx","ArmorCrackFx","PinFx":
			var radius:float=clampf(fx.rad/16.,1.89,7.36)
			for i in 15:
				var dir:=Vector2.from_angle(TAU*i/15.)
				var point:=p+dir*(radius*minf(1.,.44+done)*14.)
				var pos:=_at(point,.1+f*(.71+.36*sin(i*5.)))
				var basis:=Basis(Vector3(1.,.0,-.21).normalized(),rot+i)*Basis.from_scale(Vector3(.25,.36,.22)*maxf(.002,f))
				rocks.put(pos,basis,Color("8a613f"),1.,.0)
				_line(base.lerp(pos,.58+done*.36),pos,.048*f,col,.94)
		"FlameburstFx":
			# Ground ignition casts embers outwards, not straight columns of light.
			var span:=clampf(float(fx.rad)/16.,.77,7.35)
			var time:=age+ahead
			for i in (22 if host.quality==0 else 34):
				var a:=i*2.399963
				var seed:=fposmod(i*.414213+.2,1.)
				var progress:=(time-.135*seed)/(.35+.36*fposmod(i*.627,1.))
				if progress<=.0 or progress>=1.:continue
				var axis:=Vector2.from_angle(a)
				var radial:=span*(.51+.46*seed)
				var off:=axis*radial*(.93*progress+.12)+Vector2(.62,-.21)*progress*progress
				var q:=p+off*16.
				if not host.seen(q):continue
				var high:=.49+1.1*fposmod(i*.381,1.)
				var tip:=_at(q,.076+high*4.*progress*(1.-progress))
				var v:=Vector3(axis.x*radial,4.*high*(1.-2.*progress),axis.y*radial)
				var shine:=sin(PI*progress)
				var tint:=GOLD.lerp(col,progress)
				_line(tip-v*(.036+.031*seed),tip,.025*shine+.008,tint,1.55,.83*shine)
				_orb(tip,tint,(.047+.048*seed)*shine,1.93)
		"BloodFx":
			axes.rush(p,done,fx.rad)
		"SilenceFx","WaterSplashFx","AmpCastFx","AbilityImpactFx":
			var radius:float=clampf(fx.rad/16.,1.38,7.35)
			var rise:=1.65
			for i in 14:
				var a:=i*2.3999
				var q:=p+Vector2.from_angle(a)*radius*(.56+.33*sin(i*11.))*16.*sqrt(done)
				var from:=_at(q,.27)
				var pos:=from+Vector3(.16*cos(a),rise*(.57+.47*sin(a*8.))*f,.173*sin(a))
				_line(from,pos,.083*f,col,1.52)
				_orb(pos,col,(.3+.19*sin(a*13.))*f,1.37)
		"ShadowWaveFx":
			_curve(base+Vector3.UP*(1.65*done),rot,1.78-done,BERYL if fx.heal else col,.343,f,1.16)
		"SplitMirrorFx":
			if host.seen(fx.from_w):_line(_at(fx.from_w,1.07),base+Vector3.UP*.87,.19*f,col,1.66,.65)

func _dirt(point:Vector2,r:float,stones:bool)->void:
	if not host.seen(point) or not stage.eye.contains(point,92.+r*16.) or get_child_count()>43:return
	for chips in ([false,true] if stones else [false]):
		var puff:=Clod.spray(host,self,_at(point),Vector2.RIGHT,clampf(r,.81,7.42),1.19,.24,true,chips,.56)
		puff.finished.connect(puff.queue_free)

func _notice(key:String,point:Vector2,data:Dictionary)->void:
	if stage.released or not host.seen(point) or not stage.eye.contains(point,162.):return
	match key:
		"trap":
			var kind:=str(data.effect.get("kind",""))
			var r:=float(data.effect.get("radius",90.))/16.
			if kind=="fire":return
			var tint:=Color("99daed") if kind=="stun" else Color("f39b51")
			host.halo(point,r,tint,.47,2,1.26)
			host.paint(Brush.SWELL,point,tint,.57,2.12)
			_dirt(point,r,true)
		"recruit":
			var color:=GOLD if data.unit.is_hero else BERYL
			host.halo(point,1.26,color,1.08 if data.unit.is_hero else .47,1,.93,data.unit)
			if data.unit.is_hero:host.halo(point,2.58,color,.84,2,.63)
		"built","study":
			var r:=clampf(data.building.radius/16.+.63,1.,5.4)
			host.halo(point,r,BERYL if key=="built" else GOLD,.74,2,.72)
			if key=="built":_dirt(point,r,false)
			else:host.paint(Brush.SPARK,point,GOLD,.66,1.61,null,2.68)
		"breach":
			_dirt(point,4.27,true)
			host.halo(point,5.36,RED,.71,2,.96)
		"signal":
			host.halo(point,4.31,RED if int(data.tier)>=2 else GOLD,1.03,2,.67)

func volley(p:Vector2,data:Dictionary)->void:
	var target:Vector2=data.target
	if not host.seen(target):return
	var c:Color=data.color
	host.paint(Brush.SPARK,p,c,.26,1.19,null,1.39)
	host.paint(Brush.SWELL,target,c,.32,2.43)
	host.halo(target,float(data.radius)/16.,c,.4,1,.77)
	_dirt(target,float(data.radius)/31.,false)

func release(unit:SagaUnit,p:Vector2,data:Dictionary)->bool:
	var id:String=data.id
	var c:Color=data.color
	var target:Vector2=data.target
	var r:float=data.radius/16.
	var origin:Vector2=data.get("origin",p)
	bolide.release(unit,data)
	fletching.release(unit,data)
	if unit._charge_t>0. or unit._channel_t>0.:windup(unit,data)
	match id:
		"song_rally","song_lead":
			oath.release(unit,p,r,id=="song_lead")
			return true
		"tong_drums","guan_rally":
			var hue:=c
			host.halo(p,maxf(1.5,r),hue,.97,3,.83)
			host.halo(p,1.28,GOLD,.92,2,1.21,unit)
			var budget:=10
			for friend in battle.units:
				if not is_instance_valid(friend) or friend.faction!=unit.faction or friend.is_building or friend.is_resource:continue
				if friend==unit or not host.in_sight(friend) or not stage.eye.contains(friend.position,40.):continue
				if friend.hp<=.0 or friend.garrisoned or friend.story_outcome!="":continue
				if friend.position.distance_to(p)>r*16.:continue
				host.halo(friend.position,.79,hue,.78,1,.54,friend)
				budget-=1
				if budget<=0:break
			return true
		"song_banner","song_fire","gong_blackrain","gong_icewall","hua_rain":
			host.paint(Brush.SPARK,p,c,.34,1.04,null,1.52)
			if id=="hua_rain":host.halo(target,r,c,.68,1,.48)
			elif id=="gong_blackrain":host.halo(target,r,WINTER,.45,1,.28)
			return true
		"gong_slow","gong_dragon":
			# Downburst follows the moving summon. Leave the summoner's
			# silhouette open so the animal is visible even as it emerges.
			if id=="gong_slow":_dirt(origin,1.27,false)
			return true
		"wu_tigers":
			_dirt(origin,1.23,false)
			return true
		"hua_blade":
			var actor=stage.people.get(unit.entity_id)
			if is_instance_valid(actor) and actor.visible:
				var hand:Vector3=actor.joint("Hand.L")
				var victim=data.get("target_unit")
				var height:=clampf(stage.dimensions(victim).y*.67,.8,1.61) if is_instance_valid(victim) else 1.12
				farshot_launches[p]=Vector4(hand.x,hand.y,hand.z,height)
			return true
		"hua_pin":
			host.paint(Brush.SPARK,p,c,.29,1.26,null,1.32)
			return true
		"hua_blink":
			var archer=stage.people.get(unit.entity_id)
			if not data.get("landing_only",false):
				if is_instance_valid(archer):archer.rush(origin,.19)
				_dirt(origin,.84,false)
			_dirt(p,1.16,false)
			return true
		"zhang_qing_e":
			var body=stage.people.get(unit.entity_id)
			if is_instance_valid(body):body.rush(origin,.19)
			host.halo(origin,1.54,c,.38,1,.84)
			host.halo(p,2.26,c,.53,2,.78)
			return true
		"li_axes":
			_dirt(p,1.34,false)
			return true
		"wu_blades":
			host.halo(p,r,c,.43,1,.49)
			return true
		"li_charge","ding_desun_r":
			host.halo(p,1.44,c,maxf(.23,unit._charge_t),1,1.,unit)
			return true
		"li_fury":
			axes.ignite(unit)
			_dirt(p,1.27,false)
			return true
		"wu_wine","wu_drunkgod":
			host.paint(Brush.SWELL,p,c,.62,1.93)
			host.halo(p,1.21,c,1.2,2,1.,unit)
			return true
		"guan_charge","jd_charge","jiang_smash","luan_smash":
			_dirt(p,maxf(r*.64,2.),true)
		"hu_sanniang_q","hu_sanniang_w","hu_sanniang_r":
			if host.seen(target):host.ray(origin,target,Color("ff5c71"),1.1,.44)
			host.halo(target,maxf(1.23,r),Color("ff8188"),.68,1,.89)
			return true
		"zhang_qing_w","shan_tinggui_w","shan_tinggui_r":
			host.paint(Brush.SWELL,p,c,.73,2.26)
		"ling_zhen_q":
			host.halo(target,r,c,.43,2,.8)
			return true
	if data.kind in ["charge","bolt","bolt_line","hook","ward","fire","fire_line","black_rain","ice_wall","beast_stampede"]:
		host.paint(Brush.SPARK,p,c,.31,.89,null,1.19)
		return true
	return false

func _buffs()->void:
	for figure in stage.people.values():
		if not is_instance_valid(figure) or not figure.visible:continue
		var actor=figure.u
		if not is_instance_valid(actor) or not actor.is_hero or actor.hp<=.0:continue
		var t:float=stage.clock
		var p:Vector3=figure.position
		if (actor._charge_t>.0 or actor.dashing() or actor._cast_t>.0 or actor._channel_t>.0) and not casters.has(actor.entity_id):
			var id:String=actor._charge_ability_id if (actor.dashing() or actor._charge_t>.0) else figure.skill_key
			if id.is_empty() and actor._channel_t>.0 and actor.key=="ling_zhen":id="ling_zhen_q"
			if not id.is_empty():
				casters[actor.entity_id]=[actor,id,battle.ability_def(id).get("color",GOLD),actor.position]
		if actor._phys_immune_t>.0:
			_curve(p+Vector3.UP*.83,t*3.33,1.14,GOLD,.147,.83,.71)
			_curve(p+Vector3.UP*.79,t*3.33+PI,1.14,GOLD,-.149,.83,.71)
			for i in actor._drunk_god_stacks:
				var a:float=TAU*i/5.+t*4.66
				_orb(p+Vector3(cos(a),.61,sin(a)),GOLD,.145,1.19)
		elif actor._drunk_t>.0 and actor.key!="wu_song":
			var hue:=Color("e98842") if actor._drunk_atk<1. else GOLD
			var up:float=actor._drunk_move
			_curve(p+Vector3.UP*.23,t*3.2*up,.84,hue,.132,.61,.36)
		# 暴走期间可能同时冲锋物免。酒意由武松自身的姿态和头像上方的图标表达。
		if actor.key=="li_kui" and figure._fury and figure._fury.axes:
			axes.fury(figure)
