extends Node3D
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Landscape=preload("res://scripts/landscape.gd")
const Works=preload("res://chronicle/terrain/works.gd")
const DefenseField=preload("res://chronicle/terrain/defense_field.gd")
const SurfaceMotion=preload("res://chronicle/terrain/surface_motion.gd")
const DefenseArt=preload("res://chronicle/terrain/defense_art.gd")
const Kit=preload("res://chronicle/terrain/atelier.gd")
const WineRoad=preload("res://chronicle/terrain/wine_road90.gd")
const Sightlines=preload("res://chronicle/terrain/sightlines.gd")
const SignalFire=preload("res://chronicle/terrain/signal_fire.gd")
const Bystanders=preload("res://chronicle/terrain/bystanders.gd")
const Townscape=preload("res://chronicle/terrain/townscape.gd")
const ScenarioDecor=preload("res://chronicle/terrain/scenario_decor.gd")
const Ink=preload("res://ui/ink.gd")
const GOLD:=Color("ead6a2")
const STALLS:={"inn":"客","wine":"酒","goods":"货","dice":"坊","money":"兑","lantern":"灯"}
var defense:DefenseField
var townscape:Townscape
var scenery_plan:ScenarioDecor
var land:Land
var sightlines:Sightlines
var geo:Landscape
var wood:ShaderMaterial
var hull:ShaderMaterial
var cloth:Array[ShaderMaterial]
var keep_clear:Dictionary={}
var records:Array=[]
var decor_counts:Dictionary={}
var unhandled:Array[String]=[]
var deck_area:=0
var town_lights:Array[OmniLight3D]=[]
var lamp_reveal:=PackedFloat32Array()
var notices:Array=[]
var blockers:Array[MeshInstance3D]=[]
var hidden:Dictionary={}
var witnesses:Array[Vector3]=[]
var street_groups:Array=[]
var crowd:Bystanders
var fleet:Array=[]
var state:Dictionary={}
var shutters:Array[MeshInstance3D]=[]
var tower:MeshInstance3D
var flame:SignalFire
var steam:ImageTexture3D
var rng:=RandomNumberGenerator.new()
var last_fog:=-1.
var sight_pixels:Image
var gate_yaw:=.0
var gate_limit:=1.51
var last_time:=-1.

func _reserve(c:Vector2i,r:int=1) -> void:
	for y in range(-r,r+1):
		for x in range(-r,r+1):
			keep_clear[c+Vector2i(x,y)]=true

func _shape(kind:String) -> Mesh:
	if not geo.library.has(kind):
		match kind:
			"Millet": geo.library[kind]=Kit.new().millet()
			"Stage": geo.library[kind]=Works.new().stage()
			"Quay": geo.library[kind]=Works.new().quay()
			"Sanctum": geo.library[kind]=Works.new().temple()
			"Supplies": geo.library[kind]=Works.new().supplies()
			"Timber": geo.library[kind]=Works.new().woodpile()
			"Foundation": geo.library[kind]=Works.new().foundation()
			"Worksite": geo.library[kind]=Works.new().frame()
			"Lode","Outcrop": geo.library[kind]=geo.joinery.craft.body(kind)
			"Standard": geo.library[kind]=Kit.new().standard()
			"CityWall": geo.library[kind]=Kit.new().wall()
			"Doorway": geo.library[kind]=Kit.new().clothes_post()
			"Leaf": geo.library[kind]=Kit.new().gate_leaf()
			"Placard": geo.library[kind]=Kit.new().signboard()
			"Pavilion": geo.library[kind]=Kit.new().tent()
			"Shop": geo.library[kind]=Kit.new().stall(Color("97794b"),false)
			"FineShop": geo.library[kind]=Kit.new().stall(Color("476967"),false)
			"Festival": geo.library[kind]=Kit.new().stall(Color("a24b37"),true)
			_:
				var crafted:=DefenseArt.new().make(kind)
				if crafted:geo.library[kind]=crafted
	assert(geo.library.has(kind),kind)
	return geo.library[kind]

func _part(kind:String,p:Vector3,yaw:=.0,scale_by:=Vector3.ONE,occluder:=false,parent:Node3D=null) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=kind
	node.mesh=_shape(kind)
	node.material_override=hull if kind=="Ferry" else wood
	node.position=p
	node.rotation.y=yaw
	node.scale=scale_by
	node.lod_bias=.706
	if occluder:
		blockers.append(node)
	if parent:
		parent.add_child(node)
	else:
		add_child(node)
	geo.joinery.attach(node,kind)
	return node

