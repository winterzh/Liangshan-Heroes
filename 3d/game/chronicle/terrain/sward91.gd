extends RefCounted
## 只改视觉层。跨越原来两米的方格，以成片的短草、倒伏穗和泥迹连起草根。
## 以独立种子布置，原来的树、遮蔽物、采集点和战役随机流都不动。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Landscape=preload("res://scripts/landscape.gd")
const BLADES:=[T.MARSH,T.REEDS,T.GRASS,T.FOREST,T.DRYHILL,T.PLAIN]
const WET:=[T.MARSH,T.REEDS]
const FIELDS:=["level1","level2","level3","level4","level5","level6","level7","level8"]
var field:Land
var geo:Landscape
var keep_clear:Dictionary
var rng:=RandomNumberGenerator.new()
var dust:=false
var desktop:=false
var moved:=0
var cropped:=0
var planted:=0
var rest:=0
var ears:=0
var colonies:=0
var stones:={}
var feet:={}
var quiet:={}
var grain_stream:=RandomNumberGenerator.new()
var turf:=PackedVector2Array()
var drift:=RandomNumberGenerator.new()
var flints:=0
var rushes:=0
var stubble:=0
var margin:=0


func _key(p:Vector2,step:float)->Vector2i:
	return Vector2i((p/step).floor())


func _rock(p:Vector2,r:float)->void:
	var lo:=_key(p-Vector2.ONE*r,.44)
	var hi:=_key(p+Vector2.ONE*r,.44)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var q:=Vector2i(x,z)
			if (Vector2(q)*.44+Vector2(.22,.22)).distance_squared_to(p)<(r+.234)*(r+.234):
				stones[q]=true


func _free(p:Vector2,grain:=false)->bool:
	var c:=_key(p,2.)
	var land:=field.terrain(c)
	if grain:
		if land!=T.FIELD or keep_clear.has(c):return false
	elif land not in BLADES:return false
	if field.walls.has(c) or field.sample(field.tracks,p)<(.694 if grain else .272):return false
	return field.ground(p)>.038 and not stones.has(_key(p,.44))


func _wash(p:Vector2,density:float,thatch:float)->void:
	# One metre samples soften at the edge of an irregular stand. No extra
	# texture lookup; in defense these channels join the existing verge atlas.
	var px:=floori(p.x)
	var pz:=floori(p.y)
	for z in range(maxi(0,pz-1),mini(field.size.y,pz+3)):
		for x in range(maxi(0,px-1),mini(field.size.x,px+3)):
			var w:=maxf(0.,1.-p.distance_squared_to(Vector2(x,z))*.314)
			var k:=x+z*field.size.x
			var prev:=turf[k]
			var d:=w*w*density
			turf[k]=prev+Vector2((1.-prev.x)*d,(1.-prev.y)*d*thatch)


func _flint_edges()->void:
	# At low water the stones follow the runnels and the old grass bank.
	# Never touch the outcroppings outside these two soft terrain types.
	if field.level!="level4":return
	var flats:Array[Transform3D]=[]
	for batch:Array in geo.batches.values():
		if batch[0]!="Stone":continue
		var keep:=[]
		for t:Transform3D in batch[1]:
			var p:=Vector2(t.origin.x,t.origin.z)
			if field.at_m(p) in WET:flats.append(t)
			else:keep.append(t)
		batch[1]=keep
	for t in flats:
		var p:=Vector2(t.origin.x,t.origin.z)
		var r:=t.basis.x.length()
		var best:=-99.
		var root:=p
		var first:=drift.randf_range(.0,TAU)
		for i in 10:
			var q:=p+Vector2.from_angle(first+2.399963*i)*(.355+i*.224)
			if field.at_m(q) not in WET or not _free(q) or keep_clear.has(_key(q,2.)):continue
			var shore:=field.ground(q+Vector2(.697,.47))-field.ground(q-Vector2(.697,.47))
			var weight:=absf(shore)+.71*field.noise.get_noise_2dv(q*.861)-.021*i
			if weight>best:
				root=q
				best=weight
		var yaw:=drift.randf_range(.0,TAU)
		var across:=Vector2.from_angle(yaw)
		var n:=drift.randi_range(2,5)
		for i in n:
			var q:=root if not i else root+across*(.112+.24*i)+across.orthogonal()*drift.randf_range(-.472,.472)
			if i and (field.at_m(q) not in WET or not _free(q) or keep_clear.has(_key(q,2.))):continue
			var k:=r if not i else r*drift.randf_range(.223,.645)
			var squish:=drift.randf_range(.682,1.092)
			var sink:=k*(.098+.107*drift.randf())*squish
			var bed:=field.position(q)-Vector3.UP*sink
			geo.place("Stone",bed,k,yaw+drift.randf_range(-.771,.695),
					Vector3(drift.randf_range(.764,1.318),squish,drift.randf_range(.781,1.03)))
			flints+=1
			_wash(q,.195*k,.702)


