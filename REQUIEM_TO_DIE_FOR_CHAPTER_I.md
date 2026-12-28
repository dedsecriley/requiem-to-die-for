# REQUIEM TO DIE FOR
## Chapter I — The War Within
**Canonical narrative reference • Chapter I • v1.0**

This document consolidates the previously expanded Chapter I script, based on the creator's handwritten five-scene storyline. It is a narrative reference for implementation alongside OpenSpec, not a report of completed implementation.

### Continuity and scope
- Setting: Puerto Rico, following the Vietnam War; exact year and fictional districts remain to be confirmed.
- Genre: third-person open-world psychological crime thriller.
- Protagonist: Wilhelm ("Will"), a Vietnam War veteran in his twenties, returning home.
- Mateo: Wilhelm's old friend, also in his twenties, owner of a countryside shop; humorous, protective and ambitious.
- Graviera Gang: working transcription of the handwritten gang name; criminal organization entangled with Mateo's business.
- Antagonist: unnamed leader or senior figure associated with Graviera. Calm, intelligent, intimidating.
- Core themes: brotherhood, trauma, loyalty, guilt, responsibility and redemption.
- The opening cinematic is a prologue, separate from the five playable missions.
- OpenSpec reportedly already has a Mission 01 airport-to-Mateo's-home outline. Its actual contents have not been inspected here. Preserve reusable implementation, but flag the sequencing discrepancy: the narrative below places Wilhelm's own home and nightmare in Mission 01, therapy in Mission 02, and the reunion and overnight stay at Mateo's in Mission 03. Do not silently omit or duplicate scenes. Resolve any technical mission-ID mapping without changing the story order.

## PROLOGUE — The Last Memory
**ID:** CH01_PROLOGUE | **Mode:** Skippable opening cinematic | **Location:** Vietnam | **Duration:** 90–120 seconds

### Cinematic
1. Begin in complete darkness. Muffled explosions, distant shouting and Wilhelm's breathing gradually emerge.
2. Reveal Wilhelm on the ground, disoriented. Transition from blurred subjective vision into third-person cinematic framing.
3. He struggles to stand. Smoke hangs above the jungle; helicopters and frightened soldiers are visible amid the chaos.
4. Wilhelm runs through the jungle, stumbles into a concealed trap and screams in pain.
5. Abrupt cut to black. Remove environmental audio, leaving a faint heartbeat.
6. Reveal the title, REQUIEM TO DIE FOR, followed by PRESS ANY BUTTON TO START.

### Title and audio direction
Distressed serif typography, faded ivory and charcoal, restrained smoke and grain, a slow reveal with original cinematic audio. No exaggerated glitch effects. The title screen must accept keyboard and controller input. Continue into Mission 01 on confirmation.

---

## MISSION 01 — A Stranger at Home
**ID:** CH01_M01 | **Locations:** Airport, city streets, Wilhelm's home | **Mode:** Cutscenes + exploration | **Target:** 8–12 minutes

### A. Arrival
Wilhelm stands outside the airport holding a worn military duffel bag. Around him, families reunite. Nobody is waiting for him. He approaches a taxi.

**Taxi driver:** "Heading somewhere?"

**Wilhelm:** "Home."

**Taxi driver:** "Been away long?"

Wilhelm looks toward the city.

**Wilhelm:** "Long enough."

### B. Taxi journey
Alternate between Wilhelm's perspective and cinematic views of Puerto Rico: coastal roads, colorful architecture, markets, shops, children playing, vintage cars, musicians and everyday street life. Contrast the peaceful city with Wilhelm's memories. Use persistent NPC activity rather than static scenery.

### C. Returning home
Wilhelm enters his old home. Dust hangs in the sunlight; old photographs remain on the furniture. Everything feels familiar yet distant.

**Objectives (in order):**
- Enter the house.
- Put down the military bag.
- Explore the rooms.
- Inspect photographs and personal belongings.
- Rest on the bed.

As Wilhelm lies down, the ticking clock gradually gives way to distant sounds of war.

### D. Nightmare
Brief unsettling fragments of wartime memories emerge through distorted audio and restrained visual transitions. Wilhelm wakes suddenly, gasping. He looks around the empty room.

**Wilhelm (quietly):** "I'm home. I'm home."

Fade to black.

