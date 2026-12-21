extends RefCounted
## Godot reports LOADED just before the worker finishes releasing its own
## reference. Allow another frame and a millisecond on fast uncapped loops.
## Requests are always retrieved by their original owner, including on cancel.
const DEFER_US:=1000

static func poll(requests:Dictionary,path:String)->int:
	var state:=ResourceLoader.load_threaded_get_status(path)
	if state!=ResourceLoader.THREAD_LOAD_LOADED:return state
	var stamp:Variant=requests[path]
	if not stamp is Array:
		requests[path]=[Engine.get_process_frames(),Time.get_ticks_usec()+DEFER_US]
		return ResourceLoader.THREAD_LOAD_IN_PROGRESS
	if Engine.get_process_frames()<=stamp[0] or Time.get_ticks_usec()<stamp[1]:
		return ResourceLoader.THREAD_LOAD_IN_PROGRESS
	return state

static func discard(requests:Dictionary)->void:
	for path in requests.keys():
		var state:=poll(requests,path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if state==ResourceLoader.THREAD_LOAD_LOADED:ResourceLoader.load_threaded_get(path)
		requests.erase(path)