func _index()->void:
	for batch:Array in geo.batches.values():
		var kind:String=batch[0]
		if kind not in ["Stone","Crag","Grass","Sedge","Orchard","Releaf"]:continue
		for t:Transform3D in batch[1]:
			var p:=Vector2(t.origin.x,t.origin.z)
			if kind in ["Stone","Crag"]:
				_rock(p,minf(2.1,t.basis.x.length()*(.53 if kind=="Stone" else .91)))
			else:
				feet[_key(p,.405)]=true


func _reed(p:Vector2)->Vector2:
	# Shift towards the same sheltered contours from either side. Leave the
	# true waterline intact so the clearances of floating leaves still hold.
	var best:=p
	var score:=-8.
	var direction:=rng.randf_range(0.,TAU)
	for j in 7:
		var q:=p+Vector2.from_angle(direction+2.4*j)*(.392+.211*j) if j else p
		if field.at_m(q) not in WET or not _free(q):continue
		if keep_clear.has(_key(q,2.)) or quiet.has(_key(q,.58)):continue
		var value:=field.noise.get_noise_2dv(q*.882)+.39*field.noise.get_noise_2dv(q*1.961)-.008*j
		if field.level=="level4":value+=_bank(q)*1.173
		if value>score:
			score=value
			best=q
	if best!=p:moved+=1
	quiet[_key(best,.58)]=true
	return best


func _bank(p:Vector2)->float:
	var k:=Vector2(p.x*.768-p.y*.533,p.y*1.684+p.x*1.251)
	return field.noise.get_noise_2dv(k*.75)+.535*field.noise.get_noise_2dv(p*1.455)


func _shelf()->void:
	if field.level!="level4":return
	# Follow the bottom of the channel. The mud showing through is as
	# important as the flowering plumes, so retain open, lower shelves.
	for i in int((field.counts[T.MARSH]+field.counts[T.REEDS])*(2.98 if desktop else 1.48)):
		var p:=Vector2(drift.randf()*field.extent.x,drift.randf()*field.extent.y)
		if field.at_m(p) not in WET or not _free(p) or keep_clear.has(_key(p,2.)):continue
		var lot:=_bank(p)
		if lot<-.111:continue
		var facing:=-.533+lot*.571
		var along:=Vector2.from_angle(facing)
		var up:=smoothstep(-.111,.47,lot)
		var count:=drift.randi_range(4,9) if desktop else 3
		for j in count:
			var step:=drift.randf_range(-1.623,1.623)
			var q:=p+along*step+along.orthogonal()*drift.randf_range(-.526,.526)
			var key:=_key(q,.405)
			if field.at_m(q) not in WET or not _free(q) or keep_clear.has(_key(q,2.)):continue
			var k:=(1.-.247*absf(step))*(.48+up*.531)
			var yaw:=_angle(facing,j)
			var size:=k*drift.randf_range(.928,1.538)
			if up>.536 and j in [1,3,4] and not quiet.has(_key(q,.58)):
				quiet[_key(q,.58)]=true
				geo.place("Reeds",field.position(q)-Vector3.UP*.035,.713*size,yaw,
						Vector3(1.18,drift.randf_range(.681,1.113),.814))
				rushes+=1
			elif not feet.has(key):
				feet[key]=true
				var kind:="Orchard" if desktop and j%3 else "Grass"
				geo.place(kind,field.position(q)-Vector3.UP*.011,size,yaw,
						Vector3(1.317,drift.randf_range(.793,1.279),1.096))
				planted+=1
			_wash(q,.403+.377*k,.15+.32*(1.-up))


func _angle(bearing:float,id:int)->float:
	return bearing+id*2.399963+drift.randf_range(-.373,.373)


