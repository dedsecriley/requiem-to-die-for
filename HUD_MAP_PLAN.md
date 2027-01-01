# HUD and atlas integration

## Scope and decisions
The supplied Isla Libre prototypes are a separate schematic island project with fictional/placeholder Puerto Rico data and a 0.25 world scale. The shipped Requiem world is a fictional 1976 town in a one-unit-per-game-metre X/Z grid, with authored buildings, doorway routing and actual chapter stages. Do not replace the main scene, terrain, player, world scale, or mission navigation. Adapt the supplied visual palette and icon/POI concepts using original runtime-drawn markers; do not ship the mismatched atlas/terrain or assets without clear provenance.

## First playable milestone
- Preserve live north-up minimap, mission arrow, doorway navigation, parking marker, and cinematic suppression.
- Expanded map: zoom, pan, reset/recenter, region selection, filter by POI kind, labelled marker shapes and selectable POIs.
- Build an ordered optional route of up to five destinations, separate from the gold mission objective. Use the existing obstacle-aware solver; show distance and flag missing paths. No teleportation or fabricated road directions.
- Show discovered/undiscovered POIs based on proximity and persistent campaign flags; initially leave the town map visible as a paper atlas.
- Provide actual health/stamina values, time/weather, nearby place, and existing vehicle information. Journal is the existing provisions/inventory interface.
- While the map is open, suspend normal world input and physics, restore prior pause/mouse state on close. Support M/Esc/H, wheel zoom, mouse drag, keyboard controls and focusable UI. Preserve subtitle and cinematic states.

## Acceptance
- Map coordinates match live X/Z scene; north is negative Z.
- Map can be opened/closed during normal exploration without changing objectives or moving the character.
- Region/filter change only presentation; route can be added/cleared and does not award or alter mission progression.
- Out-of-view cartography and markers are clipped; player and objective markers remain legible.
- Tests cover projection, filters, route selection, route independence, pause ownership, and cinematic gating. Existing navigation and campaign suites remain green.
- Validate at the 1280x720 logical viewport and resize where available. Report actual tests and any graphics limitations.

## Follow-up
Full geographic GIS, island-scale terrain streaming, road-only routing, true fog tiles, custom arbitrary destinations, route persistence and fast travel require separate world/navigation work. This milestone intentionally avoids placeholder island geography, nonexistent inventory or fast-travel mechanics, and modern diegetic GPS.

## Implemented follow-up — optional Isla Libre survey
- Discover a fictional, 3.072 × 2.048 km terrain envelope (land is smaller than the envelope) with 16 named points, five atlas regions, contour-relief texture, 20 connected road segments and 16 intersections. Terrain is deterministic and streamed in 256 m collision chunks around the player and parked sedan; runtime vegetation uses MultiMesh batches. Roads, physical strips and the map share one graph. The terrain is original fictional topography, not GIS data or a real Costa Rican/Puerto Rican road survey.
- Enter from the opening title with **I** or the Explore Isla Libre button, after Chapter I via the Explore button, or directly using `godot --path . -- --island`. The standard campaign remains the default. Return to the title with the atlas action. The survey uses existing Wilhelm, sedan, camera, health and clock mechanisms without adding new story missions, combat, or canonical map changes.
- Town and survey support right-click map pins, five ordered stops, mode-aware route estimates, togglable tile fog, and separate persistent map notebooks under `user://atlas/`. Map notes are intentionally shared across checkpoints of the same profile; the canonical save state also serializes a snapshot. Town walking uses the original obstacle-aware solver. Island on-foot routing is an explicitly labelled cross-country estimate; driving uses the road graph with off-road access distance shown separately. Vehicle directions never pretend a road exists off the graph.
- Island coach travel requires an already visited transport origin (within 22 m), and a different previously visited transport destination, on foot, outside combat/cinematic/preview. Choose the destination as first map stop. Travel loads terrain, advances the period clock and leaves the vehicle parked. It is a scene transition/teleport abstraction, not a simulated bus ride. The campaign has no fast travel.
- Scope: optional survey prototype, no real GIS, island campaign missions, dense city art, simulated coach passenger service, vehicle LOD pipeline, or saved island player/vehicle positions. Terrain chunk collision and decorative meshes are procedural; trees/rocks are decorative. Sea boundaries recover the actor to a last safe land point, not swimming/boats. Rendering/frame-rate reviews require a graphical Godot installation.
