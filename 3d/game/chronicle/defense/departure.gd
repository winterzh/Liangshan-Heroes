extends CanvasLayer
## Cancelable preflight. It owns outstanding loader requests and holds the
## resources until the first visible frame. It does not change campaign state.
const Ink=preload("res://ui/ink.gd")
const Sortie=preload("res://chronicle/defense/sortie.gd")
const Cast=preload("res://chronicle/ensemble/cast.gd")
const HALL=preload("res://ui/launcher/hall.png")
const STAGE:="res://chronicle/stage.gd"
const FORTS:="res://chronicle/terrain/strongholds.gd"
var board:=Control.new()
const READ_END:=42
var percent:=0
var phase:="读取地形与人物"
var heading:="水泊三关"
var defense:=false
var sights:=false
var finished:=0
var total:=0
var canceled:=false
var installing:=false
var failure:=""
var caption:=""
var restoring:=false
var exercise:=false
var resident_stage:=false
var materials:Array[ShaderMaterial]=[]
var pending_shaders:Array[Shader]=[]
var files:Array[String]=[]
const Receipt=preload("res://chronicle/defense/load_receipt.gd")
var waiting:Dictionary={}
var preview
var cache:Dictionary={}
var button:Button
var hint:Label
var dial:=Control.new()
var custom_title:=false
const Touch=preload("res://scripts/touch_shell.gd")
const TOUCH_HINT:={"zh_CN":"点开军情，再点寨门即可移镜。当前编队保持选中。","zh_TW":"點開軍情，再點寨門即可移鏡。目前編隊保持選中。","en":"Open the watch, then tap a gate to move the camera and keep your selection.","ja":"戦況を開いて門をタップすると、選択を保ったまま移動します。","ko":"전황을 열고 성문을 누르면 선택을 유지한 채 화면을 이동합니다.","ru":"Откройте сводку и нажмите на ворота. Отряд останется выбранным.","de":"Öffne die Übersicht und tippe auf ein Tor. Die Auswahl bleibt erhalten.","es":"Abre el informe y toca una puerta. El grupo seguirá seleccionado."}
const Phrases=preload("res://chronicle/front/phrases.gd")

func words(value:String)->String:
	return Phrases.localized(Localize,value)

func _fit(value:String,width:float,px:int,style:int)->int:
	var length:=Ink.face(style).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return clampi(floori(width*px/maxf(length,1.)),14,px)

func _caption()->String:
	var value:=caption if custom_title else words(caption)
	var font:=Ink.face(2)
	if font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=326.:return value
	# 保留用户命名的尾号，特别是连续复制出来的多份配置。
	var tail:=value.right(mini(5,value.length()/3))
	for n in range(mini(40,value.length()-tail.length()-1),0,-1):
		var shortened:=value.left(n)+"…"+tail
		if font.get_string_size(shortened,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=326.:return shortened
	return "…"+tail

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=110
	add_child(board)
	board.mouse_filter=Control.MOUSE_FILTER_STOP
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.draw.connect(_paint)
	board.add_child(dial)
	dial.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_dial)
	var touch:=Touch.enabled()
	var action:=words("取消读取" if restoring or (not defense and not exercise) else "取消出征")+("" if touch else "  Esc")
	button=Ink.jade_button(board,action,Rect2(0,0,171,63 if touch else 43),cancel,_fit(action,151.,22 if touch else 18,0))
	var msg:String=TOUCH_HINT.get(Localize.locale,TOUCH_HINT.en) if touch else words("右上角点击寨门即可移镜，当前编队保持选中。")
	if exercise:
		msg="先引公孫勝登壇，再命劉唐備火。" if Localize.locale=="zh_TW" else words("先引公孙胜登坛，再命刘唐备火。")
	elif not defense:
		msg=words("点选上方的地名，即可换景。") if sights else ""
	var size_px:=18 if touch else 17
	if exercise:size_px=_fit(msg,825.,size_px,2)
	hint=Ink.label(board,msg,size_px,Rect2(0,0,437,72),Ink.CELADON,2)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.clip_text=true
	hint.size=Vector2(437,72)
	board.resized.connect(_center)
	_center()

