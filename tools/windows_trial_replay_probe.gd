extends Node

const MENU = preload("res://scenes/menu.tscn")
const BATTLE = preload("res://scripts/battle.gd")
var stage := ""
var report_path := ""
var report := {}
var finished := false

func expect(name: String, passed: bool, detail: Variant = null) -> bool:
    report.checks.append({"test": name, "passed": passed, "detail": detail})
    if not passed:
        print("REVIEW_FAIL ", name, " ", detail)
    return passed

func finish() -> void:
    if finished:
        return
    finished = true
    report["passed"] = not report.checks.is_empty() and report.checks.all(func(x): return x.passed)
    var f := FileAccess.open(report_path, FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify(report, "", true, true))
        f.close()
    get_tree().quit(0 if report.passed else 1)

func until(test: Callable, limit := 25000) -> bool:
    var deadline := Time.get_ticks_msec() + limit
    while not bool(test.call()) and Time.get_ticks_msec() < deadline:
        await get_tree().process_frame
    return bool(test.call())

func text_button(parent: Node, token: String) -> Button:
    for obj in parent.find_children("*", "Button", true, false):
        if obj.is_visible_in_tree() and obj.text.contains(token):
            return obj
    return null

func found_battle() -> bool:
    var scene := get_tree().current_scene
    return is_instance_valid(scene) and scene.get_script() == BATTLE


var stamps := {}
func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    report_path=OS.get_environment("LSH_ACCEPT_REPORT")
    stage=OS.get_environment("LSH_ACCEPT_STAGE")
    report={"level":"custom_defense","checks":[],"times_us":stamps,"case":stage}
    _run.call_deferred()

func mouse(pos:Vector2, key:MouseButton, down:bool) -> void:
    var e:=InputEventMouseButton.new()
    e.position=pos
    e.global_position=pos
    e.button_index=key
    e.pressed=down
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func press_at(button:Button, stamp:String) -> bool:
    if not expect("on-screen available "+stamp,is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and get_viewport().get_visible_rect().has_point(button.get_global_rect().get_center())):return false
    var pos:=button.get_global_rect().get_center()
    var motion:=InputEventMouseMotion.new()
    motion.position=pos
    motion.global_position=pos
    Input.parse_input_event(motion)
    Input.flush_buffered_events()
    mouse(pos,MOUSE_BUTTON_LEFT,true)
    stamps[stamp]=Time.get_ticks_usec()
    mouse(pos,MOUSE_BUTTON_LEFT,false)
    await RenderingServer.frame_post_draw
    return true


func screenshot(label:String) -> void:
    get_viewport().get_texture().get_image().save_png(report_path.get_base_dir().path_join(label+".png"))

func settled_frame() -> void:
    for i in range(5):await RenderingServer.frame_post_draw

func begin_fight(b:Node) -> bool:
    await settled_frame()
    var btn:Button=b.hud._intro_skip_btn if b.hud._intro_skip_btn.is_visible_in_tree() else b.hud._intro_btn
    if not await press_at(btn,"opening_%s"%b.get_instance_id()):return false
    return expect("fight starts",await until(func():return b.phase==b.Phase.FIGHT,5000))

func audit_end(b:Node,label:String) -> void:
    await settled_frame()
    var rect:=get_viewport().get_visible_rect()
    var actions:Node=b.hud._end_root.find_child("EndActions",true,false)
    var previous:Array[Rect2]=[]
    for child in actions.get_children():
        if not child.is_visible_in_tree():continue
        var area:Rect2=child.get_global_rect()
        expect(label+" button inside",rect.encloses(area),[child.text,str(area)])
        for old in previous:expect(label+" buttons separate",not old.intersects(area))
        previous.append(area)
        var font:Font=child.get_theme_font("font")
        expect(label+" button text fits",font.get_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,child.get_theme_font_size("font_size")).x<=child.size.x,[child.text,str(child.size)])
    for lbl in [b.hud._end_title,b.hud._end_sub]:
        expect(label+" text visible",rect.encloses(lbl.get_global_rect()) and lbl.get_visible_line_count()>=lbl.get_line_count(),[lbl.text,str(lbl.get_global_rect())])
    expect(label+" retry available",text_button(actions,Localize.text("重打本关"))!=null)
    expect(label+" lower difficulty absent",not actions.get_node("LowerDifficultyRetry").is_visible_in_tree())
    expect(label+" next chapter absent",not b.hud._end_next.is_visible_in_tree())
    screenshot(label)

