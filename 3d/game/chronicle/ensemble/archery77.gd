extends RefCounted
## Only the string centre and the departing shaft's visibility need higher
## sampling. Merge into the actor's shared animation book once per model.
const Overlay=preload("res://chronicle/ensemble/drum77.gd")
const CLIPS:=["Idle","Cast","Hurt","Fall","Attack","BasicStrike"]

static func apply(model:String,library:AnimationLibrary,imported:AnimationLibrary,patches:AnimationLibrary)->void:
	if not patches:return
	var key:=model.get_file()+"_"
	for clip:String in CLIPS:
		if not patches.has_animation(key+clip):continue
		var source:=library if library.has_animation(clip) else imported
		if not source.has_animation(clip):continue
		var motion:=Overlay.overlay(source.get_animation(clip),patches.get_animation(key+clip))
		if library.has_animation(clip):library.remove_animation(clip)
		library.add_animation(clip,motion)
