extends SceneTree

const TrainerCore = preload("res://scripts/trainer_core.gd")
const ScoreHistory = preload("res://scripts/score_history.gd")
var failures := 0

func _init() -> void:
    _run()
    if failures == 0:
        print("ChromaCue tests: all checks passed")
    else:
        printerr("ChromaCue tests: %d failure(s)" % failures)
    quit(failures)

func _check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        printerr("FAIL - " + label)
    else:
        print("ok - " + label)

func _fixed(wait_ms: int = 700, window_ms: int = 2000, trials: int = 5):
    var core = TrainerCore.new()
    core.start_session({"wait_min_ms": wait_ms, "wait_max_ms": wait_ms, "cue_window_ms": window_ms, "total_trials": trials, "seed": 9})
    return core

func _run() -> void:
    var core = _fixed()
    _check(core.phase == TrainerCore.Phase.WAITING, "session starts waiting")
    _check(core.tick(699.0).is_empty(), "too-early tick has no events")
    var ev: Array[String] = core.tick(2.0)
    _check(ev.size() == 1 and ev[0] == "cue_on", "cue fires after fixed wait with large tick")
    _check(core.phase == TrainerCore.Phase.CUE, "phase moves to cue")
    _check(is_equal_approx(core.cue_elapsed_ms, 1.0), "leftover time enters cue elapsed")
    core.tick(299.0)
    ev = core.respond()
    _check(ev.size() == 1 and ev[0] == "hit", "respond during cue scores a hit")
    _check(core.last_reaction_ms == 300, "reaction time includes leftover tick")
    _check(core.score == 94, "score formula gives 60 plus 40 speed ratio")
    _check(core.phase == TrainerCore.Phase.WAITING, "next trial waits after hit")

    ev = core.respond()
    _check(ev.size() == 1 and ev[0] == "false_start", "early response is a false start")
    _check(core.false_starts == 1, "false start increments counter")
    _check(core.score == 84, "false start deducts ten points")

    core.tick(700.0)
    core.tick(250.0)
    ev = core.respond()
    _check(ev.size() == 1 and ev[0] == "hit", "second hit works")
    _check(core.reaction_times_ms.size() == 2, "reaction times appended only for hits")

    var summary: Dictionary = core.summary()
    _check(int(summary["hits"]) == 2 and int(summary["false_starts"]) == 1, "summary counts hits and false starts")
    _check(is_equal_approx(float(summary["median_ms"]), 275.0), "median averages two reaction times")
    _check(is_equal_approx(float(summary["accuracy"]), 100.0), "accuracy uses hits over hits plus misses")
    var text: String = core.format_summary()
    _check(text.contains("Score 179") and text.contains("Median 275 ms"), "formatted summary includes score and median")

    var miss_core = TrainerCore.new()
    miss_core.start_session({"wait_min_ms": 700, "wait_max_ms": 700, "cue_window_ms": 1200, "total_trials": 5, "seed": 1})
    var miss_events: Array[String] = miss_core.tick(700.0)
    _check(miss_events.size() == 1 and miss_events[0] == "cue_on", "miss session cue starts")
    miss_events = miss_core.tick(1201.0)
    _check(miss_events.size() == 1 and miss_events[0] == "miss", "exceeding cue window is a miss")
    _check(miss_core.misses == 1 and miss_core.hits == 0, "miss tracked separately from hits")
    _check(is_equal_approx(float(miss_core.summary()["accuracy"]), 0.0), "zero hit accuracy stays zero")

    var finish_core = _fixed(700, 1200, 5)
    var finished_events: Array[String] = []
    for i in range(5):
        finish_core.tick(700.0)
        finished_events = finish_core.tick(1250.0)
    _check(finished_events.has("miss") and finished_events.has("finished"), "last trial emits miss and finished")
    _check(finish_core.phase == TrainerCore.Phase.FINISHED, "phase finishes after trial cap")
    _check(finish_core.respond().is_empty(), "responses after finish are ignored")
    _check(finish_core.tick(5000.0).is_empty(), "ticks after finish are ignored")

    var cfg: Dictionary = finish_core.normalize_settings({"cue_window_ms": 50000, "wait_min_ms": 50, "wait_max_ms": 10, "total_trials": 999, "seed": 7})
    _check(int(cfg["cue_window_ms"]) == 5000, "cue window clamps high")
    _check(int(cfg["wait_min_ms"]) == 700, "wait minimum clamps low")
    _check(int(cfg["wait_max_ms"]) == 700, "wait max raises to minimum")
    _check(int(cfg["total_trials"]) == 30, "trial count clamps high")
    var low_cfg: Dictionary = finish_core.normalize_settings({"cue_window_ms": 1, "total_trials": -3})
    _check(int(low_cfg["cue_window_ms"]) == 1200 and int(low_cfg["total_trials"]) == 5, "cue window and trials clamp low")
    _check(TrainerCore.PALETTES.size() == 4 and TrainerCore.SHAPES.size() == 4, "palette and shape catalogs stay in sync")

    var history: Array = []
    for i in range(10):
        history = ScoreHistory.append_entry(history, {"score": 100 + i, "accuracy": 90.0 + i, "median_ms": 300.0 - i, "hits": i, "misses": 1, "false_starts": 2, "trials": i + 1})
    _check(history.size() == ScoreHistory.MAX_HISTORY, "history store keeps only eight sessions")
    _check(ScoreHistory.best_score(history) == 109, "best score scans kept history")
    _check(ScoreHistory.best_score([{"score": "bad"}, null, {}]) == 0, "best score ignores malformed entries")