func _lamp(parent:Node3D,p:Vector3,power:float) -> void:
	var lamp:=OmniLight3D.new()
	lamp.omni_range=6.12
	lamp.omni_attenuation=1.136
	lamp.light_color=Color("ffa45f")
	lamp.light_specular=.312
	lamp.light_volumetric_fog_energy=.182
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=51.
	lamp.distance_fade_length=20.
	lamp.position=p
	lamp.set_meta("power",power)
	lamp.hide()
	parent.add_child(lamp)
	town_lights.append(lamp)
	lamp_reveal.append(.0)

func _visibility(image:Image,p:Vector3) -> float:
	var size:=image.get_size()
	var pixel:=Vector2i(Vector2(p.x,p.z)/land.extent*Vector2(size))
	return image.get_pixelv(pixel.clamp(Vector2i.ZERO,size-Vector2i.ONE)).r

func _inscribe(parent:Node3D,title:String,p:Vector3,height:float,ink:=GOLD,yaw:=.0) -> void:
	var label:=Label3D.new()
	label.position=p
	label.rotation.y=yaw
	label.text=title
	label.font=Ink.face(1)
	label.font_size=88
	label.pixel_size=height/82.
	label.outline_size=1
	label.modulate=ink
	label.double_sided=false
	# Keep the old legibility range, then fade over the last few metres.
	label.visibility_range_end=52.
	label.visibility_range_end_margin=4.
	label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	notices.append([label,ink])

func _gate(c:Vector2i,yaw:float,title:String,k:float) -> void:
	var center:=land.center(c)
	var gate:=_part("Gate",land.position(center),yaw,Vector3(k,.968,k),true)
	for side:float in [-1.,1.]:
		_inscribe(gate,title,Vector3(0.,2.761,1.299*side),.458,GOLD,.0 if side>0 else PI)
	_lamp(gate,Vector3(0,2.247,1.34),3.04)
	land.shadow(center,3.651,.22)
	_reserve(c,2)

func _walls(chart) -> void:
	var masonry:=land.level=="level8"
	var module:="CityWall" if masonry else "Wall"
	_shape(module)
	for c:Vector2i in land.walls:
		var p:=land.center(c)
		var point:=land.position(p)-Vector3.UP*.053
		var rotation_y:=PI*.5 if land.walls[c] else .0
		if not (townscape and townscape.wall(c,point,rotation_y)) and (not defense or not defense.panel(c,point,rotation_y)):
			geo.place(module,point,1.,rotation_y,Vector3(1.007,1.,1.))
		land.shadow(p,1.925,.201)
		_reserve(c,0)
	if land.fort and land.level=="level5":
		_gate(Vector2i(18,44),.0,"梁 山 泊",1.)
		_gate(Vector2i(31,32),PI*.5,"梁 山 泊",1.)
	if land.fort:
		for c:Vector2i in [Vector2i(5,20),Vector2i(31,20),Vector2i(5,44),Vector2i(31,44)]:
			if land.walls.has(c):
				var p:=land.position(land.center(c))
				_part("Tower",p-Vector3.UP*.119,.0,Vector3.ONE,true)
				if defense:geo.place("Corner",p-Vector3.UP*.119)
				_standard(p+Vector3.UP*5.61,1,.582)
				_reserve(c)
	if masonry and chart.get_meta("campaign_city_wicket_sealed",false):
		var c:=Vector2i(33,39)
		if land.terrain(c)>=0:
			geo.place(module,land.position(land.center(c)))

