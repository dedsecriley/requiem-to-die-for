---
name: character-generator
description: Create or refine Requiem to Die For characters one at a time, from original cast references through local Stable Diffusion concepts, explicit visual approval, Blender anatomy and clothing, Bloodshot motion checks, and Godot review. Use for likeness corrections, rigging, wardrobe, and recording recurring character feedback.
---

# Character generator

Read [feedback](references/feedback.md) before each pass. Find the latest entry for the requested character and apply the common checks below. Record new feedback before switching tasks. Prefer the user's latest direction when it changes an older decision.

## Concept and approval

1. Resolve the role and dialogue ID against the game data and the sibling Game Studio project under ../../game-studio/projects/requiem/review relative to the game root. Check CAST.md, original art/turnarounds, both character GLB directories and prior reviews. Do not infer identity from a shared donor. Respect the game bible and 1976 setting.
2. Compare the original face, silhouette and clothes with the last attempt. Identify visible differences and choose corrections before generating. Use [local SDXL](references/sdxl.md) for a portrait and a head-to-boots view, preserving the original identity. Inspect eyes, hairline, shoulders, collar, waist, hands and both shoes. Reject drifting identities, deformed anatomy and cropped feet. Save the selected images and generation settings under a new revision.
3. Show the user the concept, describe any compromises and ask for approval of that exact revision. Record partial approvals separately. A request for refinements keeps the changed design pending. Wait for explicit acceptance before building or altering the 3D character. Never count an automated check as approval. Resume from the last approved revision if the user has already accepted it.
4. Append dated decisions, file locations, remaining issues and the next step to the feedback log. Preserve older entries. Keep character-specific details separate from reusable checks. Promote repeated cross-character problems into this skill with a concrete inspection or test.

## After concept approval

- Establish individual head proportions from frontal and profile landmarks. Compare skull, temples, eye depth and spacing, nose, jaw, lips and ears against the approved face and nearby cast. Reuse compatible rig conventions without inheriting another character's likeness. Check the untextured sculpt as well as the textured head.
- Inspect the entire figure from front, profile, back and three-quarter views. Check rib cage, pelvis, shoulder slope, upper arm and forearm lengths, elbow axis, wrist taper, knuckle arcs, hip sockets, knees, ankles, soles and weight distribution. Load a human anatomy rigging skill if available. The installed SVG anatomy skill provides visual inspection ideas only.
- Fit lids to eyeballs, align gaze at a shared target, check tear line, highlights, iris exposure, blink closure, eye tracking, brow motion and closed lips. Inspect speech, smile and silence. Groom from scalp roots in layers with varying density, length, direction and taper. Test the part, hairline and nape against light and dark backgrounds during turns.
- Build a continuous dressed silhouette from collar to soles. Fit collar stand and folded points into the neckline and placket. Check sleeve attachment, armholes, seams, pockets, button tension, tuck, trouser rise, crotch, seat, knees, hems and boot contact. Check cloth against the animated body in neutral, reaching, sitting and walking poses. Inspect penetrations and gaps across the whole bake.
- Test clavicle motion, elbow flexion, forearm twist, finger curls and thumb opposition. For held objects inspect support from below, fingertip contact and release. Use recorded game dialogue and lip cues. Review close-ups and the gameplay camera in motion.
- Source phase7b/env.sh in the Game Studio checkout. Inspect the character's sampling script and run its own Blender verification and Bloodshot playback check. Report proxy bone count and coverage separately from visual inspection. Validate the actual full rig in Godot before claiming integration. Record evidence, limitations and provenance under the project's normal workflow.
