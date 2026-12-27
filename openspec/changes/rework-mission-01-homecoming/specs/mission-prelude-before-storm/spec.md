# Spec Delta

## ADDED Requirements

### Requirement: Prologue tells the homecoming in four scenes
The Mission 01 prologue SHALL play four in-engine scenes in this order: arrival (airport, taxi ride through Puerto Solís with a melancholy instrumental, the empty house and its photographs, Wilhelm falling asleep from exhaustion); nightmare (the fictional wartime memory, then waking); therapy with Dr. Ruiz; and the reunion at Mateo's countryside shop.

#### Scenario: New game
- **WHEN** the player starts Mission 01 from the home screen
- **THEN** the arrival, nightmare, therapy and reunion scenes play in that order, followed by gameplay

#### Scenario: Falling asleep is exhaustion only
- **WHEN** Wilhelm collapses asleep in the arrival scene
- **THEN** nothing shown or said attributes it to alcohol, drugs, smoking or stimulants

### Requirement: Therapy names the condition in 1976 terms
In the therapy scene Dr. Ruiz SHALL encourage Wilhelm to reconnect with friends and rebuild a life, and Wilhelm SHALL come to recognise what he is going through. The condition SHALL be named only with terms in use in 1976, such as combat fatigue, post-combat stress or war neurosis, and never as PTSD.

#### Scenario: Period language
- **WHEN** the project validator scans the therapy scene's lines
- **THEN** none contains "PTSD" or "post-traumatic stress disorder"

### Requirement: Beach stroll with Mateo
Gameplay SHALL begin on the beach below Mateo's shop with Wilhelm on foot and Mateo walking beside him, and the objective SHALL direct the player to walk the beach with Mateo to his parked sedan. The player SHALL be free to explore, and no dialogue SHALL stop movement.

#### Scenario: Gameplay start
- **WHEN** the reunion scene finishes or is skipped
- **THEN** Wilhelm is on foot on the beach, Mateo is beside him, and the objective names the walk to Mateo's sedan

#### Scenario: Reaching the sedan
- **WHEN** Wilhelm reaches Mateo's sedan at the end of the beach
- **THEN** a checkpoint is saved and the objective changes to driving Mateo home

### Requirement: Arriving at Mateo's home triggers the epilogue
During Mission 01 gameplay, arriving within 12 m of Mateo's home after the beach stroll SHALL start the epilogue exactly once, whether Wilhelm arrives driving or on foot. If he is driving, he SHALL be taken out of the sedan first.

#### Scenario: Driving up to the house
- **WHEN** the player drives the sedan to within 12 m of Mateo's home
- **THEN** Wilhelm exits the sedan and the epilogue starts once

#### Scenario: Skipping the beach
- **WHEN** the player reaches Mateo's home before the beach checkpoint
- **THEN** the epilogue does not start

### Requirement: Epilogue at Mateo's home
The Mission 01 epilogue SHALL take place at Mateo's home in the evening: the two friends discuss opening a garage for custom cars, and Wilhelm accepts Mateo's offer to stay the night because he does not want to face the nightmares alone. The nightmare SHALL NOT be shown again or turned into any challenge.

#### Scenario: Watching the epilogue
- **WHEN** the epilogue plays to the end
- **THEN** the garage idea is agreed and the final shot shows Wilhelm staying at Mateo's for the night

## MODIFIED Requirements

### Requirement: Mission 01 completion outcomes
Completing Mission 01 SHALL set the flags that Wilhelm agreed to open the custom-car garage and stayed the night at Mateo's, and SHALL raise Mateo's relationship by 10.

#### Scenario: First completion
- **WHEN** the Mission 01 epilogue finishes for the first time
- **THEN** the agreed-to-open-garage and stayed-at-Mateo's flags are set and Mateo's relationship rises by 10

## REMOVED Requirements

### Requirement: Opening memory precedes the prologue
**Reason**: The wartime memory now follows Wilhelm falling asleep in his empty house instead of opening the game.
**Migration**: Its content becomes the nightmare scene in "Prologue tells the homecoming in four scenes".

### Requirement: Neighbourhood gameplay starts beside Mateo
**Reason**: Gameplay now starts on the beach below Mateo's shop.
**Migration**: See "Beach stroll with Mateo".

### Requirement: Reaching the scenic viewpoint triggers the epilogue
**Reason**: Mission 01 now ends at Mateo's home; the overlook is kept for later missions.
**Migration**: See "Arriving at Mateo's home triggers the epilogue".
