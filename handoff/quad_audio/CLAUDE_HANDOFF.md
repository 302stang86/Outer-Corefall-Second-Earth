# Outer Corefall — Quad Audio Overhaul
## Claude implementation handoff | Test World only | v1

### Objective
Replace the existing lightweight, marble-like collision sound and unconvincing driving/idle audio with a layered, realistic gasoline-powered utility ATV sound system. It should communicate vehicle mass, engine load, terrain, suspension reaction and accident severity. The quad carries two riders (main character and companion Shela). Preserve the existing handling, inertia, drift, wheel lift, suspension, rollover, ejection/ragdoll, NPC collision and recovery systems. Audio must respond to these systems, not change them.

## 1. Before editing
- Inspect the current quad scene, controller, physics implementation, collision signals, terrain material lookup, rider state, camera/listener, existing audio bus layout, and Godot version/renderer. Identify exact files and events to reuse. Do not assume the quad is a VehicleBody3D if it uses another implementation.
- Locate and audition existing quad audio. Identify whether the weak crash is caused by a poor source sample, wrong gain/pitch, duplicate events, missing bass/secondary layers or attenuation.
- Work in Test World only. Do not alter production, saves, quests, asset IDs, inventory or vehicle statistics. Make a reversible checkpoint using the existing project workflow.
- Download source files from the links below, verify current licensing on the source pages, and audition them before deciding what to use. Record provenance and any edits in a source manifest. Do not scrape unrelated sites or introduce noncommercial-only audio.
- The included 53-entry asset manifest is a proposed production target, not a list of already-created recordings. Prioritize the essential sounds first. Report any unavailable or unsuitable source instead of silently substituting synthetic beeps or marble-like effects.

## 2. Audio source shortlist
These were identified as CC0 recordings in the prior research; verify the license and availability before importing. The source descriptions were reviewed, but the files were not auditioned, downloaded or supplied in this package.

| Source | Intended use | Link |
|---|---|---|
| Quad Bike_ATV Engine.wav — Alex_hears_things | ignition and engine revs, primary engine source | https://freesound.org/people/Alex_hears_things/sounds/379915/ |
| ATV foley & drive in woods — CS279 | driving, shifting, engine loops/foley if usable | https://freesound.org/people/CS279/sounds/315967/ |
| Motorcycle Startup and Idle — brucehep | fallback idle only if matched to ATV timbre | https://freesound.org/people/brucehep/sounds/724080/ |
| Car Tires Start and Stop on Gravel Shoulder.wav — UnplugTheFridge | gravel starts/stops, braking and skids | https://freesound.org/people/UnplugTheFridge/sounds/529225/ |
| Heavy Metal Thud on Ground — 7of9Designs | low chassis impact, suspension bottom-out | https://freesound.org/people/7of9Designs/sounds/640204/ |
| snd_metal_smash.wav — gristi | moderate/severe structural impact layer | https://freesound.org/people/gristi/sounds/562198/ |
| Car Crash — squareal | optional severe impact source; omit glass if possible | https://freesound.org/people/squareal/sounds/237375/ |

The shortlist does not cover every required material or condition. Seek additional licensed recordings for missing sounds; report gaps. Prefer real ATV recordings over sports-car, electric vehicle, or unrelated motorcycle recordings. Do not use a car crash recording unmodified if it contains prominent windshield glass, airbags, horns or explosions.

