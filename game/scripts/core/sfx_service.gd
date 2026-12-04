class_name SfxService
extends Node

## Lightweight, zero-dependency procedural cartoon SFX synthesizer (`FR-11` & `ART_DIRECTION.md`).
## Generates warm, kid-friendly 16-bit PCM `AudioStreamWAV` clips in memory at startup (<2 ms, zero binary bloat)
## and plays them via a small pool of `AudioStreamPlayer` nodes scaled by `master_volume * sfx_volume`.

const MIX_RATE: int = 22050
const POOL_SIZE: int = 6

static var _instance: SfxService = null

var master_volume: float = 0.85
var sfx_volume: float = 0.85

var _clips: Dictionary = {} # String -> AudioStreamWAV
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0


func _ready() -> void:
	_instance = self
	_build_player_pool()
	_build_cartoon_clips()


static func ensure_attached(host: Node) -> SfxService:
	if _instance != null and is_instance_valid(_instance):
		return _instance
	var svc: SfxService = SfxService.new()
	svc.name = "SfxService"
	host.add_child(svc)
	return svc


static func trigger(clip_id: String) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.play_sfx(clip_id)


func apply_volumes(p_master: float, p_sfx: float) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	var master_bus: int = AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_mute(master_bus, master_volume <= 0.01)
		if master_volume > 0.01:
			AudioServer.set_bus_volume_db(master_bus, linear_to_db(master_volume))


func play_sfx(clip_id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if master_volume <= 0.01 or sfx_volume <= 0.01:
		return
	if not _clips.has(clip_id) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _clips[clip_id] as AudioStreamWAV
	p.volume_db = linear_to_db(clampf(sfx_volume * 0.72, 0.01, 1.0))
	p.play()


func _build_player_pool() -> void:
	for i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SfxChannel_%d" % i
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func _build_cartoon_clips() -> void:
	# Playful warm sine/triangle pitch glides & xylophone arpeggios
	_clips["swing"] = _make_glide(340.0, 165.0, 0.09, 0.45)
	_clips["hit"] = _make_glide(260.0, 115.0, 0.11, 0.65)
	_clips["defeat"] = _make_arpeggio([392.0, 523.25, 659.25], 0.055, 0.55)
	_clips["hurt"] = _make_glide(240.0, 130.0, 0.18, 0.55)
	_clips["shield"] = _make_arpeggio([523.25, 783.99], 0.07, 0.55)
	_clips["correct"] = _make_arpeggio([523.25, 659.25, 783.99], 0.075, 0.62)
	_clips["streak"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.075, 0.68)
	_clips["wrong"] = _make_arpeggio([330.0, 261.63], 0.11, 0.45)
	_clips["level_up"] = _make_arpeggio([440.0, 554.37, 659.25, 880.0], 0.07, 0.60)
	_clips["checkpoint"] = _make_arpeggio([587.33, 880.0], 0.085, 0.52)
	_clips["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.50, 1318.51], 0.09, 0.70)
	_clips["chirp"] = _make_glide(460.0, 690.0, 0.09, 0.48)


static func _make_glide(f_start: float, f_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(64, int(round(duration * float(MIX_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(PI * pow(t, 0.65))
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var sample: float = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * amp
		var pcm: int = clampi(int(round(sample * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


static func _make_arpeggio(notes: Array[float], note_dur: float, amp: float) -> AudioStreamWAV:
	var per_note: int = maxi(64, int(round(note_dur * float(MIX_RATE))))
	var total: int = per_note * notes.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total * 2)
	var phase: float = 0.0
	for n_idx: int in range(notes.size()):
		var freq: float = notes[n_idx]
		for j: int in range(per_note):
			var local_t: float = float(j) / float(per_note)
			var env: float = (1.0 - local_t * 0.75) * minf(1.0, local_t * 14.0)
			phase += TAU * freq / float(MIX_RATE)
			var sample: float = (sin(phase) * 0.8 + sin(phase * 3.0) * 0.2) * env * amp
			var pcm: int = clampi(int(round(sample * 32767.0)), -32768, 32767)
			bytes.encode_s16((n_idx * per_note + j) * 2, pcm)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
