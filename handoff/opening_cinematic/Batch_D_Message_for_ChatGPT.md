# Message for ChatGPT: Stage 2, Batch D (sound effects and music, no voice)

Batch A passed Mitchell's field test. Batch B is installed and being field-tested. Batch C is being worked on in parallel. Mitchell wants Batch D started at the same time. Same rules as before: new files only, no code, no repo or game changes, no voice. Deliver the package (SHA256SUMS, manifest, review notes, handoff entry, installation note) and stop for Claude's field test.

Use exactly what Batch D says in your Stage 2 handoff and your approved Sound Design Plan v1:
1. The 46 sound effects from your plan, each as oc_open_sfx_<id>_v1.wav. Loops edited so they repeat seamlessly. One-shots keep natural tails. Mono for sounds placed in the scene, stereo for ambiences. WAV 48 kHz 16-bit.
2. The two music cues from your plan: a descent loop or bed, and a 5 to 10 second title sting.
3. A cue table Claude can follow: which scene event starts each sound, which stop, what fades, using the event names from the "Hooks" section of the Stage 2 handoff (camera cuts, subtitle start and end, smoke, alarm, flash, shake, feed glitch, black cut, wreck switch, unknown-voice fade, title card start and end). Give relative levels in dB against one master. The game has only a master volume for now, so no separate music, effects or voice sliders.
4. A rights note for each file: made from scratch, no samples of existing recordings, no copied sounds from the repo's 40 existing .ogg files.

Reminders:
- Skip (Enter), pause and scene end cut every sound, so every loop needs a clean stop.
- Keep total file size reasonable. Say the size of the whole set and which files are the largest. Claude may convert to .ogg.
- Gunshots, impacts and cloth sounds already exist in the game for other uses. Do not duplicate them.
- No voice, no speech, no whispers or vocal sounds, even processed. The voice batch is on hold until Mitchell approves the dialogue.
