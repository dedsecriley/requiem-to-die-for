# Chapter I dialogue cast

Scope covers the scripted dialogue through Mission 05 and the opening and arrival material. Ambient NPC chatter is outside this pass.

Current Piper entries reflect the generator's character mapping. ElevenLabs assignments are pending audition. After approval, record the persistent voice ID, display name, and generation model on the character's row. Reuse the same ID across missions and chapters.

| Character | Game ID | Dialogue | Piper mapping | ElevenLabs voice ID | Audition direction |
|---|---|---|---|---|---|
| Wilhelm | `char_wilhelm` | Arrival and Missions 01–05 | Ryan | Audition: Eddie (`l7kNoIfnJKPg7779LI2t`), Multilingual v2 | Warm, restrained, courteous young American voice |
| Taxi driver | `char_taxi_driver` | Arrival | Joe | Audition: Wyatt (`FrS6cKLB1wg4WYgPa9GW`), Multilingual v2 | Older, warm baritone with an unhurried welcome |
| Memory voice | `char_memory_01` | Opening memory | Joe | Pending | Use the opening memory line for the audition |
| Dr. Elena Ruiz | `char_elena` | Mission 02 | Amy | Pending | Attentive, composed, conversational |
| Mateo | `char_mateo` | Missions 03–05 | Joe | Pending | Familiar, grounded warmth |
| Antagonist | `char_antagonist` | Mission 04 | Joe | Pending | Controlled and deliberate |
| Graviera customer | `char_graviera_customer` | Mission 05 | Joe | Pending | Natural conversational delivery, distinct from Mateo and the antagonist |

Supply `ELEVENLABS_API_KEY` as an environment variable to the generation process. Keep the key out of this file and Git. The current generator has no ElevenLabs integration.
