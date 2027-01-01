# Performance report — opening

## Target and methodology

The user requested a whole-game 30 FPS target (33.33 ms frame budget). Set `application/run/max_fps=30` and enforce it in AccessibilityManager even for legacy saved cap settings. Keep 60 Hz physics/interpolation so vehicle handling and movement are unaffected by the presentation cap. Default 3D resolution scale is 0.85 on fresh settings (existing user scale retained), MSAA is disabled by default, the opening defaults to its medium preset (two shadow splits, no volumetric fog, reduced particle count), and the 3D memory set is hidden/disabled while the title is waiting. UI uses native canvas resolution. The current-main adaptation also lowers its 4096 directional shadow atlas to 2048 and soft filter to 2; that variant was not live-run.

Both runs used Godot 4.8. stable on the same execution host and disposable save profiles. 120 real wall-clock samples per route after 30 warm-up frames; no --fixed-fps in profiling. Same profiling script for baseline and branch. 1% low is inverse mean of the 2 longest sampled frame intervals (ceil 1% of 120); p95 is sorted 95th percentile. Load time includes scene change/initial ready, not threaded warm-up. Direct nightmare start is used for the fair comparison; the actual gate warms a subset of resources on worker threads. Godot's main-thread procedural scene assembly/import finalization can still stall. Metrics are not GPU benchmarks; no graphics device available, so draw counts are 0 and not evidence of optimization. The virtual display failed to start in this environment. Headless results depend on scheduler/load; do not compare average capped FPS as a speedup.

| Route | Baseline FPS | Opening FPS | Baseline p95 ms | Opening p95 ms | Baseline 1% low | Opening 1% low | Opening peak static MiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| menu | 60.06 | 29.93 | 19.56 | 37.86 | 26.71 | 13.47 | 54.1 |
| nightmare | 60.04 | 29.26 | 18.69 | 38.07 | 45.53 | 9.06 | 143.0 |
| nightmare_active | 59.99 | 30.03 | 18.32 | 37.31 | 47.09 | 16.64 | 143.4 |
| nightmare_title | 60.00 | 30.01 | 18.91 | 34.89 | 46.80 | 24.57 | 144.6 |
| campaign | 60.00 | 30.00 | 19.05 | 52.83 | 49.77 | 15.41 | 318.5 |
| campaign_walk | 59.93 | 29.99 | 24.98 | 39.97 | 30.87 | 21.24 | 320.0 |
| island | 51.02 | 30.08 | 51.73 | 44.62 | 12.06 | 13.26 | 283.9 |
| legacy | 59.86 | 29.54 | 24.21 | 43.55 | 36.01 | 9.65 | 308.6 |

| Route | Direct scene baseline load (ms) | Opening load (ms) | Opening max frame (ms) |
|---|---:|---:|---:|
| menu | 132 | 140 | 75.45 |
| nightmare | 1249 | 1279 | 161.44 |
| campaign | 3485 | 1836 | 67.30 |
| island | 1897 | 1704 | 87.69 |
| legacy | 1221 | 1007 | 126.64 |

## Interpretation

The 30 FPS cap is functional in all sampled scenes, but the measurements do **not** establish locked 30 FPS presentation/1% lows: scheduling spikes exceeded budget, including on the active island and legacy route. A cap is not a minimum. The tighter budget and lower default GPU workload are engineering changes, not proof of real-device GPU improvements. Title world pause is verified by node state tests, not measured rendered GPU cost. The baseline and branch differ in cap; game speed remains tied to delta/physics clock. The run uses the recovered checkpoint, and is not a runtime profile of the later GitHub main.

## On-device acceptance target for Antigravity
- On a representative Windows GPU at 1280×720 then 1920×1080, run real-time launch, nightmare, title idle, airport walking and driving, town and island traversal. Use the script below for timings without fixed FPS; repeat 3 times, discard shader-cold and warm passes separately, measure GPU frame time using Godot profiler / operating-system frame capture.
- Test low/medium/high nightmare quality and 0.70/0.85/1.0 3D render scales; retain 60 Hz physics. Target 30 FPS, p95 near 33.33 ms and 1% lows as close to 30 as hardware allows. If p95 exceeds 33.33 ms, profile actual GPU/physics/scene streaming first before further quality reductions. Review disabled MSAA/aliasing, shadows, waveform transitions, and real audio.
- Verify first cold launch, slow disk, explicit skip, controller focus and post-title scene activation visually; no screenshots claimed from the headless host.

```bash
godot --path . --script tools/profile_opening.gd
godot --headless --path . --script tools/profile_opening.gd
```
