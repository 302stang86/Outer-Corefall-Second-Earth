# Handoff for ChatGPT: stylize the opening shuttle crash scene (Outer Corefall: Second Earth)

Date: 2026-12-28. Written by Claude for Mitchell to paste into ChatGPT.

## Your role and rules (same as every handoff)
- You make images, designs, textures and written specs only. You never edit the repo, any game file or any game setting. Claude alone installs, builds, tests and commits.
- Do not edit the three tool repos (CB-assetslow, CB-human, CB-monster, CB-equipment). Characters and animals come from the tool repos and are not rebuilt.
- Every image or document you make is saved as a file. Every delivery comes with a handoff entry listing: file name, version, bytes, SHA-256, dimensions and format, what it replaces (nothing, new files only), and the proposed install path. Complete files only, no partial diffs.
- Originals only. No copied art, no brand or studio looks, no real logos.
- Mitchell does not build textures. If something is missing, ask for it as a paste-ready list instead of assuming.
- Anything you make is tried in the Test World first. Nothing changes the normal Start Game until Mitchell approves.
- Imperial units in written notes (the game itself uses metres internally; give both where it helps).

## What this is
The game opens with a cutscene: a crew shuttle descends to the planet E2 (Earth is E1, the home world), is shot down, and crashes. The whole flight is shown through the shuttle's own security cameras, so the picture has a security-camera look on top of the 3D scene. After the crash the camera feed dies, we are on the floor of the wrecked cabin, a voice says "Hey. Stay with me. You okay?", the screen fades, and the title card "Outer Corefall: Second Earth" appears. Then the game goes to the wake-up scene in Shela's house.

Mitchell wants this scene stylized to match the rest of Act 1 (the Painted Frontier direction already approved), and wants it to look good, not just recolored.

## Read these first (already in the repo's handoff folder)
- handoff/painted_frontier/Test_World_Painted_Frontier_Art_Direction_v1.md (the active art direction: muted hand-painted, semi-realistic, strong readable shapes, not cartoon)
- handoff/painted_frontier/HANDOFF_entry_2026-12-24_painted-frontier-ef-shuttle-plants.md (you already made the outside hull plates, dark burnt plates, cloth bag and crate textures; reuse the palette)
- handoff/Test_World_Painted_Equipment_Art_Direction_v1.md (clothing look)
- handoff/Art_Style_Conversion_Handoff_for_ChatGPT.md (detail rule, see below)

## Detail rule (decided by Mitchell)
- Characters (the crew: Hale, Park, Pilot, Lena, Dario, Mae) keep full current detail, shapes, skeletons and animations. They get the new look through palette, materials and shading only.
- Everything else (cabin, cockpit, seats, props, the planet and sky) is medium detail. "Medium" is never an excuse for blocky or placeholder stand-ins: simplify materials first, geometry only where it is invisible.
- The laptop target is 30 FPS (Qualcomm Adreno X1-45, Windows on ARM). Keep textures to shared atlases of 512 or 1024, few materials, no normal or roughness maps unless you justify them. Say what each texture costs.

## How the scene plays (beat sheet, in order)
All shots are fixed security cameras with slow moves. Total length is roughly 90 to 120 seconds depending on reading speed (estimate, not measured). Enter skips the whole scene, Space/E/click advances a subtitle.

1. Black, fade in. CAM 01 CABIN: wide shot down the passenger cabin from the rear, slow drift toward the front. Crew seated: left bench Lena, the player character (not shown, no model), Dario. Right bench Mae, Hale, Park. Two empty seats on the right bench.
2. CAM 03 COCKPIT: over the pilot console looking back at the pilot, slow push in. Pilot (intercom) says the descent line.
3. CAM 05 HULL PORT (a camera on the outside of the hull, almost no green tint so colors show): E1 hangs in a dark starry sky, the crater rim glows purple below. About 7 seconds, no dialogue.
4. CAM 04 CARGO: a black tactical case lashed down at the rear with bags. No explanation. About 5 seconds.
5. CAM 01 CABIN again: a long slow sweep along the right bench while Hale and Park talk (jokes about the "mining device", never the word weapon).
6. CAM 03 COCKPIT: smoke starts at the pilot's side, the pilot swears and shouts to hang on.
7. CAM 01 CABIN: the alarm. Cabin lights go red and pulse. Crew are thrown around, the feed shakes, tears and glitches, a flash, then black.
8. After the crash there is no camera overlay. We are on the floor of the wrecked cabin looking down the aisle: crew on the floor, heavy smoke, sparks, red light. Slow creep forward. Fade toward black while the unknown voice speaks.
9. Black. Title card.

## Security-camera look (currently built in code, restyle the design, keep the idea)
Present now: green-grey tint (strong on cabin and cockpit cams, almost none on the hull cam), scanlines, camera name top left ("CAM 01  CABIN", "CAM 03  COCKPIT", "CAM 05  HULL PORT", "CAM 04  CARGO"), a blinking red REC dot, and a running time stamp "E2  SPRING  DAY 01  hh:mm:ss". Glitch and tearing as the feed dies. Cinematic black bars and a color grade are always on. Subtitles with a name plate at the bottom. The title card uses a large accent-colored font (about 64 pt).
Design for me: the exact tint, scanline and noise recipe, the overlay font and layout, the REC dot, the glitch look, and the subtitle and name plate styling (must stay readable over bright and dark shots; text is short, 1 to 2 lines).

