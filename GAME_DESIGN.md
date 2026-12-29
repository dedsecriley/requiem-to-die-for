# GAME_DESIGN.md — Requiem to Die For

## High Concept
**Requiem to Die For** is a grounded, cinematic third-person open-world story game set in **1976 Puerto Solís**, a sun-drenched tropical coastal town. You play as **Wilhelm**, a disciplined Asian American Vietnam War veteran returning home to rebuild a peaceful life alongside his childhood friend **Mateo Navarro**, founding **Warsaw Motor Works**—a humble transportation and vehicle repair business that slowly pulls them into the complex social and economic currents of Puerto Solís.

## Design Pillars
1. **Directed Storytelling Over Sandbox Noise**: Every mission is structured like a prestige film chapter—**Cinematic Prologue → Uninterrupted Interactive Gameplay → Cinematic Epilogue**.
2. **Believable Human Performances**: Consistent 3D character identities, nuanced facial expressions, natural gestures, restrained acoustic music, and courteous, emotionally layered dialogue.
3. **Tactile 1976 Coastal World**: A compact, handcrafted slice of Puerto Solís where every prop—rotary phones, sun-faded stucco, coastal palms, 1970s sedans, corner cafés—feels lived-in and authentic.
4. **Player Agency & Respect**: No forced combat in peaceful chapters; NPCs never initiate unprovoked offensive combat before player authorization; psychological distress is treated with dignity and accessibility controls.

## Core Gameplay Loop
- **Story Missions**: Triggered naturally in the world or via mission progression. Prologue sets stakes → Gameplay gives uninterrupted control (exploration, companion walking, ambient interactions, driving, investigation, and later-chapter optional/authorized action) → Epilogue resolves character arcs and opens the next chapter.
- **Ambient Exploration**: Walk or drive through Puerto Solís, talk to shopkeepers and neighbors via contextual weighted dialogue, inspect period artifacts, and build familiarity with the community.
- **Warsaw Motor Works Progression (Campaign Arc)**: Across the 16-mission campaign, Wilhelm and Mateo grow their workshop, manage relationships, make ethical decisions, and shape which of the multiple endings unfolds.

## Controls & Camera
- **On Foot**: Third-person `CharacterBody3D` movement (WASD / Left Stick), Sprint (Shift / L3), Interact (E / South Button), Walk Toggle (Alt), Camera Orbit (Mouse / Right Stick) with spring-arm collision avoidance.
- **In Vehicle**: Enter/Exit (E / F), Throttle/Brake (W/S), Steer (A/D), Handbrake (Space), Radio Toggle (R).
- **Cinematics**: Skip Cinematic (Hold Space / Esc), Subtitle Toggle, Pause Menu (Esc).

## Accessibility-First Design
- Full subtitle customization, independent Dialogue / Music / SFX volume sliders.
- **Nightmare Intensity** slider (0%–100%), **Sudden-Noise Intensity** limiter, **Screen Distortion** toggle, **Camera Shake** scale, **Reduced Motion** mode, and upfront **Content Warnings**.
- Zero strobing effects; hard audio peak limiting. Reduced-intensity modes preserve 100% of narrative comprehension and mission progression.

## The War Within — Humanity and Regression
- **Dual Independent Progression**: Tracks `Humanity` (`0–100`) for compassionate civilian actions and `Regression` (`0–100`) for deliberate coercion, aggression, and violence when peaceful alternatives exist.
- **Canonical Exclusions**: Regression is never awarded for trauma, nightmares, psychological distress, legitimate self-defence, authorized wartime gameplay, unavoidable scripted events, or cinematic previews.
- **Grounded Physical Rewards**: Civilian favors yield 1976 physical gifts (wicker fruit baskets, mangoes/guavas/bananas, homemade meals, chilled hibiscus tea/juice, workshop spare parts, complimentary repairs, handwritten letters) stored in a minimal reward ledger and consumed via `HealthSystem.apply_nourishment()` with strict alcohol/coffee/tobacco prohibitions.
- **Combat Conditioning (Non-Stacking)**: Five Regression tiers (`0–19`, `20–39`, `40–59`, `60–79`, `80–100`) scale weapon handling (+0% to +20%), reload speed (+0% to +15%), and permitted abilities strictly from base values without increasing projectile damage or bypassing `GameState.combat_authorized`.
- **Witness-Based NPC Memory & Restrained UI**: NPCs react only to events they directly experienced, witnessed, or heard via explicit rumour scopes. Essential mission NPCs never softlock progression. Feedback uses restrained notifications, an optional `[J]` Journal page, and `F3` developer diagnostics.
