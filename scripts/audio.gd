class_name ArcadeAudio
extends Node


const MUSIC = preload("res://assets/audio/crystal-drift.ogg")
const GLASS_SHATTER = preload("res://assets/audio/glass-shatter.wav")
const CRYSTAL_COMBO = preload("res://assets/audio/crystal-combo.wav")
const GLASS_SINGLE_PATH:= "res://assets/audio/glass-break-single.wav"
const GLASS_DOUBLE_PATH:= "res://assets/audio/glass-break-double.wav"
const GLASS_MULTI_PATH:= "res://assets/audio/glass-break-multi.wav"
const RECORD_CELEBRATION_PATH:= "res://assets/audio/new-best-celebration.wav"
const MAX_VOICES:= 6
const MUSIC_VOLUME_DB:= -8.0
const DEFAULT_EFFECT_VOLUME_DB:= -15.0
const CLEAR_VOLUME_DB:= -9.0
const DOUBLE_CLEAR_VOLUME_DB:= -6.5
const MULTI_CLEAR_VOLUME_DB:= -5.0
const FIRECRACKER_VOLUME_DB:= -21.0
const RECORD_CELEBRATION_VOLUME_DB:= -10.0

var enabled: bool = true:
    set(value):
        enabled = value
        if not value:
            _stop_effects()
var music_enabled: bool = true:
    set(value):
        music_enabled = value
        _sync_music()
var _effects: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice: int = 0
var _effect_plays: int = 0
var _music: AudioStreamPlayer
var _rhythm: AudioStreamPlayer
var _audio_unlocked:= false
var _focus_active:= true
var _music_started:= false
var _play_requested:= false
var _last_clear_lines:= 0
var _last_clear_kind:= ""
var _last_clear_volume_db:= CLEAR_VOLUME_DB
var _clear_duck_remaining:= 0.0
var _duck_mix:= 0.0
var _record_duck_remaining:= 0.0
var _record_duck_mix:= 0.0
var _record_celebration_plays:= 0
var _prepared_web_samples:= 0

func _ready() -> void:
    for i in range(MAX_VOICES):
        var player:= AudioStreamPlayer.new()
        player.volume_db = DEFAULT_EFFECT_VOLUME_DB
        if OS.has_feature("web"):
            player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
        add_child(player)
        _voices.append(player)
    _effects["place"] = _tone(700.0, 0.09, 1.12)
    _effects["clear"] = _load_glass_sample(GLASS_SINGLE_PATH, GLASS_SHATTER)
    _effects["clear_double"] = _load_glass_sample(GLASS_DOUBLE_PATH, CRYSTAL_COMBO)
    _effects["clear_multi"] = _load_glass_sample(GLASS_MULTI_PATH, CRYSTAL_COMBO)
    _effects["new_best"] = _load_glass_sample(RECORD_CELEBRATION_PATH, CRYSTAL_COMBO)
    _effects["select"] = _tone(600.0, 0.035)
    _effects["invalid"] = _tone(170.0, 0.07, 0.8)
    _effects["game_over"] = _tone(180.0, 0.4, 0.35)
    _effects["combo"] = CRYSTAL_COMBO
    _effects["firecracker"] = _firecracker()
    _effects["click"] = _tone(740.0, 0.04)
    _music = AudioStreamPlayer.new()
    _music.name = "CrystalDriftMusic"
    _music.volume_db = MUSIC_VOLUME_DB
    var loop_stream:= MUSIC.duplicate() as AudioStreamOggVorbis
    loop_stream.loop = true
    loop_stream.loop_offset = 0.0
    _music.stream = loop_stream
    add_child(_music)
    _rhythm = AudioStreamPlayer.new()
    _rhythm.stream = _arcade_rhythm()
    _rhythm.volume_db = -15.0
    add_child(_rhythm)
    _prepare_web_samples()
    _sync_music()
    set_process(false)

