extends RefCounted

enum Phase { IDLE, WAITING, CUE, FINISHED }
const PALETTES := ["Midnight High Contrast", "Monochrome", "Warm Low-Glare", "Daylight"]
const SHAPES := ["circle", "triangle", "square", "diamond"]

var phase: int = Phase.IDLE
var trial_index: int = 0
var total_trials: int = 12
var cue_window_ms: int = 2200
var wait_min_ms: int = 900
var wait_max_ms: int = 2200
var score: int = 0
var hits: int = 0
var misses: int = 0
var false_starts: int = 0
var reaction_times_ms: Array[int] = []
var last_reaction_ms: int = 0
var cue_elapsed_ms: float = 0.0
var wait_remaining_ms: float = 0.0
var _rng := RandomNumberGenerator.new()

func normalize_settings(raw: Dictionary) -> Dictionary:
    var cue_window := clampi(int(raw.get("cue_window_ms", 2200)), 1200, 5000)
    var min_wait := clampi(int(raw.get("wait_min_ms", 900)), 700, 3000)
    var max_wait := clampi(int(raw.get("wait_max_ms", 2200)), 700, 3000)
    if max_wait < min_wait:
        max_wait = min_wait
    var total := clampi(int(raw.get("total_trials", 12)), 5, 30)
    return {"cue_window_ms": cue_window, "wait_min_ms": min_wait, "wait_max_ms": max_wait, "total_trials": total, "seed": int(raw.get("seed", 1337))}

func start_session(settings: Dictionary = {}) -> Dictionary:
    var cfg := normalize_settings(settings)
    total_trials = cfg.total_trials
    cue_window_ms = cfg.cue_window_ms
    wait_min_ms = cfg.wait_min_ms
    wait_max_ms = cfg.wait_max_ms
    _rng.seed = cfg.seed
    phase = Phase.WAITING
    trial_index = 0
    score = 0
    hits = 0
    misses = 0
    false_starts = 0
    reaction_times_ms.clear()
    last_reaction_ms = 0
    cue_elapsed_ms = 0.0
    _arm_wait()
    return cfg

func _arm_wait() -> void:
    wait_remaining_ms = float(_rng.randi_range(wait_min_ms, wait_max_ms))

func tick(delta_ms: float) -> Array[String]:
    var events: Array[String] = []
    if phase != Phase.WAITING and phase != Phase.CUE:
        return events
    var remaining := maxf(delta_ms, 0.0)
    if phase == Phase.WAITING:
        if remaining < wait_remaining_ms:
            wait_remaining_ms -= remaining
            return events
        remaining -= wait_remaining_ms
        wait_remaining_ms = 0.0
        phase = Phase.CUE
        cue_elapsed_ms = 0.0
        events.append("cue_on")
    if phase == Phase.CUE and remaining > 0.0:
        cue_elapsed_ms += remaining
        if cue_elapsed_ms > float(cue_window_ms):
            last_reaction_ms = 0
            misses += 1
            events.append("miss")
            _complete_trial(events)
    return events

func respond() -> Array[String]:
    var events: Array[String] = []
    if phase == Phase.WAITING:
        false_starts += 1
        score = maxi(0, score - 10)
        events.append("false_start")
        _arm_wait()
    elif phase == Phase.CUE:
        last_reaction_ms = int(round(cue_elapsed_ms))
        hits += 1
        var speed_ratio := clampf(1.0 - (cue_elapsed_ms / float(cue_window_ms)), 0.0, 1.0)
        score += 60 + int(round(40.0 * speed_ratio))
        reaction_times_ms.append(last_reaction_ms)
        events.append("hit")
        _complete_trial(events)
    return events

func _complete_trial(events: Array[String]) -> void:
    trial_index += 1
    if trial_index >= total_trials:
        phase = Phase.FINISHED
        events.append("finished")
    else:
        phase = Phase.WAITING
        cue_elapsed_ms = 0.0
        _arm_wait()

func summary() -> Dictionary:
    var total_rt := 0
    var sorted_times := reaction_times_ms.duplicate()
    sorted_times.sort()
    for rt in reaction_times_ms:
        total_rt += rt
    var mean_ms := 0.0
    var median_ms := 0.0
    if reaction_times_ms.size() > 0:
        mean_ms = float(total_rt) / float(reaction_times_ms.size())
        var mid := int(sorted_times.size() / 2)
        if sorted_times.size() % 2 == 1:
            median_ms = float(sorted_times[mid])
        else:
            median_ms = (float(sorted_times[mid - 1]) + float(sorted_times[mid])) / 2.0
    var attempts := hits + misses
    var accuracy := 0.0 if attempts == 0 else (float(hits) / float(attempts)) * 100.0
    return {"score": score, "hits": hits, "misses": misses, "false_starts": false_starts, "trials": trial_index, "total_trials": total_trials, "accuracy": accuracy, "mean_ms": mean_ms, "median_ms": median_ms, "reaction_times_ms": reaction_times_ms.duplicate()}

func format_summary() -> String:
    var s := summary()
    return "Score %d | Accuracy %.0f%% (%d/%d) | Median %d ms | Mean %d ms | False starts %d" % [int(s["score"]), float(s["accuracy"]), int(s["hits"]), int(s["trials"]), int(round(float(s["median_ms"]))), int(round(float(s["mean_ms"]))), int(s["false_starts"])]
