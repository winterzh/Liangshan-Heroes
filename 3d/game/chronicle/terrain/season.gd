extends RefCounted
## 只读取本局逻辑时钟。开关、快进和读档不改变战斗随机流或命令。
## 高度角、方位角（度）、夜色和近地湿雾。负方位表示阳光来自西侧。
# 山寨坐北朝南。让朝阳同时扫到忠义堂正脸、东门侧墙和两座南关。
# 方位仍以关卡基准为准，驻守地形的世界朝向偏移由 Lighting 统一处理。
const CITADEL := Vector4(35.,-69.,.062,.395)
const OPENING := {
	"level6":Vector4(26.,-83.,.105,.82),    # 野猪林，晨间斜光
	"level1":Vector4(53.,-63.,.018,.29),    # 黄泥冈，烈日
	"level7":Vector4(32.,-51.,.156,.39),    # 快活林，暮色
	"level2":Vector4(37.,-129.,.083,.77),   # 江州，水汽
	"level3":Vector4(33.,-111.,.089,.45),
	"level4":Vector4(45.,-93.,.035,.29),
	"level8":Vector4(35.,-58.,.763,.57),    # 大名府元宵，月下灯市
	"level5":Vector4(29.,-102.,.118,.78),
	"wind_exercise":Vector4(32.,-94.,.143,.71),
	"caoliao_raid":Vector4(31.,-87.,.722,.49),
	"example_liangshan":Vector4(30.,-51.,.206,.68),
	"skirmish":CITADEL,
	"custom_defense":CITADEL,
	"skirmish_ai":Vector4(37.,-134.,.043,.45),
}
const DAY := Vector4(34.,-77.,.071,.48)
const WATCH := 1080.
var chapter := ""
var enabled := true
var start := DAY
var time := 0.
var pose := Vector3.ZERO
var night := 0.
var rain := 0.
var wind := 0.
var forced_night := -1.
var forced_rain := -1.
var long_watch := false
var garrison := false

func setup(id: String, args: Dictionary, effects: bool) -> void:
	chapter = id
	enabled = effects
	start = OPENING.get(id,DAY)
	forced_night = clampf(float(args.night),0.,1.) if args.has("night") else -1.
	forced_rain = clampf(float(args.rain),0.,1.) if args.has("rain") else -1.
	garrison = id in ["skirmish","custom_defense"]
	long_watch = garrison or id=="skirmish_ai"


func _shower(t: float, onset: float, end: float, rise: float) -> float:
	return smoothstep(onset,onset+rise,t)*(1.-smoothstep(end-rise,end,t))


func sample(elapsed: float, ritual: float) -> void:
	time = maxf(0.,elapsed)
	var t := time if enabled else 0.
	pose = Vector3(start.x,start.y,start.w if enabled else 0.)
	night = start.z
	rain = 0.
	# 演义关不在战斗中跨昼夜。两场围城与水战的云层压低，用湿度带出水面的变化。
	if enabled and long_watch:
		var angle := TAU*fposmod(t,WATCH)/WATCH-.82
		var height := cos(angle)
		var dark := 1.-smoothstep(-.84,.215,height)
		var altitude := absf(height)
		if garrison:
			# 日月共用一个投影光源。越过地平线时让高度的速度连续过零，
			# 防止长阴影和云投影在黄昏、黎明忽然反向。正午高度不变。
			altitude = (sqrt(height*height+.0196)-.14)/(sqrt(1.0196)-.14)
		var haze := 1.-altitude
		night = lerpf(start.z,.739,dark)+.075*haze*haze
		pose.x = 21.+altitude*22.
		pose.y += (sin(angle)+.73)*24.
		pose.z += .245*haze
		var front := fposmod(t,657.)
		rain = .734*_shower(front,177.,295.,43.)+.51*_shower(front,504.,589.,32.)
	elif enabled:
		var travel := 1.-exp(-t/368.)
		pose.y += travel*16.
		match chapter:
			"level6":
				pose.x += 11.*travel
				pose.z -= .52*travel
				night -= .067*travel
			"level1":
				pose.x += 4.*travel
			"level2":
				rain = .223+.493*_shower(t,34.,158.,36.)
			"level3":
				rain = .63*_shower(t,143.,247.,37.)
				night += .13*travel
				pose.x -= 9.*travel
			"level7":
				pose.x -= 8.*travel
				night += .17*travel
			"level8":
				rain = .161
				night += .056*travel
			"wind_exercise":
				rain=.412*(1.-smoothstep(.0,1.,ritual))
				pose.z-=.33*ritual
				night-=.084*ritual
			"level5":
				# 祭风吹散低云，雨势随施法进度减弱，举火后不会重新降雨。
				rain = (.173+.514*_shower(t,46.,175.,45.))*(1.-smoothstep(.0,1.,ritual))
				pose.z -= .29*ritual
				night -= .075*ritual
			"caoliao_raid":
				rain = .655
	# 保留离线灯光对照的原有参数，显式给定的 0 也生效。
	if forced_rain>=0.: rain=forced_rain
	if forced_night>=0.: night=forced_night
	var breeze := .18 if chapter in ["level5","level4","wind_exercise"] else .073
	if enabled:
		breeze += .031*sin(t*.197)+.021*sin(t*.369+1.6)+.044*smoothstep(.17,.89,cos(.073*t))
	wind = lerpf(clampf(breeze+.392*rain,.0,.73),.95,clampf(ritual,.0,1.))