func _prepare_web_samples() -> void:
    if not OS.has_feature("web"):
        return


    _music.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
    _rhythm.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
    var streams: Array = _effects.values()
    streams.append(_music.stream)
    streams.append(_rhythm.stream)
    for stream: AudioStream in streams:
        if not AudioServer.is_stream_registered_as_sample(stream):
            AudioServer.register_stream_as_sample(stream)
        if AudioServer.is_stream_registered_as_sample(stream):
            _prepared_web_samples += 1

func _exit_tree() -> void:

    if is_instance_valid(_music):
        _music.stop()
        _music.stream = null
    if is_instance_valid(_rhythm):
        _rhythm.stop()
        _rhythm.stream = null
    _stop_effects()
    for player in _voices:
        player.stream = null
    _effects.clear()

func _input(event: InputEvent) -> void:


    if event is InputEventScreenTouch and event.pressed:
        unlock_audio()
    elif event is InputEventMouseButton and event.pressed:
        unlock_audio()
    elif event is InputEventKey and event.pressed and not event.echo:
        unlock_audio()

func unlock_audio() -> void:
    if _audio_unlocked:
        return
    _audio_unlocked = true
    _sync_music()

func set_music_enabled(value: bool) -> void:
    music_enabled = value

func start_game_music() -> void:
    _play_requested = true
    unlock_audio()
    _sync_music()

func stop_game_music() -> void:
    _play_requested = false
    _stop_effects(true)
    _sync_music()

func set_focus_active(value: bool) -> void:
    _focus_active = value
    if not value:
        _stop_effects()
    _sync_music()

func _sync_music() -> void:
    if not is_instance_valid(_music):
        return
    var should_play:= music_enabled and _audio_unlocked and _focus_active and _play_requested
    if should_play:
        if not _music_started:
            _music.play()
            _rhythm.play()
            _music_started = true
        _music.stream_paused = false
        _rhythm.stream_paused = false
    else:


        _music.stream_paused = true
        _rhythm.stream_paused = true

func _arcade_rhythm() -> AudioStreamWAV:

    var rate:= 22050
    var count:= rate * 3
    var samples:= PackedByteArray()
    samples.resize(count * 2)
    for i in range(count):
        var t:= float(i) / rate
        var beat:= fmod(t, 0.75)
        var half_beat:= fmod(t, 0.375)
        var kick:= sin(TAU * 52.0 * beat - 3.0 * exp(- beat * 32.0)) * exp(- beat * 18.0) * 0.5
        var hat:= (sin(TAU * 7133.0 * half_beat) + sin(TAU * 10417.0 * half_beat)) * exp(- half_beat * 80.0) * 0.055
        var bass:= sin(TAU * 65.4064 * beat) * sin(minf(beat * 14.0, PI)) * exp(- beat * 5.0) * 0.16
        samples.encode_s16(i * 2, int(clampf(kick + hat + bass, -1.0, 1.0) * 24000.0))
    var stream:= AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = samples
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_end = count
    return stream

func _stop_effects(keep_ui_click: bool = false) -> void:
    for player in _voices:
        if keep_ui_click and player.get_meta("effect_kind", "") == "click":
            continue
        player.stop()
    _clear_duck_remaining = 0.0
    _duck_mix = 0.0
    _record_duck_remaining = 0.0
    _record_duck_mix = 0.0
    _apply_music_mix()
    set_process(false)

func stop_game_effects() -> void:

    for player in _voices:
        if player.get_meta("effect_kind", "") != "click":
            player.stop()
    _clear_duck_remaining = 0.0
    _duck_mix = 0.0
    _record_duck_remaining = 0.0
    _record_duck_mix = 0.0
    _apply_music_mix()
    set_process(false)

func play(kind: String) -> void:
    if kind == "clear":
        play_line_clear(1)
        return
    if kind == "new_best":
        play_record_celebration()
        return
    if not enabled or not _focus_active or _voices.is_empty():
        return
    _play_effect(kind, FIRECRACKER_VOLUME_DB if kind == "firecracker" else DEFAULT_EFFECT_VOLUME_DB)

