# Handoff for ChatGPT: opening cinematic, Stage 2 (Outer Corefall: Second Earth)

Date: 2026-12-28. Written by Claude for Mitchell to paste into ChatGPT.

## Approval
Mitchell approved the Stage 1 look (storyboard, style bible v1) and the sound plan v1 on Dec 28. Stage 2 may start. Same rules as before: you make images, textures, audio and written specs only. You never edit the repo, any game file or any setting. Claude alone installs, builds, tests and commits. Do not edit the tool repos. Every delivery is files plus a handoff entry (name, version, bytes, SHA-256, dimensions or duration, what it replaces, proposed install path). New files only; nothing replaces an existing file. Originals only.

## Two holds (do not work on these yet)
1. Voice clips. The scene dialogue is being rewritten (shorter, slangier, with a family-safe version of each line) and Mitchell has not approved the new wording yet. Mitchell also keeps a voice recording app (Voice Booth) for game voices, so he has not decided between recorded and generated voices. Do NOT audition or generate any voice until Mitchell says so. Everything else in the sound plan goes ahead.
2. Anything in the Test World or normal game. You only deliver files. Claude will add a way to preview the opening from the Test World menu and field-test each batch before anything reaches Start Game.

## Claude's answers to your Stage 1 questions

### Audio that exists today
- The cutscene has NO audio at all: no ambience, no music, no voice, no sound on camera cuts, alarm or crash. Nothing to match; everything is new.
- Game sound in the repo: 40 small .ogg files in assets/audio/sfx (guns, impacts, cloth, creature, thuds), about 560 KB total, used only by the gun and combat code. None are used by the cutscene. Do not copy or reuse them.
- Engine audio setup: only the default Master bus. One setting exists, a master volume slider (0 to 1, default 0.8). There are NO separate music, effects or dialogue volume settings and no extra buses. Pause stops the game's sound with the game. I cannot promise "respects the music and SFX sliders" because those sliders do not exist yet. Claude will add Music, Effects and Voice buses and sliders later if Mitchell wants them; design your mix levels as relative values to a single master for now.
- Formats: Godot plays .ogg and .wav. Deliver WAV 48 kHz 16-bit as planned; Claude converts to .ogg for the game if size matters.

### Hooks Claude can use in the cutscene (scripts/opening_scene.gd, scripts/cutscene.gd)
The scene is a script that runs top to bottom with waits. Claude can fire a sound at any of these points:
- each camera cut (CAM 01 CABIN, 03 COCKPIT, 05 HULL PORT, 04 CARGO) and the moment the security overlay is switched on or off
- start and end of every subtitle line (the scene knows the speaker name; a subtitle ends on time or when the player presses Space, E or click)
- smoke starting at the pilot, the alarm turning on (red pulsing lights), the white flash, camera shake, the feed glitch (a 0 to 1 amount that ramps up), the black cut, the "wreck" switch (crew thrown to the floor, heavy smoke), the fade for the unknown voice, the title card start and end
- skip (Enter), which ends the scene at once: Claude will stop every loop and cut every sound on skip, pause and scene end
Not available without new code: sound that follows a camera move by itself, any lip sync, any voice volume setting.

### Visual inventory (what each texture is, exact sizes now)
All shuttle textures are PNG files in assets/textures/shuttle/. Boxes get the texture tiled in world space, so keep each one seamless. "Face" means the whole picture is shown once on a door or screen.
| Role | Current file | Size now | How it is used |
|---|---|---|---|
| Walls, ceiling, floor strips, bulkhead, cargo panels | wall.png | 1020 x 750 | tiled (0.8 per metre), tinted cream or grey in code |
| Floor and cargo grate | grate.png | 420 x 390 | tiled (1.0 per metre) |
| Bench seats | seat.png | 540 x 960 | seat faces |
| Cargo bags | bag.png | 1040 x 720 | bag faces |
| Cockpit door, exit door | door_cockpit.png 450 x 630, door_exit.png 465 x 885 | face |
| Windshield and cockpit porthole (stars) | star_porthole.png | 465 x 540 | face, glows |
| Cockpit screens | screen_left 240 x 180, screen_radar 420 x 210, screen_right 240 x 224, screen_top1 330 x 192, screen_top2 321 x 201 | face, glow at 55 percent |
Outside the windows: assets/textures/outer/planet.jpg 1344 x 756 (E2 from orbit, one big panel), earth.png 512 x 512 (E1), moon.png 256 x 256, cliff.png 2080 x 780 and grass.png 920 x 340 (the crater floor and rim that rises during the descent).
There is no separate crash-damage texture. After the crash the game only darkens the same materials by half and adds smoke and fog, so damage is new work for you.
Character files (hale, park, pilot, lena, dario, mae .glb): I checked Hale only. He has 24 materials: 4 are textured (shared clothing or skin images) and 20 are plain colors. The image files carry identical sizes across the crew (for example hale_0.png, lena_0.png and dario_0.png are the same 2,150,372 bytes), so the clothing and skin textures are shared between characters. Do NOT make new character textures: a recolor in the texture would change every character. Give each crew member a set of color values (hex) for their plain-color materials and a tint for the shared ones; Claude applies them as material tints per character in the scene only, and checks the fit on the real models first.
Cockpit obstruction (bright diagonal): not diagnosed yet. Candidates are the bright glowing top screens (tilted 25 degrees, close to the camera) and the glowing windshield, or the steel console edge catching light. Claude fixes it in code or by a small camera nudge at install time. You only need to make the screen faces and the windshield picture readable without being blindingly bright.