## 3. Sound construction and import
- Edit clean segments from original recordings; keep raw originals separately outside runtime assets.
- Prefer comparable engine recordings from a single real ATV for idle, low, mid and high RPM. Engine sound should be chunky and mechanical, with believable exhaust texture, not a high-pitched buzz.
- Use short crossfades at loop seams, remove clicks, and audition each loop continuously for at least 20 seconds. Do not loop a whole drive-by recording or include a repeated gear change inside a steady loop.
- Create 3–4 clearly distinct structural impact variations per severity class. Use a low solid thud with secondary metal/plastic resonance, not a single high-pitched ping. Preserve transients; avoid clipping or excessive bass boosting.
- Target mono 48 kHz PCM WAV for positional sources; retain stereo only for a justified listener-local or environmental layer. Use existing Godot import conventions as appropriate. Mark actual loops as looping; one-shots must never loop.
- Start with 100–250 ms RPM crossfades; use modest pitch variation (roughly +/- 10–15% within each RPM band), not octave-wide shifts. Random impact pitch variation roughly +/- 5% is a starting point. Tune by ear.
- Store proposed files under the existing audio asset convention (example: res://audio/vehicles/quad/). Keep stable asset names, human-readable metadata and device-volume settings.

## 4. Runtime architecture
Integrate into the existing quad rather than replacing its scene. Suggested node layout (adapt names to the project):

VehicleAudioController
  EngineIdle, EngineLowRPM, EngineMidRPM, EngineHighRPM
  EngineLoad, EngineOneShot, Exhaust
  TireSurface, TireSlip, Suspension, Brakes
  CollisionImpactPool, ChassisRattle, Scraping, Wind

Use positional AudioStreamPlayer3D for vehicle and contact sources. Wind can be listener-local if appropriate. Route to the existing SFX bus or a dedicated vehicle sub-bus if compatible, respecting master/SFX settings. Use a small reusable pool for contact one-shots; never instantiate unlimited players per collision. Both riders hear the same vehicle engine, not duplicated stacks. Keep one active listener and validate both on- and off-vehicle listening.

### Inputs (derive from existing systems)
- engine_on, current RPM (or estimated RPM), throttle, motor load, actual linear velocity, signed forward velocity, angular velocity, grounded wheel count, tire slip, wheel surface, brake state, suspension compression and compression rate, collision impulse/relative velocity, contact point/normal, collision material, rollover and accident events.
- If the existing implementation has no RPM, derive an audio-only proxy from throttle, wheel angular speed/gear if present, and load. Smooth it independently. Do not add fake RPM to vehicle physics or rebalance torque.
- Crossfade adjacent engine bands. Use constant-power fades or equivalent with volume expressed in dB correctly. Avoid all layers playing full volume simultaneously. Start loops once when the engine starts (or on activation), update their mix continuously, and stop on actual shutdown. No restarting a loop every frame.

### Desired behavior
| Condition | Audio response |
|---|---|
| Starting | Starter followed by ignition and idle, only once per real start. |
| Stationary, engine running | Deep slightly irregular idle remains clearly audible. |
| Low/mid/high throttle | Blend into proportional engine growl and exhaust. |
| Uphill/load | Heavier strained tone, even at modest movement speed. |
| Downhill/coast | Lower load and engine tone while rolling/tire sound continues. |
| Releasing throttle | Smooth engine RPM fall; occasional subtle exhaust pop if appropriate. |
| Braking/reverse | Brake and slip sound based on actual braking/slip; engine follows signed motion and RPM. Do not jump immediately from forward to reverse sound. |
| Wheelspin | RPM rises and tire/terrain skid audible despite low ground speed. |
| Airborne | No ground rolling/skid; engine can flare under throttle and unloading. |
| Landing | Compression/landing thud and chassis rattle based on contact and severity. |
| Shutdown | Play shutdown once; engine loop fades to silence. |
| Dismount | Follow current engine-running state; positional audio continues if engine remains on. |
| Flipped/reset | Follow existing engine and recovery states. Reset is not a new collision; do not emit phantom impacts. |

## 5. Tires, suspension and environment
- Crossfade tire rolling loops as terrain changes; grass rustle, loose dirt rumble, gravel crunch, hard-surface rolling. Scale by grounded wheel count and speed, not throttle alone.
- Tire slide volume reflects lateral/longitudinal slip and surface. Hard surface may squeal; dirt/gravel should skid and scatter, not sound like asphalt.
- Braking is heard when actual braking/deceleration warrants; modest braking not full screech.
- Play individual bump/creak sounds based on suspension compression rate, with separate heavy bottom-out / touchdown events. Avoid continuous thuds on flat terrain. Wheel lift should reduce tire contact layers as wheels unload.
- Engine, wind and chassis rattle grow appropriately with actual speed or load; off-road roughness increases rattling.
- Scraping is a sustained contact loop while sliding against ground or a solid object; fade it out once contact/sliding ceases. Avoid leaving stale loops audible.

## 6. Impact processing (critical correction)
The collision must feel heavy. Combine three or four layers for a meaningful impact:
1. Primary low/mid-frequency mass thump.
2. Structural metal/frame/plastic crunch or rattle depending on severity.
3. Contact material layer (concrete/rock, metal, wood/tree, dirt, fence, character).
4. Secondary movement as appropriate (debris, scraping, suspension rattle).

An oblique scrape at top speed must not automatically sound like a head-on crash. Use pre-contact relative velocity projected along the contact normal, physics contact impulse where available, and sudden velocity loss. Use prior frame impact inputs if needed because post-contact speed may already have dropped. Mass/impulse interpretation must match actual controller units; do not double count velocity and impulse. Exclude normal resting tire contact and ordinary suspension bumps from the severe crash classifier.

Suggested audio calibration only (NOT damage, ejection or physics changes): tune against existing quad top speed and recorded crash metrics. Initial candidate normal-impact speed ranges: below ~1 m/s ignore routine contact unless a meaningful discrete impact; 1–3 m/s low; 3–7 m/s medium; above 7 m/s high. Adjust in playtesting; treat relative normal speed as an initial proxy, not universal crash truth. Material and glancing angle matter. The existing accident system remains authoritative for rider ejection and damage.

| Condition | Required result |
|---|---|
| Light bumper tap | Short solid knock; optionally subtle rattle, no catastrophic crunch. |
| Moderate direct collision | Heavier thud + short structural crunch + surface layer. |
| Severe direct collision | Strong broad impact, metallic deformation-like texture and brief secondary debris/rattle. Avoid explosions unless game already triggers one. |
| Rollover/barrel roll | Distinct impacts at actual successive contact points. No pre-recorded crash sequence playing irrespective of motion. |
| Tree / fence | Solid wood hit; snapping only appropriate to damage/visual break event. |
| Rock / concrete | Hard thud/grind with material grit. |
| Metal pole | Heavy metal clang over low thud, short resonance rather than a marble ping. |
| Ground | Muffled heavy earthy thud, scrape if sliding. |
| NPC contact | Separate dull non-graphic impact triggered with the existing hit/ragdoll event; no metallic crash unless the quad also strikes metal. |

Deduplicate overlapping callbacks, use per-contact/body grouping and a configurable 150–350 ms starting debounce window for repeated near-identical impact reports. Permit genuinely distinct high-energy roll contacts; no sound spam every physics frame. Scale gain/intensity smoothly by measured severity, select variants without instant repeats and spawn at contact point when practical. Do not trigger secondary physics/damage/ragdoll from audio callbacks.

## 7. Performance and mix
- Use capped playback voices (starting budget: 4 engine bands crossfading, max 2 at meaningful gain in steady state; 2–4 other active loops according to state; small 4–6 voice impact pool). Tune from profiling, not a hard universal budget.
- Use reusable players and shared audio resources; avoid per-frame allocations, repeated loads, repeated creation of nodes or independent duplicate engine stacks for Shela and MC.
- Use distance attenuation and practical max range, reduce or pause inaudible distant loop work as appropriate; do not abruptly restart an audible engine when listener crosses a distance cutoff.
- Mix start at conservative levels; monitor peaks on the vehicle bus and master, preserve dialogue, footsteps and UI feedback. Avoid hard clipping in repeated collision/roll scenarios.
- Prefer moderate crossfades, consistent source loudness and naturally different collision variants. Avoid excessive compression, artificial sub-bass, forced tire noise when airborne or loud constant exhaust pops.
- Profile baseline and after changes in identical Test World scenes and record FPS/frame time, audio voices and audible behavior. If regression appears, reduce redundant layers before altering physics.

## 8. Staged implementation
Stage 1: inspect existing code, acquire and audition real ATV clips, prepare seamless idle/drive loops, acceleration/deceleration, basic tire gravel/dirt, suspension, collision severity and material layers. Test and capture evidence.

Stage 2: refine wheelspin/brake/drift, load/uphill audio, ground scrape, rollover contacts, additional surfaces, distance mix and variation. Add advanced features only after Stage 1 is confirmed. The full 53-file list is an asset target, not an instruction to add 53 concurrent voices or fabricate sounds for missing source clips.

## 9. Field test acceptance checklist
- [ ] Engine startup/shutdown play exactly once.
- [ ] Idle is audible, plausible, and seamless with stationary quad and both riders.
- [ ] Acceleration/coasting transitions are gradual; no obvious abrupt loop boundaries.
- [ ] Wheelspin, uphill load, downhill coasting, braking then reverse sound distinct and appropriate.
- [ ] Grass/dirt/gravel/hard surface sounds change without clicks.
- [ ] Small bumps produce light suspension movement; large jumps produce stronger touchdown/bottom-out.
- [ ] Head-on metal pole crash feels heavier than a light tap and lacks the old marble ping.
- [ ] Moderate/severe impacts noticeably differ; a high-speed glancing hit is not treated as a head-on crash.
- [ ] Tree, concrete/rock, metal, dirt, and NPC impacts use appropriate sound layers.
- [ ] Rollover plays distinct real ground contacts without spam; scraping stops when motion stops.
- [ ] Ejection, dismount, reset and engine-off conditions do not leave stuck/duplicated loops.
- [ ] No clipping, excessive loudness or loss of dialogue intelligibility.
- [ ] Main character, Shela and NPC handling/ragdoll/vehicle recovery function exactly as before.
- [ ] No material sustained FPS/frame-time regression in equivalent before/after test.
- [ ] Test World only; production and unrelated systems untouched.

## 10. Required return from Claude
List modified files/scenes and audio events connected; asset-by-asset source/license and processing notes; unavailable or substituted sounds; tuning values; test results including performance baseline/comparison; short recording of idle, acceleration, bumps, braking/drift, light hit, severe hit and rollover. Report unresolved issues honestly. Do not promote changes beyond Test World without separate approval.

The accompanying CSV can be used as the acquisition/build checklist. No actual audio is included in this handoff; source downloads and auditioning remain necessary. Thresholds and budgets are proposed tuning defaults, not approved changes to gameplay.
