# Spec Delta

## Purpose

Defines how story cinematics play in-engine with the real world and characters, and how they can be skipped, subtitled and replayed with an exact, predictable resulting state.

## ADDED Requirements

### Requirement: Cinematics play in-engine from sequence data
Each cinematic SHALL be a sequence of timed beats that drive the real 3D cameras, characters, lighting, music and dialogue. While playing, the player mode SHALL be cinematic and gameplay input SHALL be ignored. A missing or empty sequence SHALL fail without entering cinematic mode.

#### Scenario: Missing sequence file
- **WHEN** a mission requests a cinematic whose file does not exist
- **THEN** the home screen is shown and the player is not left in cinematic mode

### Requirement: Skipping applies the sequence end state
The player SHALL be able to skip any cinematic. Skipping and finishing SHALL both apply the same declared end state: actor positions, story flags, lighting, music, ambience and resulting player mode.

#### Scenario: Skipping the prologue
- **WHEN** the player skips the Mission 01 prologue halfway
- **THEN** actors, flags and player mode equal those reached by watching it to the end

### Requirement: Subtitles accompany spoken lines
Every spoken line in a cinematic SHALL show a subtitle naming the speaker for the line's duration, and subtitles SHALL clear when the cinematic ends or is skipped.

#### Scenario: Skipping during a line
- **WHEN** the player skips while a subtitle is visible
- **THEN** the subtitle disappears and the voice stops

### Requirement: Replay restores the pre-replay world
Replaying a cinematic SHALL capture the world first and, when the replay ends or is skipped, SHALL restore actor transforms, poses, visibility, lighting, music, ambience, game state, health and player mode.

#### Scenario: Replay from the completion screen
- **WHEN** a replayed prologue is skipped
- **THEN** every actor is back where it stood before the replay began

### Requirement: Reduced motion removes shake and distortion
When reduced motion is on, cinematics and nightmare sequences SHALL apply no camera shake and no screen distortion. Otherwise distortion SHALL scale with the nightmare intensity setting.

#### Scenario: Reduced motion during the wartime memory
- **WHEN** reduced motion is on and the opening memory plays
- **THEN** camera shake and screen distortion are zero