func _decks() -> void:
	# Split irregular quays at changes of span. Model top, weather and actors
	# all sample BOARD. No bridge or jetty modifies the underlying tile type.
	var filled:={}
	for y in land.h:
		for x in land.w:
			var c:=Vector2i(x,y)
			if land.terrain(c)!=T.DOCK or filled.has(c):
				continue
			var cols:=1
			while land.terrain(c+Vector2i(cols,0))==T.DOCK and not filled.has(c+Vector2i(cols,0)):
				cols+=1
			var rows:=1
			while y+rows<land.h:
				var valid:=true
				if land.terrain(Vector2i(x-1,y+rows))==T.DOCK or land.terrain(Vector2i(x+cols,y+rows))==T.DOCK:
					break
				for i in cols:
					if land.terrain(Vector2i(x+i,y+rows))!=T.DOCK:
						valid=false
						break
				if not valid:
					break
				rows+=1
			var p:=Vector3(x*2.+cols,Land.BOARD,y*2.+rows)
			var long_x:=cols>=rows
			var a:=Vector2i(x-1,y+rows/2) if long_x else Vector2i(x+cols/2,y-1)
			var b:=Vector2i(x+cols,a.y) if long_x else Vector2i(a.x,y+rows)
			var bridge:=maxi(cols,rows)>=4 and land.terrain(a) not in [-1,T.WATER,T.DOCK] and land.terrain(b) not in [-1,T.WATER,T.DOCK]
			# A marked span keeps its walkable floor but gets its own sized arch and rails.
			var marked:=scenery_plan!=null and scenery_plan.deck_in(Rect2i(x,y,cols,rows))
			if bridge and not marked:
				var span:=_part("Bridge",p,.0 if long_x else PI*.5,Vector3(maxi(cols,rows)*2./14.09,1.,mini(cols,rows)*2./5.97))
				if scenery_plan:scenery_plan.deck_lamps(span,"Bridge")
			elif cols>=2 and rows>=2 and not marked:
				var pier:=_part("Jetty",p,.0,Vector3(cols*2./6.17,1.,rows*2./4.27))
				if scenery_plan:scenery_plan.deck_lamps(pier,"Jetty")
				else:_lamp(self,p+Vector3.UP*2.04,2.49)
			else:
				_shape("Quay")
				for v in rows:
					for u in cols:
						if marked and scenery_plan.covers_deck(Vector2i(x+u,y+v)):continue
						geo.place("Quay",Vector3((x+u)*2.+1.,Land.BOARD,(y+v)*2.+1.),1.,.0 if long_x else PI*.5)
			for v in rows:
				for u in cols:
					var key:=c+Vector2i(u,v)
					filled[key]=true
					_reserve(key,0)
			deck_area+=rows*cols

func _standard(p:Vector3,dye:int,k:float) -> void:
	var mast:=_part("Standard",p,.0,Vector3.ONE*k)
	var pennant:=_part("Pennant",Vector3.UP*3.28,-.26,Vector3.ONE,false,mast)
	pennant.material_override=cloth[dye]
	pennant.extra_cull_margin=.94

func _face(c:Vector2i) -> float:
	for r in range(1,7):
		for delta:Vector2i in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP]:
			if land.terrain(c+delta*r) in [T.ROAD,T.PLAZA]:
				return atan2(float(delta.x),float(delta.y))
	return .0 if c.y<land.h/2 else PI

func _house(c:Vector2i,key:String,p:Vector3,raw:float) -> void:
	if townscape and townscape.building(c,key,p):return
	var angle:=_face(c)
	var scale_by:=clampf(raw/164.,.718,.962)
	var kind:="House"
	if key in ["zhu_hall","zhujiazhuang_hall","hall","cuiyun_tower"]:
		kind="Hall"
		scale_by=.631
	if key in ["kuaihuolin_main_tavern","tavern"] or key=="daming_shop_house" and c.x%3==0:
		kind="Tavern"
		scale_by=.946
	if key=="tent":
		kind="Pavilion"
		scale_by=.839
	if key=="tower":
		kind="Tower"
		scale_by=.915
	if key in ["cuiyun_tower","kuaihuolin_main_tavern"]:
		angle=.0
	var tall:=key=="cuiyun_tower"
	var house:=_part(kind,p-Vector3.UP*.023,angle,Vector3(scale_by,.98 if tall else scale_by,scale_by),true)
	if kind=="Hall":
		var title:="翠 云 楼" if tall else ("祝 家 庄" if land.level=="level3" else ("大 名 府" if land.level=="level8" else "江 州"))
		_inscribe(house,title,Vector3(.0,3.232,3.526),.454)
		_lamp(house,Vector3(0.,3.06,3.14),3.38)
		if tall:
			tower=house
	elif kind=="Tavern":
		var lift:=WineRoad.LINTEL if land.level=="level7" and not land.editable else .0
		var title:="快 活 林" if land.level=="level7" else "客 舍"
		_inscribe(house,title,Vector3(0.,2.729+lift,2.342),.329)
		_inscribe(house,"酒",Vector3(3.007,2.89+lift,2.272),.51,Color("612f23"))
		_lamp(house,Vector3(0.,1.965+lift,2.41),3.12)
	land.shadow(Vector2(p.x,p.z),3.96*scale_by,.499)
	_reserve(c)

