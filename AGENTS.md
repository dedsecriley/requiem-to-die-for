# AGENTS.md — Requiem to Die For Autonomous Game Studio Rules

## Studio Identity & Mandate
This repository contains **Requiem to Die For**, an original, cinematic third-person open-world narrative game built in **Godot 4.x**, set in **1976 Puerto Solís**.

All contributors and autonomous agents working in this repository MUST follow these permanent rules:

## 1. Canonical Protagonist Constraints (Non-Negotiable)
- **Wilhelm** is a handsome, athletic, charismatic Asian American Vietnam War veteran returning to his adopted hometown of Puerto Solís in 1976.
- **Physical identity**: Medium wheatish complexion, black hair, dark expressive eyes, defined facial structure, lean muscular physique. One consistent 3D character identity and voice across every scene.
- **Wardrobe**: Period-appropriate 1970s hoodies, sweatpants, athletic shorts, sweatshirts, and casual athletic clothing. Occasionally wears period-accurate glasses.
- **Lifestyle & Dialogue Rules**:
  - Wilhelm **NEVER** drinks alcohol, smokes, consumes recreational drugs or stimulants.
  - Wilhelm **NEVER** swears, uses profanity, or uses abusive language toward anyone.
  - He is disciplined, courteous, intelligent, observant, subtly humorous, and emotionally complex.
- **Trauma & Therapy**:
  - Wartime trauma is represented through sensitive fictional memories, never by reenacting real historical violent incidents.
  - Therapy scenes with Dr. Elena Ruiz use historically appropriate 1976 clinical language (e.g., "combat fatigue", "war neurosis", "post-combat stress" — noting PTSD as a formal DSM-III term was introduced in 1980).
  - Never transform psychological distress into a mandatory combat encounter.

## 2. Historical Accuracy (1976 Puerto Solís)
- Maintain strict 1976 period accuracy across clothing, hairstyles, vehicles, architecture, furniture, rotary telephones, transistor/AM-FM radios, printed newspapers, street signs, police uniforms, technology, music, and dialogue.
- No modern smartphones, flat-screen TVs, modern slang, or post-1976 vehicles/technology.

## 3. Mission Structure & Gameplay Rules
- Every major story mission follows: **Cinematic Prologue** → **Interactive Gameplay** → **Cinematic Epilogue**.
- All major story conversations occur in Prologues or Epilogues; interactive gameplay stays uninterrupted by mandatory dialogue walls.
- **Combat Authorization Rule**: NPCs cannot initiate an offensive combat encounter against Wilhelm before player authorization. Mission 01 has **zero compulsory combat**.
- All cinematics must run in-engine using real 3D environments and characters, and must support **skipping**, **subtitles**, **replay**, and **exact mission state restoration**.

## 4. Asset Provenance & Honesty
- Acquisition priority: (1) existing compatible project assets, (2) properly licensed public libraries (CC0/CC-BY/MIT), (3) Blender Python procedural generation, (4) authorized local AI tools, (5) clearly labeled temporary substitutes.
- Every asset in `assets/` MUST be logged in `ASSET_REGISTRY.json` with license terms in `LICENSES.md`.
- Never use extracted proprietary game assets, clone real actors' voices without authorization, or fabricate test results, screenshots, or voice generation.

## 5. Mandatory Workflow
For every feature: inspect → define acceptance criteria → acquire/generate assets → integrate → run automated tests → launch & inspect → validate cinematics/animations → fix regressions → record performance → update `PROGRESS.md` → commit a playable Git checkpoint.

## 6. Character reviews
For Requiem character creation or refinement, use .agents/skills/character-generator/SKILL.md. Read and append its references/feedback.md so each review carries forward. Obtain approval of the proposed concept before changing the 3D character.
