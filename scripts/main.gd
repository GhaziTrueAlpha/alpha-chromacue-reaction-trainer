extends Control

const TrainerCore = preload("res://scripts/trainer_core.gd")
const CueCanvas = preload("res://scripts/cue_canvas.gd")
const ScoreHistory = preload("res://scripts/score_history.gd")

var _core = TrainerCore.new()
var _canvas
var _status_label: Label
var _progress_label: Label
var _summary_label: Label
var _palette_option: OptionButton
var _window_slider: HSlider
var _window_value: Label
var _trials_spin: SpinBox
var _audio_check: CheckBox
var _large_check: CheckBox
var _start_button: Button
var _copy_button: Button
var _audio_player: AudioStreamPlayer
var _running := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_ui()
    _audio_player = AudioStreamPlayer.new()
    _audio_player.stream = _build_beep()
    _audio_player.volume_db = -14.0
    add_child(_audio_player)
    _set_idle_state()

func _build_ui() -> void:
    var bg := ColorRect.new()
    bg.color = Color("0b1220")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var margin := MarginContainer.new()
    add_child(margin)
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
        margin.add_theme_constant_override(side, 22)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 10)
    margin.add_child(root)
    var title := Label.new()
    title.text = "ChromaCue Accessibility Reaction Trainer"
    title.add_theme_font_size_override("font_size", 26)
    root.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "Shape + color cues, adjustable window and contrast. Press Space, Enter, any key, or click when the cue appears."
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    subtitle.add_theme_color_override("font_color", Color("a9bdd5"))
    root.add_child(subtitle)
    var settings := HBoxContainer.new()
    settings.add_theme_constant_override("separation", 14)
    root.add_child(settings)
    settings.add_child(_form_label("Palette"))
    _palette_option = OptionButton.new()
    for name in TrainerCore.PALETTES:
        _palette_option.add_item(name)
    _palette_option.item_selected.connect(_on_palette_changed)
    settings.add_child(_palette_option)
    settings.add_child(_form_label("Cue window"))
    _window_slider = HSlider.new()
    _window_slider.min_value = 1200
    _window_slider.max_value = 5000
    _window_slider.step = 100
    _window_slider.value = 2200
    _window_slider.custom_minimum_size = Vector2(150, 0)
    _window_slider.value_changed.connect(_on_window_changed)
    settings.add_child(_window_slider)
    _window_value = _form_label("2200 ms")
    settings.add_child(_window_value)
    settings.add_child(_form_label("Trials"))
    _trials_spin = SpinBox.new()
    _trials_spin.min_value = 5
    _trials_spin.max_value = 30
    _trials_spin.value = 12
    settings.add_child(_trials_spin)
    _audio_check = CheckBox.new()
    _audio_check.text = "Audio cue"
    _audio_check.button_pressed = true
    settings.add_child(_audio_check)
    _large_check = CheckBox.new()
    _large_check.text = "Large cue"
    settings.add_child(_large_check)
    _canvas = CueCanvas.new()
    _canvas.custom_minimum_size = Vector2(640, 260)
    _canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(_canvas)
    _status_label = Label.new()
    _status_label.add_theme_font_size_override("font_size", 22)
    _status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(_status_label)
    _progress_label = Label.new()
    _progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _progress_label.add_theme_color_override("font_color", Color("9fd7e8"))
    root.add_child(_progress_label)
    _summary_label = Label.new()
    _summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _summary_label.add_theme_color_override("font_color", Color("f8fafc"))
    root.add_child(_summary_label)
    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 10)
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    root.add_child(buttons)
    _start_button = Button.new()
    _start_button.text = "Start session"
    _start_button.custom_minimum_size = Vector2(180, 48)
    _start_button.pressed.connect(_on_start_pressed)
    buttons.add_child(_start_button)
    _copy_button = Button.new()
    _copy_button.text = "Copy summary"
    _copy_button.custom_minimum_size = Vector2(160, 48)
    _copy_button.disabled = true
    _copy_button.pressed.connect(_on_copy_pressed)
    buttons.add_child(_copy_button)

func _form_label(text: String) -> Label:
    var label := Label.new()
    label.text = text
    return label

func _palette() -> String:
    return _palette_option.get_item_text(_palette_option.selected) if _palette_option.selected >= 0 else "Midnight High Contrast"

func _on_palette_changed(index: int) -> void:
    _canvas.palette_name = _palette_option.get_item_text(index)
    _canvas.queue_redraw()

func _on_window_changed(value: float) -> void:
    _window_value.text = "%d ms" % int(value)

func _set_controls_enabled(enabled: bool) -> void:
    _palette_option.disabled = not enabled
    _window_slider.editable = enabled
    _trials_spin.editable = enabled
    _audio_check.disabled = not enabled
    _large_check.disabled = not enabled
    _start_button.disabled = not enabled
    _start_button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
    if not enabled:
        _start_button.release_focus()

