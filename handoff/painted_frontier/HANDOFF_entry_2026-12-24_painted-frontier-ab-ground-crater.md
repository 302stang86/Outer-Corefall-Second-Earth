# HANDOFF — Painted Frontier production: Set 1 of 4 (A + B — Ground and crater wall)
Date: 2026-12-24 | Outer Corefall: Second Earth | Mitchell | Test World only

## Summary
New original v1 files for A + B — Ground and crater wall, authorized directly by Mitchell via Claude after Batch 0 PARTIAL. Formal FPS baseline no longer required for production. Claude alone installs/maps by material role exclusively in Test World (copy of the real crater); normal New Game / Start Game stays unchanged. Complete files, no partial diffs, no in-place replacements.

## Files made (all v1, new, replace none)
| Filename | Version | Bytes | Dimensions | Format / channels | Seam status | Role / proposed install path | SHA-256 |
|---|---|---:|---|---|---|---|---|
| act1_painted_grass_v1.webp | v1 | 376416 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | sage, olive, leaf-green clumps; no blade microdetail; assets/textures/test_world/painted_frontier/act1_painted_grass_v1.webp | 24deb40dd68970d6e9d9a5745b1b7ec4b96b7923c582edffcccb6257f2bd03fe |
| act1_painted_dirt_v1.webp | v1 | 389834 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | worn ochre earth and golden dust; assets/textures/test_world/painted_frontier/act1_painted_dirt_v1.webp | eced9b550223c274ced0e8c3ea7319039d14c3fc85d74c29330280743b163de0 |
| act1_painted_gravel_v1.webp | v1 | 594692 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | clustered warm pebble marks with local facets; assets/textures/test_world/painted_frontier/act1_painted_gravel_v1.webp | a4d3633a254fc4babf8ac0f368d85406fc4de8eea79085443eb48d44818c21b8 |
| act1_painted_soil_v1.webp | v1 | 381140 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | dark rich farm earth; assets/textures/test_world/painted_frontier/act1_painted_soil_v1.webp | cc63516abbd4308401abb7f714b72a154430c9965004588caaa40270ebd237ea |
| act1_painted_rock_ground_v1.webp | v1 | 585618 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | irregular cool broken stone planes; assets/textures/test_world/painted_frontier/act1_painted_rock_ground_v1.webp | c87561471f8d8ebd9c75fb10f7bf5df050b8701c1139e6c47b1f09932e94db25 |
| act1_painted_road_v1.webp | v1 | 486274 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | muted dusty road aggregate; Claude maps shoulder separately if needed; assets/textures/test_world/painted_frontier/act1_painted_road_v1.webp | 40a27e9b6ca87bfbb9ca86d46cfa2cd5ffcb4142090a7dc5f053eea95b0b3319 |
| act1_painted_wall_plates_v1.webp | v1 | 542288 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | irregular tarnished silver-blue slab faces with deep charcoal clefts and chipped edges; assets/textures/test_world/painted_frontier/act1_painted_wall_plates_v1.webp | b2d6c179a21876051c98eb8be343103331c2e65a1a91f6dc3185dd86f60061e0 |
| act1_painted_wall_panorama_v1.webp | v1 | 778928 | 4096 × 512 | WEBP RGB sRGB | Horizontal wrap checked | nonrepeating irregular silver plate formations wrapping whole ring; darker foot; assets/textures/test_world/painted_frontier/act1_painted_wall_panorama_v1.webp | d2394b379b815c8d191cd378a102045b96d961e94aebc57b62ac1656d212010f |
| act1_painted_wall_panorama_vein_v1.png | v1 | 20097 | 4096 × 512 | PNG L linear data | Horizontal wrap checked | linear grayscale mask calculated on same fractures, selected clusters with wider pockets; assets/textures/test_world/painted_frontier/act1_painted_wall_panorama_vein_v1.png | 0b7c7055a283ccc96aef7e39ec2b57c21c898bb344c9db238c12c68f79170c9b |
| HANDOFF_entry_2026-12-24_painted-frontier-ab-ground-crater.md | v1 | 9529 | N/A | Markdown UTF-8 | N/A | Handoff only, no game install | Self-hash supplied with delivery |

Proposed new isolated Test World texture paths: Claude verifies actual repo paths and resource isolation before installation. Never overwrite normal-game resources.

Save images in:
C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\incoming

Save handoff in:
C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\handoff

