# Outer Corefall: Second Earth — Painted Frontier
Date: 2026-12-24 | Owner: Mitchell | Version: v1 | Test World only

## Decision
Move beyond the muted semi-realistic Option 1 into a cohesive, distinctly stylized, hand-painted fantasy-frontier look. Mitchell has requested the broad qualities of colorful hand-painted adventure RPG art (such as World of Warcraft): broad readable forms, deliberate painted highlights/shadows, coherent palettes, characterful environments, and a smooth game feel. Make an original visual identity for Outer Corefall; do not reproduce any specific game character, architecture, logo, map, UI, material, screenshot, model, texture or branding. No external art is included.

This document supersedes the **visual treatment only** of the earlier muted hand-painted Stage 2 design specifications; those specifications retain their inventory, production order, material budget, preservation, QA and rollback rules. This is a style-direction decision, not Batch 1 or an implementation authorization. The Batch 0 inventory/baseline/rollback worksheet remains active. Wait for Claude's report and Mitchell's approval before creating installable art.

## Scope and identity
- New Game > Test World (copy of the real crater) exclusively. Retain original realistic look, normal New Game / Start Game, realistic-v1 and field-test-1 through 21. F8 can compare the two looks only within Test World when verified by Claude.
- A richly painted off-world farming settlement surrounded by imposing alien silver-metal cliffs. Still recognizable as Outer Corefall, not a medieval fantasy village: retain the repair shop, manufactured housing, industrial materials, shuttle wreck and existing technology.
- Full environmental visual refresh: terrain/roads, crater rim and faces, all building and interior materials, furniture, props, plants, trees, rocks, water and existing character/animal materials. Preserve all geometry/detail constraints, gameplay and locations. UI and sky are protected; no changes. No new story content, quest changes, collisions, doors, interaction points, spawn points, coordinates, heightmap, rigs, skeletal weights, animations or settings.
- Do not change CB-assetslow, CB-human or CB-monster. Claude alone installs/tests/commits future approved new files. Do not edit or overwrite existing files.

## Original art bible: painted, not photographic
Emphasize three broad surface values (shadow/mid/highlight), expressive clean color groups, rounded visual transitions and restrained brush marks. Strong readability at third-person distance and natural proportions. Give each surface a characteristic color contrast rather than high-frequency photographic noise. Painted edges can suggest depth, bevels, folds, weathering and small cracks while using existing silhouette geometry. Do not use outlines as a global effect, plastic gloss, chrome, gritty photoreal overlays, uniform muddy desaturation, excessive bloom or distracting emissive coverage. No baked directional cast shadows; preserve current lighting/day/night response.

Proposed palette (sRGB anchors; variations and existing player-selected colors preserved):
| Role | Hex |
|---|---|
| Deep charcoal crevice | #30333D |
| Cool violet-blue shade | #49546C |
| Steel blue shadow | #64798A |
| Tarnished silver | #899DA4 |
| Pale silver-edge accent | #C0C9C3 |
| Moss green | #496345 |
| Leaf green | #71944F |
| Sunlit leaf | #A9BB64 |
| Earth shadow | #6F563F |
| Worn earth | #A47D54 |
| Golden dust | #D0AE79 |
| Weathered brick | #B16F59 |
| Warm painted siding | #C3B5A0 |
| Workwear denim | #466B91 |
| Workwear slate | #444851 |
| Pond blue-green | #55959A |
| Mineral yellow-lime | #B6D94B |
| Mineral bright accent | #E1F18C |

Preserve actual skin tones and customization rather than imposing one skin palette. The palette is a starting proposal, not a game setting or approved fixed material table; Claude and owner review test renders.