func _set_idle_state() -> void:
    _running = false
    _set_controls_enabled(true)
    _start_button.text = "Start session"
    _summary_label.text = ""
    _copy_button.disabled = true
    _status_label.text = "Ready. Wait for the cue, then press any key or click."
    _progress_label.text = "Session length: %d trials - cue window %d ms" % [int(_trials_spin.value), int(_window_slider.value)]
    _canvas.show_cue = false
    _canvas.waiting = true
    _canvas.cue_progress = 0.0
    _canvas.large_cue = _large_check.button_pressed
    _canvas.queue_redraw()

func _on_start_pressed() -> void:
    _canvas.palette_name = _palette()
    _canvas.large_cue = _large_check.button_pressed
    _core.start_session({"cue_window_ms": int(_window_slider.value), "total_trials": int(_trials_spin.value), "wait_min_ms": 900, "wait_max_ms": 2200, "seed": int(Time.get_unix_time_from_system()) & 0x7fffffff})
    _running = true
    _set_controls_enabled(false)
    _copy_button.disabled = true
    _summary_label.text = ""
    _sync_canvas(false)
    _status_label.text = "Get ready... wait for the cue."
    _update_progress()

func _process(delta: float) -> void:
    if not _running:
        return
    var events: Array[String] = _core.tick(delta * 1000.0)
    _apply_events(events)
    _sync_canvas(false)

func _input(event: InputEvent) -> void:
    if not _running:
        return
    var accepted := false
    if event is InputEventKey and event.pressed and not event.echo:
        accepted = true
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        accepted = true
    elif event is InputEventScreenTouch and event.pressed:
        accepted = true
    if accepted:
        var events: Array[String] = _core.respond()
        _apply_events(events)
        _sync_canvas(true)
        get_viewport().set_input_as_handled()

func _apply_events(events: Array[String]) -> void:
    var finished := false
    for ev in events:
        match ev:
            "cue_on":
                _play_beep()
                _status_label.text = "Cue! Press any key or click now."
            "hit":
                _canvas.flash("hit")
                _status_label.text = "Hit in %d ms - score %d" % [_core.last_reaction_ms, _core.score]
            "miss":
                _canvas.flash("miss")
                _status_label.text = "Too slow - the cue window ended."
            "false_start":
                _canvas.flash("false_start")
                _status_label.text = "Too soon - wait for the cue. Score %d" % _core.score
            "finished":
                finished = true
    if finished:
        _finish_session()
        return
    _update_progress()

func _sync_canvas(force_redraw: bool) -> void:
    _canvas.palette_name = _palette()
    _canvas.show_cue = _core.phase == TrainerCore.Phase.CUE
    _canvas.waiting = _core.phase == TrainerCore.Phase.WAITING
    _canvas.cue_progress = _core.cue_elapsed_ms / float(_core.cue_window_ms) if _core.cue_window_ms > 0 else 0.0
    _canvas.cue_shape = TrainerCore.SHAPES[_core.trial_index % TrainerCore.SHAPES.size()]
    _canvas.large_cue = _large_check.button_pressed
    if force_redraw or _canvas.show_cue or _canvas.waiting:
        _canvas.queue_redraw()

func _update_progress() -> void:
    var shown_trial := mini(_core.trial_index + 1, _core.total_trials)
    if _core.phase == TrainerCore.Phase.FINISHED:
        shown_trial = _core.total_trials
    _progress_label.text = "Trial %d of %d  |  Score %d  |  Hits %d  |  Misses %d  |  False starts %d" % [shown_trial, _core.total_trials, _core.score, _core.hits, _core.misses, _core.false_starts]

func _finish_session() -> void:
    _running = false
    _canvas.show_cue = false
    _canvas.queue_redraw()
    _set_controls_enabled(true)
    _start_button.text = "Run again"
    _copy_button.disabled = false
    var s: Dictionary = _core.summary()
    _status_label.text = "Session complete"
    _summary_label.text = _core.format_summary()
    _progress_label.text = "Trials finished: %d" % int(s["trials"])
    var history := ScoreHistory.load_history()
    history = ScoreHistory.append_entry(history, s)
    if ScoreHistory.save_history(history):
        _summary_label.text += "\nBest local score: %d across %d saved session(s)." % [ScoreHistory.best_score(history), history.size()]
    else:
        _summary_label.text += "\nCould not write local history (read-only storage)."

func _on_copy_pressed() -> void:
    var text := "ChromaCue - " + _core.format_summary()
    DisplayServer.clipboard_set(text)
    _copy_button.text = "Copied!"
    _status_label.text = "Summary copied to clipboard."

func _build_beep() -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = 22050
    var data := PackedByteArray()
    for i in range(2205):
        var sample := int(sin(TAU * 660.0 * float(i) / 22050.0) * 6500.0)
        data.append(sample & 0xFF)
        data.append((sample >> 8) & 0xFF)
    wav.data = data
    return wav

func _play_beep() -> void:
    if _audio_check.button_pressed and _audio_player.stream != null:
        _audio_player.play()
