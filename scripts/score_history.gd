extends RefCounted

const MAX_HISTORY := 8
const HISTORY_PATH := "user://chromacue_history.json"

static func load_history(path: String = HISTORY_PATH) -> Array:
    if not FileAccess.file_exists(path):
        return []
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return []
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    var result: Array = []
    if parsed is Array:
        for item in parsed:
            if _is_valid_entry(item):
                result.append(item)
    return result.slice(maxi(0, result.size() - MAX_HISTORY))

static func save_history(history: Array, path: String = HISTORY_PATH) -> bool:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(history))
    return true

static func append_entry(history: Array, summary: Dictionary) -> Array:
    var next: Array = []
    for item in history:
        if _is_valid_entry(item):
            next.append(item)
    next.append({
        "score": int(summary.get("score", 0)),
        "accuracy": snappedf(float(summary.get("accuracy", 0.0)), 0.1),
        "median_ms": snappedf(float(summary.get("median_ms", 0.0)), 0.1),
        "hits": int(summary.get("hits", 0)),
        "misses": int(summary.get("misses", 0)),
        "false_starts": int(summary.get("false_starts", 0)),
        "trials": int(summary.get("trials", 0))
    })
    while next.size() > MAX_HISTORY:
        next.pop_front()
    return next

static func best_score(history: Array) -> int:
    var best := 0
    for item in history:
        if item is Dictionary and item.has("score"):
            best = maxi(best, int(item.get("score", 0)))
    return best

static func _is_valid_entry(item: Variant) -> bool:
    if not (item is Dictionary):
        return false
    return item.has("score") and item.has("trials") and item.has("hits") and item.has("false_starts") and item.has("misses")