func _center()->void:
	dial.position=(board.size*.5+Vector2(222,0)).round()
	button.position=(board.size*.5+Vector2(148,74)).round()
	hint.position=(board.size*.5+Vector2(-316,60)).round()
	board.queue_redraw()

# The small arc can turn while a single large asset is in flight.
# It conveys activity without moving the measured progress bar.
func _process(_dt:float)->void:
	dial.queue_redraw()

func _dial()->void:
	if percent>=100 or canceled:return
	var angle:=fmod(Time.get_ticks_msec()*.004,TAU)
	dial.draw_arc(Vector2.ZERO,9.,.0,TAU,32,Color(Ink.BRASS,.3),2.,true)
	dial.draw_arc(Vector2.ZERO,9.,angle,angle+2.5,18,Ink.GOLD,2.,true)
	dial.draw_circle(Vector2.from_angle(angle+2.5)*9.,2.,Ink.PAPER,true,-1.,true)

func _paint()->void:
	board.draw_rect(Rect2(Vector2.ZERO,board.size),Color("061a1ed9"))
	var card:=Rect2((board.size*.5-Vector2(366,152)).round(),Vector2(732,304))
	UITheme.surface(board,card,Color("10282bfd"),15,9,Color("dfbd8980"))
	var at:=card.position
	board.draw_texture_rect(HALL,Rect2(at+Vector2(48,35),Vector2(59,59)),false)
	var title:=words("重返梁山" if restoring else heading)
	if exercise:title=words("风火梁山泊")
	var style:=0 if Localize.is_wide_locale() else 1
	var who:=_caption()
	var name_w:=330.
	if exercise or not defense:
		name_w=clampf(ceilf(Ink.face(2).get_string_size(who,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)+16.,170.,330.)
	var title_w:=550.-name_w
	Ink.type_in(board,title,Rect2(at+Vector2(126,33),Vector2(title_w,66)),_fit(title,title_w-3.,42,style),Ink.GOLD,style,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(board,who,Rect2(at+Vector2(682.-name_w,35),Vector2(name_w,64)),20,Ink.CELADON,2,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.rule(board,at+Vector2(49,115),633.,Color(Ink.BRASS,.59))
	var message:=words("正在返回" if canceled else phase)
	Ink.type_in(board,message,Rect2(at+Vector2(50,131),Vector2(433,42)),_fit(message,430.,22,2),Ink.PAPER,2,HORIZONTAL_ALIGNMENT_LEFT)
	var info:="%d %%"%percent
	Ink.type_in(board,info,Rect2(at+Vector2(495,131),Vector2(188,42)),20,Ink.GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var line:=Rect2(at+Vector2(50,188),Vector2(632,8))
	board.draw_rect(line,Color("345452"))
	line.size.x*=percent*.01
	board.draw_rect(line,Ink.GOLD)

func configure(request:Dictionary,restore:Dictionary)->void:
	restoring=not restore.is_empty()
	var id:=str(request.get("id",""))
	defense=id in ["skirmish","custom_defense"]
	resident_stage=ResourceLoader.has_cached(STAGE)
	files=[STAGE,"res://models/village.glb","res://models/harbour.glb","res://models/village_detail.glb"]
	var crew:Array[String]=[]
	if defense:
		caption=Sortie.caption(request)
		custom_title=Sortie.bracket(request)=="custom"
		files.append("res://models/fauna/horse.glb")
		for library in ["hall79","courtyard79","armstand79","court_maple79"]:
			files.append("res://models/%s.glb"%library)
		crew.assign(["lou_luo","liang_dao"])
	elif id=="scenario":
		var data:Variant=request.get("scenario_data",{})
		if data is Dictionary:
			sights=data.get("id")=="shuibo_baijing" and data.get("title")=="水泊百景"
			heading="水泊百景" if sights else "场景试玩"
			caption=str(data.get("subtitle","") if sights else data.get("title","")).strip_edges().left(96)
			custom_title=not sights
			if not restoring:_roster(data.get("deploy"),crew)
		if sights and not OS.has_feature("mobile"):
			for library in ["court_maple79","crown80","meadow80","landmarks/daming","landmarks/river","landmarks/shops"]:
				files.append("res://models/%s.glb"%library)
	else:
		heading="载入战场" if id=="skirmish_ai" else "八幕战役"
		if id=="skirmish_ai":caption="AI 对战"
		for level in Campaign.LEVELS:
			if id==level.id:
				caption=level.title
				break
	if not OS.has_feature("mobile"):
		for library in ["pines79","broadleaf79","thicket79","escarpment79"]:
			files.append("res://models/%s.glb"%library)
	if restoring:_roster(restore.get("world",{}).get("actors"),crew)
	_add_models(crew)

func _roster(rows:Variant,crew:Array[String])->void:
	if not rows is Array:return
	for row in rows:
		if not row is Dictionary:continue
		var role:=str(row.get("key",""))
		if role not in crew and Cast.has_role(role):crew.append(role)
		if crew.size()>=28:break

func configure_exercise(model:String,resume:=false)->void:
	exercise=true
	restoring=resume
	resident_stage=OS.has_feature("windows") and ResourceLoader.has_cached(STAGE)
	const Roster=preload("res://chronicle/exercise/roster.gd")
	var guest:=Roster.guest(model)
	caption=Roster.definition(guest).get("name","")
	files=[STAGE,"res://models/village.glb","res://models/village_detail.glb",
		"res://models/harbour.glb"]
	if not OS.has_feature("mobile"):files.append("res://models/escarpment79.glb")
	var crew:Array[String]=["gongsun_sheng","liu_tang","lou_luo","liang_dao"]
	# When the player commands Liu Tang himself, no extra companion is spawned.
	if guest=="gongsun_sheng":crew.append("lin_chong")
	elif guest!="liu_tang":crew.append(guest)
	_add_models(crew)

func _add_models(crew:Array[String])->void:
	for role in crew:
		for index in [1,2]:
			var path:="res://models/"+Cast.model_id(role,"",index)+".glb"
			if path not in files:files.append(path)
	# Keep the actual resources alive until the assembled scene has rendered.
	# A map with no actors still needs the terrain and the fort script.
	if not defense:
		const Motion=preload("res://chronicle/ensemble/motion74.gd")
		for role in crew:
			for path in Motion.source_files(role):
				if path not in files and ResourceLoader.exists(path):files.append(path)
	files.append(FORTS)
	total=files.size()

# The first part measures resource completion. Later checkpoints correspond
# to work on the main thread. No wall clock, timer or speculative completion.
func _tally()->void:
	var done:=float(finished)
	for path in waiting:
		var fraction:=[]
		var status:=ResourceLoader.load_threaded_get_status(path,fraction)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS and not fraction.is_empty():
			done+=clampf(float(fraction[0]),0.,1.)
		elif status==ResourceLoader.THREAD_LOAD_LOADED:done+=1.
	percent=maxi(percent,floori(READ_END*done/maxi(1,total)))
	board.queue_redraw()

func checkpoint(value:int,what:String)->void:
	assert(installing and value>=percent and value<=100)
	percent=value
	phase=what
	board.queue_redraw()
	await get_tree().process_frame

func first_view()->void:
	# Keep input and simulation gated until a real frame of the full
	# battlefield has passed through the renderer, including the HUD.
	await checkpoint(98,"绘制战场")
	await RenderingServer.frame_post_draw
	await checkpoint(100,"准备就绪")
	await RenderingServer.frame_post_draw
	await get_tree().process_frame

func _input(event:InputEvent)->void:
	if installing or canceled:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode==KEY_ESCAPE:cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse:
		if not button.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()

func cancel()->void:
	if installing:return
	canceled=true
	# Return to the old camera without a synchronous load_threaded_get.
	# The application drains abandoned reads even while closing, or hands
	# them to another attempt by path.
	if not waiting.is_empty() and get_parent().has_method("retire_forecast"):
		get_parent().retire_forecast(waiting)
		waiting={}
	button.disabled=true
	board.queue_redraw()

func _step()->void:
	for path in waiting.keys():
		var state:=Receipt.poll(waiting,path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		waiting.erase(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var source:=ResourceLoader.load_threaded_get(path)
			if not source or (path.ends_with(".gd") and (not source is Script or not source.can_instantiate())):
				failure="无法准备战场，请检查游戏数据。"
				continue
			cache[path]=source
			finished+=1
		else:failure="读取战场资源失败，请检查安装包。"
	var room:=2
	if not OS.has_feature("mobile"):
		# The three large village libraries can read alongside stage loading.
		# Small animations share one short batch at the end.
		if resident_stage or not cache.has(STAGE):room=4
		elif not files.is_empty() and files.front().ends_with(".res"):room=4
	while not files.is_empty() and waiting.size()<room and failure.is_empty() and not canceled:
		# Never request dependent scripts in parallel. The current front end
		# and the loading card are already in memory before Stage is requested.
		if files.front()==FORTS and waiting.has(STAGE):break
		var path:String=files.pop_front()
		if not ResourceLoader.exists(path):
			failure="战场资源不完整，请保留同目录的游戏数据包。"
			break
		if get_parent().has_method("reclaim_request"):
			var ticket:Variant=get_parent().reclaim_request(path)
			if ticket!=null:
				waiting[path]=ticket
				continue
		if ResourceLoader.has_cached(path):
			var known:=ResourceLoader.get_cached_ref(path)
			if known:
				cache[path]=known
				finished+=1
				continue
		# Only one script may be in flight. We inspect the loaded resource on
		# the main thread and always construct the actual stage there.
		if path.ends_with(".gd") and OS.has_feature("windows"):
			if ResourceLoader.load_threaded_request(path,"Script",false)==OK:
				waiting[path]=true
				continue
		if path.ends_with(".gd"):
			var script:=load(path) as Script
			if script and script.can_instantiate():
				cache[path]=script
				finished+=1
			else:failure="无法准备战场，请检查游戏数据。"
			break
		var err:=ResourceLoader.load_threaded_request(path,"PackedScene" if path.ends_with(".glb") else "")
		if err==OK:waiting[path]=true
		else:failure="无法读取人物资源，请检查游戏数据。"
	_tally()

# Start the expensive shader variants on the loading surface instead of
# forcing all of them into the install frame. They use the same resources
# and view quality as the final battle. Never delay entry to finish this.
func _warm_materials()->void:
	if pending_shaders.is_empty() and materials.is_empty():
		pending_shaders=cache[STAGE].exercise_shaders()
	for i in mini(2,pending_shaders.size()):
		var paint:=ShaderMaterial.new()
		paint.shader=pending_shaders.pop_front()
		paint.get_rid()
		materials.append(paint)

func prepare()->bool:
	# Draw the confirmation before performing any heavy loading on a cold start.
	await get_tree().process_frame
	await get_tree().process_frame
	while (not files.is_empty() and not canceled and failure.is_empty()) or not waiting.is_empty():
		if exercise and Settings.auto_frame_pacing and Settings.startup_display_sample:
			Settings.startup_display_sample.before_install(get_window())
		_step()
		if cache.has(STAGE) and not OS.has_feature("mobile") and not canceled and failure.is_empty():
			_warm_materials()
		if defense and cache.has(STAGE) and failure.is_empty() and not canceled:
			if not preview:preview=load("res://chronicle/defense/opening74.gd").new()
			preview.advance(self,cache)
		await get_tree().process_frame
	if canceled or not failure.is_empty():return false
	installing=true
	button.hide()
	await checkpoint(READ_END,"复原战局与镜头" if restoring else "布置阵营")
	return true

func close()->void:
	canceled=true
	for path in waiting:
		if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(path)
	waiting.clear()
	cache.clear()
	pending_shaders.clear()
	materials.clear()
	hide()
	queue_free()
