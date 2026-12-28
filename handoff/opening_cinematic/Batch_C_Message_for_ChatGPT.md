# Message for ChatGPT: Stage 2, Batch C (overlay, subtitles, title card, effects)

Batch A passed Mitchell's field test. Batch B is installed and is being field-tested now. Mitchell wants Batch C worked on at the same time, so please start it. Deliver the same package shape as before (new files only, SHA256SUMS, manifest, review sheet, handoff entry, installation note) and then stop for Claude's field test. No code, no repo or game changes, no audio, no voice.

Use exactly what Batch C says in your Stage 2 handoff ("Batch C: overlay, effects, title"):
1. The exact overlay recipe at 1920 x 1080: free font names (and how Claude gets them), sizes, colors, positions, the REC dot timing, scanline opacity, tint, noise, and the glitch recipe as a table of amount (0 to 1) versus effect. The current look to match or improve: green-grey tint scaled by a 0 to 1 "tint" number, scanlines, camera name, blinking REC, time stamp "E2  SPRING  DAY 01 hh:mm:ss".
2. Subtitle panel and name plate styling: up to two lines, compact, readable over bright and dark, short lines (Mitchell wants all dialogue short and slangy).
3. Title card layout, fonts and colors for OUTER COREFALL / SECOND EARTH. Claude builds the exact text in the engine; your picture is a reference only.
4. Effects table: spark color and size, light and heavy smoke colors, the flash, alarm reds, dust. Colors and sizes only. Particle counts stay small.

Reminders:
- Fonts must be free to use in a game, with the license named and a direct download source Claude can fetch. If a font cannot be fetched, give a free fallback.
- Same shots, timing, seating, dialogue and controls. Do not add readable text to screens, doors or cargo.
- Say the cost of everything you add. Target is 30 FPS on an Adreno X1-45 laptop.
- Opening lines may change soon: Mitchell is rewriting all dialogue shorter, with a family-safe twin of every line. Do not bake any line of dialogue into a picture. Subtitles stay live text.
