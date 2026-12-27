# Spec Delta

## Purpose

Defines how Wilhelm enters, drives, brakes, steers, views and leaves Mateo's 1974 sedan, and how the car takes and recovers from damage.

## ADDED Requirements

### Requirement: Entering and leaving the sedan
When on foot within interaction range of an unoccupied sedan, the player SHALL be able to enter it, which hides Wilhelm and Mateo and switches to vehicle controls. Pressing exit or interact while driving SHALL place Wilhelm beside the car at an unobstructed spot, show Mateo, and return on-foot controls.

#### Scenario: Entering
- **WHEN** the player presses interact next to the empty sedan while on foot
- **THEN** the player mode becomes in-vehicle and the active camera belongs to the sedan

#### Scenario: Exiting with a wall on one side
- **WHEN** the player exits while the driver side is blocked
- **THEN** Wilhelm is placed on the other side or behind the car, not inside the obstruction

### Requirement: Throttle drives toward the car's visible front
Holding forward SHALL accelerate the sedan toward its modelled front (headlights and grille) while at least one wheel touches the ground, up to 115 km/h, and the gear readout SHALL show a forward gear.

#### Scenario: Pulling away
- **WHEN** the player holds forward for two seconds on flat asphalt from standstill
- **THEN** the sedan moves toward its headlights at more than 3 m/s and the gear readout shows 1 or 2

#### Scenario: Airborne wheels
- **WHEN** no wheel is touching the ground
- **THEN** no engine force or brake is applied

### Requirement: Reverse input brakes before reversing
Holding backward while rolling forward faster than 1.5 m/s SHALL brake without engine force. Below that speed it SHALL drive the car backward at reduced force.

#### Scenario: Braking from speed
- **WHEN** the player holds backward while moving forward at 40 km/h
- **THEN** the car brakes to a stop and only then begins to reverse

### Requirement: Steering, handbrake and coasting
Left and right input SHALL steer toward that side, with less steering angle at higher speed. The handbrake SHALL apply strong braking. With no throttle the car SHALL coast down under rolling resistance.

#### Scenario: Turning left
- **WHEN** the player holds forward and left
- **THEN** the sedan curves to the driver's left

### Requirement: Road surface and weather affect grip
Wheel grip and braking SHALL depend on the road surface under the wheels, with rain reducing asphalt grip and sand having less grip than dry asphalt.

#### Scenario: Rain
- **WHEN** the weather changes to rain
- **THEN** asphalt grip is lower than in clear weather and the wipers switch on

### Requirement: Cameras and controls inside the sedan
While driving, the player SHALL be able to cycle chase, cockpit, hood, rear and passenger cameras, and toggle radio, headlights and wipers. The cockpit speedometer, fuel gauge, steering wheel and wipers SHALL reflect the car's state.

#### Scenario: Cycling cameras
- **WHEN** the player presses the camera key five times
- **THEN** each camera is shown once and the chase camera is active again

### Requirement: Staged damage and repair
Hard collisions SHALL add damage in stages: bent bumper from 35%, a failed left headlight from 55%, smoke from 65%, failed right headlight from 75%, engine power falling as damage rises, and a steering pull above 50%. Severe impacts SHALL also hurt Wilhelm. Workshop repair SHALL restore the car to 0% damage.

#### Scenario: Repair
- **WHEN** a car at 40% damage is repaired
- **THEN** damage is 0%, smoke stops and the bumper is straight
