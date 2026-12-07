extends Node
## Autoload "Music": the background music on a "Music" bus, with the player's on/off and volume settings.
## It follows the screens by itself: a war plays its realm's war track (`<pantheon>_war.ogg`), every other
## screen the menu theme (`menu.ogg`), unless the screen names its own track with a `music_track()` method
## (New War's realm step plays the chosen realm's war track). A realm without its own track plays the menu theme.
## The tracks are made by tools/encode_music.py (docs/art_prompts/07_music.md).

const DIR := "res://assets/audio/music/"
const MENU := "menu"
const WAR_SCENE := "res://presentation/game_screen.tscn"
const FADE := 1.5  ## seconds: from one track to another
const LOOP_FADE := 4.0  ## seconds: from a track's end back to its start
const SILENT := 0.0001

var _players: Array[AudioStreamPlayer] = []
var _tweens: Array[Tween] = [null, null]
var _current := 0
var _track := ""
var _streams: Dictionary = {}


func _ready() -> void:
	GameSettings.ensure_loaded()
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_players.append(p)
	apply()
	if DisplayServer.get_name() == "headless":
		return  # tests and tools: the dummy audio driver never lets go of a stream it played
	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()


func _exit_tree() -> void:
	for t in _tweens:
		if t != null:
			t.kill()
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()


## Applies the on/off and volume settings (call after changing them).
func apply() -> void:
	var idx := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_mute(idx, not GameSettings.music_enabled or GameSettings.music_volume <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(GameSettings.music_volume, 0.001)))


## Plays a track (a file name in DIR without .ogg), crossfading from the one playing; the menu theme if
## the track does not exist.
func play(track: String) -> void:
	if _stream(track) == null:
		track = MENU
	if track == _track or _stream(track) == null:
		return
	_track = track
	_start(_stream(track), FADE)


## The track for the screen shown: deferred, so a war's _ready has set its realm.
func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.has_method("music_track"):
		play(scene.music_track())
	else:
		play(Looks.current_id() + "_war" if scene.scene_file_path == WAR_SCENE else MENU)


## Near a track's end it starts again from the beginning, the end and the start overlapping.
func _process(_delta: float) -> void:
	var p := _players[_current]
	if p.playing and p.stream != null and p.get_playback_position() > p.stream.get_length() - LOOP_FADE:
		_start(p.stream, LOOP_FADE)


func _start(stream: AudioStream, fade: float) -> void:
	var old := _current
	_current = 1 - _current
	var p := _players[_current]
	p.stream = stream
	p.volume_db = linear_to_db(SILENT)
	p.play()
	_fade(_current, 1.0, fade)
	_fade(old, SILENT, fade)


func _fade(i: int, to: float, seconds: float) -> void:
	if _tweens[i] != null:
		_tweens[i].kill()
	var p := _players[i]
	if not p.playing:
		return
	var t := create_tween()
	t.tween_method(func(v: float) -> void: p.volume_db = linear_to_db(v), db_to_linear(p.volume_db), to, seconds)
	if to <= SILENT:
		t.tween_callback(p.stop)
	_tweens[i] = t


func _stream(track: String) -> AudioStream:
	if not _streams.has(track):
		var path := "%s%s.ogg" % [DIR, track]
		_streams[track] = load(path) if ResourceLoader.exists(path) else null
	return _streams[track]