**Completion:** Rest interaction and nightmare sequence finished. Unlock clinic appointment and Mission 02.
**Systems introduced:** Movement, camera, interaction, inspection, rest.

---

## MISSION 02 — The Things We Carry
**ID:** CH01_M02 | **Location:** Local clinic | **Mode:** Interactive narrative | **Target:** 5–8 minutes

Wilhelm attends a scheduled therapy appointment. The therapist notices his trembling hands and difficulty maintaining eye contact.

**Therapist:** "How have you been sleeping?"

**Wilhelm:** "I sleep. I just don't stay asleep."

**Therapist:** "The nightmares?"

**Wilhelm:** "Sometimes I feel like I never left."

The therapist pauses.

**Therapist:** "What happened over there doesn't disappear simply because you came home."

**Wilhelm:** "Everyone else seems to think it should."

**Therapist:** "You don't have to figure everything out alone. Is there anyone you trust?"

Wilhelm considers the question.

**Wilhelm:** "There was someone. An old friend."

**Therapist:** "Perhaps that's somewhere to start."

### Interaction
Optional responses: talk about nightmares, discuss isolation, ask about treatment, or remain silent. These choices may vary conversations, not access to treatment.

### Ending
Wilhelm leaves with a follow-up appointment and treatment plan. Outside, he pauses to look at the city.

**Objectives:** Travel to clinic; attend appointment; leave clinic.
**Completion:** Conversation concluded and clinic exit reached.
**Next objective:** Find Mateo.
**Systems introduced:** Contextual dialogue, optional responses, appointments.

---

## MISSION 03 — Brothers Without Blood
**ID:** CH01_M03 | **Locations:** Mateo's countryside shop, beach, coastal road, Mateo's house | **Mode:** Exploration + companion interaction + driving | **Target:** 12–18 minutes

### A. Reunion
Wilhelm approaches Mateo's shop. Mateo is working outside and recognizes him.

**Mateo:** "No. Absolutely not. Is that really you?"

**Wilhelm:** "Unfortunately."

Mateo laughs and embraces him.

**Mateo:** "You disappear for years and that's all you've got to say?"

**Wilhelm:** "I wasn't exactly on vacation."

Mateo's smile fades momentarily before returning.

**Mateo:** "Come on, brother. You've got a lot to tell me."

### B. Beach stroll
The player walks beside Mateo. Conversation happens naturally during gameplay, not through intrusive text windows.

**Mateo:** "You remember when we said we'd leave this island and become rich?"

**Wilhelm:** "You said that. I said we'd probably end up broke."

**Mateo:** "Well, congratulations. You were right."

Both laugh. A moment of silence follows.

**Mateo:** "So, what now?"

**Wilhelm:** "I don't know."

**Mateo:** "Then we'll figure it out."

### C. The business idea
Mateo drives Wilhelm toward his home along the coastal road.

**Mateo:** "I've got some space behind the shop. Been thinking about turning it into a proper garage."

**Wilhelm:** "A garage?"

**Mateo:** "Repairs. Engines. Custom cars. Something that's ours."

**Wilhelm:** "You know I haven't worked on a car in years."

**Mateo:** "Good. Neither have half the mechanics around here."

Wilhelm laughs genuinely for the first time.

### D. Staying with Mateo
Mateo offers Wilhelm a spare room.

**Mateo:** "Stay here for a while."

**Wilhelm:** "I don't want to be a burden."

**Mateo:** "You're not a burden. You're family."

They eat dinner together. Later that night, Mateo hears Wilhelm struggling through another nightmare. He sits outside the room until Wilhelm calms down.

**Objectives:** Locate Mateo; greet him; walk along the beach; travel to his home; accept the spare room; rest.
**Completion:** Overnight scene finishes. Mateo's house becomes a safehouse; garage introduction unlocked.
**Systems introduced:** Companion AI, natural conversations, driving, vehicle entry/exit, safehouse and relationship progression.

---

## MISSION 04 — Honest Work
**ID:** CH01_M04 | **Location:** Mateo's garage | **Mode:** Sandbox tutorial + narrative | **Target:** 15–25 minutes

### A. Starting the garage
Mateo shows Wilhelm the workshop.

**Mateo:** "It isn't much yet."

**Wilhelm:** "The roof leaks."

**Mateo:** "That's ventilation."

**Wilhelm:** "And half the tools are missing."

