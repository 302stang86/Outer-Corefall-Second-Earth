# HANDOFF — Crater wall textures (starting crater prototype)
Date: 2026-12-24
Task: Original aligned crater wall PBR texture set for Outer Corefall: Second Earth.

## Summary
Four new seamless 2048 x 2048 lossless WebP textures depict fractured, weathered blue-grey tarnished silver metal, irregular dark crevices, varied plate faces, smaller fractures, oxidation/abrasion and scratches. Selected narrow broken branching seams emit via a separate grayscale mask, not via baked colour. Shared periodic procedural fracture and relief fields ensure alignment across all channels. Geometry (large crevices, silhouette/spikes, boulders, curved wall foot) remains Claude's responsibility.
Inputs: user decisions and complete Crater_Wall_Technical_Report_for_ChatGPT.md, including its later update. Prototype west wall of starting crater near (-1440, 300) ft only; wall is unclimbable everywhere, now ~600 ft tall, same footprint, average slope ~62 degrees, steepest ~70 degrees. No optional macro map (memory constraint).

## Files made
| Exact filename | Bytes | Dimensions and format | Texture semantics | Install path relative to game | Replaces |
|---|---:|---|---|---|---|
| crater_wall_a.webp | 2375594 | 2048 x 2048, lossless WebP | sRGB base colour (embedded sRGB ICC) | assets/textures/crater_wall_a.webp | None |
| crater_wall_n.webp | 4757914 | 2048 x 2048, lossless WebP | linear RGB normal, OpenGL +Y | assets/textures/crater_wall_n.webp | None |
| crater_wall_orm.webp | 2084600 | 2048 x 2048, lossless WebP | linear RGB ORM (R=AO/G=roughness/B=metalness) | assets/textures/crater_wall_orm.webp | None |
| crater_wall_vein_mask.webp | 48158 | 2048 x 2048, lossless WebP | linear grayscale (equal RGB channels; sample R) | assets/textures/crater_wall_vein_mask.webp | None |
| HANDOFF_entry_2026-12-24_crater-wall-textures.md | 7794 | Markdown text, N/A | Handoff only | None; append to master handoff if desired after user confirms | None |

PC save locations:
- Textures: C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\incoming
- This entry: C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\handoff

All textures are new; if a file already exists with one of these names, stop and confirm with the user before any replacement. No overwrites authorized.
Combined four-texture file size: 9266266 bytes. Actual decoded GPU memory depends on import/format/mipmaps (report estimates ~64 MB before extra mip overhead).

## Source and license
All four textures made from scratch by ChatGPT using original periodic procedural material fields. No external texture, photograph or other source asset downloaded, embedded or reproduced. No third-party asset license or URL applies. Original assets delivered for the user's game; no external attribution requirement. The user reference artwork and Claude report informed the design but are not included in the assets; original artwork URL/license was not supplied.

## Claude integration notes (not changes performed by ChatGPT)
- Use the new dedicated crater skin material ONLY in west wall prototype. Retain existing ground_rock.webp, its normal map and ordinary terrain shader unchanged.
- Triplanar repeat scale is 16 ft (4.8768 m) per tile. Keep all four maps in the exact same coordinate frame, including any rotated/offset anti-repeat sample, and reorient normals correctly per triplanar axis and rotation. Do not independently randomize the mask.
- Base colour uses sRGB; normal, ORM and mask must be sampled as linear data. Normal uses OpenGL +Y (image rows down: derivative dH/drow -> positive green for surface rising toward bottom); no green-channel inversion. ORM use R=ambient occlusion, G=roughness, B=metalness. The WebP mask is encoded as equal RGB channels (WebP decoder returns RGB), sample R as grayscale. White = emission, black = no emission. No green hue is baked into the base colour.
- Use the shader's yellow-lime emission colour and night_k as specified in the report. Mask multiplied by restrained daytime gain and stronger nighttime gain; no additional lights. Very thin veins may soften at distance with mipmaps; evaluate in field test, not by globally boosting emissions.
- Prototype acceptance: geometry installed by Claude only after user confirms files saved; verify Medium quality at (-1300,300) ft looking west in day and night, at the foot near (-1400,300), along the 300 ft prototype span, test unclimbable wall and FPS. No expansion to other craters without approval.

## Validation performed
- All four final files decoded successfully, 2048 x 2048, opaque lossless WebP; exact pixel equality checked against generated quantized source arrays on save.
- Seamless construction: periodic distance fields, periodic noise interpolation, wrap-aware scratches, periodic gradients. Visual 2x2 repeat and simulated lit diagnostic inspected; no obvious tile boundary seam. Average 8-bit wrap-edge pixel difference versus neighboring interior pixels (lower wrap difference indicates no unusually abrupt seam on average):
| Map | X wrap / interior | Y wrap / interior |
|---|---:|---:|
| crater_wall_a.webp | 1.646 / 1.858 | 1.225 / 1.323 |
| crater_wall_n.webp | 3.352 / 4.450 | 2.915 / 3.236 |
| crater_wall_orm.webp | 1.363 / 1.599 | 0.876 / 1.218 |
| crater_wall_vein_mask.webp | 0.134 / 0.554 | 0.031 / 0.488 |
- All maps share layout. Mask above half intensity: 0.461% of pixels; near-white (>=250/255): 0.163%; any nonzero: 1.026%. All pixels at or above half intensity fall in shared primary or secondary crack fields (100.0%). Most cracks remain black.
- Normal vectors unit-length within 8-bit quantization (maximum absolute length error 0.00664), positive Z. ORM channel ranges: AO 28–255, roughness 95–245, metalness 18–249 (8-bit).
- Colour and material maps are not a prelit render. Some coarse repeating plate pattern will be visible without the intended rotated sampling and geometry variations.
- SHA-256 file integrity:
- crater_wall_a.webp: `daded54cdf07610841058ee78a4aaa92bbfeda79e0cdd987fb0aa06e2f50c056`
- crater_wall_n.webp: `27fab3d946bd91fe22bb50aaffdddc100565903448f08cc6325c09cbca546e1e`
- crater_wall_orm.webp: `24c4f2706818500e7754ff68a2d233eb2a9e157bff8e695817f57acb2138787b`
- crater_wall_vein_mask.webp: `84113f7b0ba5ee140ad8984c8741df4cd7d5c539e2868f3bff402f79480cf8df`

## Not changed / unverified / questions
No game, repository, project.godot, shader, settings, heightmap, models, terrain geometry, collision, ordinary rock textures, roads, quests or saves changed by ChatGPT; no existing files deleted, renamed, moved or overwritten. No Godot runtime access used. Actual triplanar rendering, emission, lighting, mipmaps, hardware performance, memory, boundary and collision are unverified. No new user questions unless Claude detects filename collision or a shader incompatibility. Claude should report before/after screenshots and FPS; confirm actual appearance before expanding. Do not change existing quality settings as part of this handoff.

## Rollback
No replacement assets. Keep original ground_rock.webp and associated normal, geometry/material and heightmap intact. Retain a fresh pre-install rollback point (Claude report proposes field-test-14; verify availability). If prototype rejected, Claude restores pre-install material/geometry and removes references to these four new files; retain the incoming source files in the user's handoff folder. Do not change existing unrelated files.

## Checklist
- [x] Four texture files created and locally validated.
- [x] Handoff entry created with file manifest.
- [ ] User confirms incoming textures and handoff saved to designated folders.
- [x] No direct changes to the game, repos, settings or existing files.
- [ ] Claude integration and field test after user confirms.
