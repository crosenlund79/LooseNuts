class_name EngineSound
extends Node
## Engine audio for one car, built from the clips cut out of a single
## generated recording (docs/audio/ENGINE_AUDIO.md):
##   <prefix>_start  one-shot: starter, catch and flare
##   <prefix>_rev    one-shot: a throttle blip
##   <prefix>_idle   loop
##   <prefix>_drive  loop
## The idle and drive loops crossfade with speed and are pitched modestly
## (about ±15 %). All clips go through the AssetResolver, so `custom/` files
## replace them. Missing clips simply stay silent.

const PITCH_MIN := 0.9
const PITCH_MAX := 1.15
const FADE_DB := -40.0

@export var prefix := "engine/company"
@export var volume_db := -4.0

var resolver: AssetResolver
var load_amount := 0.0          # 0 = idling, 1 = cruising (smoothed)
var running := false

var _idle: AudioStreamPlayer
var _drive: AudioStreamPlayer
var _shot: AudioStreamPlayer
var _target := 0.0
var _start_left := 0.0


func _ready() -> void:
	if resolver == null:
		resolver = AssetResolver.shared()
	_idle = _player("Idle", _loop(resolver.get_audio(prefix + "_idle")))
	_drive = _player("Drive", _loop(resolver.get_audio(prefix + "_drive")))
	_shot = _player("Shot", null)


func _player(n: String, stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = n
	p.stream = stream
	p.bus = "Master"
	add_child(p)
	return p


static func _loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		if w.loop_end <= 0:
			w.loop_end = int(w.get_length() * w.mix_rate)
	return s


## True when at least the idle loop exists.
func has_audio() -> bool:
	return _idle != null and _idle.stream != null


## Loudness of the idle and drive loops (linear 0..1) and the pitch scale for
## a given load (0 = idle, 1 = cruising). Equal-power crossfade.
static func mix(load01: float) -> Vector3:
	var t := clampf(load01, 0.0, 1.0)
	var idle := cos(t * PI * 0.5)
	var drive := sin(t * PI * 0.5)
	var pitch := lerpf(PITCH_MIN, PITCH_MAX, t)
	return Vector3(idle, drive, pitch)


func start_engine() -> void:
	running = true
	var s := resolver.get_audio(prefix + "_start")
	_start_left = 0.0
	if s:
		_shot.stream = s
		_shot.volume_db = volume_db
		_shot.play()
		_start_left = maxf(0.0, s.get_length() - 0.4)
	if _start_left <= 0.0:
		_begin_loops()


func stop_engine() -> void:
	running = false
	for p in [_idle, _drive]:
		p.stop()


func rev() -> void:
	var s := resolver.get_audio(prefix + "_rev")
	if s and running:
		_shot.stream = s
		_shot.volume_db = volume_db
		_shot.play()


## 0..1: how hard the car is driving.
func set_load(amount: float) -> void:
	_target = clampf(amount, 0.0, 1.0)


func _begin_loops() -> void:
	for p in [_idle, _drive]:
		if p.stream and not p.playing:
			p.play()


func _process(dt: float) -> void:
	if not running:
		return
	if _start_left > 0.0:
		_start_left -= dt
		if _start_left <= 0.0:
			_begin_loops()
		return
	load_amount = lerpf(load_amount, _target, 1.0 - exp(-dt * 4.0))
	var m := mix(load_amount)
	_idle.volume_db = volume_db + maxf(FADE_DB, linear_to_db(maxf(m.x, 0.0001)))
	_drive.volume_db = volume_db + maxf(FADE_DB, linear_to_db(maxf(m.y, 0.0001)))
	_idle.pitch_scale = m.z
	_drive.pitch_scale = m.z
