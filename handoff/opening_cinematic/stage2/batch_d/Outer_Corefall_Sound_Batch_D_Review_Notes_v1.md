# Outer Corefall opening cinematic — Batch D review notes v1
2026-12-28 · Test World only

## Package verification
- 46 separate SFX and 2 separate instrumental music clips, 36 mono / 12 stereo, all WAV signed PCM16 LE 48 kHz.
- Audio data plus WAV headers: 40,324,992 B (40.32 MB; 38.46 MiB). Total assets duration 258.70 s (assets play independently).
- All 48 decode; durations, channels, bytes and SHA-256 checked. All peak levels ≤ -3 dBFS (rounded); all one-shots/finite beds have zero endpoints.
- 11 loop files edited. For continuous machinery beds a circular overlap crossfade blends tail and head, then rotates the seam into adjacent source samples; pulse cycles trimmed at quiet phases, endpoints ramped. Pressure leak was stabilized and repeated twice. Numerical loop-boundary step was below the 99th percentile of internal sample differences for every loop; 100 ms head/tail RMS delta within 3 dB for every loop. This checks discontinuity, not perceived seam or periodic drift.
- No acoustic audition was possible in this session: attempted audio playback was unavailable to the reviewing model. All files are therefore **technical-check PASS, audible-content and in-engine field-test PENDING**. Claude must listen to every clip solo before installation (check source matches description, no voices or music within SFX, no errant artifacts, rejoin click or misplaced reel segments). Withhold any failed item and report it, rather than substituting or adding voice. Music was generated using matching instrumentation/pitched motif instructions; exact melodic correspondence unverified.

## Loop metrics
| ID | Seconds | RMS delta (first vs last 100ms, dB) | Seam step (normalized) | Internal p99 sample step |
|---|---:|---:|---:|---:|
| engine_idle | 19.73 | +0.54 | 0.022156 | 0.032043 |
| engine_descent | 19.73 | +0.47 | 0.009613 | 0.022919 |
| engine_unstable | 9.72 | +2.78 | 0.002808 | 0.019348 |
| ventilation_cabin | 17.55 | +1.49 | 0.006409 | 0.052063 |
| cockpit_electronics | 13.55 | -0.10 | 0.004333 | 0.006165 |
| hull_transmitted | 17.30 | -0.49 | 0.000763 | 0.001221 |
| atmospheric_rush | 11.45 | +1.22 | 0.001160 | 0.034607 |
| alarm_emergency | 6.00 | -1.41 | 0.000000 | 0.085754 |
| pressure_hiss | 14.60 | +0.18 | 0.068542 | 0.300354 |
| damaged_vent | 15.05 | +1.86 | 0.007660 | 0.009430 |
| heartbeat_soft | 6.00 | -2.85 | 0.000000 | 0.002350 |

## Largest audio files
| File | Bytes | MiB |
|---|---:|---:|
| audio/oc_open_music_descent_v1.wav | 4,608,044 | 4.39 |
| audio/oc_open_sfx_engine_idle_v1.wav | 3,788,204 | 3.61 |
| audio/oc_open_sfx_engine_descent_v1.wav | 3,788,204 | 3.61 |
| audio/oc_open_sfx_ventilation_cabin_v1.wav | 3,369,644 | 3.21 |
| audio/oc_open_sfx_hull_transmitted_v1.wav | 3,321,644 | 3.17 |
| audio/oc_open_sfx_damaged_vent_v1.wav | 2,889,644 | 2.76 |
| audio/oc_open_sfx_atmospheric_rush_v1.wav | 2,198,444 | 2.10 |
| audio/oc_open_sfx_engine_unstable_v1.wav | 1,866,284 | 1.78 |

## Production choices and deviations
- Original text-prompt generated material, seven timed SFX reels split into independently named cues, five weak/missing/short reel cues generated separately (ventilation, cockpit electronics, debris scatter, alternate wreck spark, scrape); no supplied recording, repo audio, branded assets or external music used. Two separately generated original instrumental cues. WAVs were trimmed, mixed to mono when localized, crossfaded as indicated, peak/RMS-gain staged and given anti-click fades. Private source takes/continuations are not game assets and are not in ZIP. Rights/provenance note per file in manifest; no legal exclusivity guarantee.
- **breath_stunned** is a purely mechanical vent-airflow substitute by instruction; not a person breathing, no voice requested. Keep optional and disable if it resembles a vocalization.
- Descent cue is a finite 24-second bed with fade rather than a loop. Title sting is 8 seconds including natural fade. Music does not determine scene duration.
- Planned source lengths were tentative, and some one-shots retain longer tails (especially crash_primary at 7.92 s, cabin cutoff 4.25 s, glass break 2.87 s, title hit 4.50 s). Do not extend cinematics; cut/fade at existing hooks. If a shorter file is required Claude may trim a copy with a short fade.
- This package has no audio settings changes, no test-world installation, no source code, no dialogue, no voice, and no reuse of existing 40 OGGs. Do not import into normal game. Runtime audio mix and FPS not measured.

## Review workflow
1. Solo-play all WAVs using the manifest descriptions, then play at suggested gains; confirm no human sounds, no musical content in effects, and expected source, rhythm, and tails. Check loops for at least three cycles.
2. Confirm cue events map to actual script hooks; leave unsupported optional cues disabled. Test skip/advance/pause/replay and title-to-Shela transition.
3. Capture normal and worst-case mix at master 1.0 and default .8; revise gain values if loud clip overlap, and benchmark actual 30 FPS target on supported hardware. Return PASS/PARTIAL/FAIL. Do not begin E.
