# Outer Corefall — Stage 2 Batch E installation note v1
December 28, 2026 · Test World only · Family-safe Dialogue Pass 1
A–D installed per Claude. E delivered, not installed. Claude alone installs and field-tests. No code, game settings, or repository changes by ChatGPT. Preserve the normal Start Game, normal-language dialogue and future Voice Booth recordings.

## Install / routing
1. Verify SHA256SUMS and CSV manifest. Audition each WAV solo BEFORE import (see review gate). Do not install a misread, repeat, distorted or cut-off line. Only new files under proposed `assets/audio/opening/voice/family_safe/`; adapt to the existing game convention if needed. No overwriting. Keep dry Pilot descent; use existing Batch D intercom open/close effect if appropriate, never duplicate.
2. Bind each exact family-safe subtitle start to its corresponding WAV in the manifest. Use the existing family-safe switch; normal version must remain entirely separate (Mitchell will record it). Other six shared-text lines are still delivered for family-safe only; do not route them into normal mode unless Mitchell later authorizes. Preserve exact line text including Park's "happens to mine"; do not alter character names, labels, seats, camera sequence or existing game controls.
3. The existing subtitle waits cannot accommodate seven naturally paced clips. Use these measured minimum allowances, rounded up to the next tenth with at least 0.12 s margin beyond the complete exported file. The only authorized timing change is Claude's alignment of the family-safe subtitle wait with these clips; do not retime other shots, crash actions, title or normal mode. Never force the player to listen to completion; existing advance/skip behavior remains.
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

4. Use the existing subtitle start/end hooks: launch only on line start; stop on advance, skip, pause or scene end, using a short 10–30 ms fade when possible (skip must remain immediate). Do not overlap outgoing voice with incoming voice. Resume only if supported in the existing scene and without double playback. Never allow a delayed callback or voice to leak into Shela's house.
5. Voice is clean, dry, mono PCM16 at 48 kHz; one active player at a time, no separate master slider added. Suggested gain initially -4 dB per voice instance against existing Master, then balance by ear on device. Peak-normalized masters are -3 dBFS, not equal perceived dialogue loudness. Duck existing beds about 4–8 dB around voice; reduce wreck audio at the unknown voice as already implemented. Adjust per-line gain only if needed after audition; maintain normal Master behavior and mute. Do not add reverb, stereo wideners, radio distortion to source, or additional voice effects.
6. Test normal and family-safe toggles, all eight subtitles, rapid and slow advance, pause/resume, skip on each line, replay and transition to title/Shela. Confirm titles, speaker labels, no extra spoken words, no cues from the normal version; low volume, mute, headphones and laptop speakers. Compare A–D baseline and E frame timing on same settings/device; target 30 FPS remains unverified. Record PASS/PARTIAL/FAIL with audible and timing issues, exact installation mapping and the revised wait values.

## Timing and resource limits
Audio assets in total: 3,208,672 bytes (3.06 MiB), 33.42 seconds. PCM16 mono 48 kHz raw data ~96,000 bytes/s; a single voice stream plays at once. Decoder/mixer/load cost and actual FPS are not measured. Load before line start when feasible. No MP3 or optional processed intercom supplied because WAV-only was requested. No normal-version recordings. Stop after field-test handoff; return feedback to Mitchell.
