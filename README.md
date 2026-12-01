# ChromaCue Accessible Reaction Trainer

Reaction drills usually depend on fast flashing colors and narrow timing windows, which excludes players with low vision, motor fatigue, or photosensitivity. ChromaCue is a Godot 4 accessibility-first trainer with four high-contrast palettes, distinct cue shapes, adjustable cue windows and trial counts, single-switch or pointer input, optional gentle audio, and saved local score history.

**Stack:** AR/VR - Godot  
**Edition:** Public  
**Maintainer:** Alpha Insiders

## Features
- Four accessible palettes including monochrome and daylight, paired with circle, triangle, square, and diamond cues
- Adjustable 1200-5000 ms cue window, 5-30 trial sessions, large-cue mode, and optional synthesized audio cue
- Any-key, switch, mouse, or touch response with false-start penalty, accuracy over speed scoring, and median and mean reaction stats
- Local best-score history with clipboard summary copy, plus deterministic headless GDScript tests

## Quick start
```bash
Open the project in Godot 4.3 or newer and press F5, or run godot --headless --path . --script tests/test_session.gd to verify scheduling, scoring, normalization, and history logic. Choose a palette, cue window, trial count, and options, press Start session, then press any key or click the moment a shape cue appears.
```

## Project layout
- `CHANGELOG.md`
- `LICENSE`
- `README.md`
- `VERSION`
- `docs/DEVLOG.md`
- `project.godot`
- `scenes/main.tscn`
- `scripts/cue_canvas.gd`
- `scripts/main.gd`
- `scripts/score_history.gd`
- `scripts/trainer_core.gd`
- `tests/test_session.gd`

## Versioning
This repository follows a versioned commit timeline: each commit in the history records a concrete milestone, starting from 0.1.0 up to v1.0.0. See `CHANGELOG.md` for the full release timeline.

## License
MIT © 2026 Alpha Insiders
