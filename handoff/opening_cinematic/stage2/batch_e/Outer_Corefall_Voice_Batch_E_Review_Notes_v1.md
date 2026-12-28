# Outer Corefall — Batch E review notes v1
December 28, 2026 · Family-safe only · technical verification PASS; audible review PENDING.

## Casting choices
Mitchell confirmed Pilot: Male; Hale: Male; Park: Male; Unknown voice: Female. The Stage 1 Style Bible and contact-sheet storyboard were reviewed first (concept art not actual models). Sound's built-in VoiceCaster catalog was used as a reference for each speaker (no new voice saves, no cloning, no real actor imitation, no uploads of user voice). Profiles chosen from the full catalog:
- Pilot: adult male, relaxed warm lower-middle tenor, General American; dry humor, calm announcement, urgent warning.
- Hale: adult male with low and crisp Chicago English delivery, grounded declarative tone; corrective, dry frustration.
- Park: adult male clear tenor, Philadelphia English, lighter and conversational; amused, then rueful.
- Unknown: adult female warm low alto; calm, concerned, non-whispered, no identity reveal; no accent specified in selected catalog profile.

Voice profiles are descriptions, not confirmed perceptual results. Catalog previews were requested, but audio input/playback was not available to the reviewing model. The four selected reference voices were reused consistently for their respective target lines. Exact family-safe strings were supplied as timed speech transcript, no normal-version recordings. Each original 30 s take contained repeated timed target script as a short-clip generation technique; only its first timed repetition is included in the delivery. Originals and private continuation files remain separate from the ZIP. Files are generated speech, not synthetic-tone stand-ins.

## Technical review
- All eight WAVs decode, mono PCM16 little-endian at 48 kHz, -3.00 dBFS peak, no sample clipping; lead and tail measured approximately 0.15 and 0.25 s using waveform energy, with short edge fades. All selected first repetition boundaries are inactive at the applied thresholds. Total 3,208,672 B, 3.06 MiB.
- The actual audio could not be listened to in this session. No offline speech recognition model was installed, so exact spoken words, pronunciations, pace, voice match, background noise, tone and reaction/continuity are NOT ear-verified. Technical checks are not an audible PASS. Do not assume a quiet boundary guarantees complete final syllables. No retakes were generated solely to resolve listening uncertainty.
- Seven clips exceed original subtitle time when padded as required; do not accelerate or chop them. Recommended waits are actual file duration plus at least 0.12 s, rounded up to 0.1 s or existing duration if longer.

| Speaker / cue | File duration (s) | Existing subtitle (s) | Recommended minimum (s) | Add (s) |
|---|---:|---:|---:|---:|
| Pilot — pilot_descent | 7.99 | 3.9 | 8.2 | 4.3 |
| Hale — hale_plan | 6.83 | 3.4 | 7.0 | 3.6 |
| Park — park_joke | 6.29 | 3.0 | 6.5 | 3.5 |
| Hale — hale_park | 1.25 | 0.9 | 1.4 | 0.5 |
| Park — park_mining | 2.35 | 1.4 | 2.5 | 1.1 |
| Hale — hale_lunch | 3.60 | 2.1 | 3.8 | 1.7 |
| Pilot — pilot_warning | 2.10 | 1.8 | 2.3 | 0.5 |
| Unknown voice — unknown_voice | 3.01 | 3.5 | 3.5 | 0.0 |

## Specific audition priorities
- Pilot descent: check the spoken pronunciation of E2 ("E two"), all three sentences, the dry joke and clean last syllable. No baked radio effect intended.
- Hale plan: verify all clauses, especially the last word "weapon".
- Park joke: verify **awesome** and exact ending **happens to mine**; wording intentionally unchanged.
- Hale corrective "Park!": the first timed slot has two separated strong waveform energy bursts. This could be phoneme/breath structure or a duplicated word; cannot determine without playback. Confirm strictly one "Park!" before install.
- Park mining: waveform shows a pause between two distinct speech activity groups, consistent with intended ellipsis; verify actual words.
- Hale lunch: verify the full sentence and last syllable.
- Pilot warning: verify exactly **Oh no! Hang on!**, urgent without excessive shout. No cussing.
- Unknown: low source level and faint source energy near first-slot boundary, excluded with a more conservative activity threshold while retaining 60 ms of source after strong activity; verify complete "okay?", absence of noise and gentle female delivery. Identity remains unspoken.
- Compare Hale and Park's sequence in order (not isolated only), same speaking distance and believable reaction. Confirm no stray repetitions from the original short-clip method, no robotic artifacts, music, ambience or unintended words. If any defect, withhold affected clip and report the filename, time and exact defect for Mitchell's decision.

No new spoken words were intentionally added. Exact text parameter per row in manifest; not a transcription of the audio. No user voice, copied recordings, or normal-version audio. All assets provisional until Claude's listening and field test.