## What exists now (inventory)
Cabin and cockpit (scripts/shuttle_interior.gd, built in code from boxes and cylinders, mapped with a few textures):
- Cabin: 3.2 m (10.5 ft) wide, 2.4 m (7.9 ft) tall, passenger section 7.8 m (25.6 ft) long (cockpit door at the front, rear wall at the back). Four round portholes on each side. Floor strips with grate. Metal wall panels, benches with chrome frames, rubber and seat fabric, overhead light strips, an exit door on the right rear, cargo area at the rear with bags and a black case, a bulkhead with a cockpit door.
- Cockpit: behind the bulkhead, about 4.6 m (15 ft) long. Pilot seat on the right of center, console with left, right, top and radar screens, glowing status lights.
- Existing texture roles in assets/textures/shuttle/: wall, grate, seat, bag, door_cockpit, door_exit, star_porthole, screen_left, screen_right, screen_top1, screen_top2, screen_radar (PNG). Screens glow and must stay functional-looking with no baked readable text.
- Crash state (same set, damaged): torn panels, debris, sparks, heavy smoke (grey-red), tinted-down materials, flickering red emergency light, deeper fog.
- Effects: light dust in the cabin, spark bursts, light smoke and heavy smoke particles, a white-orange flash, camera shake.
Outside the windows:
- Dark sky with about 320 stars.
- E1 (Earth) as a painted disc with a small moon (assets/textures/outer/earth.png, moon.png).
- The planet E2 seen from orbit as one big painted panel (assets/textures/outer/planet.jpg, 1344 x 756) in front of the hull camera, swelling slowly during the descent.
- The crater floor with its glowing purple rim rises toward the window as the shuttle descends (assets/textures/outer/cliff.png, grass.png).
People: six GLB characters on Mitchell's PC (hale, park, pilot, lena, dario, mae), seated with a sit-idle, then thrown to the floor in a "defeated" pose after the crash. The player character is not shown during the flight.

## Dialogue in the scene (current wording, pending Mitchell's review; do not rewrite it)
- Pilot (intercom): "Folks, starting our descent into E2. Local time is whenever. Keep your trays up and your expectations low."
- Hale: "Everyone clear on the plan? We test it, approve it, go home. Nobody says the word weapon."
- Park: "I wasn't gonna say weapon. I was gonna say badass gun that happens to mine."
- Hale: "Park!"  Park: "Fine... Mining device."  Hale: "Try not to break it before lunch this time."
- Pilot: "Oh shit! Hang on!"
- Unknown voice: "Hey. Stay with me. You okay?"
The tone is dry, funny, human, then sudden. The look should match: the cabin starts calm and a little worn, then everything goes red.

## What I need from you
1. A style bible for this scene only: palette (hex, 12 to 20 colors) split into five lighting states: calm cabin, descent (planet glow through ports), alarm (red pulse), crash (flash, smoke), after the crash (dark, red, smoke). Light and shadow rules, how metal, fabric, rubber, glass and screens are painted, what the security-camera filter does to the palette.
2. Texture plan with sizes and budget, then the textures: cabin wall panels, floor grate, seat fabric and frame, ceiling and light strips, cockpit console and the five screens (blank functional faces, no text), exit and cockpit doors, cargo bags and the black case, plus damage versions (scorched, torn, dented) for the crash state. Seamless where they tile. Tell me which can share an atlas.
3. The outside: a painted E2-from-orbit panel (2688 x 1512, double the current size, the crater visible with its purple glowing rim), E1 and moon discs, a star field plan, and a plan for the crater floor and rim as it rises toward the camera. Keep E2 and E1 recognizable and consistent with the Act 1 crater look.
4. Crew: palette and material notes per person for the six crew members (uniform or work clothes, what is on them after the crash: soot, torn cloth). Materials and palette only, no new geometry. Tell me if any needs a texture swap.
5. Security-camera overlay and title card design (see above), with exact colors, fonts (free fonts only), sizes in pixels at 1920 x 1080, and the glitch recipe.
6. Effects look: spark color and size, smoke colors (light and heavy), flash color, alarm red values, dust.
7. A storyboard: one concept image per beat (about 9 images, 1536 x 1024) so Mitchell can approve the look before textures are made. Do this first and stop for his approval before step 2 onward.
8. Production order for Claude as small test batches (for example: cabin interior and crew palette first; field test; then the outside; then the overlay and effects). Claude checks FPS after each batch.
9. A per-asset checklist table: name, file Claude must produce or install, atlas, size, status.

## Order of work
Stage 1: items 1 and 7 (style bible and storyboard) only, then STOP and wait for Mitchell. Stage 2, after he approves: items 2 to 6, 8 and 9.

## Things not to change
Shot list, timing, camera positions and moves, seat layout, who sits where, the dialogue, the cabin dimensions, how long each beat lasts, and the cutscene's skip and subtitle controls. This pass changes how it looks, not what happens.

## Open questions for Mitchell (list them in your first reply, do not guess)
- Keep the green-grey security-camera tint, or make it a warmer, more painted version of the same idea?
- Should the crew be in matching uniforms or mixed work clothes? (Today they use their normal character looks.)
- How damaged and dark should the crash aftermath be (readable and moody vs. very dark with just red light)?
