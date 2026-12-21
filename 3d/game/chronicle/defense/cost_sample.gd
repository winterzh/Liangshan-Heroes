extends Node
## Used only by --defense_meter under .cache/measure. Bracket the scene-tree
## callbacks of each rendered frame, including physics ticks before that frame.
var frame_start:=0
var physics_start:=0
var physics_cost:=0
var ticks:=0
var highest_step:=0
var first_step:=0
var before_draw:=0
var after_draw:=0
var submissions:=0

func _pre_draw()->void:
	before_draw=Time.get_ticks_usec()

func _post_draw()->void:
	after_draw=Time.get_ticks_usec()
	submissions+=1

func _exit_tree()->void:
	if RenderingServer.frame_pre_draw.is_connected(_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_post_draw):
		RenderingServer.frame_post_draw.disconnect(_post_draw)

func _ready()->void:
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_post_draw)
	process_priority=-10000
	process_physics_priority=-10000
	process_mode=Node.PROCESS_MODE_ALWAYS

func _physics_process(_dt:float)->void:
	physics_start=Time.get_ticks_usec()
	if not first_step:first_step=physics_start

func _process(_dt:float)->void:
	frame_start=Time.get_ticks_usec()

func mark_step()->void:
	if physics_start==0:return
	var step:=Time.get_ticks_usec()-physics_start
	physics_cost+=step
	ticks+=1
	highest_step=maxi(highest_step,step)

func complete()->void:
	physics_cost=0
	ticks=0
	highest_step=0
	first_step=0
	submissions=0