func _story_sign(c:Vector2i,p:Vector3,title:String) -> void:
	var node:=_part("Placard",p,_face(c))
	var size_m:=minf(.341,1.65/maxi(1,title.length()))
	_inscribe(node,title,Vector3(0,1.316,.183),size_m)
	if not land.editable:
		preload("res://chronicle/terrain/riverstreet93.gd").signboard(self,node)
		_inscribe(node,title,Vector3(0,1.316,-.188),size_m,GOLD,PI)
	_reserve(c,0)

func _business(c:Vector2i,p:Vector3,id:String) -> void:
	var kind:="Festival" if id=="lantern" else ("FineShop" if id in ["dice","money"] else "Shop")
	var angle:=_face(c)
	var point:=p
	if land.level=="level7" and id=="money":
		# Keep the stall beside the tall inn. Its authored cell touches the stair.
		if land.editable:
			point.x-=2.944
			point.z+=.271
		else:
			var seat:=preload("res://chronicle/core/mengzhou_street90.gd").EXCHANGE
			point.x=seat.x
			point.z=seat.y
		point.y=land.ground(Vector2(point.x,point.z))
		angle=.226
	elif land.terrain(c)==T.ROAD:
		# Keep stall feet on the shoulder while retaining the exact authored anchor.
		angle=.0 if c.y<19 else PI
		point.z+=-2.67 if c.y<19 else 2.67
		point.y=land.ground(Vector2(point.x,point.z))
	if land.level=="level7" and not land.editable and WineRoad.booth(self,c,point,angle,id):return
	if townscape and townscape.northern and id=="lantern":
		townscape.booth(c,point,angle)
		return
	var shop:=_part(kind,point,angle,Vector3.ONE,true)
	_inscribe(shop,STALLS.get(id,"市"),Vector3(.0,2.154,1.067),.247)
	_lamp(shop,Vector3(.73,1.722,.814),2.056)
	land.shadow(Vector2(point.x,point.z),1.946,.352)
	_reserve(c)

func _jail(c:Vector2i,p:Vector3) -> void:
	if townscape and townscape.jail(c,p):return
	var frame:=_part("Doorway",p,.0,Vector3.ONE,true)
	_inscribe(frame,"牢 城",Vector3(0.,2.33,.379),.193)
	shutters.append(_part("Leaf",Vector3(-.976,0.,.0),.0,Vector3.ONE,false,frame))
	shutters.append(_part("Leaf",Vector3(.976,0.,.0),PI,Vector3.ONE,false,frame))
	_reserve(c,0)