func play_ui_click() -> void:
    if not _focus_active or _voices.is_empty():
        return
    unlock_audio()
    _play_effect("click", DEFAULT_EFFECT_VOLUME_DB)

func play_line_clear(lines: int) -> void:
    if lines <= 0 or not enabled or not _focus_active or _voices.is_empty():
        return
    var kind:= "clear" if lines == 1 else ("clear_double" if lines == 2 else "clear_multi")
    var volume:= CLEAR_VOLUME_DB if lines == 1 else (DOUBLE_CLEAR_VOLUME_DB if lines == 2 else MULTI_CLEAR_VOLUME_DB)


    for player in _voices:
        if bool(player.get_meta("clear_effect", false)):
            player.stop()
    _play_effect(kind, volume, true)
    _last_clear_lines = lines
    _last_clear_kind = kind
    _last_clear_volume_db = volume
    _clear_duck_remaining = 0.65 + 0.12 * (mini(lines, 3) - 1)
    set_process(true)

func play_record_celebration() -> void:


    if not enabled or not _focus_active or not _audio_unlocked or not _play_requested or _voices.is_empty():
        return
    stop_record_celebration()
    _play_effect("new_best", RECORD_CELEBRATION_VOLUME_DB)
    _record_celebration_plays += 1
    var stream: AudioStream = _effects["new_best"]
    _record_duck_remaining = maxf(0.1, stream.get_length() - 0.12)
    set_process(true)

func stop_record_celebration() -> void:

    for player in _voices:
        if player.get_meta("effect_kind", "") == "new_best":
            player.stop()
    _record_duck_remaining = 0.0
    _record_duck_mix = 0.0
    _apply_music_mix()
    set_process(_clear_duck_remaining > 0.0 or _duck_mix > 0.0)

func _play_effect(kind: String, volume: float, clear_effect: bool = false) -> void:
    var effect: AudioStream = _effects.get(kind, _effects["place"])
    var chosen:= -1


    for step in range(_voices.size()):
        var index:= (_voice + step) % _voices.size()
        if not _voices[index].playing:
            chosen = index
            break
    if chosen < 0:
        for step in range(_voices.size()):
            var index:= (_voice + step) % _voices.size()
            if not bool(_voices[index].get_meta("clear_effect", false)) and _voices[index].get_meta("effect_kind", "") != "new_best":
                chosen = index
                break
    if chosen < 0:
        chosen = _voice
    var player:= _voices[chosen]
    _voice = (chosen + 1) % _voices.size()
    player.stop()
    player.volume_db = volume
    player.pitch_scale = 1.0
    player.stream_paused = false
    player.set_meta("clear_effect", clear_effect)
    player.set_meta("effect_kind", kind)
    if player.stream != effect:
        player.stream = effect
    player.play()
    _effect_plays += 1

func _process(delta: float) -> void:
    _clear_duck_remaining = maxf(0.0, _clear_duck_remaining - delta)
    _record_duck_remaining = maxf(0.0, _record_duck_remaining - delta)
    var target:= 1.0 if _clear_duck_remaining > 0.0 else 0.0
    _duck_mix = move_toward(_duck_mix, target, delta / (0.04 if target > _duck_mix else 0.25))
    var record_target:= 1.0 if _record_duck_remaining > 0.0 else 0.0
    _record_duck_mix = move_toward(_record_duck_mix, record_target, delta / (0.04 if record_target > _record_duck_mix else 0.25))
    _apply_music_mix()
    if _clear_duck_remaining == 0.0 and _duck_mix == 0.0 and _record_duck_remaining == 0.0 and _record_duck_mix == 0.0:
        set_process(false)

func _apply_music_mix() -> void:


    var combined_duck:= maxf(_duck_mix, _record_duck_mix)
    if is_instance_valid(_music):
        _music.volume_db = MUSIC_VOLUME_DB - combined_duck * 4.0
    if is_instance_valid(_rhythm):
        _rhythm.volume_db = -15.0 - combined_duck * 4.0

