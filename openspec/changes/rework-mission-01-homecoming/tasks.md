# Tasks

Roles match design.md "Who does what". Only the owner approves story and gameplay. Agents do not push, publish or deploy.

## 1. Prerequisite (Producer)

- [ ] 1.1 Archive `establish-baseline-specs` and verify `openspec validate rework-mission-01-homecoming --strict` reports no "Archive would refuse" notices

## 2. Canon and screenplay (Narrative → owner)

- [ ] 2.1 Update CHARACTER_BIBLE (Mateo as countryside shop owner who restores cars; Dr. Ruiz's 1976 terms), WORLD_BIBLE (Puerto Rico framing, airport, Mateo's shop, beach, Mateo's home), STORY_BIBLE, ROADMAP Mission 01 summary and the AGENTS.md setting line; verify `node tools/validate_project.mjs` passes and the owner approves the diff
- [ ] 2.2 Rewrite `narrative/missions/mission_01_prelude_before_storm.md` as four prologue scenes, beach-and-drive gameplay and the Mateo's-home epilogue, keeping surviving line ids; verify the owner approves it and every Wilhelm line passes the canon check
- [ ] 2.3 Add a validator rule that fails on "PTSD" or "post-traumatic stress disorder" in Mission 01 dialogue, and verify it fails on a temporary test line and passes on the real data

## 3. Dialogue data and voices (Narrative, Acquisition)

- [ ] 3.1 Update `data/dialogue/mission_01/*.json` and `VOICES_PLAN.json` to the new screenplay (new ids for new lines, walk-and-talk lines in their own file), and verify the validator resolves every reference
- [ ] 3.2 Install a local Piper voice matching the existing Wilhelm, Mateo and Dr. Ruiz settings and generate the new lines with `tools/generate_voices.py`, registering each file; verify the validator reports no missing recordings, or log each missing line in `docs/asset-review/README.md` if generation is blocked

## 4. Prologue scene sequencing (Gameplay)

- [ ] 4.1 Support an ordered `prologue` scene list in the manifest runtime, playing scenes in order and saving a checkpoint naming each scene as it starts; verify a campaign test that runs Mission 01 through all four scenes and still runs Mission 02's single prologue
- [ ] 4.2 Make skip end only the current scene and start the next; verify a campaign test that skips the nightmare and lands in therapy with the therapy checkpoint saved
- [ ] 4.3 Resume Continue at the saved scene, restart unfinished old Mission 01 saves at the arrival scene keeping flags, and keep completed Mission 01 completed; verify campaign tests with a therapy save, an old `gameplay_neighborhood` save and an old completed save, including the no-duplicate-rewards check

## 5. Cinematic scenes (Gameplay, Art direction)

- [ ] 5.1 Build `arrival.json`: airport, taxi driving through town along waypoints (add a `move_path` actor command if needed), the empty house, photograph close-ups, falling asleep from exhaustion; verify it loads, plays and skips in `tests/run_tests.gd` and review a 1080p capture
- [ ] 5.2 Build `nightmare.json` from `opening_memory.json` plus the nightmare and waking beats, keeping reduced-motion and nightmare-intensity scaling; verify the existing wall and APC events still fire and reduced motion zeroes shake and distortion
- [ ] 5.3 Build `therapy.json` and `reunion.json` from the rewritten screenplay; verify both load, play and skip in tests and the reunion end state places Wilhelm and Mateo on the beach start
- [ ] 5.4 Build the new `epilogue.json` at Mateo's home; verify it loads, plays, skips, sets the garage and stayed-the-night flags once, and that replay from the completion screen leaves the save unchanged
- [ ] 5.5 Remove the old `opening_memory.json` and `prologue.json` and update test assertions naming them, and verify all three suites pass

## 6. World and assets (World design, Modeling via game-studio)

- [ ] 6.1 Re-dress the arrival terminal as a small 1976 Puerto Rico airport with no real airline or brand names; register every asset and verify the validator reports no unregistered files
- [ ] 6.2 Add Mateo's countryside shop, the beach below it, the road and Mateo's home off the coastal highway, with scenery free of road collision; verify landscape checks for the new area and a timed drive from the beach end to the house of one to two minutes
- [ ] 6.3 Add framed period photographs for Wilhelm's house (fictional subjects only), registered with provenance; verify a capture shows them legibly in the arrival scene
- [ ] 6.4 Re-export the sedan as left-hand drive and move cockpit, passenger cameras and exit order; verify the drive-direction test still passes and a cockpit capture shows the wheel in front of the camera
- [ ] 6.5 Acquire or compose the melancholy instrumental per design order, register it with license, and verify it plays under the taxi ride at a level that keeps dialogue intelligible

## 7. Mission 01 gameplay (Gameplay)

- [ ] 7.1 Start gameplay on the beach with Mateo beside Wilhelm and the beach objective; verify a campaign test of start positions and objective text
- [ ] 7.2 Make Mateo follow on the beach, ride along when driving and reappear on exit; verify a test that moves Wilhelm off the path and checks Mateo stays within a few metres
- [ ] 7.3 Add the walk-and-talk player with beach trigger points, subtitles and fade-out at 15 m or on entering the sedan; verify a test that walking away stops the line without changing player mode
- [ ] 7.4 Save the beach checkpoint at the sedan and set the drive objective; trigger the epilogue within 12 m of Mateo's home only after that checkpoint; verify campaign tests for arriving driving, arriving on foot, and arriving before the beach checkpoint
- [ ] 7.5 Update Mission 01 runtime flags and relationships in the manifest; verify completion sets agreed-to-open-garage and stayed-at-Mateo's once and next mission is still Mission 02

## 8. Integration review (QA → owner)

- [ ] 8.1 Play Mission 01 from a new game on desktop: time the prologue (target under 10 minutes), skip each scene, quit and continue at each checkpoint, replay prologue and epilogue; record results and captures in `docs/asset-review/`
- [ ] 8.2 Repeat the playthrough in the local WebGL2 build and record differences separately
- [ ] 8.3 Record a rendered performance sample for the taxi ride and the beach drive and compare with `PERFORMANCE_BUDGET.md`
- [ ] 8.4 Update `PROGRESS.md`, list Mission 02 lines that still mention the overlook for the Mission 02 change, and obtain the owner's approval of Mission 01 on the reviewed commit

## Workflow follow-up

- Archive this change after owner approval.
- Propose the Mission 02 custom-car garage change next.
