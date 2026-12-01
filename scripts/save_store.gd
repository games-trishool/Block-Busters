class_name ProgressStore
extends RefCounted


var best_score: int = 0
var runs: int = 0
var completed_games: int = 0
var interstitial_checkpoint: int = 0
var sound_enabled: bool = true
var music_enabled: bool = true
var haptics_enabled: bool = true
var save_path: String = "user://puzzle-progress.cfg"

func load_data() -> void:
    var config:= ConfigFile.new()
    if config.load(save_path) != OK:
        return
    best_score = maxi(0, int(config.get_value("progress", "best_score", 0)))
    runs = maxi(0, int(config.get_value("progress", "runs", 0)))

    completed_games = maxi(0, int(config.get_value("progress", "completed_games", 0)))
    interstitial_checkpoint = clampi(int(config.get_value("progress", "interstitial_checkpoint", 0)), 0, completed_games / 3)
    sound_enabled = bool(config.get_value("settings", "sound", true))
    music_enabled = bool(config.get_value("settings", "music", true))
    haptics_enabled = bool(config.get_value("settings", "haptics", true))

func save_data() -> Error:
    var config:= ConfigFile.new()
    config.set_value("progress", "best_score", best_score)
    config.set_value("progress", "runs", runs)
    config.set_value("progress", "completed_games", completed_games)
    config.set_value("progress", "interstitial_checkpoint", interstitial_checkpoint)
    config.set_value("settings", "sound", sound_enabled)
    config.set_value("settings", "music", music_enabled)
    config.set_value("settings", "haptics", haptics_enabled)
    var temporary:= save_path + ".tmp"
    var error:= config.save(temporary)
    if error != OK:
        return error
    return DirAccess.rename_absolute(temporary, save_path)

func reset_progress() -> Error:

    var previous_best:= best_score
    var previous_runs:= runs
    var previous_completed:= completed_games
    var previous_checkpoint:= interstitial_checkpoint
    best_score = 0
    runs = 0
    completed_games = 0
    interstitial_checkpoint = 0
    var error:= save_data()
    if error != OK:
        best_score = previous_best
        runs = previous_runs
        completed_games = previous_completed
        interstitial_checkpoint = previous_checkpoint
    return error