func _decor(item:Array) -> void:
	if item.size()<3:
		unhandled.append(str(item))
		return
	var key:=String(item[0])
	var c:=Vector2i(item[1])
	var raw:=float(item[2])
	var note:=str(item[3]) if item.size()>3 else ""
	if key in ["campaign_environment_object","campaign_environment_overlay"]:
		key=note
	decor_counts[key]=decor_counts.get(key,0)+1
	if land.terrain(c)<0:
		unhandled.append("%s outside chart"%key)
		return
	var center:=land.center(c)
	var p:=land.position(center)
	if scenery_plan:
		var degrees:=float(item[3]) if item.size()>3 and (item[3] is int or item[3] is float) else -1.
		var lettering:=String(item[4]) if item.size()>4 and item[4] is String else ""
		if scenery_plan.place(self,key,c,p,raw,degrees,lettering):return
	if item[0]=="campaign_environment_overlay":
		# All overlay records also feed the land material's local wear mask.
		if key in ["rounded_stones","old_brick_fragments","gravel_clods","twigs_bark","pine_needles_leaves"]:
			for j in 6:
				var q:=center+Vector2(rng.randf_range(-.948,.948),rng.randf_range(-.632,.632))
				var kind:="Grass" if key in ["twigs_bark","pine_needles_leaves"] else "Stone"
				geo.place(kind,land.position(q)-Vector3.UP*.019,rng.randf_range(.103,.423),rng.randf()*TAU)
		elif key=="field_edge_willow":
			geo.place("WillowInk",p-Vector3.UP*.103,.871,1.31)
		return
	match key:
		"banner","flag":
			if defense and defense.standards.standard(self,c,p,note):return
			var dye:=1 if land.fort else (0 if c.x>land.w/2 else 2)
			_standard(p,dye,clampf(raw/112.,.719,1.229))
			_reserve(c,0)
		"rocks","rock","stones":
			geo.place("Stone",p-Vector3.UP*.071,clampf(raw*.008,.24,1.241),rng.randf()*TAU)
		"tree","tree1","tree2","pine","forest","white_poplar","huangnigang_pine_old","huangnigang_pine_double","huangnigang_pine_young_lean":
			var kind:="WillowInk" if key=="white_poplar" else "PineInk"
			var k:=clampf(raw/119.,.869,1.511)
			if land.level=="level6" and key=="tree1":
				center.y-=1.849
				p=land.position(center)
			geo.place(kind,p-Vector3.UP*.144,k,rng.randf()*TAU)
			if key=="huangnigang_pine_double":
				geo.place("Pine",land.position(center+Vector2(-.881,-1.026))-.126*Vector3.UP,k*.842,1.373)
			land.shadow(center,k*2.267,.365)
			_reserve(c)
		"huangnigang_dry_verge","reeds","grass":
			for j in 10:
				var q:=center+Vector2(rng.randf_range(-1.194,1.194),rng.randf_range(-.873,.873))
				geo.place("Reeds" if j%3==0 else "Grass",land.position(q)-Vector3.UP*.036,rng.randf_range(.397,.786),rng.randf()*TAU)
		"boat","ferry":
			if defense and defense.ferry(c,raw):return
			var boat:=_part("Ferry",Vector3(p.x,.0,p.z),rng.randf_range(.986,1.855),Vector3.ONE*.931)
			fleet.append([boat,rng.randf()*TAU])
			_reserve(c)
		"bridge","dock":
			if deck_area==0:
				_part("Bridge" if key=="bridge" else "Jetty",p)
		"zhu_gate","campaign_mengzhou_east_gate","gate":
			_gate(c,PI*.5 if land.level=="level7" else PI,"孟 州" if land.level=="level7" else "江 州",.924)
		"town_house","hall","zhu_hall","tent","tower","zhujiazhuang_hall","daming_shop_house","cuiyun_tower","kuaihuolin_main_tavern","tavern":
			_house(c,key,p,raw)
		"story_sign","signboard":
			_story_sign(c,p,note)
		"market_stall":
			_business(c,p,note)
		"prison_gate":
			_jail(c,p)
		"crowd":
			witnesses.append(p)
			_reserve(c)
		"huangnigang_seven_pudao":
			# The original scenery rule omits this optional item without bespoke art.
			pass
		_:
			unhandled.append(key)

func setup(field:Land,library:Landscape,chart,structure:ShaderMaterial,boats:ShaderMaterial,cloths:Array[ShaderMaterial],gate=null) -> void:
	land=field
	geo=library
	wood=structure
	hull=boats
	cloth=cloths
	rng.seed=field.salt+15798
	_shape("Millet")
	if land.exercise_shore:return
	# Keep decorative vegetation clear of existing building and woodcutting cells.
	if chart.has_method("is_dynamic_blocked"):
		for y in land.h:
			for x in land.w:
				var c:=Vector2i(x,y)
				if chart.is_dynamic_blocked(c):
					keep_clear[c]=true
	if land.defense:
		defense=DefenseField.new()
		defense.name="三路与两滩"
		add_child(defense)
		defense.setup(self)
		defense.standards.hall=chart.get_meta("liangshan_hall_cell",Vector2i(18,30))
	elif not land.editable and land.level in ["level2","level8"] and ResourceLoader.exists("res://models/landmarks/shops.glb"):
		townscape=Townscape.new()
		townscape.prepare(self,chart)
	if not land.editable and land.level=="level7":WineRoad.install(self)
	if ScenarioDecor.requested(chart):scenery_plan=ScenarioDecor.new(land,chart.decor)
	_walls(chart)
	if not defense:_decks()
	if gate:await gate.checkpoint(56,"铺设村镇与渡口")
	records=chart.decor.duplicate(true)
	var slice_us:=Time.get_ticks_usec()
	for item in records:
		_decor(item)
		if gate and Time.get_ticks_usec()-slice_us>=28500:
			await gate.checkpoint(56,"铺设村镇与渡口")
			slice_us=Time.get_ticks_usec()
	if scenery_plan:
		if gate:await gate.checkpoint(57,"铺设村镇与渡口")
		await scenery_plan.bake(self,gate)
	if gate:await gate.checkpoint(58,"铺设村镇与渡口")
	if townscape:townscape.finish()
	if not witnesses.is_empty() or not street_groups.is_empty():
		crowd=Bystanders.new()
		crowd.name="街坊"
		add_child(crowd)
		if not witnesses.is_empty():crowd.populate(witnesses,land,wood)
		if not street_groups.is_empty():crowd.populate_groups(street_groups,land,wood,geo)
	var scenery=chart.get("sample_scenery")
	if scenery and scenery.get("story") is Dictionary:
		for key in scenery.story:
			set_story_object_state(key,scenery.story[key])
	if _gate_open():
		gate_yaw=gate_limit
		_move_gate()

