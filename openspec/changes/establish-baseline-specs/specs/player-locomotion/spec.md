# Spec Delta

## Purpose

Defines how Wilhelm moves on foot, uses stamina, views the world and selects nearby objects to interact with.

## ADDED Requirements

### Requirement: On-foot movement speeds
On foot, Wilhelm SHALL move at about 0.9 m/s crouched, 1.5 m/s walking, 3.0 m/s jogging and 5.8 m/s sprinting, reduced by injury. Movement input SHALL only apply in on-foot mode.

#### Scenario: Sprinting with stamina
- **WHEN** the player holds sprint while moving with more than 8 stamina and no severe injury
- **THEN** Wilhelm moves at sprint speed and stamina decreases

#### Scenario: Cinematic playing
- **WHEN** a cinematic is playing
- **THEN** movement and interact input are ignored

### Requirement: Jumping and swimming cost stamina
A jump SHALL require at least 10 stamina and consume 10. Swimming SHALL cap speed at 2 m/s and drain stamina over time. Stamina SHALL recover gradually, faster at rest.

#### Scenario: Too tired to jump
- **WHEN** the player presses jump with less than 10 stamina
- **THEN** Wilhelm does not jump

### Requirement: Nearest interactable within 3.2 m
The game SHALL highlight the single nearest available object within 3.2 m, show its prompt, and run its interaction when the player presses interact. Objects that are currently unavailable SHALL be ignored.

#### Scenario: Two objects in range
- **WHEN** two available objects are 1 m and 2.5 m away
- **THEN** the prompt and interaction belong to the 1 m object

#### Scenario: Nothing in range
- **WHEN** no available object is within 3.2 m
- **THEN** no prompt is shown

### Requirement: Camera and posture toggles
The player SHALL be able to toggle crouch, walk, first-person view and the third-person shoulder side. In first person Wilhelm's body SHALL be hidden from the camera.

#### Scenario: First person
- **WHEN** the player toggles first-person view
- **THEN** the camera moves to Wilhelm's eye line and his body is hidden
