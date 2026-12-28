# Outer Corefall: Second Earth — Opening cinematic, Stage 2 Batch D v1
December 28, 2026 · Test World only · Audio assets and specifications, no code.

Batch A passed Mitchell's field test. B and C are independent deliveries; their field-test results are not assumed. D may proceed in parallel under Mitchell's instruction. Claude alone installs and tests. No existing assets replaced. No dialogue text, speech, whispers, human breaths, actors, voice audition, music from existing works, repo/game/settings changes, or Batch E. Existing combat gunshots, impacts and cloth sounds are not copied or reused; this set covers the distinct opening shuttle events only.

## Master-only mix
Use the existing Master slider, default 0.8; no extra buses or sliders are required. Apply the gains in the cue table per playback instance (dB relative to the same master reference, before the user's master volume). Do not change master level to implement the cinematic; respect mute. Localized sources mono; diffuse ambiences/music stereo. Treat positions as a proposal using existing scene placements, not new geometry. No automatic sound following camera motion. Camera cuts may crossfade beds, but never restart an already-playing loop unnecessarily. All events are existing hooks, no absolute runtime timestamps required. Where a hook cannot distinguish a later specific beat, Claude should use the existing scene sequence state; if ambiguous, leave that cue disabled and report. No new timing, camera or gameplay changes.

Suggested initial per-player gains: quiet beds -19 to -14 dB, nearby spot effects -22 to -12, warning -14 to -10, major crash -6 to -8; music -19 to -15. Master peak during loudest overlapping event should remain below -3 dBFS, measured at master 1.0; if exceeded, lower the group of overlapping cues, not the master setting. No need for extra limiter, effects buses, audio UI or new accessibility control. During existing subtitle start/end, duck ambience/music about 4 dB across 120 ms/200 ms if possible, without changing subtitle timing. This is ready for eventual voices but currently no spoken audio; don't force pauses or make audio determine duration.

## Event trigger / stop instructions
- First camera cut CAM 01 CABIN starts the bed once; subsequent camera cuts within the same beat keep it running. On the first CAM 03 COCKPIT cut add localized electronics, fade it on exit. On CAM 05 HULL PORT fade cabin hum/vent over ~300 ms; bring hull-transmitted vibration and descent engine/music in on the existing descent beat. Use atmospheric rush ONLY when atmosphere is established; if no such existing event/state is identifiable, omit rush rather than invent a timing. On CAM 04 CARGO return to interior beds and fade music over 500 ms. The delivered descent music is a finite 24 s bed (not a loop); if an unusually slow advance outlasts it, allow it to end quietly and keep the SFX beds running. No music in subsequent spoken sections, crash or aftermath.
- First CAM 03 COCKPIT during existing warning/smoke sequence triggers unstable engine, warning chime, pressure leak and short; stop earlier stable engine as crossfade. Alarm turning on (red pulsing lights) starts one alarm loop. White flash is the main crash impact; camera shake event at onset triggers the first strike; optional later distinct shake triggers secondary jolt once, never per-frame. No added flashes/shake/timing. Use one-shot budgets and existing distinct events only.
- Feed glitch amount is a 0–1 ramp. Trigger one low static texture when crossing 0.35 on rise and one variant if crossing 0.8, once per sequence. Do not retrigger per frame; latch thresholds and reset only on replay. Black cut kills previous loops, plays signal-dead and optionally cutoff tail only if existing black duration permits. Wreck switch starts new weak fan/ring and optional unique settling cues. Unknown-voice fade lowers underlying world ambience/ring, no actual voice, cleanly stop before title. Title start plays title sting/hit once. Title end stops all, never wait for cue duration to finish.
- Use existing subtitle start/end only for intercom squelch on the Pilot's lines and for ducking. No per-character sounds or subtitle update clicks. If subtitle is manually advanced, end any relevant squelch/tail softly; no replay. No voice.
- Optional spot effects run at most once per specified beat/event; choose variant A or B (never stack A+B). Start a controlled variation only at an actual existing camera/event hook, not a new scheduled timer. A sound whose source cannot be convincingly located is optional; omit rather than invent a source.
- All loops: on normal transitions fade 100–500 ms as specified, then stop; cleanly stop on skip (Enter), pause, title end, scene exit/replay. A hard immediate mute/stop on skip is mandatory; if existing engine supports short ramp before teardown, 10–30 ms click prevention only, no delay to transition. Cancel every pending cue and prevent callbacks after teardown. Pause stops all sounds; resume restarts only the appropriate current bed (not transient effects). No audible spill into Shela house. Godot WAV loop configuration must be enabled for those marked loop; WAV files don't require embedded metadata. See manifest for delivery durations. If transcoding to OGG, verify exact loop and no extra encoder-delay gap on target platform; keep original WAV masters.

## Cue table (46 SFX IDs, 2 music)
All filenames follow oc_open_sfx_<ID>_v1.wav or oc_open_music_<ID>_v1.wav. 'First' means one-time latch per cinematic play; A/B choose one alternate, not both. Gains below are in dB against Master. Loop start/stop relative to current beat; no new timeline. Optional cues may be omitted if hook/source not available. 

| ID | Trigger (existing hook) | Stop/fade | Gain dB |
|---|---|---|---:|
| engine_idle | first CAM 01 CABIN; restore CAM 04 CARGO | fade 300 ms on hull, unstable, black | -15 |
| engine_descent | CAM 05 HULL PORT descent | fade 300 ms on cargo/unstable/black | -15 |
| engine_unstable | smoke starting at pilot (warning cockpit) | stop at white flash or black cut; fade 100 ms | -13 |
| engine_cutoff | black cut or existing engine/power loss | natural tail, cut on wreck switch if necessary | -13 |
| ventilation_cabin | first CAM 01 CABIN; CAM 04 CARGO restore | fade 300 ms hull/black | -19 |
| cockpit_electronics | CAM 03 COCKPIT | fade 200 ms on next camera cut; stop black | -22 |
| hull_transmitted | CAM 05 HULL PORT | fade 300 ms on cargo/black | -18 |
| atmospheric_rush | CAM 05 HULL PORT only if existing state confirms atmospheric entry | fade 300 ms cargo/black; otherwise disabled | -19 |
| hull_creak_a | optional first cabin camera cut, A/B | natural tail | -21 |
| hull_creak_b | optional first cabin camera cut, A/B | natural tail | -21 |
| seat_shift_a | optional first interior dialogue camera cut, A/B; frame only | natural tail | -23 |
| seat_shift_b | optional first interior dialogue camera cut, A/B; frame only | natural tail | -23 |
| strap_rattle_a | optional CAM 04 CARGO A/B; hardware only | natural tail | -21 |
| strap_rattle_b | optional CAM 04 CARGO A/B; hardware only | natural tail | -21 |
| cargo_case_vibration | CAM 04 CARGO once | natural tail | -18 |
| console_tick_a | optional CAM 03 COCKPIT A/B | natural tail | -24 |
| console_tick_b | optional CAM 03 COCKPIT A/B | natural tail | -24 |
| cockpit_switch | optional warning cockpit cut, once | natural tail | -22 |
| intercom_open | subtitle start, existing Pilot line only | natural tail/cut at advance | -20 |
| intercom_close | subtitle end, existing Pilot line only | natural tail | -21 |
| cctv_switch | optional security overlay switched on/off or camera cut, not both | natural tail | -24 |
| cctv_glitch_a | feed glitch rising past 0.35 once | natural tail/black cut | -18 |
| cctv_glitch_b | feed glitch rising past 0.8 once | natural tail/black cut | -17 |
| cctv_signal_dead | black cut | natural tail, stop before wreck | -15 |
| warning_chime | smoke starting at pilot once | natural tail | -14 |
| alarm_emergency | alarm turning on | loop; stop black cut, 100 ms fade if possible | -13 |
| power_flicker | existing feed glitch ramp onset or alarm turning on, once | natural tail | -18 |
| electrical_short_a | smoke starting at pilot, A/B | natural tail | -19 |
| electrical_short_b | smoke starting at pilot, A/B | natural tail | -19 |
| initial_hull_strike | first camera shake event, once | natural short tail | -10 |
| hull_stress_groan | alarm turning on, once, optional | natural tail | -13 |
| pressure_hiss | smoke starting at pilot | loop; stop black cut with 100 ms fade | -20 |
| impact_secondary | later separate camera shake only, optional | natural tail/black cut | -12 |
| crash_primary | white flash once, major crash | natural decay; cut black if needed | -7 |
| crash_scrape | later separate shake only if appropriate, prefer instead of secondary | natural tail/black cut | -13 |
| glass_break | white flash optional, low level | natural tail/black cut | -17 |
| debris_scatter | white flash optional, low level | natural tail/black cut | -19 |
| debris_settle_a | wreck switch, A/B | natural tail | -22 |
| debris_settle_b | wreck switch, A/B | natural tail | -22 |
| damaged_vent | wreck switch | loop; lower on unknown-voice fade; stop before title | -22 |
| wreck_spark_a | wreck switch optional A/B | natural tail | -24 |
| wreck_spark_b | wreck switch optional A/B | natural tail | -24 |
| stunned_ring | wreck switch, optional | fade naturally, lower on unknown-voice fade, stop title/skip | -27 |
| breath_stunned | wreck switch, optional **non-vocal mechanical vent substitute** | natural tail, lower on unknown-voice fade | -25 |
| heartbeat_soft | wreck switch, optional; only if appropriate | loop; fade on unknown-voice fade, stop title | -28 |
| title_hit | title card start | natural decay, stop title end | -15 |
| music: descent | CAM 05 HULL PORT descent | finite 24 s bed; natural fade or fade 500 ms at cargo/dialogue, whichever occurs first; never restart automatically | -19 |
| music: title | title card start | natural tail, stop title end | -16 |

## Performance and QA
PCM16 48 kHz: mono = 96,000 B/s, stereo = 192,000 B/s, excluding header. Load only current/preloaded cinematic assets as appropriate; cap transient voices to 8–12 at a time, prioritizing warning, crash and title; limit loop count to current beds, no lingering duplicates. A/B alternatives mutually exclusive. Size of all masters and largest assets provided in manifest and handoff; compressed optional conversion by Claude, not supplied. Raw decoded memory roughly PCM data size if all resident; runtime mixer/decoder/import overhead and CPU unmeasured. Load before action rather than during white flash. Actual 30 FPS / 33.3 ms frame-time target on Adreno X1-45 is not verified. Compare A/B/C test build without D and same build with D on same device/settings (median, p95 frame time, worst drop, memory). Do not alter global quality settings. Test stereo and mono headphones and laptop speakers, normal play, fast and slow subtitle advance, each camera cut, alarm, flash, black cut, wreck, unknown-voice fade, title, skip from every beat, pause/resume, replay, mute and lower master.
 
Report PASS/PARTIAL/FAIL; actual audible source quality, loop continuity, level balance, scene trigger matches; any missing hook or cue disabled; clipping, unexpected human-like sounds, hard cut clicks, unwanted audio carryover and FPS. If human-like sound is detected, withhold that file (especially the non-vocal airflow substitute); no replacement voice or speech authorized. Pending Mitchell approval after field test. Stop before Batch E and do not touch normal game.