func flow() -> ImageTexture3D:
	if not steam:
		steam=SignalFire.make_noise()
	return steam

func _gate_open() -> bool:
	return state.get("prison_gate")=="open" or (townscape!=null and townscape.admitted())

func set_story_object_state(key:String,value:String) -> void:
	state[key]=value
	if key=="cuiyun_tower" and tower:
		if value=="signal" and not flame:
			flame=SignalFire.new()
			flame.texture=flow()
			add_child(flame)
			var ridge:=Townscape.SIGNAL_OFFSET if townscape and townscape.northern else Vector3(0.,5.361,.744)
			flame.position=tower.position+ridge
		elif value!="signal" and flame:
			flame.free()
			flame=null

func _move_gate() -> void:
	if shutters.size()==2:
		shutters[0].rotation.y=gate_yaw
		shutters[1].rotation.y=PI-gate_yaw

func _screen(eye:Vector3,_focus:Vector3) -> void:
	# 对街市只管理铭牌和灯。整栋更改 visible 或 SHADOWS_ONLY 会让一个
	# 人物进出镜头时，附近所有窗口、墙段、门楣在相邻两帧间集体消失。
	hidden.clear()
	for node in blockers:
		if eye.distance_squared_to(node.position)>169.:continue
		if node.mesh.get_aabb().grow(-.064).has_point(node.to_local(eye)):hidden[node]=true

func sync(t:float,eye:Vector3,focus:Vector3,wind:float,storm:float,night:float,motion:SurfaceMotion=null) -> void:
	_screen(eye,focus)
	var animated:=motion.time if motion else t
	if defense:defense.weather(animated,wind,storm,eye,motion.standard_phase if motion else -1.)
	if crowd:
		crowd.pose(animated,eye)
	var dt:=clampf(animated-last_time,.0,.117)
	last_time=animated
	if not shutters.is_empty():
		var target:=gate_limit if _gate_open() else .0
		gate_yaw=move_toward(gate_yaw,target,dt*2.973)
		_move_gate()
	if (not notices.is_empty() or not town_lights.is_empty()) and (last_fog<0. or absf(t-last_fog)>.33):
		last_fog=t
		var img:=sight_pixels
		if img and not img.is_empty():
			# Share the sign update, including chapters with lamps but no plaques.
			# An unseen lane casts no light. Remembered terrain retains only
			# the static, low glow of its lamps, independent of enemy activity.
			for i in town_lights.size():
				var seen:=_visibility(img,town_lights[i].global_position)
				lamp_reveal[i]=1. if seen>.8 else (.156 if seen>.32 else .0)
			for entry in notices:
				var label:Label3D=entry[0]
				var level:=_visibility(img,label.global_position)
				if defense and label.get_parent() in defense.landing_signs:
					# Public place names remain legible on the dark bank.
					level=maxf(level,.643)
				label.modulate=entry[1]*Color.WHITE.darkened(1.-level)
	for entry in notices:
		var label:Label3D=entry[0]
		label.visible=not hidden.has(label.get_parent()) and not sightlines.hides(label.global_position)
	var emission:=minf(night+storm*.579,1.165)
	for i in town_lights.size():
		var light:=town_lights[i]
		light.visible=night+storm*.618>.2 and lamp_reveal[i]>.0 and not hidden.has(light.get_parent())
		if light.visible:light.light_energy=emission*float(light.get_meta("power"))*lamp_reveal[i]
	if scenery_plan:
		scenery_plan.sway(animated,wind)
		scenery_plan.illuminate(self,animated,eye,focus,night,storm,wind)
	if not defense:
		for entry in fleet:
			var craft:MeshInstance3D=entry[0]
			var phase:float=entry[1]
			craft.position.y=(.021+wind*.068)*sin(animated*1.771+phase)
			craft.rotation.z=(.011+.046*wind)*sin(animated*1.641+phase)
	if flame:
		flame.sync(animated,wind,night)
