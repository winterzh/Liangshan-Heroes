extends RefCounted
## Atomic per-file lock only during a local write. Other profiles, campaigns
## and QA sandboxes never share this directory. Never break a live owner's lock.
static var _holds:Dictionary={}
const GRACE_SECONDS:=30.

static func claim(path:String)->bool:
	if _holds.has(path):return false
	var path_lock:=path+".lock"
	var owner:=path_lock+"/owner"
	if DirAccess.dir_exists_absolute(path_lock):
		if not FileAccess.file_exists(owner):return false
		var stale_pid:=FileAccess.get_file_as_string(owner).to_int()
		# Another Windows process need not be known to this engine instance.
		# A young marker is busy even when the PID query reports no child.
		var age:=Time.get_unix_time_from_system()-float(FileAccess.get_modified_time(owner))
		if stale_pid<=0 or absf(age)<GRACE_SECONDS or OS.is_process_running(stale_pid):return false
		# Only one process may reclaim this particular abandoned marker.
		var recovery:=path_lock+"-recover-"+str(stale_pid)
		if DirAccess.make_dir_absolute(recovery)!=OK:return false
		if FileAccess.file_exists(owner) and FileAccess.get_file_as_string(owner)==str(stale_pid):
			if DirAccess.remove_absolute(owner)==OK:DirAccess.remove_absolute(path_lock)
		DirAccess.remove_absolute(recovery)
	# Prepare a non-empty, named directory before publishing the lock.
	var pid:=str(OS.get_process_id())
	var stage:=path_lock+"-"+pid+"-"+str(Time.get_ticks_usec())
	if DirAccess.make_dir_absolute(stage)!=OK:return false
	var f:=FileAccess.open(stage+"/owner",FileAccess.WRITE)
	if f:
		f.store_string(pid)
		f.close()
		if FileAccess.get_file_as_string(stage+"/owner")==pid and DirAccess.rename_absolute(stage,path_lock)==OK:
			var token:=FileAccess.open(owner,FileAccess.READ)
			if token:
				_holds[path]=token
				return true
			DirAccess.remove_absolute(owner)
			DirAccess.remove_absolute(path_lock)
			return false
		DirAccess.remove_absolute(stage+"/owner")
	DirAccess.remove_absolute(stage)
	return false

static func release(path:String)->void:
	if not _holds.has(path):return
	_holds[path].close()
	_holds.erase(path)
	var path_lock:=path+".lock"
	var owner:=path_lock+"/owner"
	if not FileAccess.file_exists(owner) or FileAccess.get_file_as_string(owner)!=str(OS.get_process_id()):return
	DirAccess.remove_absolute(owner)
	DirAccess.remove_absolute(path_lock)
