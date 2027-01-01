# PERFORMANCE_BUDGET.md — Requiem to Die For

## Whole-game target
- Render cap: 30 FPS (33.33 ms target per frame), enforced by application settings and AccessibilityManager. A cap is not a guaranteed minimum.
- Physics: 60 Hz with interpolation; source animation sampling remains unchanged.
- Default 3D render scale: 0.85 on a new settings profile; existing user preference preserved.
- Default MSAA disabled, opening Medium preset default; Low and High available for the opening.
- Maintain existing draw call, fidelity, memory and safe audio budgets; never reduce important cinematic assets without profile evidence.
- Headless benchmark is CPU-side only. Real GPU validation remains required.

See [opening profile](docs/opening/Performance_Report.md) for measured baseline/branch timings, limitations and reproducible commands. Existing hardware-dependent targets need real rendered validation.

| Metric | Target | Hard ceiling / notes |
|---|---:|---|
| Active draw calls | ≤450 | 800 |
| Hero character triangles | 8k–25k | 40k |
| Vehicle triangles | 8k–20k | 35k |
| Active scene triangles | ≤450k | 900k |
| Texture memory | ≤512 MB | 1 GB |
| Audio peak level | ≤-1.5 dBFS | -1.0 dBFS |
