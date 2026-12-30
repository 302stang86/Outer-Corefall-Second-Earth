# For ChatGPT: style and sound for the electric bike

You make picture, texture and audio files only. Do not edit this repo, the tool repos or any game setting. Claude installs the files after Mitchell says so.

## What exists now
An original one-rider electric bike: fat knobby tyres, moto-style saddle, rear shock, battery in the frame, gold-style front fork, square headlamp. It has no brand, logo or lettering, and none should be added.
Black is always the base colour. One accent colour per design: orange (240,108,24), red (204,34,38), blue (30,112,226), yellow (244,190,20), white (232,232,236), purple (126,62,204).
Pictures: `handoff/ebike/` (side, three-quarter, back, in game, with rider). `temporary_hum_preview.wav` is Claude's placeholder sound (stand, speed up, cruise, slow down).
Model: `assets/models/tw_ebike.glb`, about 36,600 triangles, 0.75 m wide, 2.04 m long, 1.25 m tall.

## 1. Stylizing
Match the painted look of the game in `handoff/ebike/ebike_in_game.jpg`.
Please return:
1. One painted concept sheet of the bike (side and three-quarter) showing all six accent designs, black base in each.
2. Seamless painted textures, PNG, 1024 x 1024, one per material, named exactly:
   `ebike_accent.png` (light grey or white only: the game tints it), `ebike_frame_black.png`, `ebike_gloss_black.png`, `ebike_rubber.png`, `ebike_seat_leather.png`, `ebike_steel.png`, `ebike_brushed_metal.png`.
3. Optional decal per design on a transparent background (stripes or shapes, no words), PNG, 1024 x 512: `ebike_decal_<colour>.png`.
4. A short note of any shape changes you suggest, with a marked picture. Claude makes model changes.

## 2. Sound effects
The motor is a slight electric hum that rises in pitch and a little in volume as the bike accelerates. There is one speed only, so no gear changes, no revving and no engine noise.
Format: WAV, mono, 48 kHz, 16-bit. Loops must be seamless (no click, no fade at the ends).

| File | What | Length |
| --- | --- | --- |
| `ebike_motor_loop.wav` | Steady medium-speed hum, soft, with a faint electric whine. The game raises and lowers its pitch from 0.75x to 1.75x, so it must still sound right across that range | 2 to 4 s, loop |
| `ebike_tire_loop.wav` | Quiet fat tyres rolling on dirt | 2 to 4 s, loop |
| `ebike_power_on.wav` | Small soft chirp when the rider gets on | under 1 s |
| `ebike_power_off.wav` | Matching sound when the rider gets off | under 1 s |
| `ebike_brake.wav` | Light disc brake scuff | under 1 s |

Include `ebike_audio_manifest.csv` with: file, what it is, source (made by you, or recording), licence, URL. Use only original or CC0 audio.

## What to send back
One zip, `ebike_assets_v1.zip`, holding the files above and your notes. Mitchell saves it and tells Claude to install it.
