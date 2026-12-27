# PERFORMANCE_BUDGET.md — Requiem to Die For

## Target Hardware & Runtime Budgets (1080p, Desktop Mid-Range GPU)
| Metric | Target | Hard Ceiling | Notes |
| :--- | :--- | :--- | :--- |
| Frame Rate | 60 FPS | >= 30 FPS min | Smooth coastal driving & cinematics |
| Frame Time | <= 16.6 ms | <= 33.3 ms | Measured via Godot `Performance` monitor |
| Active Draw Calls | <= 450 | <= 800 | Modular instancing & LODs |
| Triangle Budget (Hero Character) | 8k–25k tris | 40k tris | LOD0 close-up, LOD1/LOD2 distance |
| Triangle Budget (Vehicle) | 8k–20k tris | 35k tris | Classic 1970s sedan |
| Active Scene Triangles | <= 450k | <= 900k | Frustum culling + LODs |
| Texture Memory | <= 512 MB | <= 1.0 GB | 1K–2K PBR maps |
| Audio Peak Level | <= -1.5 dBFS | <= -1.0 dBFS | Hard limiter for accessibility |

## Recorded Measurements
*(Measurements will be recorded honestly after running the live Godot build. Never fabricate metrics.)*

| Milestone | Date | Scene | Avg FPS | Frame Time (ms) | Draw Calls | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Baseline | Pending | — | — | — | — | Pending Godot build run |