**Mateo:** "Minimalism."

Wilhelm shakes his head.

**Playable tasks:**
- Clean and organize the workshop.
- Inspect a customer's vehicle.
- Repair basic vehicle components.
- Perform an oil change.
- Replace damaged parts.
- Test-drive the repaired vehicle.
- Receive payment.

Establish the garage as a persistent business and vehicle customization system. Tasks may be simplified into credible interactive abstractions rather than requiring every repair simulation in the first vertical slice.

### B. The unexpected visitor
While Wilhelm is working, an unfamiliar luxury car arrives. Several men enter the shop. Their leader carries himself with quiet authority. Mateo's behavior changes.

**Antagonist:** "Business looks good, Mateo."

**Mateo:** "We're getting there."

The antagonist looks toward Wilhelm.

**Antagonist:** "New employee?"

**Mateo:** "Old friend."

**Antagonist:** "Friends are valuable. Make sure you take care of yours."

The group leaves.

### C. The truth
Wilhelm confronts Mateo.

**Wilhelm:** "Who was that?"

**Mateo:** "People I do business with."

**Wilhelm:** "Didn't look like customers."

**Mateo:** "Things changed while you were gone, Will."

Mateo explains that the Graviera Gang controls certain local businesses and his shop is entangled in their protection arrangement. Mateo asks Wilhelm to lay low. His subsequent meeting with the group establishes that the relationship is ongoing.

**Mateo:** "Just keep your head down. Fix the cars. Leave the rest to me."

**Wilhelm:** "And if they become our problem?"

**Mateo:** "They won't."

Hold the camera on Mateo long enough to suggest he does not entirely believe this.

**Completion:** Garage tutorial, antagonist introduction, and conversation complete. Unlock the garage as a business and Mission 05.
**Systems introduced:** Economy, business management, vehicle customization, faction reputation, NPC schedules.

---

## MISSION 05 — The Breaking Point
**ID:** CH01_M05 | **Locations:** Garage, hospital | **Mode:** Playable setup + controlled narrative sequence | **Target:** 10–15 minutes

### A. An ordinary day
Wilhelm begins normal shop activities. Mateo is leaving to attend a meeting.

**Mateo:** "I'll be back in a couple of hours. Think you can handle things?"

**Wilhelm:** "Go. I've got it."

The player continues working. Rain begins outside. A sudden metallic noise triggers a distressing wartime memory. Wilhelm pauses to regain his composure.

### B. The customer
A Graviera gang member arrives with a damaged vehicle.

**Gang member:** "I need this fixed. Now."

**Wilhelm:** "Leave the keys. I'll take a look."

**Gang member:** "I'm not leaving it here. You're fixing it while I wait."

Wilhelm tries to step away and collect himself. He reaches for his prescribed medication as indicated in the original outline. The man becomes increasingly aggressive and confrontational.

**Wilhelm:** "I need a minute."

**Gang member:** "I didn't ask what you needed."

Environmental sound becomes distorted as the confrontation escalates.

### C. The garage incident (mandatory story beat)
Transition into a controlled cinematic. During the escalating confrontation, Wilhelm loses his composure and fatally strikes the gang member with a wrench. The focus is on the shock and consequences, not graphic violence.

The wrench falls to the workshop floor. Wilhelm stares at what has happened. His breathing becomes irregular. Fade to black.

This is a canonical narrative event, not an optional combat challenge, repeatable activity, finisher tutorial, or reward mechanism. Wilhelm remains responsible for his actions; do not suggest that PTSD or missed medication inevitably causes violence. No player-controlled combat input is required.

### D. Mateo returns
Approximately an hour later, Mateo enters the garage.

**Mateo:** "Will?"

The shop is unusually quiet.

**Mateo:** "Wilhelm?"

Mateo discovers the dead gang member and an unresponsive Wilhelm.

**Mateo:** "Oh, God. Will!"

He rushes toward his friend. Mateo becomes involved in concealing the incident, as established in the handwritten plot. Keep that action offscreen rather than turning it into a procedural gameplay objective. The camera stays outside in the intensifying rain. Cut to black.

### E. Two days later
Wilhelm wakes in a hospital bed. Mateo sits beside him, visibly exhausted.

**Wilhelm:** "What happened?"

Mateo does not answer immediately.

**Wilhelm:** "Mateo?"