## Validation, use and limitations
All seven square color tiles are 1024×1024; panorama and mask are the specified 4096×512 exception. Each color tile is lossless WebP, quality parameter 100, tagged sRGB. Checked decoded opposing-edge pixel equality in both directions for all square tiles; periodic construction and material preview reviewed. Both panorama and mask checked for exact horizontal decoded matching. Top and bottom deliberately differ for rim/foot. True single-channel 8-bit linear grayscale PNG mask instead of WebP (WebP decodes into color channels). Same fracture distance field generated mask and color mineral positions, aligned exactly, 99.2679% pixels fully black; top 4% and bottom 6% off. Apply existing compatible yellow-lime tint (#B6D94B, optional #E1F18C core) and time-of-day controls; no tiled all-over glow or new lights. Road is a repeatable dusty aggregate tile; map dirt/grass separately to existing shoulders instead of repeating shoulder stripes. Panorama is stylized wrap material, not surveyed geometry. Confirm actual UV orientation and ring alignment. Keep approved older wall textures, panorama, heightmap and impassability untouched.

All color-only assets except dedicated linear emission mask. No normal, roughness, metal or AO maps, no scene-directed baked shadows. Original procedural painterly artwork, not painted by a human. Checked dimensions, decoded format, channels and applicable seams; exact game UV mapping, visual in-engine results, performance, F8 isolation and imports untested. Claude verifies and reports. No game assets were installed.

## Source and license
Original mathematical/procedural painting with custom palette, no photographs, third-party materials, logos or protected assets. Private source direction: Mitchell's request, Painted Frontier v1 and Claude's list. No external source URLs or third-party asset license applies. 

## What did not change
No game, repositories/branches, project.godot, settings, scripts, CB-assetslow, CB-human, CB-monster, models, rigs, weights, animations, gameplay, collision, quests, saves, spawns, doors, interactions, heightmap, coordinates, sky or UI changed. No existing assets/files overwritten, renamed, moved or deleted. Only Claude installs after Mitchell confirms files saved. No gameplay, FPS or installation result claimed.

## Rollback and questions
Keep original realistic assets, older approved wall textures/panorama, realistic-v1 and field-test-1 through field-test-21 intact. If rejected, Claude keeps/restores previous accepted Test World material references without modifying normal world. Verify material binding, UV scale and orientation, transparency mode and Test World isolation. Batch 0 report verdict/hash supplied by Claude, not independently verified from file. No unapproved technical/gameplay changes.

## CURRENT FILES — cumulative Test World register (ChatGPT deliveries)
Claude's separate report is not a ChatGPT-delivered file. All v1, no prior file replaced.
| Filename | Latest version | SHA-256 | Status |
|---|---|---|---|
| Test_World_Batch_0_Inventory_Baseline_Rollback_v1.md | v1 | 51c9e78cf41d948ba0f596e7f3a59fc0ff7bbffc82f7b195927bdfecf79c2b2e | Planning reference |
| HANDOFF_entry_2026-12-24_test-world-batch-0.md | v1 | cfdff1ea8a6830bf5648ea66b6db455558316a84e0314f3730ce13c68bfe970c | Prior handoff |
| Test_World_Painted_Frontier_Art_Direction_v1.md | v1 | b9ea56a2ffe2b653259a43543eb90841f8095a2cfcfbd08be555ed085dd29c59 | Active art direction |
| HANDOFF_entry_2026-12-24_painted-frontier-direction.md | v1 | db4fe326ff40ed773378ee3bac4185c5eaf98ad1a0bd304b7cc09438d99c9000 | Prior handoff |
| act1_painted_grass_v1.webp | v1 | 24deb40dd68970d6e9d9a5745b1b7ec4b96b7923c582edffcccb6257f2bd03fe | Set 1 asset; not installed |
| act1_painted_dirt_v1.webp | v1 | eced9b550223c274ced0e8c3ea7319039d14c3fc85d74c29330280743b163de0 | Set 1 asset; not installed |
| act1_painted_gravel_v1.webp | v1 | a4d3633a254fc4babf8ac0f368d85406fc4de8eea79085443eb48d44818c21b8 | Set 1 asset; not installed |
| act1_painted_soil_v1.webp | v1 | cc63516abbd4308401abb7f714b72a154430c9965004588caaa40270ebd237ea | Set 1 asset; not installed |
| act1_painted_rock_ground_v1.webp | v1 | c87561471f8d8ebd9c75fb10f7bf5df050b8701c1139e6c47b1f09932e94db25 | Set 1 asset; not installed |
| act1_painted_road_v1.webp | v1 | 40a27e9b6ca87bfbb9ca86d46cfa2cd5ffcb4142090a7dc5f053eea95b0b3319 | Set 1 asset; not installed |
| act1_painted_wall_plates_v1.webp | v1 | b2d6c179a21876051c98eb8be343103331c2e65a1a91f6dc3185dd86f60061e0 | Set 1 asset; not installed |
| act1_painted_wall_panorama_v1.webp | v1 | d2394b379b815c8d191cd378a102045b96d961e94aebc57b62ac1656d212010f | Set 1 asset; not installed |
| act1_painted_wall_panorama_vein_v1.png | v1 | 0b7c7055a283ccc96aef7e39ec2b57c21c898bb344c9db238c12c68f79170c9b | Set 1 asset; not installed |
| HANDOFF_entry_2026-12-24_painted-frontier-ab-ground-crater.md | v1 | Self-hash supplied with delivery | Latest handoff |

A file cannot embed its own final hash without changing bytes. Final entry hash is supplied in delivery; later entries carry earlier handoff hashes.

## Checklist
- [x] Listed files created and decoded/checked.
- [x] Handoff entry made and current files list updated.
- [ ] Mitchell saves images in incoming and handoff in handoff.
- [x] No changes outside this documentation and art delivery; original game/source files untouched.
- [ ] Claude verifies hashes, installs Test World only (not references) and reports.
