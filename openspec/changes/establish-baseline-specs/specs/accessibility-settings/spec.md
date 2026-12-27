# Spec Delta

## Purpose

Defines the player-adjustable comfort settings for subtitles, audio and trauma-related intensity, and how they persist between sessions.

## ADDED Requirements

### Requirement: Adjustable comfort settings
The player SHALL be able to set subtitles on or off, subtitle scale (0.75 to 1.75), dialogue, music and effects volume, nightmare intensity, sudden-noise intensity, screen distortion, camera shake and reduced motion. Out-of-range values SHALL be clamped.

#### Scenario: Subtitle scale out of range
- **WHEN** subtitle scale is set to 3.0
- **THEN** it is stored as 1.75

#### Scenario: Subtitles off
- **WHEN** subtitles are disabled and a line plays
- **THEN** no subtitle is shown

### Requirement: Settings apply immediately and persist
A changed setting SHALL take effect immediately, update the audio buses, and be saved so it is restored on the next launch.

#### Scenario: Restart after lowering music
- **WHEN** the player lowers music volume and restarts the game
- **THEN** music plays at the lowered volume
