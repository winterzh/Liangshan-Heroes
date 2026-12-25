extends RefCounted
## 仅决定裸地的材质。按章指定粉土含量、底层持水、街衢铺砌和积雪。
## 阴雨只由 season 写入。场景的 id、日夜、雾量均不能单独触发积雪。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const SURFACES:={
	"level1":Vector4(.96,.05,.11,0.),   # 黄泥冈，六月干土
	"level2":Vector4(.13,.86,.89,0.),   # 江州，沿江潮湿的短青砖
	"level3":Vector4(.58,.35,.19,0.),   # 祝家庄，打谷场、夯土
	"level4":Vector4(.64,.22,.13,0.),   # 连环马，原野
	"level5":Vector4(.30,.67,.29,0.),   # 梁山水寨
	"level6":Vector4(.29,.66,.06,0.),   # 野猪林，林下腐殖土与陡坡
	"level7":Vector4(.62,.23,.46,0.),   # 快活林，临街铺砖与院土
	"level8":Vector4(.42,.28,.97,0.),   # 大名府，灰青长砖
	"caoliao_raid":Vector4(.51,.44,.18,0.),
	"wind_exercise":Vector4(.28,.71,.23,0.),
}
const THEMES:={
	"town":Vector4(.37,.38,.76,0.),
	"hills":Vector4(.64,.24,.09,0.),
	"marsh":Vector4(.31,.63,.25,0.),
	"village":Vector4(.54,.32,.24,0.),
	"plain":Vector4(.51,.27,.15,0.),
	"snow":Vector4(.31,.49,.33,1.),
}


static func _streets(data:PackedByteArray,grid:PackedInt32Array,w:int,h:int,mixed:bool)->void:
	# 在道路的四个方向找最近的铺地，过水、墙、田地立即停止。
	# 窄街可延续铺地；只有一侧临街的土路逐渐收边。仅从 grid 读，不传播新值。
	for i in grid.size():
		var hall:=mixed and grid[i]==T.HALL
		if grid[i]!=T.ROAD and not hall:continue
		var cell:=Vector2i(i%w,floori(float(i)/w))
		var reach:=0
		for step:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var spot:=cell
			for distance in range(1,5):
				spot+=step
				if spot.x<0 or spot.x>=w or spot.y<0 or spot.y>=h:break
				var kind:=grid[spot.y*w+spot.x]
				if kind==grid[i]:continue
				if kind==T.TOWN or kind==T.PLAZA or (not mixed and kind==T.HALL):
					reach+=109-14*distance
				break
		# 水泊或山地里的孤立殿基不生成整片庭院。只有真正接到街巷
		# 或广场的建筑才沿用邻砖，营帐、松木等场景装饰不会自动铺地。
		if hall:
			if reach>0:data[i*4+1]=255
		else:
			data[i*4+1]=mini(184,reach)


static func _yards(data:PackedByteArray,grid:PackedInt32Array,w:int,h:int)->void:
	# 祝家庄屋脚在田中。向庭前略多伸一截，田垄在门口让位给晒场。
	for i in grid.size():
		if grid[i]!=T.HALL:continue
		var a:=Vector2i(i%w,floori(float(i)/w))
		for z in range(maxi(a.y-2,0),mini(a.y+4,h)):
			for x in range(maxi(a.x-2,0),mini(a.x+3,w)):
				var k:=z*w+x
				if grid[k] not in [T.HALL,T.GRASS,T.FIELD,T.PLAIN,T.ROAD]:continue
				var radius:=Vector2(x-a.x,float(z-a.y)*.83-.29).length()
				var earth:=1.-smoothstep(1.04,2.65,radius)
				data[4*k+1]=maxi(data[4*k+1],roundi(255.*earth))


static func _climate(level:String,theme:String,editable:bool)->Vector4:
	var climate:Vector4=THEMES.get(theme,Vector4(.42,.37,.23,0.))
	if climate.w>0.:return climate
	if level=="shuibo_baijing":return SURFACES["level2"]
	# 旧草料场按孟州雨夜着色。另存并改成别的地貌后尊重新主题。
	if editable and not (level=="caoliao_raid" and theme=="marsh"):return climate
	return SURFACES.get(level,climate)


static func bind(field)->void:
	# 编辑器试玩和正式载入都在组装最终地图后走这一处。旧的预览桩
	# 可以只提供主题、关卡名和材质，缺省没有 course、editable 或几何。
	if field==null or not field.get("material") is Object:return
	if not field.material.has_method("set_shader_parameter"):return
	if field is Land and not field.course.is_empty():
		# 驻守战按军道弧长铺辙，保留已放线的庭阶、零点与岸线。
		# 细泥法线、干湿粗糙度与其它地图共用同一组线性材质。
		field.material.set_shader_parameter("climate80",Vector4(.42,.59,.31,.0))
		field.material.set_shader_parameter("clay80",preload("res://materials/soil80_clay.png"))
		return
	var level:String=field.level if field.get("level") is String else ""
	var theme:String=field.theme if field.get("theme") is String else ""
	var editable:bool=field.get("editable")==true
	var legacy:bool=theme=="marsh" and level in ["caoliao_raid","example_liangshan"]
	var mixed:bool=level=="shuibo_baijing" or (editable and not legacy)
	var climate:=_climate(level,theme,editable)
	# 地图元信息只控投影原点，不改变格点、法线尺度或全局随机流。
	var salt:int=field.salt if field is Land else (level.hash()&0x7fffffff)
	var angle:=float(salt%997)*2.39996323
	field.material.set_shader_parameter("phase80",Vector2(24.1*sin(angle),29.8*cos(angle)))
	field.material.set_shader_parameter("climate80",climate)
	field.material.set_shader_parameter("mixed80",mixed)
	if mixed and theme=="hills":field.material.set_shader_parameter("arid",.41)
	field.material.set_shader_parameter("clay80",preload("res://materials/soil80_clay.png"))
	if not field is Land or field.exercise_shore:return
	if field.counts.size()<=T.DOCK or field.grid.is_empty() or field.network.is_empty():return
	# 保留格点、原图、烘焙校验和路缘距离，只替换提交到材质的 G 层副本。
	var village:bool=not editable and level=="level3" and theme=="village" and field.counts[T.TOWN]==0 and field.counts[T.HALL]>0
	var streets:bool=theme=="town" or (mixed and field.counts[T.TOWN]+field.counts[T.PLAZA]>0)
	if not village and not streets:return
	var data:PackedByteArray=field.network.get_data()
	if village:
		_yards(data,field.grid,field.w,field.h)
		field.material.set_shader_parameter("village80",true)
	else:
		_streets(data,field.grid,field.w,field.h,mixed and theme!="town")
	var image:=Image.create_from_data(field.w,field.h,false,Image.FORMAT_RGBA8,data)
	if level=="level7" and not editable:
		preload("res://chronicle/terrain/wine_road90.gd").streets(field,image)
	field.material.set_shader_parameter("routes",ImageTexture.create_from_image(image))
