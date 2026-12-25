extends "res://chronicle/front/page.gd"
const Library = preload("res://chronicle/front/recordings.gd")
var library := Library.new()
var player := AudioStreamPlayer.new()
var listing: Control
var heads: Label
var title: Label
var sub: Label
var clock: Label
var level: Label
var mute_note: Label
var seek: HSlider
var graph := Control.new()
var peaks := PackedByteArray()
var filtered := []
var selected := ""
var take := 0
var tab := 0
var repeat := false
var gain := .7
var cursor := 0.
var duration := 0.
var dragging := false

func build() -> void:
	header("音频馆","轻点曲目试听，拖动进度条跳转。" if touch_ui else "按空格播放或暂停。Page Up 与 Page Down 切换曲目。")
	library.collect()
	add_child(player)
	player.finished.connect(_finished)
	gain = float(home.state.get("preview_gain",.7))
	repeat = bool(home.state.get("preview_repeat",false))
	tab = int(home.state.get("audio_tab",0))
	selected = home.state.get("audio_id","")
	button("Music","音乐",Rect2(96,151,202,67) if touch_ui else Rect2(96,168,202,48),_tab.bind(0),"tab",tab==0)
	button("Effects","音效",Rect2(311,151,202,67) if touch_ui else Rect2(311,168,202,48),_tab.bind(1),"tab",tab==1)
	if not touch_ui:
		at("Music").tooltip_text=DesktopHost.hint(words("梁山图鉴")+"  Ctrl + 1    "+words("音乐")+"  Ctrl + 2")
		at("Effects").tooltip_text=DesktopHost.hint(words("梁山图鉴")+"  Ctrl + 1    "+words("音效")+"  Ctrl + 3")
	var field := input("Search","",Rect2(96,225,417,65) if touch_ui else Rect2(96,236,417,49),"搜索音效" if tab else "搜索音乐")
	field.text_changed.connect(_filter)
	field.text_submitted.connect(_first)
	listing = scroll("List",Rect2(94,305,437,472))
	heads = label("",Rect2(106,793,396,37),19,QUIET)
	title = label("",Rect2(597,164,869,75),46,GOLD,1,HORIZONTAL_ALIGNMENT_CENTER)
	sub = label("",Rect2(597,237,869,41),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(graph)
	graph.mouse_filter = MOUSE_FILTER_IGNORE
	Ink.at(graph,Rect2(593,303,879,145))
	graph.draw.connect(_wave)
	seek = slider("Seek",0.,0.,1.,.001,Rect2(593,449,879,62) if touch_ui else Rect2(593,465,879,43),_seek)
	seek.drag_started.connect(func(): dragging = true)
	seek.drag_ended.connect(_on_drag_end)
	clock = label("",Rect2(591,510,321,44),21,PAPER)
	button("Repeat","单曲循环",Rect2(1300,512,171,62) if touch_ui else Rect2(1300,511,171,43),_repeat,"tab",repeat,"",null,19)
	var key_h:=73 if touch_ui else 58
	button("Previous","上一首",Rect2(597,589,187,key_h),_skip.bind(-1))
	button("Play","播放",Rect2(799,589,251,key_h),_toggle,"red",false,"",null,24)
	button("Stop","停止",Rect2(1065,589,188,key_h),_stop)
	button("Next","下一首",Rect2(1268,589,204,key_h),_skip.bind(1))
	button("TakePrev","‹",Rect2(812,512,72,63) if touch_ui else Rect2(832,511,51,43),_take.bind(-1),"quiet",false,"",null,27)
	button("TakeNext","›",Rect2(1157,512,72,63) if touch_ui else Rect2(1157,511,51,43),_take.bind(1),"quiet",false,"",null,27)
	nodes.Takes = label("",Rect2(886,511,270,44),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	label("试听音量",Rect2(597,699,217,51),21,PAPER)
	slider("Volume",gain,0.,1.,.01,Rect2(812,688,550,69) if touch_ui else Rect2(812,701,550,43),_volume)
	level = label("",Rect2(1368,696,101,50),22,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	mute_note = label("",Rect2(600,765,865,44),19,GOLD,2,HORIZONTAL_ALIGNMENT_CENTER)
	_volume(gain)
	_filter("")
	focus_key = "Play"

func paint() -> void:
	body.draw_line(Vector2(543,171),Vector2(543,821),Color("7b9b8a8c"),1.4,true)
	Ink.rule(body,Vector2(94,788),417.,Color(Ink.BRASS,.6))
	Ink.rule(body,Vector2(592,677),885.,Color(Ink.BRASS,.4))
	Ink.hills(body,Rect2(610,249,850,195),Color("b1cfa226"),Color("aea37120"))

func _tab(index: int) -> void:
	tab = index
	home.state.audio_tab = index
	choose("Music",tab==0)
	choose("Effects",tab==1)
	at("Previous").text = words("上一首" if tab==0 else "上一个")
	at("Next").text = words("下一首" if tab==0 else "下一个")
	at("Search").placeholder_text = words("搜索音效" if tab else "搜索音乐")
	at("Search").text = ""
	_volume(gain)
	_filter("")

func _description(row: Dictionary) -> String:
	if row.slot=="wind":
		return words("风火梁山泊")
	if row.tab==0:
		return words(Library.TITLES.get(row.slot,row.slot))
	if row.slot.begins_with("fort_"):return words("驻守战")+"   ·   "+words("音效")
	return words("音效")+"   ·   "+str(row.takes.size())+"  "+words("录音版本")

func _first(_query: String) -> void:
	if filtered:
		_select(filtered.front(),true)
		at("Play").grab_focus()

func _filter(query: String) -> void:
	filtered.clear()
	clear_children(listing)
	var needle := query.strip_edges().to_lower()
	var count := 0
	for id in library.groups:
		var row: Dictionary = library.groups[id]
		var terms: String = str(row.title)+" "+words(row.title)+" "+id+" "+row.slot
		if row.slot.begins_with("fort_"):terms+=" 驻守战 "+words("驻守战")
		if row.tab!=tab or (needle!="" and not terms.to_lower().contains(needle)):
			continue
		filtered.append(id)
		count+=row.takes.size()
	if not selected in filtered:
		selected = filtered.front() if filtered else ""
		take = 0
	var height := 66. if tab==0 else 50.
	if touch_ui:height=76. if tab==0 else 65.
	for i in filtered.size():
		var id: String = filtered[i]
		var row: Dictionary = library.groups[id]
		var caption := "%02d    "%(i+1)+words(row.title)
		if tab==1 and row.takes.size()>1:
			caption+="     × "+str(row.takes.size())
		button("Song_"+id,caption,Rect2(0,i*height,402,height-2.),_select.bind(id,true),"row",id==selected,_description(row) if tab==0 else "",listing)
	listing.custom_minimum_size.y = filtered.size()*height
	at("List").scroll_vertical = 0
	heads.text = "%s     ·     %d" % [words("音乐" if tab==0 else "音效"),count]
	_select(selected,false,take)

func _select(id: String, playing: bool, version := 0) -> void:
	_stop()
	choose("Song_"+selected,false)
	selected = id
	home.state.audio_id = id
	take = version
	player.stream = null
	peaks = PackedByteArray()
	duration = 0.
	title.text = words("暂无音频")
	sub.text = ""
	var variants := 0
	if id!="":
		choose("Song_"+id,true)
		var row: Dictionary = library.groups[id]
		variants = row.takes.size()
		var clip: Dictionary = row.takes[take]
		player.stream = library.open(clip)
		if player.stream:
			duration = player.stream.get_length()
			title.text = words(row.title)
			title.add_theme_font_size_override("font_size",fit(title.text,848,46,1))
			sub.text = _description(row)
			peaks = library.peaks(player.stream,clip.wave)
	at("Takes").visible = variants>1
	at("Takes").text = "%s   %d / %d"%[words("录音版本"),take+1,variants]
	at("TakePrev").visible = variants>1
	at("TakeNext").visible = variants>1
	at("Previous").disabled = filtered.size()<=1
	at("Next").disabled = filtered.size()<=1
	at("Play").disabled = duration<=0.
	seek.editable = duration>0.
	seek.max_value = maxf(.001,duration)
	_position(0.)
	if playing and duration>0.:
		_play()

func _skip(step: int) -> void:
	if not filtered:
		return
	var index := posmod(filtered.find(selected)+step,filtered.size())
	_select(filtered[index],true)
	at("List").ensure_control_visible(at("Song_"+selected))

func _take(step: int) -> void:
	if not library.groups.has(selected):
		return
	var count: int = library.groups[selected].takes.size()
	_select(selected,true,posmod(take+step,count))

func _set_play_text() -> void:
	at("Play").text = words("继续" if player.stream_paused else "暂停" if player.playing else "播放")
	at("Play").queue_redraw()

func _play() -> void:
	if not player.stream:
		return
	player.stream_paused = false
	player.play(cursor if cursor<duration else 0.)
	_set_play_text()

func _stop() -> void:
	player.stream_paused = false
	player.stop()
	_position(0.)
	_set_play_text()

func _toggle() -> void:
	if player.playing or player.stream_paused:
		player.stream_paused = not player.stream_paused
		_set_play_text()
	else:
		_play()

func _finished() -> void:
	_position(duration)
	if repeat:
		_position(0.)
		_play()
	else:
		_set_play_text()

func _repeat() -> void:
	repeat = not repeat
	home.state.preview_repeat = repeat
	choose("Repeat",repeat)

func _volume(value: float) -> void:
	gain = value
	home.state.preview_gain = value
	var category:=clampf(float(settings.bgm if tab==0 else settings.sfx),0.,1.)
	var silent:=bool(settings.muted) or category<=.0001
	var volume:=0. if silent else category*gain
	player.volume_db = -80. if volume<=.0001 else maxf(-80.,linear_to_db(volume)-8.)
	at("Volume").editable=not silent
	mute_note.visible=silent
	if silent:
		mute_note.text=words("已在设置中静音") if settings.muted else words("背景音乐" if tab==0 else "音效")+"   0%    ·    "+words("设置")+"  →  "+words("音频")
	level.text = "%d%%"%roundi(gain*100.)

func _seek(value: float) -> void:
	_position(value)
	if not dragging and (player.playing or player.stream_paused):
		player.seek(cursor)

func _on_drag_end(changed: bool) -> void:
	dragging = false
	if changed:
		_seek(seek.value)

func _time(seconds: float) -> String:
	var whole := floori(seconds)
	return "%02d:%02d.%d"%[floori(seconds/60.),whole%60,floori(seconds*10.)%10]

func _position(value: float) -> void:
	cursor = clampf(value,0.,duration)
	seek.set_value_no_signal(cursor)
	clock.text = _time(cursor)+"    /    "+_time(duration)
	graph.queue_redraw()

func _wave() -> void:
	var w := graph.size.x
	var mid := graph.size.y*.5
	graph.draw_line(Vector2(0,mid),Vector2(w,mid),Color("6e9686"),1.2,true)
	if duration<=0. or peaks.is_empty():
		return
	var marker := w*cursor/duration
	var dx := w/peaks.size()
	for i in peaks.size():
		var x := i*dx+dx*.5
		var h := 2.+(mid-4.)*peaks[i]/255.
		graph.draw_line(Vector2(x,mid-h),Vector2(x,mid+h),GOLD if x<=marker else Color("95cab6cb"),maxf(dx*.55,1.),true)
	graph.draw_line(Vector2(marker,0),Vector2(marker,mid*2.),Color("dd865f"),2.,true)

func _process(_delta: float) -> void:
	if not dragging and player.playing and not player.stream_paused:
		_position(player.get_playback_position())

func handle_key(event: InputEventKey) -> bool:
	if DesktopHost.shortcut(event) and event.keycode==KEY_F:
		at("Search").grab_focus()
		at("Search").select_all()
		return true
	if at("Search").has_focus():
		if event.keycode==KEY_ESCAPE:
			at("Music" if tab==0 else "Effects").grab_focus()
			return true
		return false
	if DesktopHost.shortcut(event) and not event.alt_pressed and not event.shift_pressed:
		if event.keycode==KEY_1:
			home.revisit("codex")
			return true
		if event.keycode in [KEY_2,KEY_3]:
			_tab(0 if event.keycode==KEY_2 else 1)
			return true
	match event.keycode:
		KEY_SPACE:
			_toggle()
			return true
		KEY_PAGEUP,KEY_PAGEDOWN:
			_skip(1 if event.keycode==KEY_PAGEDOWN else -1)
			return true
	return false

func _exit_tree() -> void:
	player.stop()
	player.stream = null
