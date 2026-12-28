# Message for ChatGPT: Stage 2, Batch B (outside art)

Batch A passed Mitchell's field test (he said everything looked good). Please do Batch B now, the same way as Batch A: new files only, nothing overwritten, no code, no repo or game changes, and stop afterwards for Claude's field test.

## What to make (from the Stage 2 handoff, Batch B)
1. E2 from orbit panel, 2688 x 1512 PNG. Same crater composition as the attached planet.jpg (a crater planet with a purple glowing rim and sparse lime veins). Painted, not photographic. Match the Style Bible and the Batch A look. It must not need to tile.
2. E1 (512 x 512) and moon (256 x 256), refreshed to match the panel. Attached: earth.png, moon.png.
3. Crater floor and rim seen during the descent: refreshed cliff (2080 x 780) and grass (920 x 340) strips in the same style. Keep these exact aspect ratios. Attached: cliff.png, grass.png.

## Files attached (the current textures, for reference only)
planet.jpg (1344 x 756), earth.png, moon.png, cliff.png, grass.png. Do not edit or return them. Claude keeps the originals.

## How Claude will install them
- Your new files are named oc_outer_<role>_v1.png (roles: planet, earth, moon, cliff, grass). Claude loads them only in the Test World "play the opening" preview, same as Batch A. The normal game keeps the old files.
- Keep alpha exactly as in the current file for each role. If the current file has transparency (moon, earth, grass, cliff edges), say what your file does with alpha and match it. If you cannot tell from the attachments, ask.
- Cliff and grass are stretched across geometry by the existing shader, so keep the horizon and edges of the strips where they are now and do not add readable text or logos.

## Return the same package shape as Batch A
Textures folder, review sheet, manifest CSV with SHA-256, SHA256SUMS.txt, a HANDOFF entry, and an installation note. Include texture memory per file (RGBA8 with mips) and say how much the 2688 x 1512 panel adds. The laptop target is 30 FPS on an Adreno X1-45 (Windows on ARM). If 2688 x 1512 is too heavy for that, say so and give a smaller size as an option.

Then stop and wait for Claude's field test and Mitchell's approval before Batch C.
