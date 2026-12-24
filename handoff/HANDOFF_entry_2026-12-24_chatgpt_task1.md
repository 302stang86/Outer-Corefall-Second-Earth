# HANDOFF — Outer Corefall: Second Earth

Date and time: 2026-12-24 00:16 EST
Session goal: Task 1 only — prepare six verified ground texture replacements for Claude to install in a test copy after user approval. This entry is the Task 1 delivery entry; the earlier same-date verification-only entry remains separate.

## Files created or changed
All six are 2048 × 2048 pixel RGB 8-bit WebP, lossless WebP encoding. Albedo is source sRGB; normals are numeric tangent-space OpenGL (+Y) samples (do not apply sRGB gamma to normals in the renderer). Original published 2K diffuse JPEG and normal GL PNG were converted, without cropping, rotation, independent painting, or AI generation. WebP requires 8-bit channels, so the original 16-bit normal maps were quantized; their orientation and features remain unchanged.

| File | Bytes | Source and creator | License | URL |
|---|---:|---|---|---|
| ground_soil.webp | 6215846 | Poly Haven, Stony Dirt Path — eye-candy.xyz | CC0 | https://polyhaven.com/a/stony_dirt_path |
| ground_soil_n.webp | 10350500 | Poly Haven, Stony Dirt Path — eye-candy.xyz; original Normal (GL) | CC0 | https://polyhaven.com/a/stony_dirt_path |
| ground_dirt.webp | 4537122 | Poly Haven, Gravel Road — Amal Kumar | CC0 | https://polyhaven.com/a/gravel_road |
| ground_dirt_n.webp | 6603476 | Poly Haven, Gravel Road — Amal Kumar; original Normal (GL) | CC0 | https://polyhaven.com/a/gravel_road |
| ground_rock.webp | 5538072 | Poly Haven, Rock Face 04 — Dimitrios Savva | CC0 | https://polyhaven.com/a/rock_face_04 |
| ground_rock_n.webp | 8056402 | Poly Haven, Rock Face 04 — Dimitrios Savva; original Normal (GL) | CC0 | https://polyhaven.com/a/rock_face_04 |

License reference: https://polyhaven.com/license (CC0 1.0). No paid assets.
Original download pattern: https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/{asset_id}/{asset_id}_diff_2k.jpg and https://dl.polyhaven.org/file/ph-assets/Textures/png/2k/{asset_id}/{asset_id}_nor_gl_2k.png (asset IDs stony_dirt_path, gravel_road, rock_face_04).

## Files the user must save, and in which folder
- Save the six WebP files into C:\Users\mitch\Downloads\Outer world game files\Outer World Game\incoming\, without overwriting originals.
- Save this entry in the handoff folder; retain the previous same-date verification entry or append this entry to the master log through Claude.
- Claude alone makes a verified rollback point and installs the files into assets/textures/ after the user confirms the backup and installation.

## Finished and checked (how)
- All six expected filenames, RGB mode, decoded format WEBP and dimensions verified using ImageMagick and Pillow.
- Verified every decoded RGB pixel against the original after the required 8-bit conversion using SHA-256 of raw RGB data; all six matched.
- Original matched diffuse/Normal (GL) maps downloaded from the same material at the same resolution; no independent transforms.
- Inspected each output repeated as a 2×2 tile. No obvious straight seam was seen at tile borders. Compared average absolute adjacent-channel differences across each horizontal/vertical wrap edge against internal adjacent pixels, using the decoded full-resolution files (0–255 scale).
  
| File | X edge / within | Y edge / within |
|---|---:|---:|
| ground_soil.webp | 14.25 / 14.53 | 13.71 / 14.42 |
| ground_soil_n.webp | 23.01 / 23.04 | 21.52 / 22.97 |
| ground_dirt.webp | 4.44 / 4.35 | 4.54 / 4.34 |
| ground_dirt_n.webp | 5.52 / 5.25 | 4.91 / 5.25 |
| ground_rock.webp | 9.08 / 9.25 | 9.51 / 9.18 |
| ground_rock_n.webp | 11.19 / 10.12 | 9.48 / 10.00 |

Wrap differences are comparable to natural within-image variation. Opposite edge pixels are not necessarily identical; periodic sampling does not require identical adjacent samples. Repeated features are visible in the rock and soil despite no obvious straight seam. Anti-tiling remains necessary.

## Finished but NOT checked
Godot runtime appearance, shader normal-map behavior, texture import settings, frame rate, VRAM, terrain blends and visual scale have NOT been tested. The six files total 41,301,418 bytes (approximately 39.4 MiB); increasing resolution from 1024 to 2048 quadruples texel count, so memory and loading performance need comparison. The existing shader repeats soil/dirt about every 10.5 ft and rock every 13.1 ft; source material widths are about 7.2 ft and 6.6 ft respectively. Do not change shader scale in this task; observe first. The existing shader rotates/blends albedo samples independently from normals, so in-game alignment of blended sampling cannot be guaranteed by matched source maps alone.

## Unfinished or blocked
- Await local backup confirmation and Claude's isolated install/field test. No code changes or deployment from ChatGPT.
- Task 2 remains on hold pending explicit acceptance of Task 1.

## Decisions made and why
Use photographic CC0 maps rather than generated textures; select small pebbles/organic debris for soil, worn packed earth for roads, dark brown-grey fractured rock slabs for steep slopes. All original downloaded 2K maps were preserved without retouching; only encoded to requested WebP (8-bit quantization for normal PNGs). Some leaf litter and geological features remain visible as part of the photographed material. Preserve existing texture names and all game systems. Recommend comparing screenshots/FPS from the same location and graphics setting before/after replacement, including steep walls and close-up soil/road. Keep previous textures available for immediate rollback.

## Questions the user still needs to answer
- Is the entire local project backed up, including excluded character and goat GLBs?
- Do the replacement surfaces look better in the actual field test, without performance or visual regressions?
- Only after approval: shall Task 2 begin?

## Anything the next AI must not change
Game/story/dialogue, quests, heightmap, world layout, player movement, NPC behavior, skeletons, collision, inventory, saves, or the three tool repositories. No ChatGPT direct install or GitHub edits. No Task 2 assets in this delivery.