### Test and isolation
The opening plays only from Start Game right now. Claude will add a Test World menu entry "Play opening" so every batch can be tried without touching a normal playthrough. Mitchell watches and judges by eye; FPS is checked by Claude before the next batch.

## What to deliver (Stage 2)
Work in batches. Deliver each batch as its own zip with a handoff entry, then stop and wait for Claude's field-test result before the next batch.

### Batch A: cabin and cockpit textures and palette
1. Replacement textures for every role in the table above (new names, for example oc_shuttle_wall_v1.png), same pixel sizes or up to 1024 on the long side, seamless where tiled, no baked text on screens or doors, no baked grade or directional shadows. Painted style from the Stage 1 style bible (P01 to P20).
2. Crash-state versions (soot, scorch, scratches, dents painted on the seams) for wall, grate and seat, and one for the bags. Same sizes. Claude swaps them in at the crash.
3. Atlas plan if some can share a sheet; say what each costs in memory.
4. Per-crew color sheet: hex values for plain-color materials and a tint for the shared textured ones, for Hale, Park, Pilot, Lena, Dario and Mae (Stage 1 cues), plus the small mission motif as a loose 256 x 256 PNG with transparency for Claude to try on a chest area (only if it fits; drop it if it does not).
5. Screen faces that look functional and blank: blue and cyan shapes, amber warnings, dark inactive areas.

### Batch B: outside
1. E2 from orbit panel, 2688 x 1512, same crater composition as planet.jpg (a crater planet with a purple glowing rim and sparse lime veins), seamless nothing needed. Painted, not photographic.
2. E1 (512 x 512) and moon (256 x 256) refreshed to match the panel.
3. The crater floor and rim as it rises during the descent: refreshed cliff (2080 x 780) and grass (920 x 340) strips in the same style. Keep the current aspect ratios.

### Batch C: overlay, effects, title
1. Exact overlay recipe at 1920 x 1080: font names (free fonts only, and say how Claude gets them), sizes, colors, positions, the REC dot timing, scanline opacity, tint, noise, the glitch recipe as a table of amount versus effect. The current look to match or improve: green-grey tint scaled by a 0 to 1 "tint" number, scanlines, camera name, blinking REC, time stamp "E2  SPRING  DAY 01 hh:mm:ss".
2. Subtitle panel and name plate styling (up to two lines, compact, readable over bright and dark).
3. Title card: layout, fonts, colors for OUTER COREFALL / SECOND EARTH. Claude builds the exact text in the engine; the picture is a reference.
4. Effects table: spark color and size, light and heavy smoke colors, the flash, alarm reds, dust. Colors and sizes only; particle counts stay small.

### Batch D: sound effects and music (no voice)
1. The 46 SFX from your plan, each as oc_open_sfx_<id>_v1.wav, loops edited seamlessly, one-shots with natural tails. Mono for placed sounds and stereo for ambiences.
2. The two music cues from your plan (descent loop or bed, 5 to 10 second title sting).
3. A cue table Claude can follow: which scene event starts each sound, which stop, what fades, in the event names from "Hooks" above, plus relative levels in dB against one master.
4. Rights note for each file: made from scratch, no samples of existing recordings.

### Batch E: voice (HELD, see top)
Nothing yet.

## Constraints that still apply
- Same shots, same timing, same seating, same dialogue, same controls. Skip, subtitle advance and pause behavior do not change.
- Characters keep their full detail. Everything else stays medium detail, with shared atlases of 512 or 1024 and no new normal or roughness maps. The target is 30 FPS on Mitchell's Qualcomm Adreno X1-45 laptop (Windows on ARM). Say the cost of everything you add.
- Do not put readable text on screens, doors or cargo.
- If a file is missing from this inventory, ask for it as a paste-ready list instead of assuming.

## First reply
Start with Batch A. In your first message list any question you have for Mitchell (do not guess), then deliver the batch.
