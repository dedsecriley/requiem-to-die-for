# CINEMATIC_DIRECTION.md — Requiem to Die For

## Visual Grammar & Camera Language
*Requiem to Die For*'s cinematics emulate restrained 1970s cinema—deliberate framing, natural handheld micro-sway (disabled under Reduced Motion), motivated lighting, and unhurried dialogue rhythm.

### Standard Shot Types (Supported by `CinematicDirector`)
- `establishing`: Wide 28–35 mm framing establishing Puerto Solís geography, architecture, and time of day.
- `medium`: 50 mm waist-up framing for physical blocking, arrivals, and two-shots.
- `closeup`: 75–85 mm intimate framing for emotional beats, subtle eye movement, and quiet reactions.
- `ots` (Over-the-Shoulder): 50–65 mm conversational framing keeping spatial continuity (180-degree rule).
- `tracking`: Smooth dolly/rail movement following Wilhelm walking, carrying luggage, or driving.
- `reaction`: Dedicated silent beat cutting to a listener's facial expression during pauses.

## Pacing, Sound & Music Rules
- **Dialogue First**: Let silence breathe. Use `pause_after` (0.3s–1.8s) on emotional lines instead of wall-to-wall chatter.
- **Restrained Score**: Acoustic guitar, soft piano, subtle strings, and atmospheric pads. During intense therapy or reunion dialogue, duck or drop music to room tone and coastal breeze.
- **Nightmare Sensitivity**: Never use harsh strobing flashes or ear-piercing audio spikes. Tie visual fog/vignette/camera sway to `AccessibilityManager.nightmare_intensity` and audio peaks to `AccessibilityManager.sudden_noise_intensity`.

## Data-Driven Authoring Contract
All cutscenes are stored as JSON/Resource timelines under `data/cinematics/` and executed in actual 3D game scenes by `CinematicDirector`:
- Every beat specifies: `id`, `duration`, `camera` (`type`, `position`, `look_at`, `fov`, `ease`), `actors` (transform/animation/expression/gesture), `dialogue_id`, `lighting_preset`, `music_cue`, `ambience_cue`, and `events`.
- **Skip & Restore**: Pressing/holding Skip immediately jumps to the sequence's `end_state` snapshot (actor transforms, mission flags, lighting, audio, camera handoff) so gameplay resumes with zero broken state.
