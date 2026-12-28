# Spec Delta

## Purpose

Defines how scripted and ambient dialogue is delivered as voice and subtitles while keeping Wilhelm's voice and conduct consistent with canon.

## ADDED Requirements

### Requirement: Dialogue lines have stable ids and complete fields
Every dialogue line SHALL have a unique stable id, a speaking character, spoken text, subtitle text and delivery data. All lines referenced by cinematics SHALL exist.

#### Scenario: Validation
- **WHEN** the project validator runs
- **THEN** every cinematic dialogue reference resolves to a loaded line with all required fields

### Requirement: Voice playback with fallback
A line SHALL play its recorded voice file when it exists. In the browser build, a missing recording SHALL fall back to speech synthesis with a per-character pitch. The subtitle SHALL show either way.

#### Scenario: Recorded line
- **WHEN** a line with an existing recording plays
- **THEN** the recording plays and the subtitle is shown for the estimated line duration

#### Scenario: Missing recording in the browser
- **WHEN** a line whose recording is missing plays in the web build
- **THEN** synthesized speech is used and the subtitle is shown

### Requirement: Wilhelm's dialogue follows canon
No Wilhelm line SHALL contain profanity, abusive language, or acceptance of alcohol, smoking, drugs or stimulants.

#### Scenario: Canon check
- **WHEN** the project validator scans Wilhelm's lines
- **THEN** none contains a banned term

### Requirement: Ambient exchanges vary and cool down
Talking to an ambient NPC SHALL pick a weighted exchange from its pool, filtered by familiarity, avoid repeating the previous exchange when alternatives exist, and wait out the pool cooldown (18 s by default) before the same NPC offers a new exchange. Each exchange SHALL raise that NPC's familiarity.

#### Scenario: Talking twice quickly
- **WHEN** the player talks to the same neighbour twice within the cooldown
- **THEN** the second attempt gives the short courtesy reply instead of a new exchange

### Requirement: Talking to shopkeepers builds community
The first conversation with Doña Rosa or Tomás SHALL set that conversation's flag, and each such exchange SHALL raise community standing by 2.

#### Scenario: Talking to Doña Rosa
- **WHEN** the player talks to Doña Rosa outside the cooldown
- **THEN** the talked-to-Doña-Rosa flag is set and community rises by 2