func _inland()->void:
	if field.defense:return
	var changed:Array[Transform3D]=[]
	for batch:Array in geo.batches.values():
		if batch[0]!="Reeds":continue
		var remain:=[]
		for t:Transform3D in batch[1]:
			var p:=Vector2(t.origin.x,t.origin.z)
			if field.at_m(p) not in WET or field.ground(p)<.082 or field.near_water(p)<2.561:
				remain.append(t)
				continue
			var q:=_reed(p)
			var density:=smoothstep(-.272,.53,field.noise.get_noise_2dv(q*.95))
			var cut:=density<.33 or keep_clear.has(_key(q,2.)) or dust
			var height:=(.261+.302*rng.randf()) if cut else (.548+.541*density)
			if field.level=="level4":
				var patch:=smoothstep(-.271,.506,_bank(q))
				height*=.559+.878*patch
				if not cut and patch>.48:height=maxf(height,.772)
			var spread:=rng.randf_range(1.01,1.37)
			if cut:cropped+=1
			var base:=field.position(q)-Vector3.UP*.034
			var basis:=t.basis.scaled_local(Vector3(spread,height,spread*.875))
			changed.append(Transform3D(basis,base))
			_wash(q,.73,.512 if cut else .181)
			if desktop and rng.randf()<.57:_colony(q,.94 if cut else 1.15,true)
		batch[1]=remain
	# A displaced root may cross a chunk edge. Regroup only after traversal.
	for key in geo.batches.keys():
		if geo.batches[key][1].is_empty():geo.batches.erase(key)
	for t in changed:
		geo.place("Reeds",t.origin,1.,atan2(t.basis.z.x,t.basis.z.z),t.basis.get_scale())


func _colony(p:Vector2,weight:float,reed:=false)->void:
	var c:=_key(p,2.)
	var scrub:=field.terrain(c)==T.FOREST
	var litter:=scrub and desktop and rng.randf()<.284
	var dry:=dust or litter or field.terrain(c)==T.DRYHILL
	var angle:=1.17+field.noise.get_noise_2dv(p*.57)*4.91
	var along:=Vector2.from_angle(angle)
	var side:=along.orthogonal()
	var limit:=rng.randi_range(3,6) if desktop else 2
	var family:="Grass"
	if litter:family="Releaf"
	elif desktop and (reed or scrub or not dust) and rng.randf()<.394:family="Orchard"
	var count:=0
	for j in limit:
		var offset:=rng.randf_range(-1.17,1.17) if j else .0
		var q:=p+along*offset+side*(.207*offset*offset+rng.randf_range(-.491,.491))
		var key:=_key(q,.405)
		if feet.has(key) or not _free(q):continue
		feet[key]=true
		var foot:=field.position(q)
		var reserved:=keep_clear.has(_key(q,2.))
		var size:=weight*(1.-absf(offset)*.286)*rng.randf_range(.721,1.237)
		var h:=size*(.654 if dry else 1.)*(.59 if reserved else 1.)
		geo.place(family,foot-Vector3.UP*(.002 if litter else .009),1.,angle+rng.randf_range(-1.,1.),
			Vector3(size*1.06,h,size*.883))
		if litter:rest+=1
		else:planted+=1
		count+=1
	if count:
		colonies+=1
		_wash(p,minf(.952,.345+count*.131),.816 if dry else .071)


func _edge()->void:
	# Continuous seed positions, arranged in swaths along the sheltered
	# sides of roads. Avoid raising a screen across a unit or a build site.
	var count:=field.w*field.h
	var rate:=.317
	if field.defense:rate=.224
	elif field.level=="level7":rate=.142
	elif dust:rate=.391
	if not desktop:rate*=.571
	for i in int(count*rate):
		var p:=Vector2(rng.randf()*field.extent.x,rng.randf()*field.extent.y)
		if not _free(p):continue
		var road:=field.sample(field.tracks,p)
		var fringe:=1.-smoothstep(.33,2.721,road)
		var wave:=field.noise.get_noise_2dv(p*.604)+field.noise.get_noise_2dv(p*1.538)*.632
		var shade:=1.-field.sample(field.root_shade,p)
		var wet:=field.at_m(p) in WET
		if wave+.422*fringe+.711*shade<(.102 if not wet else -.258):continue
		var scale_by:=clampf(.975+.368*wave+.163*shade,.727,1.283)
		if field.defense:scale_by*=.923
		_colony(p,scale_by,wet)


# Low, broken tussocks at the outside of a plot, and scattered stubs
# along mown runs. Group in the same MultiMeshes as their wild cousins.
func _chaff(p:Vector2,along:Vector2,normal:Vector2,trace:float,crop:float)->void:
	if not desktop:return
	var ends:=crop<.167
	if drift.randf()>(.377+.415*trace if ends else .117+.43*trace):return
	var hue:=field.noise.get_noise_2dv(p*.781)
	var count:=drift.randi_range(2,5) if ends else drift.randi_range(1,3)
	for j in count:
		var q:=p+along*drift.randf_range(-.782,.78)+normal*drift.randf_range(-.215,.286)
		if not _free(q,true) or feet.has(_key(q,.405)):continue
		feet[_key(q,.405)]=true
		var spread:=drift.randf_range(.64,1.257)
		var grass:=.41+.378*trace+.29*hue
		var kind:="Releaf" if (ends or trace>.411) and drift.randf()<.36 else "Grass"
		var dim:=Vector3(1.112*spread,spread*grass,.557*spread)
		var lift:=.009
		if kind=="Releaf":
			dim=Vector3(1.93*spread,.733,1.11*spread)
			lift=.0
			stubble+=1
		else:margin+=1
		geo.place(kind,field.position(q)-Vector3.UP*lift,1.,.493+drift.randf_range(-.51,.55),dim)
	_wash(p,.395+.144*trace,.772 if ends else .317)


