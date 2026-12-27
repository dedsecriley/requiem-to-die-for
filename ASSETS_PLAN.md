# ASSETS_PLAN.md — Requiem to Die For (Nano Banana 3 Visual Asset Manifest)

## Proposed Art Direction (Confirm or Adjust Before Phase 2)
Because your prompt left the art direction placeholders open, below is a cohesive art direction tailored to **Requiem to Die For** (*1976 Puerto Solís*):
- **Style:** Painterly 1970s cinematic gouache & film-poster illustration (inspired by grounded narrative indie art — crisp silhouettes, subtle warm brush texture, realistic human proportions, zero anime exaggeration).
- **Perspective / Camera:** Front-3/4 bust framing for dialogue portraits; cinematic widescreen 16:9 for key art backgrounds; flat orthographic front-view for in-world 1976 signage & HUD icons.
- **Color Palette:** Sun-faded cream `#EFE6D5`, warm terracotta `#C85A32`, coastal ocean teal `#1F6E8C`, deep navy `#1C2B3A`, golden-hour amber `#E09F3E`, muted olive `#4F5D46`.
- **Lighting & Mood:** Warm tropical golden-hour key light with soft teal coastal rim bounce, grounded film-grain warmth, respectful and humane tone.

---

## Codebase Audit Findings
- **Active UI Controller:** `scripts/ui/hud_controller.gd` (Main Menu, Content Warning, Subtitle Bar, Objective Tracker, Ambient Speech Toast, Interaction Prompt, Mission Complete). Currently uses plain untextured Godot `PanelContainer` / `Label` nodes — ready to wire `TextureRect` dialogue portraits, Main Menu backdrop, and HUD icons.
- **Active 3D World Scene:** `scripts/missions/mission_01_world.gd` (Coastal Terminal, Wilhelm's House, Therapist Clinic, Neighborhood Market, Café, Warsaw Motor Works, Scenic Viewpoint). Currently uses a plain `Label3D` for the Warsaw Motor Works sign and untextured desk/shop fronts — ready to wire high-detail 1976 signage & framed photo textures onto 3D quads.
- **Canonical Constraints Enforced:** Wilhelm is a handsome, athletic, charismatic 25-year-old Asian American veteran (medium wheatish complexion, neat black hair, dark expressive eyes, defined jawline, faded navy 1970s cotton pullover hoodie, occasional thin wire-frame glasses; zero alcohol, cigarettes, or modern post-1976 items).

---

## Master Visual Asset Manifest (17 Assets)

### Phase 2 — Style Anchor (1 Asset)
| Status | Asset ID & Name | Exact Target File Path | Type | Dimensions / Aspect | Transparent BG? | Detailed Visual Prompt Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `[ ]` | `portrait_wilhelm` — Wilhelm (Protagonist) | `assets/ui/portraits/char_wilhelm.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic gouache portrait bust (front-3/4 view) of Wilhelm, a handsome, athletic 25-year-old Asian American Vietnam veteran in 1976. Medium wheatish complexion, neat short-to-medium black hair, dark expressive observant eyes, defined jawline, calm courteous faint smile. Wearing a faded navy 1970s cotton pullover hoodie and thin vintage wire-frame glasses. Warm golden-hour coastal key light with subtle teal rim light. Clean isolated bust silhouette on a transparent background, no frame or text. |

---

### Phase 3 — Batch 1: Core Cast Portraits (4 Assets)
| Status | Asset ID & Name | Exact Target File Path | Type | Dimensions / Aspect | Transparent BG? | Detailed Visual Prompt Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `[ ]` | `portrait_mateo` — Mateo Navarro | `assets/ui/portraits/char_mateo.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic bust portrait (front-3/4 view) of Mateo Navarro, a 26-year-old sun-tanned coastal mechanic with wavy dark brown 1970s side-parted hair, warm brown eyes, easy confident grin, wearing an open-collar short-sleeve chambray work shirt over a white ribbed undershirt. Warm golden-hour light, subtle teal rim light, clean isolated silhouette on transparent background. |
| `[ ]` | `portrait_elena` — Dr. Elena Ruiz | `assets/ui/portraits/char_elena.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic bust portrait (front-3/4 view) of Dr. Elena Ruiz, a poised 44-year-old clinical psychologist with olive complexion, shoulder-length dark hair with subtle silver streaks pinned back, warm perceptive dark eyes, gentle empathetic expression, wearing a tailored 1976 cream blouse, earth-tone cardigan, and vintage reading glasses. Soft afternoon window light, isolated on transparent background. |
| `[ ]` | `portrait_hector` — Héctor Silva (Taxi Driver) | `assets/ui/portraits/char_taxi_driver.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic bust portrait (front-3/4 view) of Héctor Silva, a friendly 55-year-old Puerto Solís cab driver with weathered tanned skin, salt-and-pepper hair under a vintage driving cap, warm welcoming smile, wearing a cream 1970s guayabera shirt. Warm tropical sunlight, isolated on transparent background. |
| `[ ]` | `portrait_rosa` — Doña Rosa (Market Shopkeeper) | `assets/ui/portraits/char_shopkeeper_market.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic bust portrait (front-3/4 view) of Doña Rosa, an energetic warm-hearted 60-year-old neighborhood produce vendor with graying dark hair in a bun, joyful eyes, wearing a terracotta coastal blouse and market apron. Warm golden sunlight, isolated on transparent background. |

---

### Phase 3 — Batch 2: Supporting Portraits & Key Art (4 Assets)
| Status | Asset ID & Name | Exact Target File Path | Type | Dimensions / Aspect | Transparent BG? | Detailed Visual Prompt Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `[ ]` | `portrait_tomas` — Tomás (Café Owner) | `assets/ui/portraits/char_shopkeeper_cafe.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly 1970s cinematic bust portrait (front-3/4 view) of Tomás, a friendly 40-year-old corner café proprietor with neat dark hair, mustache, warm hospitable expression, wearing a crisp off-white short-sleeve shirt and dark brown café apron. Warm coastal light, isolated on transparent background. |
| `[ ]` | `portrait_memory` — Fictional Memory Figure | `assets/ui/portraits/char_memory_01.png` | `sprite` | 512×512 (1:1) | **Yes** | Painterly atmospheric silhouette bust portrait of a solemn, softly blurred fictional 1970s soldier in muted olive-drab rain-dampened field fatigues, cool slate-blue monsoon mist and soft rim lighting, respectful non-graphic tone, isolated on transparent background. |
| `[ ]` | `bg_main_menu` — Main Menu Key Art | `assets/ui/backgrounds/bg_main_menu.png` | `background` | 1920×1080 (16:9) | **No** | Full-bleed painterly 1970s cinematic widescreen key art of 1976 Puerto Solís at golden hour: pastel stucco coastal houses, swaying palm trees, turquoise bay with distant freighters, a classic blue-and-cream 1974 boxy sedan parked at a cliffside stone overlook, warm amber sunset sky and soft film grain. No text or UI elements. |
| `[ ]` | `prop_childhood_photo` — Framed Desk Photo | `assets/textures/signage/childhood_photo_1976.png` | `prop` | 512×512 (1:1) | **No** | Warm vintage 1960s Kodak color photograph in a thin wooden frame showing two teenage boys (an athletic Asian American boy and a tanned coastal friend) smiling beside an old bicycle on a sunny tropical beach road, slight period film fade and warm sunlight. |

---

### Phase 3 — Batch 3: In-World 1976 Signage & Print Props (4 Assets)
| Status | Asset ID & Name | Exact Target File Path | Type | Dimensions / Aspect | Transparent BG? | Detailed Visual Prompt Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `[ ]` | `sign_warsaw_motor_works` — Garage Signboard | `assets/textures/signage/sign_warsaw_motor_works.png` | `prop` | 1024×256 (4:1) | **No** | Flat front-view weathered 1950s–1970s hand-painted wooden & rusted tin coastal garage signboard reading "WARSAW MOTOR WORKS — REPAIRS & HAULING" in vintage cream serif lettering on sun-faded teal-navy wood with salt-air peeling paint. |
| `[ ]` | `sign_market_rosa` — Doña Rosa's Market Sign | `assets/textures/signage/sign_market_rosa.png` | `prop` | 1024×256 (4:1) | **No** | Flat front-view hand-painted 1976 Caribbean coastal market wooden sign reading "MERCADO DOÑA ROSA — MANGOS & FRUTAS" in warm terracotta and cream vintage lettering with small painted mango and lime motifs on sun-weathered ochre wood. |
| `[ ]` | `sign_cafe_tomas` — Corner Café Menu Board | `assets/textures/signage/sign_cafe_tomas.png` | `prop` | 512×512 (1:1) | **No** | Flat front-view 1976 coastal café wooden menu board reading "CAFÉ TOMÁS — AGUA FRESCA • TÉ DE JAMAICA • CAFÉ" in neat vintage chalk/painted lettering on dark slate-green wood with warm weathered frame. |
| `[ ]` | `prop_newspaper_1976` — Puerto Solís Broadsheet | `assets/textures/signage/newspaper_puerto_solis_1976.png` | `prop` | 512×512 (1:1) | **No** | Flat top-down vintage 1976 printed broadsheet newspaper front page on aged newsprint reading "EL SOL DE PUERTO SOLÍS — SPRING 1976" with classic black-and-white harbor photograph and multi-column newspaper layout. |

---

### Phase 3 — Batch 4: HUD & Gameplay UI Icons (4 Assets)
| Status | Asset ID & Name | Exact Target File Path | Type | Dimensions / Aspect | Transparent BG? | Detailed Visual Prompt Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `[ ]` | `icon_interact` — Interact / Talk Icon | `assets/ui/icons/icon_interact.png` | `ui` | 256×256 (1:1) | **Yes** | Crisp painterly 1970s brass-and-cream UI icon of a subtle speech bubble with an open palm gesture, warm amber `#E09F3E` and deep navy `#1C2B3A` outline, centered, clean silhouette on transparent background. |
| `[ ]` | `icon_vehicle` — 1974 Classic Sedan Icon | `assets/ui/icons/icon_vehicle.png` | `ui` | 256×256 (1:1) | **Yes** | Crisp painterly 1970s UI icon of a boxy classic 1974 coastal sedan car profile in coastal teal `#1F6E8C` and cream `#EFE6D5` with dark navy outline, centered on transparent background. |
| `[ ]` | `icon_radio` — 1976 AM Radio Icon | `assets/ui/icons/icon_radio.png` | `ui` | 256×256 (1:1) | **Yes** | Crisp painterly 1970s UI icon of a vintage wooden-and-chrome AM/FM transistor radio with telescoping antenna and warm amber dial glow, centered on transparent background. |
| `[ ]` | `icon_wrench` — Workshop Repair Icon | `assets/ui/icons/icon_wrench.png` | `ui` | 256×256 (1:1) | **Yes** | Crisp painterly 1970s UI icon of a classic steel mechanic's wrench crossed with an alternator belt/gear in warm terracotta `#C85A32` and weathered steel, centered on transparent background. |
