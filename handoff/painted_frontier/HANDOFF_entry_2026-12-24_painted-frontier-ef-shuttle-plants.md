# HANDOFF — Painted Frontier production: Set 3 of 4 (E + F — Shuttle, props, plants and water)
Date: 2026-12-24 | Outer Corefall: Second Earth | Mitchell | Test World only

## Summary
New original v1 files for E + F — Shuttle, props, plants and water, authorized directly by Mitchell via Claude after Batch 0 PARTIAL. Formal FPS baseline no longer required for production. Claude alone installs/maps by material role exclusively in Test World (copy of the real crater); normal New Game / Start Game stays unchanged. Complete files, no partial diffs, no in-place replacements.

## Files made (all v1, new, replace none)
| Filename | Version | Bytes | Dimensions | Format / channels | Seam status | Role / proposed install path | SHA-256 |
|---|---|---:|---|---|---|---|---|
| act1_painted_hull_plates_v1.webp | v1 | 205862 | 1024 × 1024 | WEBP RGB sRGB | Four edges checked | matte silver shuttle plates with sparse painted abrasion; assets/textures/test_world/painted_frontier/act1_painted_hull_plates_v1.webp | 72943b95471bf3504684cc0e55b4e9936ba0621ec32fe33afee9fe9960d61fad |
| act1_painted_hull_dark_v1.webp | v1 | 87174 | 512 × 512 | WEBP RGB sRGB | Four edges checked | burnt and oxidized dark shuttle plates; assets/textures/test_world/painted_frontier/act1_painted_hull_dark_v1.webp | 3b36ad2d3ef56efece2da04f58fb9f8ad0a0242dbf2c70344b855ab1a8bca801 |
| act1_painted_crate_barrel_v1.webp | v1 | 63992 | 512 × 512 | WEBP RGB sRGB | Four edges checked | neutral painted crate/barrel panel (dual-use industrial metal); assets/textures/test_world/painted_frontier/act1_painted_crate_barrel_v1.webp | 1006dcf3fecc93e0d853465d7acca8c41b0ce3d981c15835f900c89731d64d0a |
| act1_painted_cloth_bag_v1.webp | v1 | 109544 | 512 × 512 | WEBP RGB sRGB | Four edges checked | muted olive painted bag cloth; assets/textures/test_world/painted_frontier/act1_painted_cloth_bag_v1.webp | ef4a29bddfd0b42cc1e4466571d1e0d7f1f643721ff6916fcc4e7b2ec52380e3 |
| act1_painted_bark_v1.webp | v1 | 106654 | 512 × 512 | WEBP RGB sRGB | Four edges checked | broad painted bark grain; rotate UV for vertical direction; assets/textures/test_world/painted_frontier/act1_painted_bark_v1.webp | a01d3a90ac0fa2b6c0d871fec190a2d09492adf72899d1fd91174e9562ec6565 |
| act1_painted_leaves_v1.webp | v1 | 107992 | 1024 × 1024 | WEBP RGBA sRGB | Non-tiling transparent cutout | transparent painted cutout, no tiling required; assets/textures/test_world/painted_frontier/act1_painted_leaves_v1.webp | 2f84861660d3a3cc60a1edb9d29703ed08a303e2b9c5b5d8aa7e12846bd8f898 |
| act1_painted_grass_clump_v1.webp | v1 | 47134 | 512 × 512 | WEBP RGBA sRGB | Non-tiling transparent cutout | transparent painted cutout, no tiling required; assets/textures/test_world/painted_frontier/act1_painted_grass_clump_v1.webp | ff33cc1ad1252833b4a54b865c920088e2d0cbc1256bf0909c58f8259946e987 |
| act1_painted_reeds_v1.webp | v1 | 45386 | 512 × 512 | WEBP RGBA sRGB | Non-tiling transparent cutout | transparent painted cutout, no tiling required; assets/textures/test_world/painted_frontier/act1_painted_reeds_v1.webp | b0644a8f57e9fb82d8bcec15f8b0ea5588d14384bce15ee20d5bfb67bbcbecf5 |
| act1_painted_lilypad_v1.webp | v1 | 12136 | 512 × 512 | WEBP RGBA sRGB | Non-tiling transparent cutout | transparent painted cutout, no tiling required; assets/textures/test_world/painted_frontier/act1_painted_lilypad_v1.webp | 70fc5be2b2bd1cda10a561fa40c056666e92261a0de1f59ff45adf0d392905ac |
| act1_painted_water_v1.webp | v1 | 67322 | 512 × 512 | WEBP RGB sRGB | Four edges checked | quiet blue-green periodic water color and soft sheen; assets/textures/test_world/painted_frontier/act1_painted_water_v1.webp | d61f1beebe12af0b840b495470ba0e1d04b5fb61ae7a475557f48c36608a837c |
| HANDOFF_entry_2026-12-24_painted-frontier-ef-shuttle-plants.md | v1 | 12978 | N/A | Markdown UTF-8 | N/A | Handoff only, no game install | Self-hash supplied with delivery |