func _run() -> void:
    report.level="custom_defense"
    if not expect("isolated Windows Vulkan", OS.get_name()=="Windows" and DisplayServer.get_name()=="Windows" and RenderingServer.get_current_rendering_driver_name()=="vulkan" and OS.get_environment("STEAM_DISABLED")=="1" and OS.get_user_data_dir().replace("\\", "/").begins_with(OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/")+"/appdata/")):finish();return
    if stage=="replay_nondefault":
        Campaign.defense_waves=60
        Campaign.defense_random=true
        Campaign.campaign_difficulty="hard"
    report.initial_preferences=[Campaign.defense_waves,Campaign.defense_random,Campaign.campaign_difficulty]
    Settings.edge_scroll=false
    AudioServer.set_bus_mute(0,true)
    if not expect("identity ready",await until(func():return ContinueFlow.can_launch())):
        finish()
        return
    var menu:=MENU.instantiate()
    get_tree().root.add_child(menu)
    get_tree().current_scene=menu
    await settled_frame()
    if not await press_at(text_button(menu,"驻守战"),"defense"):finish();return
    await settled_frame()
    if not await press_at(menu.find_child("TwinShoalsTrialBtn",true,false),"trial"):finish();return
    if not expect("trial mounted",await until(found_battle)):finish();return
    var b:Node=get_tree().current_scene
    if not await begin_fight(b):finish();return
    var config:Dictionary=Campaign.custom_config.duplicate(true)
    var prefs:Array=[Campaign.defense_waves,Campaign.defense_random,Campaign.campaign_difficulty]
    var modes:Array=[Campaign.custom_defense,Campaign.skirmish,Campaign.skirmish_ai,Campaign.ai_friendly]
    expect("entry preserves pre-existing preferences", prefs==report.initial_preferences)
    expect("expected fixed trial configuration", config==preload("res://scripts/trial_challenges.gd").twin_shoals_config() and b.level.presence_wave_total()==8)
    expect("manual custom trial mode", modes==[true,false,false,false])
    report.fixture="Synthetic defeat/victory after real menu entry; no natural campaign or balance claim"
    report.config_id=config.get("trial_id","")
    report.modes=modes
    b._end(false,"")
    if not expect("defeat settlement",await until(func():return b.phase==b.Phase.END and b.hud._end_root.is_visible_in_tree())):finish();return
    for language in ["zh_CN","zh_TW","en","ja","ko","de","es","ru"]:
        Localize.set_language(language,false)
        await audit_end(b,"loss_"+language)
    Localize.set_language("zh_CN",false)
    await settled_frame()
    var old_id:int=b.get_instance_id()
    var before:int=Time.get_ticks_msec()
    if not await press_at(text_button(b.hud._end_root,"重打本关"),"retry"):finish();return
    if not expect("retry creates battle",await until(func():return found_battle() and get_tree().current_scene.get_instance_id()!=old_id)):finish();return
    b=get_tree().current_scene
    report.restart_ms=Time.get_ticks_msec()-before
    expect("retry retains exact challenge",Campaign.custom_config==config and b.level.presence_wave_total()==8 and b.level.id()=="custom_defense")
    expect("retry retains mode",modes==[Campaign.custom_defense,Campaign.skirmish,Campaign.skirmish_ai,Campaign.ai_friendly])
    expect("retry retains preferences",prefs==[Campaign.defense_waves,Campaign.defense_random,Campaign.campaign_difficulty])
    expect("fresh progress",b.level._wave==0)
    if not await begin_fight(b):finish();return
    b._end(true,"")
    if not expect("victory settlement",await until(func():return b.hud._end_root.is_visible_in_tree())):finish();return
    for language in ["zh_CN","zh_TW","en","ja","ko","de","es","ru"]:
        Localize.set_language(language,false)
        await audit_end(b,"win_"+language)
    Localize.set_language("zh_CN",false)
    await settled_frame()
    if not await press_at(text_button(b.hud._end_root,"返回主菜单"),"menu"):finish();return
    if not expect("returns main menu",await until(func():return is_instance_valid(get_tree().current_scene) and get_tree().current_scene.get_script()!=BATTLE)):finish();return
    menu=get_tree().current_scene
    await settled_frame()
    expect("menu not paused",not get_tree().paused and Engine.time_scale==1.0)
    if not await press_at(text_button(menu,"驻守战"),"defense_again"):finish();return
    await settled_frame()
    screenshot("chooser_again")
    if not await press_at(menu.find_child("TwinShoalsTrialBtn",true,false),"trial_again"):finish();return
    if not expect("second menu entry mounts",await until(found_battle)):finish();return
    b=get_tree().current_scene
    expect("second menu entry exact challenge",Campaign.custom_config==config and b.level.presence_wave_total()==8)
    expect("preferences untouched",prefs==[Campaign.defense_waves,Campaign.defense_random,Campaign.campaign_difficulty])
    if not await begin_fight(b):finish();return
    screenshot("reentered")
    finish()
