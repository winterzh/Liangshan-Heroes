extends Node3D
## Read-only simulation observer. All scene nodes belong to one encounter.
const Media=preload("res://effects/battle/media.gd")
const Flotilla=preload("res://effects/battle/flotilla.gd")
const Contact=preload("res://effects/battle/contact.gd")
const Weather=preload("res://effects/battle/weather.gd")
const Stances=preload("res://effects/battle/stances.gd")
var stances:=Stances.new()
var weather:=Weather.new()
var contact:=Contact.new()
var media:=Media.new()
var fleet:=Flotilla.new()

func setup(game) -> void:
	media.setup(game.map,game.world.fog_mask)
	media.surface=game.world.geo.water_mat
	add_child(fleet)
	fleet.setup(game,media)
	add_child(contact)
	contact.setup(game,media)
	add_child(weather)
	weather.setup(game,media)
	add_child(stances)
	stances.setup(game,media)

func on_event(event:Dictionary) -> void:
	contact.on_event(event)
	weather.on_event(event)
	stances.on_event(event)

func advance(clock:float,elapsed:float) -> void:
	## The host publishes wave time at its environment cadence, including a frozen pause.
	media.wave_time=media.surface.get_shader_parameter("air_time")
	fleet.advance(clock,elapsed)
	contact.advance(clock)
	weather.advance(clock)
	stances.advance(clock)
