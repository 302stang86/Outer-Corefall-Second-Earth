# Message for ChatGPT: Stage 2, Batch E (voices, family-safe version only)

Batches A to D are delivered and installed. Mitchell has now released the voice hold with these decisions:

1. Make the voice files for the FAMILY-SAFE version of the opening dialogue only. Mitchell will record the normal (cussing) version himself later in his Voice Booth app, so do not make or audition normal-version audio.
2. The wording below is the new short dialogue ("Dialogue Pass 1"). Mitchell has reviewed the normal version only partly, so a line may still change. Deliver the files anyway. A changed line will be redone later.
3. Same rules as before: new files only, no code, no repo or game changes. Claude alone installs and tests. Deliver the package (SHA256SUMS, manifest, review notes, handoff entry, installation note) and stop for Claude's field test.

If you cannot produce real speech audio, say so plainly and deliver nothing. Do not fake it with tones, vocoded noise or robotic placeholder voices. Claude has no speech tool in its workspace either, so there is no fallback, and Mitchell would rather know.

## The eight clips (family-safe text, exactly as written, do not paraphrase)

| File name | Speaker | Text | Direction | Subtitle time on screen |
|---|---|---|---|---|
| oc_open_vo_pilot_descent_v1.wav | Pilot (intercom) | Folks, starting our descent into E2. Local time is whenever. Keep your trays up and your expectations low. | Casual, dry humor, clear diction | 3.9 s |
| oc_open_vo_hale_plan_v1.wav | Hale | Everyone clear on the plan? We test it, approve it, go home. Nobody says the word weapon. | Professional, matter-of-fact | 3.4 s |
| oc_open_vo_park_joke_v1.wav | Park | I wasn't gonna say weapon. I was gonna say awesome gun that happens to mine. | Relaxed, amused | 3.0 s |
| oc_open_vo_hale_park_v1.wav | Hale | Park! | Brief corrective | 0.9 s |
| oc_open_vo_park_mining_v1.wav | Park | Fine... Mining device. | Rueful | 1.4 s |
| oc_open_vo_hale_lunch_v1.wav | Hale | Try not to break it before lunch this time. | Dry frustration | 2.1 s |
| oc_open_vo_pilot_warning_v1.wav | Pilot | Oh no! Hang on! | Urgent, not exaggerated | 1.8 s |
| oc_open_vo_unknown_voice_v1.wav | Unknown voice | Hey. Stay with me. You okay? | Concerned, calm, gentle; identity stays unknown | 3.5 s |

Notes on the text:
- Park's first line ends "happens to mine". That is the current pass-1 wording and it reads oddly (it was "happens to be for mining" before it was shortened). Record it exactly as written. Claude is checking the wording with Mitchell.
- Only two lines differ between the normal and family-safe versions: Park's joke ("badass" becomes "awesome") and the pilot warning ("Oh shit!" becomes "Oh no!"). Everything else is identical in both.

## Timing rule (important)
Each subtitle stays on screen for the time in the last column (it is set by line length, and it is how long the scene waits). A clip must be SHORTER than its time on screen, with a little room at the start and end. If a line cannot be spoken naturally in that time, say so and give the length you need. Claude can lengthen the wait, but cannot change the dialogue.

## Voices
- Distinct, generic adult voices: Pilot, Hale, Park and the Unknown voice must sound clearly different from each other. No imitation of real people, actors or characters, and no cloned voices.
- Cast them after reading the Style Bible and storyboard, not by guessing from the names. You never get to see the 3D models, so if you need to know whether a character is a man or a woman, ask Mitchell in your first message. Do not guess.
- The Unknown voice is the person who finds the main character in the wreck. Keep the identity hidden: no strong accent, no distinctive tone. The game lowers the wreck sounds for this line, so it needs to be clear and gentle, not whispered.
- The Pilot intercom line: deliver it DRY (clean, no radio effect). Claude adds the intercom click from Batch D. If you want a processed version too, deliver it as a second file with the suffix _intercom and say which one you prefer.

## Format
- WAV, 48 kHz, 16-bit, mono. Dry. No reverb, no music, no background noise.
- Peak about -3 dBFS, no clipping.
- Trim silence to about 0.15 s at the start and 0.25 s at the end.
- Skip, pause and the scene ending cut a clip with a short fade, so no long tails.
- Say the total size of the set.

## What to include in the review notes
- Which voice engine or method made each voice, and how you checked the result (you cannot listen, so say what you checked: length, peak, silence, sample rate).
- Any line that came out unnatural, rushed or cut off, so Mitchell does not have to find out by ear.
- Anything you needed to guess. Ask instead.

Stop after delivering the package and wait for Claude's field-test result.
