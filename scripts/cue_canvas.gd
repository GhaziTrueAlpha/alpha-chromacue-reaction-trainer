extends Control

const PALETTE_MAP := {
    "Midnight High Contrast": {"bg": Color(0.027, 0.067, 0.122), "surface": Color(0.059, 0.129, 0.22), "accent": Color(1.0, 0.82, 0.4), "ok": Color(0.29, 0.87, 0.5), "bad": Color(0.98, 0.44, 0.52), "text": Color(0.97, 0.98, 0.99)},
    "Monochrome": {"bg": Color(0.0, 0.0, 0.0), "surface": Color(0.07, 0.07, 0.07), "accent": Color(1.0, 1.0, 1.0), "ok": Color(0.9, 0.9, 0.9), "bad": Color(0.64, 0.64, 0.64), "text": Color(1.0, 1.0, 1.0)},
    "Warm Low-Glare": {"bg": Color(0.11, 0.098, 0.09), "surface": Color(0.16, 0.145, 0.14), "accent": Color(0.99, 0.73, 0.45), "ok": Color(0.53, 0.94, 0.68), "bad": Color(0.99, 0.65, 0.65), "text": Color(0.98, 0.97, 0.96)},
    "Daylight": {"bg": Color(0.97, 0.98, 0.99), "surface": Color(1.0, 1.0, 1.0), "accent": Color(0.11, 0.31, 0.85), "ok": Color(0.02, 0.47, 0.34), "bad": Color(0.73, 0.11, 0.11), "text": Color(0.06, 0.09, 0.16)}
}
var palette_name := "Midnight High Contrast"
var cue_shape := "circle"
var show_cue := false
var waiting := true
var cue_progress := 0.0
var large_cue := false
var _flash_kind := ""
var _flash_left := 0.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_process(true)

func flash(kind: String) -> void:
    _flash_kind = kind
    _flash_left = 0.35
    queue_redraw()

func _process(delta: float) -> void:
    if _flash_left > 0.0:
        _flash_left = maxf(0.0, _flash_left - delta)
        queue_redraw()

func palette() -> Dictionary:
    return PALETTE_MAP.get(palette_name, PALETTE_MAP["Midnight High Contrast"])

func _draw() -> void:
    var pal := palette()
    var w := maxf(size.x, 320.0)
    var h := maxf(size.y, 180.0)
    draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), pal.bg)
    var frame := Rect2(10.0, 10.0, w - 20.0, h - 20.0)
    draw_rect(frame, pal.surface, true)
    draw_rect(frame, pal.text, false, 3.0)
    var center := Vector2(w * 0.5, h * 0.5)
    var base_r := minf(w, h) * (0.34 if large_cue else 0.25)
    if show_cue:
        var r := base_r
        match cue_shape:
            "triangle":
                draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -r), center + Vector2(-r * 0.92, r * 0.8), center + Vector2(r * 0.92, r * 0.8)]), pal.accent)
            "square":
                draw_rect(Rect2(center - Vector2(r * 0.82, r * 0.82), Vector2(r * 1.64, r * 1.64)), pal.accent, true)
            "diamond":
                draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -r), center + Vector2(r, 0.0), center + Vector2(0.0, r), center + Vector2(-r, 0.0)]), pal.accent)
            _:
                draw_circle(center, r, pal.accent)
                draw_arc(center, r, 0.0, TAU, 64, pal.surface, 6.0)
        var remain := clampf(1.0 - cue_progress, 0.0, 1.0)
        draw_rect(Rect2(32.0, h - 38.0, w - 64.0, 10.0), pal.bg, true)
        draw_rect(Rect2(32.0, h - 38.0, (w - 64.0) * remain, 10.0), pal.accent, true)
    else:
        var msg := "Wait for the cue..." if waiting else "Ready"
        draw_string(ThemeDB.fallback_font, Vector2(0.0, center.y + 8.0), msg, HORIZONTAL_ALIGNMENT_CENTER, w, 22, pal.text)
    if _flash_left > 0.0:
        var border := pal.accent
        if _flash_kind == "hit":
            border = pal.ok
        elif _flash_kind == "miss" or _flash_kind == "false_start":
            border = pal.bad
        draw_rect(Rect2(4.0, 4.0, w - 8.0, h - 8.0), border, false, 7.0)