## Asset-by-asset visual target
| Asset group | New painted treatment | Must remain unchanged |
|---|---|---|
| Crater wall and rim | Massive individual silver-blue plates, deep charcoal/violet clefts, pale broken bevel highlights, broad painterly shading, varied plate size and direction; scattered lime mineral formations, not a luminous web. | Existing ~600 ft height and footprint, irregular rim spikes, cracks/bump-outs and curved boulder foot as present; wall impassable; no heightmap or geometry change in this art pass. |
| Grass and ground | Rich sage/olive green fields with larger painted patches, soft transitions into ochre soil. Grass clumps designed as broad distinct masses, not photographic individual blades. | Meshes, ground slopes, positions, gameplay and existing distribution unless separately authorized. |
| Paths, road and parking | Warm painted soil and muted gravel, irregular transitions; stones read as grouped marks at distance, not noisy repeating microdetail. | Existing road and path footprint, connections, terrain and accessibility. |
| Houses, shed and repair shop | Bright enough to distinguish each building, warm vinyl/plastic/brick and muted painted metal, stronger edge accents, broad stains, window/door surrounds painted legibly. No fake medieval wood walls, no logos. | Existing dimensions, silhouettes, openings, material types, doors, collision, interiors and functionality. |
| Trees, bushes, foliage | Distinct broad leaf groups, warm sunlit tips and cooler shadow masses; bark painted in directional bands; use existing tree shapes and variation. | Existing locations, silhouette and gameplay; do not add excessive geometry. |
| Rocks, boulders, rim spurs | Hand-painted overlapping cool planes, distinctive angular silhouette, strong but non-photographic recesses. | Existing positions, shapes and collision; no new geometry for wall or changes to heightmap. |
| Pond and aquatic plants | Painterly turquoise/blue-green with restrained edge tones and clear existing reeds, pads and cattails. | Existing pond shape, surface, fish behavior, dock, no new reflection effects. |
| Shuttle, panels, repair equipment, props and appliances | Bold painted panel shapes, matte steel, worn edges, readable material identity; functional displays stay functional, no new baked text. | Existing crashed shape, scale, door, pickups and interactions. |
| Interiors and furniture | Warm readable color grouping, painted grain where wood exists, simple fabric shading, broad material contrast for object recognition. | Exact layout and functions, windows, doors, storage, material identities. |
| Characters, NPCs and animals | Painted skin/cloth/fur tonal grouping, readable seams/folds/markings; remove photographic texture noise where compatible; retain player tint choices and current proportions. | Full existing geometry, faces, bones, skeleton, weights, animation, attachment points, clothing, customization, existing LODs. No exaggerated anatomical changes. |

### Crater signature: large-scale mineral formations
At the approximately 16 ft detail tile scale, avoid repeated emission in every tile. A far/mid wall panorama or equivalent existing broad-scale material control (only if already supported; otherwise Claude must propose a separately approved approach) should create spatial isolation: extensive unlit sections, a few broken branch seams, occasional wider irregular yellow-lime pockets. Use a sparse aligned linear mask; initial proposed mostly-off criterion 95% or more of pixels black/effectively off, but visual distance checks are more important than raw white coverage. Prevent small repeated bright speckles. Day glow restrained; nighttime clearer but not broad neon illumination. Preserve existing lighting controls, no new individual glow lights. Preserve existing approved panorama and detail textures for rollback; any revised assets supplied as new versions. Prefer continuous wrap and correctly aligned cracks and emissive mask; no heightmap/coordinates/geometry changes.

## Smooth game feel: production and measured performance
A more stylized look is not inherently faster; the value is making it possible to render clean imagery with fewer costly surfaces and fewer material resources. Maintain the prior 512/1024 shared atlas target; avoid normal/roughness maps where painted shading and constant material values suffice, retaining essential customization masks and transparency only. Use one material per building when feasible. Keep silhouette geometry and functional submeshes; paint small visual details. Keep existing animation and camera control; do not change movement, physics, scripts, settings or controls under this art-only authorization.

Claude should measure before recommending further technical work:
- Shared atlases/material instances and actual draw submissions; static repeated geometry/foliage batching and culling opportunities only for later separate approval if needed; do not implement script/settings changes.
- Texture memory residency, visible objects, vertex/triangle counts, overdraw from vegetation/transparency, shadow cost and CPU/GPU frame times. Avoid excess normal-map samplers, reflection passes, outline passes, per-object effects and duplicated materials in future painted assets.
- Existing LOD behavior: retain character/animal LODs and functional collision. Use current system and evidence; propose separately any geometry or switching changes beyond current authorization. Do not reduce full-detail characters/animals.
- Preserve current hardware, renderer, resolution, quality, camera and comparable day/time for F8 paired comparisons. Repeat agreed Batch 0 routes; minimum three paired scene runs where feasible. Record median FPS, 1% lows if available, p95/p99 frame times, draw calls and memory. Target steady 30 FPS (~33.3 ms/frame); improved low-percentile frame time and less stuttering matter as much as average FPS. Do not claim success merely for a high instantaneous FPS reading. Jointly agree acceptable 1% low and stutter criteria after baseline report. If bottleneck is not art-related, stop further art optimization claims, return findings and request separate authorization for any other work.

## Production order and gate
Keep the existing Batch 0 worksheet, not an implementation phase. After Claude supplies actual source references, isolation and baseline evidence and Mitchell approves, use a small Batch 1 settlement pilot (Shela house, shed and repair shop) to establish the stronger painted treatment. Then owner decides if direction is correct using F8. Continue in prior approved batches: remaining buildings/interiors; ground/foliage/rocks/pond; crater wall/rim/foot material pass; shuttle and props; character/animal material-only pass; final regression. Each batch is one separately versioned full file set with handoff and cumulative CURRENT FILES. Preserve realistic assets; no normal-game deployment. Do not create or install new models/textures before baseline approval.

**Actual source models and materials, texture compatibility, F8 isolation, FPS and implementation remain unverified.** This is a new visual brief; no game asset is delivered, no original asset replaced and no rendering benchmark performed. Original design text based on Mitchell's request and earlier private project documents, no external artwork or license used.
