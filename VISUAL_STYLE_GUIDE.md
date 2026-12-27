# VISUAL_STYLE_GUIDE.md — Requiem to Die For (1976 Puerto Solís)

## 1. Root-Cause Visual Audit (Pre-Reconstruction)
The following defects in v0.5 were identified during live gameplay QA and are being corrected at their root:
1. **Characters**: 4-view image projection onto a single naked MakeHuman mesh produced painted-on hair/clothing, blurry facial UV seams, uniform plastic roughness (`0.65`), and missing 3D eye/hair/garment silhouette depth.
2. **Locomotion & Facing Axis**: MakeHuman meshes exported facing `+Z` in Godot while `player_controller.gd` rotated `-Z` toward movement, causing 180° inverted facing; animation state machine lacked velocity-synced playback, jump/fall/land states, backward/strafe animations, and seat alignment anchors.
3. **Architecture & Props**: Buildings in `mission_01_world.gd` used primitive `BoxMesh` volumes rather than detailed, multi-material 1976 coastal Spanish-colonial/mid-century architectural modules with pitched tile roofs, recessed windows, shutters, and awnings.
4. **Vehicles**: `mateo_sedan_1974.glb` used boxy un-contoured primitives lacking flared wheel arches, chrome-slat grilles, recessed window glass, and detailed multi-material trim.

---

## 2. Unified Production Standard
- **Art Direction**: Grounded, sun-drenched **1976 Caribbean-Pacific coastal realism** (warm Kodachrome 64 film palette — terracotta roofs `#B55D3A`, sun-bleached plaster `#E6D9C3`, coastal turquoise `#1F6E7A`, aged timber `#5E432C`, deep slate `#1E242B`).
- **World Scale**: Strict `1.0 Godot unit = 1.0 meter`. Wilhelm height: `1.78 m`; doorway height: `2.25 m`; sedan length: `4.55 m`; sidewalk curb: `0.16 m`.
- **Coordinate Convention**: Every 3D character and vehicle exports facing **`-Z` in Godot (`+Y` in Blender)**, `+Y` up, feet resting cleanly at `Y = 0.0`.
- **PBR Material Standards**:
  - **Human Skin**: Warm anatomical tone with subtle subsurface scattering (`subsurface=0.14`), micro-roughness `0.44–0.54`, zero plastic specular sheen.
  - **Eyes**: Dedicated spherical glossy eyeballs (`roughness=0.04`) with crisp iris/pupil contrast.
  - **Hair**: Separate 3D volumetric sculpted hair meshes with anisotropic strand roughness (`0.38`).
  - **Clothing**: Real solidified 3D garment meshes (`hoodie`, `sweatpants`, `shirts`, `jeans`, `aprons`, `sneakers/boots`) with fabric-appropriate roughness (`0.82–0.90` cotton/linen, `0.48` leather, `0.78` sneaker rubber).
  - **Architecture**: Multi-material `.glb` modules combining stucco walls (`roughness=0.88`), weathered terracotta barrel tiles (`0.72`), varnished wood (`0.42`), tinted glass (`0.08`), and galvanized/wrought iron (`metallic=0.82`).
- **Lighting & Color Grading**: ACES Filmic tonemapping, balanced exposure (`1.0`), soft directional sunlight with contact shadows, warm interior practical lights (`2700K–3200K`), subtle coastal atmospheric depth — zero excessive bloom, zero crushed blacks.
- **Dual Renderer Profiles**: High-quality **Vulkan Forward+** (native desktop) and **GL Compatibility** (WebGL2 browser), using standard PBR materials compatible with both.