Proposed new isolated Test World texture paths: Claude verifies actual repo paths and resource isolation before installation. Never overwrite normal-game resources.

Save images in:
C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\incoming

Save handoff in:
C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\handoff

## Validation, use and limitations
Six square tiling sRGB lossless WebP color textures, quality 100 (hull plates 1024, hull dark/crate barrel/cloth bag/bark/water 512), decoded exact opposing border equality on both axes checked. Four non-tiling RGBA cutouts (leaves 1024, grass clump/reeds/lilypad 512); checked decoded alpha spans 0–255 with transparent surround. Map cutouts to existing vegetation meshes and compatible alpha handling. Crate/barrel is one neutral industrial painted panel usable for metal crates/barrels. Bark directional grain, use existing UV orientation; water is quiet periodic color not a reflection effect. Preserve geometry, plant locations, pond and interactions.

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
| HANDOFF_entry_2026-12-24_painted-frontier-ab-ground-crater.md | v1 | 49851b1cd04cffd14d9e5278b41a264240901766db3b908d0756694f34fa9186 | Set 1 handoff |
| act1_painted_siding_warm_v1.webp | v1 | 9163e8a240fb048209e8fc61bab1f892a01f78dbccb4a58f22b8c25ccb3a32c0 | Set 2 asset; not installed |
| act1_painted_siding_cool_v1.webp | v1 | 374bbbd183dce6f2900926e9998823631be29f09798f5ec7797ddb8934d756ef | Set 2 asset; not installed |
| act1_painted_brick_v1.webp | v1 | e066913ac1f13f7e2ce613bc7d01b02d7aaf927e944eb3504ccf941b923fd000 | Set 2 asset; not installed |
| act1_painted_metal_panel_v1.webp | v1 | dd072796dc8a0d2df1f930e409a10c28b7c63edda1e903b51a62831fbbd3e5df | Set 2 asset; not installed |
| act1_painted_roof_v1.webp | v1 | 0c94086363507e7a6c7eaeaf4612625f33e0781b107708e9228c03505fe76de1 | Set 2 asset; not installed |
| act1_painted_trim_v1.webp | v1 | 28f70cd419ebcf3ff2ba7bff76af75c914b4abccdbe81172164eb512a180d6fc | Set 2 asset; not installed |
| act1_painted_foundation_v1.webp | v1 | cb0fa88d5ec51e82092a51e45fecfe43b3b5f79414722c08d4fe2bd65ff811fc | Set 2 asset; not installed |
| act1_painted_door_v1.webp | v1 | 97e16295b2094bf24eb218f8ff7e34e8ad4a0647690b3ba0f8ba0030a021bd46 | Set 2 asset; not installed |
| act1_painted_glass_v1.webp | v1 | 982116781bf244870807957547236bbf33832f66e8ccb1d0c9ea0cd50c03f7de | Set 2 asset; not installed |
| act1_painted_hardware_v1.webp | v1 | 0057e0d3e48ad3e423f6459aec6a169313f658093dad37035659d31de7166671 | Set 2 asset; not installed |
| act1_painted_wood_v1.webp | v1 | a260626d8b1b0d7b7f76255334d3d2504a17bba19742e4b7ac487365457c0b85 | Set 2 asset; not installed |
| act1_painted_fabric_v1.webp | v1 | b5265118df97ddd034d2eea08b99a54228b8076b787aed212f59931bb8709a9c | Set 2 asset; not installed |
| act1_painted_wall_plaster_v1.webp | v1 | 8b853f67b5d364b75db5d205739cf0ca087a8245c863f442c58ff19546dce8cb | Set 2 asset; not installed |
| act1_painted_floor_v1.webp | v1 | b4d900e912a52648164297d19eae5e8a8353081bbcaa3006eeae82554015e033 | Set 2 asset; not installed |
| act1_painted_appliance_metal_v1.webp | v1 | 68e25142119ce763af95defba4e965a2ac2bf0cb1b0fc5c4cefa53d354c98627 | Set 2 asset; not installed |
| HANDOFF_entry_2026-12-24_painted-frontier-cd-buildings-interiors.md | v1 | 309c23f11be77c14aba276793c1643f7c34a9f2f4a02d71fca008ba239edb067 | Set 2 handoff |
| act1_painted_hull_plates_v1.webp | v1 | 72943b95471bf3504684cc0e55b4e9936ba0621ec32fe33afee9fe9960d61fad | Set 3 asset; not installed |
| act1_painted_hull_dark_v1.webp | v1 | 3b36ad2d3ef56efece2da04f58fb9f8ad0a0242dbf2c70344b855ab1a8bca801 | Set 3 asset; not installed |
| act1_painted_crate_barrel_v1.webp | v1 | 1006dcf3fecc93e0d853465d7acca8c41b0ce3d981c15835f900c89731d64d0a | Set 3 asset; not installed |
| act1_painted_cloth_bag_v1.webp | v1 | ef4a29bddfd0b42cc1e4466571d1e0d7f1f643721ff6916fcc4e7b2ec52380e3 | Set 3 asset; not installed |
| act1_painted_bark_v1.webp | v1 | a01d3a90ac0fa2b6c0d871fec190a2d09492adf72899d1fd91174e9562ec6565 | Set 3 asset; not installed |
| act1_painted_leaves_v1.webp | v1 | 2f84861660d3a3cc60a1edb9d29703ed08a303e2b9c5b5d8aa7e12846bd8f898 | Set 3 asset; not installed |
| act1_painted_grass_clump_v1.webp | v1 | ff33cc1ad1252833b4a54b865c920088e2d0cbc1256bf0909c58f8259946e987 | Set 3 asset; not installed |
| act1_painted_reeds_v1.webp | v1 | b0644a8f57e9fb82d8bcec15f8b0ea5588d14384bce15ee20d5bfb67bbcbecf5 | Set 3 asset; not installed |
| act1_painted_lilypad_v1.webp | v1 | 70fc5be2b2bd1cda10a561fa40c056666e92261a0de1f59ff45adf0d392905ac | Set 3 asset; not installed |
| act1_painted_water_v1.webp | v1 | d61f1beebe12af0b840b495470ba0e1d04b5fb61ae7a475557f48c36608a837c | Set 3 asset; not installed |
| HANDOFF_entry_2026-12-24_painted-frontier-ef-shuttle-plants.md | v1 | Self-hash supplied with delivery | Latest handoff |

A file cannot embed its own final hash without changing bytes. Final entry hash is supplied in delivery; later entries carry earlier handoff hashes.

## Checklist
- [x] Listed files created and decoded/checked.
- [x] Handoff entry made and current files list updated.
- [ ] Mitchell saves images in incoming and handoff in handoff.
- [x] No changes outside this documentation and art delivery; original game/source files untouched.
- [ ] Claude verifies hashes, installs Test World only (not references) and reports.
