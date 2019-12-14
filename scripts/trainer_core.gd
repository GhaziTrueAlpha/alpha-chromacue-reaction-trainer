extends RefCounted

enum Phase { IDLE, WAITING, CUE, FINISHED }

var phase: int = Phase.IDLE
var trial_index: int = 0
var total_trials: int = 12
var cue_window_ms: int = 2200
var score: int = 0
var hits: int = 0
var last_reaction_ms: int = 0
var cue_elapsed_ms: float = 0.0
var wait_remaining_ms: float = 1000.0
var _rng := RandomNumberGenerator.new()

func start_session(settings: Dictionary = {}) -> Dictionary:
    total_trials = int(settings.get("total_trials", 12))
    cue_window_ms = int(settings.get("cue_window_ms", 2200))
    _rng.seed = int(settings.get("seed", 1337))
    phase = Phase.WAITING
    trial_index = 0
    score = 0
    hits = 0
    last_reaction_ms = 0
    cue_elapsed_ms = 0.0
    wait_remaining_ms = float(_rng.randi_range(900, 2200))
    return settings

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
    return events

func respond() -> Array[String]:
    var events: Array[String] = []
    if phase != Phase.CUE:
        return events
    last_reaction_ms = int(round(cue_elapsed_ms))
    hits += 1
    score += 60
    events.append("hit")
    return events