func _load_glass_sample(path: String, fallback: AudioStreamWAV) -> AudioStreamWAV:
    if not FileAccess.file_exists(path):
        return load(path) as AudioStreamWAV if ResourceLoader.exists(path) else fallback
    var bytes:= FileAccess.get_file_as_bytes(path)
    if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
        return fallback
    var cursor:= 12
    var channels:= 0
    var rate:= 0
    var encoding:= 0
    var bits:= 0
    var pcm:= PackedByteArray()
    while cursor + 8 <= bytes.size():
        var kind:= bytes.slice(cursor, cursor + 4).get_string_from_ascii()
        var length:= int(bytes.decode_u32(cursor + 4))
        cursor += 8
        if length > bytes.size() - cursor:
            return fallback
        if kind == "fmt " and length >= 16:
            encoding = bytes.decode_u16(cursor)
            channels = bytes.decode_u16(cursor + 2)
            rate = bytes.decode_u32(cursor + 4)
            bits = bytes.decode_u16(cursor + 14)
        elif kind == "data":
            pcm = bytes.slice(cursor, cursor + length)
        cursor += length + length % 2
    if encoding != 1 or bits != 16 or channels < 1 or channels > 2 or rate <= 0 or pcm.is_empty() or pcm.size() % (channels * 2) != 0:
        return fallback
    var stream:= AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = channels == 2
    stream.data = pcm
    return stream

func get_audio_state() -> Dictionary:
    var playing:= is_instance_valid(_music) and _music.playing and not _music.stream_paused
    var active_voices:= 0
    var active_record_voices:= 0
    for player in _voices:
        if player.playing:
            active_voices += 1
            if player.get_meta("effect_kind", "") == "new_best":
                active_record_voices += 1
    return {"unlocked": _audio_unlocked, "music_enabled": music_enabled,
        "effects_enabled": enabled, "focus_active": _focus_active,
        "music_playing": playing, "music_started": _music_started,
        "music_position": _music.get_playback_position() if is_instance_valid(_music) else 0.0,
        "effect_voices": _voices.size(), "active_effect_voices": active_voices,
        "active_record_voices": active_record_voices, "record_celebration_plays": _record_celebration_plays,
        "prepared_web_samples": _prepared_web_samples,
        "effect_plays": _effect_plays, "last_clear_lines": _last_clear_lines,
        "last_clear_kind": _last_clear_kind, "last_clear_volume_db": _last_clear_volume_db,
        "music_duck_db": maxf(_duck_mix, _record_duck_mix) * 4.0,
        "record_music_duck_db": _record_duck_mix * 4.0}

func _tone(frequency: float, length: float, slide: float = 1.0) -> AudioStreamWAV:
    var rate:= 22050
    var count:= int(length * rate)
    var samples:= PackedByteArray()
    samples.resize(count * 2)
    var phase:= 0.0
    for i in range(count):
        var t:= float(i) / count
        phase += TAU * lerpf(frequency, frequency * slide, t) / rate
        var envelope:= minf(t * 25.0, 1.0) * pow(1.0 - t, 2.0)
        var value:= int((sin(phase) + sin(phase * 2.0) * 0.12) * envelope * 16000.0)
        samples.encode_s16(i * 2, value)
    var stream:= AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = samples
    return stream

func _firecracker() -> AudioStreamWAV:
    var rate:= 22050
    var count:= int(rate * 0.36)
    var samples:= PackedByteArray()
    samples.resize(count * 2)
    for index in range(count):
        var t:= float(index) / rate
        var noise:= sin(float(index) * 127.1) * sin(float(index) * 311.7)
        var pop:= exp(- t * 95.0) + exp(- maxf(0.0, t - 0.065) * 110.0) * (0.5 if t > 0.065 else 0.0)
        var crackle:= noise * (pop * 0.72 + exp(- t * 12.0) * 0.19)
        var thump:= sin(TAU * 95.0 * t) * exp(- t * 38.0) * 0.35
        samples.encode_s16(index * 2, int(clampf(crackle + thump, -1.0, 1.0) * 26000.0))
    var stream:= AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = samples
    return stream