func _grain()->void:
	if field.defense or field.counts[T.FIELD]==0:return
	# The old independent jitter left regimented openings every two metres.
	# Work in row coordinates instead. Each cluster has nine stalks, spans
	# about 1.6 m and shares the furrow phase in soil_surface87.
	for key in geo.batches.keys():
		if geo.batches[key][0]=="Millet":geo.batches.erase(key)
	grain_stream.seed=field.salt+9256311
	var normal:=Vector2(.477,.879).normalized()
	var along:=Vector2(normal.y,-normal.x)
	var width:=TAU/8.411
	var lo:=-field.extent.y*normal.x-1.
	var hi:=field.extent.x*normal.y+1.
	for j in range(ceili(normal.dot(field.extent)/width)):
		var offset:=(j+.754)*width
		var stubble:=grain_stream.randf_range(.0,.136)
		var spacing:=grain_stream.randf_range(1.423,1.743)
		if not desktop:spacing*=1.675
		var u:=lo+grain_stream.randf_range(.0,1.44)
		while u<hi:
			var q:=along*u+normal*offset
			u+=spacing*grain_stream.randf_range(.846,1.19)
			if field.at_m(q)!=T.FIELD:continue
			var bend:=.171*sin(.197*q.x+.281*q.y)+.133*sin(.117*q.y-.34*q.x)
			q+=normal*(bend+grain_stream.randf_range(-.043,.043))
			if not _free(q,true):continue
			var heads:=field.noise.get_noise_2dv(q*.641)+.54*field.noise.get_noise_2dv(q*1.683)
			# Meandering strips of stubble near paths and irregular breaks in ripening grain.
			var trace:=1.-smoothstep(.548,2.991,field.sample(field.tracks,q))
			var harvest:=smoothstep(-.475,.039,heads-.317*trace-stubble)
			_chaff(q,along,normal,trace,harvest)
			if harvest<.137:continue
			var scale_by:=grain_stream.randf_range(.894,1.161)
			var h:=scale_by*(.523+.662*harvest+.327*heads)
			var tilt:=field.noise.get_noise_2dv(q*.792)*.284
			var right:=1. if drift.randf()<.5 else -1.
			geo.place("Millet",field.position(q)-Vector3.UP*.019,1.,.497+(.0 if right>.0 else PI)+tilt+grain_stream.randf_range(-.136,.136),
				Vector3(scale_by,h,1.148))
			ears+=1
			_wash(q,.412+.432*harvest,.825)


func sow(region)->void:
	field=region.field
	if field.editable or field.exercise_shore or (not field.defense and field.level not in FIELDS):return
	geo=region.geo
	keep_clear=region.settlement.keep_clear
	dust=field.level=="level1"
	rng.seed=field.salt+7993189
	drift.seed=field.salt+839201
	desktop=not DesktopHost.mobile
	if desktop:
		for kind in ["Releaf","Orchard"]:
			if geo.canopy.meadow.edges.has(kind):geo.library[kind]=geo.canopy.meadow.edges[kind]
	turf.resize(field.size.x*field.size.y)
	_flint_edges()
	if field.level=="level2":preload("res://chronicle/terrain/riverstreet93.gd").new().plant(self,region)
	_index()
	_inland()
	_shelf()
	_edge()
	_grain()
	if field.level=="level5":preload("res://chronicle/terrain/estuary95.gd").new().plant(self,region)
	if not field.defense:
		field.tufts91=turf
	elif not field.verge84.is_empty():
		for k in turf.size():
			if turf[k].x<=0.:continue
			var v:=field.verge84[k]
			var growth:=turf[k].x*(1.-v.y)
			v.x+=growth*.686*(1.-v.x)
			v.z+=turf[k].y*.538*(1.-v.y)*(1.-v.z)
			field.verge84[k]=v
	region.set_meta(&"growth91",{"moved":moved,"short":cropped,"herbs":planted,
		"leaves":rest,"beds":colonies,"grain":ears,"flints":flints,"rushes":rushes,
		"stubble":stubble,"margin":margin})