**Mateo:** "You've been here for two days."

Fragmented memories of the garage return.

**Wilhelm:** "The man at the shop..."

Mateo looks toward the hospital door.

**Mateo:** "He's dead."

Silence.

**Wilhelm:** "What did I do?"

**Mateo:** "We've got a problem, Will. A serious one."

Wilhelm understands that Mateo has already become involved in concealing the incident.

**Wilhelm:** "You shouldn't have done that for me."

**Mateo:** "Maybe not."

Mateo leans forward.

**Mateo:** "But we are together in this."

### F. Chapter ending
- Cut to the closed garage and the abandoned customer's vehicle.
- Show Graviera members discussing their missing associate.
- Show the antagonist looking toward the street.
- Return to Wilhelm staring through the hospital window.
- Rain blends into an original low, ominous musical texture.
- Fade to black.
- Display CHAPTER I COMPLETE — THE WAR WITHIN.
- Optional chapter tagline: "He survived the war. Coming home was another battle."

**Objectives:** Start the workday; complete ordinary garage activities; speak with the customer; witness the scripted incident; complete the hospital sequence.
**Completion:** Hospital dialogue and closing montage finish. Persist Chapter I complete.
**Exit state:** Gang member is missing/dead; Mateo and Wilhelm are entangled in the consequences; Graviera is beginning to investigate; the next chapter remains unwritten.

---

## Implementation contract for agents

### Mission order
CH01_PROLOGUE → CH01_M01 → CH01_M02 → CH01_M03 → CH01_M04 → CH01_M05 → CH01_COMPLETE

This is narrative order, not a demand to overwrite existing OpenSpec IDs. Audit the current implementation, map existing assets/specifications, and only add missing functionality after resolving discrepancies. Maintain a clear record of changes.

### Cinematic and gameplay requirements
- Use consistent, realistic rigged 3D characters across gameplay and cinematics.
- Implement period-appropriate environments, vehicles, signage and props; avoid modern artifacts.
- Use timeline-based camera tracks, animation, facial expression, lip sync, hand gestures, IK, synchronized audio, subtitles and accessible skip controls.
- Use natural, contextual conversations, not dialogue windows during routine exploration.
- Maintain realistic character locomotion, vehicle entry/exit and interaction alignment.
- Support camera controls, NPC schedules, companion navigation, safehouses, time progression, garage business, vehicle repairs/customization, faction state and persistent world state.
- Use original or appropriately licensed visual and audio assets.
- Prioritize a coherent playable vertical slice rather than an oversized unfinished world.
- Keep scripted consequences intact while allowing free exploration outside locked story beats.

### Save, skip and test
Each mission must define its prerequisites, objectives, completion condition, checkpoint, dialogue sequence and transition. Skipping a cinematic must advance required narrative state exactly once. Save/reload must not duplicate payments, actors, story outcomes or cutscene triggers. Test the chapter from a new save, checkpoint reload, and cinematic skip path. Verify the same character models and world state persist. Do not mark scenes complete merely because code exists; verify in the running game and provide gameplay recordings.

### Production ownership
Game director; narrative designer; environment artist; character artist; technical animator; gameplay engineer; cinematic director; NPC AI engineer; vehicle physics engineer; sound designer; performance engineer; QA tester.

### Production phases
1. Audit existing project and asset inventory.
2. Create character models, environment blockouts, storyboards and animatics.
3. Implement opening and five playable missions.
4. Integrate gameplay, dialogue, animation, sound and persistence.
5. Optimize, review visuals, validate physics and playtest.
6. Deliver playable build and gameplay recording.

### Target chapter duration
Prologue 2–3 min; Mission 01 8–12 min; Mission 02 5–8 min; Mission 03 12–18 min; Mission 04 15–25 min; Mission 05 10–15 min. Total target: 52–81 minutes, subject to playtesting.

### Source and creative decisions
The creator's handwritten plot supplies the five scenes, principal characters, setting, therapy, garage, faction, fatal incident, two-day hospital awakening and closing loyalty line. The expanded dialogue, titles, timing estimates, prologue integration, formal mission IDs, implementation contract and specific gameplay objectives are creative/technical additions. Puerto Rico and the spelling Graviera were interpreted from handwriting and remain subject to creator confirmation. No project files or OpenSpec content were inspected or modified when preparing this reference.
