# HANDOFF — Painted Frontier modular building textures v2

**Task:** Test World building exteriors and interiors — material-only texture set  
**Date:** 2026-12-24  
**Owner:** Mitchell  
**Installer:** Claude (after Mitchell confirms receipt)

## Scope and reason

Mitchell approved themes 5 (Shela and houses A/B/C), 2 (repair shop), and 4 (shed), plus all five exterior wall colors. This delivery supplies a complete new, restrained painted modular-material color set for the existing mesh surfaces. The goal is modern, practical space-age composite panels, aluminium, precast concrete and clean glazing rather than photorealistic siding, without redesigning buildings or adding geometry. All 31 textures are original procedural painted-look artwork, not hand-painted by a human, and are flat color only. Faint seams and broad color variation describe the materials; there are no baked directional shadows, logos or text.

### Approved building assignments

- Shela and houses A/B/C: theme 5, cream walls, light aluminium frames, cream doors, pale concrete. Sage/charcoal accents optional only on existing independent roles. Shela/A: warm white walls; B: soft sage; C: soft blue-grey. Light modern flooring; sand/sage/slate upholstery.
- Repair shop: theme 2, slate-blue walls, light or dark frames, blue door, pale concrete, soft blue-grey interior, dark flooring, painted steel.
- Shed: theme 4, rust walls, sand or dark frames, rust door, warm white interior, dark floor, painted steel. Keep the one cracked-glass variant here only.
- Preserve all existing windows, doors, roofs, furniture, building footprint and functionality. The flat roof texture does not imply a flat roof geometry conversion.

## Delivery and file inventory

Save this archive under the authorized incoming folder: C:\Users\mitch\Downloads\Outer world game files\ChatGPT handoff 12-24\incoming. Extract the archive into the parent ChatGPT handoff 12-24 folder, preserving the incoming and handoff subfolders. Never overwrite an existing file; if a collision occurs, compare hashes and stop if different.

New texture install destination proposed: assets/textures/test_world/painted_frontier/<exact filename>. Claude must verify that the isolated path and material references work with the actual Test World loader; do not edit original texture files or rebind any shared material globally. All textures are v2 by the approved naming convention and are NEW filenames, not binary replacements. The column below lists earlier v1 Painted Frontier role textures to keep as potential rollback references; retain the actually active pre-change material bindings, too.

All texture sizes are decoded 1024 × 1024, RGB sRGB, lossless WebP, embedded ICC, no alpha, no auxiliary maps. The subtle painted glass and blinds are color, not a glass transparency map.

| Exact filename | Batch | Version | Bytes | SHA-256 | Base color | Replaces | Earlier role rollback reference |
|---|---|---|---:|---|---|---|---|
| act1_painted_wall_panel_cream_v2.webp | Exterior | v2 | 29386 | 0e17d6be88af730bd1350753abd7967905904d633343985b032d371ad5b6cb51 | #D8CDB7 | New | siding_warm / siding_cool / brick / metal_panel by role (v1 role names where present) |
| act1_painted_wall_panel_slate_blue_v2.webp | Exterior | v2 | 26894 | aa5f43f36784b755a2bea9d801f0b59fb79cdf276fb69df78f605b8213e4ff47 | #748895 | New | siding_warm / siding_cool / brick / metal_panel by role (v1 role names where present) |
| act1_painted_wall_panel_sage_v2.webp | Exterior | v2 | 27136 | d4a802948e17ecd06ae2b2409e263c9f80928128135137905a40e14460323a71 | #83916D | New | siding_warm / siding_cool / brick / metal_panel by role (v1 role names where present) |
| act1_painted_wall_panel_rust_v2.webp | Exterior | v2 | 26856 | 6f4376c9a2033f595a529a85861d1d857b3b622673b7136f39c7bfc97409b9cd | #B7775A | New | siding_warm / siding_cool / brick / metal_panel by role (v1 role names where present) |
| act1_painted_wall_panel_charcoal_v2.webp | Exterior | v2 | 28836 | ba30df3eb73816893735b3acd0d1f3d23b6c78b93d1ee3f90c10a88654ad2e2d | #4A5057 | New | siding_warm / siding_cool / brick / metal_panel by role (v1 role names where present) |
| act1_painted_concrete_precast_v2.webp | Exterior | v2 | 120584 | a4a7d00e80c1b7a9c416cee6570d3bb2485b2b22ad2ce054d8603a8b6e8f9a5e | #B8B7AD | New | foundation by role (v1 role names where present) |
| act1_painted_roof_slab_v2.webp | Exterior | v2 | 28326 | 0786738816b63e0944f5b18cb831058e24d61298ba36ae239fb980fb08cafce1 | #B9B9B1 | New | roof (v1 role names where present) |
| act1_painted_frame_aluminium_light_v2.webp | Exterior | v2 | 34050 | adf8adafab5ed98be600f014e9971cdf6717b149a27bc5978b3ed09c5424b991 | #AAB2B5 | New | trim / hardware by role (v1 role names where present) |
| act1_painted_frame_aluminium_dark_v2.webp | Exterior | v2 | 33976 | 7bfc5be4d3f2f78f1bd357dca4c731a39e86cfa384b400a1477fd64ea039d0d9 | #535F65 | New | trim / hardware by role (v1 role names where present) |
| act1_painted_frame_aluminium_sand_v2.webp | Exterior | v2 | 34594 | 553e0f38409aee0d6499593879bec4a1e5f279ad10cf429d4ae48d4397c74e06 | #B7A181 | New | trim / hardware by role (v1 role names where present) |
| act1_painted_door_panel_cream_v2.webp | Exterior | v2 | 24964 | 238cefb5d4813aa233135ba9f4a5c522f941572d0565713708ca2711e046e905 | #C5B9A4 | New | door (v1 role names where present) |
| act1_painted_door_panel_slate_blue_v2.webp | Exterior | v2 | 24726 | 124eb9278a153fcd0be3e86ddd08caf400aff72290fbd4d231e96882ec1ed302 | #5F7482 | New | door (v1 role names where present) |
| act1_painted_door_panel_rust_v2.webp | Exterior | v2 | 25338 | dda001b7d94122da0a2088784d1f02bb87361f65267241a5e1631bbb9372a421 | #A46C55 | New | door (v1 role names where present) |
| act1_painted_glass_window_v2.webp | Exterior | v2 | 58484 | fb22a1ce8a1bf39101061f282bab39fec0467637618c173e2e98b728bca47ad1 | #869AA6 | New | glass (v1 role names where present) |
| act1_painted_glass_window_cracked_v2.webp | Exterior | v2 | 62594 | b40dc4dc4ca810e1ff54598e945d62c11dc2c3643eb31329e97ba1f6409ce88a | #869AA6 | New | glass (v1 role names where present) |
| act1_painted_step_concrete_v2.webp | Exterior | v2 | 97174 | 590dca73f5f09180e98f02241adb8e2adfe9229fa5ab5fc6a5d0ff9e63d3e9c2 | #B1AFA4 | New | foundation by role (v1 role names where present) |
| act1_painted_wall_paint_warm_white_v2.webp | Interior | v2 | 27204 | 363bc17d555cf3a25709593fcc6a1d5104a1811fcd7bbd585477a4d5528f7900 | #E0D8C8 | New | wall_plaster (v1 role names where present) |
| act1_painted_wall_paint_soft_sage_v2.webp | Interior | v2 | 27736 | a4add55a2367db69f810f67ca04ff2959fa7efb90b595dbe701ca06b04d7744e | #B2B9A0 | New | wall_plaster (v1 role names where present) |
| act1_painted_wall_paint_soft_blue_grey_v2.webp | Interior | v2 | 26846 | 812cecad528453706aa028c47b70f1b90737bfd5f6016b5048b6789990965155 | #A7B5BD | New | wall_plaster (v1 role names where present) |
| act1_painted_floor_modern_light_v2.webp | Interior | v2 | 30514 | dd5b5369904a38efbf150aab6a371ac1e035c4ce3df9e20bece8be5f5324063c | #C0B8A6 | New | floor (v1 role names where present) |
| act1_painted_floor_modern_dark_v2.webp | Interior | v2 | 29554 | f8fd9d723843790a26400f405ea406a57a15190af15a34a29e49c64025a90917 | #646B6B | New | floor (v1 role names where present) |
| act1_painted_ceiling_panel_v2.webp | Interior | v2 | 23266 | face777a17a6cbdc812c7c55bfcf36b8bdf2b511bc986f6c23ace3d74134b63b | #DADBD3 | New | wall_plaster (v1 role names where present) |
| act1_painted_trim_baseboard_white_v2.webp | Interior | v2 | 24832 | 865808e5d9b9ff6380da71ab64dc7de17c041246b7f162a396ac469e8e8dde49 | #DDD5C4 | New | trim (v1 role names where present) |
| act1_painted_trim_baseboard_aluminium_v2.webp | Interior | v2 | 30758 | 6574493f86b2634a6698dae76c912ce5d6341d37ece47ec31acb22fe4009c241 | #A5ACA9 | New | trim (v1 role names where present) |
| act1_painted_counter_laminate_v2.webp | Interior | v2 | 69330 | 79041774454e954c9a84ee24ba90d0352a4da9381984f1d48519fd5b7398afac | #B5B2A8 | New | appliance_metal / wood / floor by role (v1 role names where present) |
| act1_painted_cabinet_painted_v2.webp | Interior | v2 | 27326 | 3fabf0ed3a24881411b61aab946b13ff8d41cacbb464d27885445a20f217940c | #C4C9B6 | New | appliance_metal / wood / floor by role (v1 role names where present) |
| act1_painted_fabric_modern_sand_v2.webp | Interior | v2 | 97838 | 0cd145794a9e87f8c1213618298bfea8101b8ab5f6e7c806df5482e9fb9d8eb5 | #B7A58C | New | fabric (v1 role names where present) |
| act1_painted_fabric_modern_sage_v2.webp | Interior | v2 | 98762 | 48e7432c231d4e1ac334b3fe6586bb50d5c7f48bd4a6b22b6f376fcd99a9484d | #8E9F86 | New | fabric (v1 role names where present) |
| act1_painted_fabric_modern_slate_blue_v2.webp | Interior | v2 | 120064 | a2780acc149b506320613c434678b761fe3c75bc3f61a9ab8f7cf2f8b50197a2 | #758B9A | New | fabric (v1 role names where present) |
| act1_painted_wood_light_v2.webp | Interior | v2 | 41174 | 98be26b9a13b3c58e688449233358c12a178dbf0d05b3b0963ad8b9d240bf40f | #C5B89F | New | wood (v1 role names where present) |
| act1_painted_metal_workshop_v2.webp | Interior | v2 | 41372 | 29a49086f05fc104d75f85a36b2a4869b4c16dd668763c7cc9e1a9e041c7051d | #687A82 | New | metal_panel / appliance_metal (v1 role names where present) |

### Documents and packaging
- Test_World_Modular_Building_Material_Map_v2.pdf: v2, 5459 bytes, SHA-256 a7a51814190c828284f3a0df4605ec5d0c9d2616097570194b0f690e630b6ac3; one-page PDF (17 × 11 inches, landscape), mapping reference only, no game install; new.
- HANDOFF_entry_2026-12-24_modular-building-textures.md: new handoff, Markdown, no game install. Included verbatim in the archive and separately downloadable.
- Painted_Frontier_Modular_Buildings_v2.zip: v2, new package; contains 31 complete textures, the PDF and this handoff. No game install for the ZIP itself. Final exact archive and handoff byte counts and SHA-256 are supplied alongside download links: a file cannot reliably contain its own checksum, nor can an archive include the final checksum of itself while containing this entry.
## Mapping and installer checks
The included one-page PDF lists every source material and furniture name supplied by Claude. Full filenames use the stated prefix and suffix. Choose by actual surface role and building, not material name alone. Use Test World-local material instances and existing switch path. If two incompatible surface roles share a material slot with no safe distinction, report this to Mitchell before proceeding. Do not change a mesh, UV layout, collision, script or setting on behalf of this handoff. Claude alone handles allowed installation. Preserve the normal New Game / Start Game completely.
## Verification and limitations
- All 31 WebPs decoded successfully. Verified 1024×1024 RGB, sRGB profile present, exact opposing-edge pixel equality on both axes after decoding. Procedural material details are periodic; seam checks passed. Visual QA also checked a reduced contact sheet.
- The PDF renders as one page and was visually inspected.
- Source game model UVs, actual material assignment, in-engine seams (including mipmapping and anisotropy), lighting, glass transparency, appearance, FPS, VRAM, and F8 switching are not verified. Color-map-only textures do not guarantee any FPS improvement; Claude should compare identical scene and settings. A repeated faint door handle area must not be mistaken for a physical handle.
- If the existing UVs cause excessive repetition, or original normal/roughness/shader settings dominate the appearance, report that rather than changing geometry or settings.
- No questions are outstanding for art production. Claude must confirm material roles and any ambiguous bindings before installation.
## Sources and license
All 31 textures are newly created original procedural artwork for Mitchell’s project. The earlier user-supplied modular architecture image and concepts were used only as aesthetic direction; no pixels, screenshots or third-party textures were incorporated. No external source, CC0 download, or attribution link applies. The PDF and handoff are original documents. Mitchell may use the original deliverables in the project.
## What was not changed
No game access or edits; no repository, GitHub, settings, project.godot, scripts, geometry, models, UVs, CB-assetslow, CB-human, CB-monster, rigs, animations, characters, NPCs, animals, sky, UI, terrain, crater walls, pond, quests, story, saves, collision, doors, interactions, spawn points, heightmap, coordinates, or prior branches. No installation or commit by ChatGPT.
## Rollback
Retain the current realistic and v1 Painted Frontier files and prior Test World material bindings. Restore the precise pre-v2 binding for only the affected building/material role (see role references above), or switch back using the existing Test World F8 route after Claude verifies it; do not delete/replace any previous file. Preserve realistic-v1 and field-test-1 through field-test-21.
## CURRENT FILES
Cumulative register carried forward from the prior handoff; historical hashes are reported, not independently reverified. Earlier assets are preserved even where a v2 binding is proposed. Claude's separate report is not a ChatGPT-delivered file.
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
| HANDOFF_entry_2026-12-24_painted-frontier-ef-shuttle-plants.md | v1 | d6c2d4aad1c165862ebbea25bf61c7a732c5c9eee4881f0e1bfeff0734f46c8f | Set 3 handoff |
| act1_painted_settlement_concept_v1.webp | v1 | c6c0a4675305d63e7044b5ac3574d2a3b3a7138af60f99ff74c51953fa1e7248 | New reference |
| act1_painted_swatch_sheet_v1.png | v1 | 3f2def4c2abeec89c7a931c9716e6e2eed2e2d098ea3595a3a18a76cabafd209 | New reference |
| HANDOFF_entry_2026-12-24_painted-frontier-g-reference.md | v1 | e75750f96ffeec98b817784e03055e58605faab9d51e2886eeae8664e03706bc | Prior set handoff |
| Painted_Frontier_Test_World_v1.zip | v1 | aed5dfbf88cca77aee292f3f06dab30c74aab248c46722903171279db725c3aa | Packaging only; no game install |
| HANDOFF_entry_2026-12-24_painted-frontier-zip.md | v1 | ce09548691914006f5ee8b17b8422fe67446ec2c3c973d12c178167f0cd450af | Prior handoff |
| Test_World_Build_10b_Recording_Review_v1.md | v1 | c354c6c3e583bf4d30b1f7be8eb4c435b6da48d5f82f434566033ed2a59dcaef | Review reference; not installed |
| HANDOFF_entry_2026-12-24_test-world-recording-review.md | v1 | ce053d17c5f1179bc57cfe08c7362d0ba7dd16a69cedae57e9ef08b436bde46c | Prior handoff |
| Test_World_Modular_Frontier_Building_Themes_v1.png | v1 | cbd31abb5a63200f6e3506a206fa1f6e0dbc9aebca33af56da3745328706ed6c | Older concept retained, superseded by v2 for comparison only |
| HANDOFF_entry_2026-12-24_modular-building-themes.md | v1 | ec2febc999b945ff1ecef9f5e7567d94175a06d7628e7fafa33d72bed58df3a5 | Prior handoff |
| Test_World_Modular_Frontier_Building_Themes_v2.png | v2 | d092305fb51ad5329e08ed8e185ed87fe1058f26f5807fe1c87e3cd2dcc441be | Latest concept comparison; not installed |
| HANDOFF_entry_2026-12-24_modular-building-reference-themes.md | v1 | 913c84402b7d63e4ea4ac1ddd9b54942f05ce1c7a0e40bfc5cd25ade13f0fd3d | Prior handoff |
| act1_painted_wall_panel_cream_v2.webp | v2 | 0e17d6be88af730bd1350753abd7967905904d633343985b032d371ad5b6cb51 | New modular building asset, not installed |
| act1_painted_wall_panel_slate_blue_v2.webp | v2 | aa5f43f36784b755a2bea9d801f0b59fb79cdf276fb69df78f605b8213e4ff47 | New modular building asset, not installed |
| act1_painted_wall_panel_sage_v2.webp | v2 | d4a802948e17ecd06ae2b2409e263c9f80928128135137905a40e14460323a71 | New modular building asset, not installed |
| act1_painted_wall_panel_rust_v2.webp | v2 | 6f4376c9a2033f595a529a85861d1d857b3b622673b7136f39c7bfc97409b9cd | New modular building asset, not installed |
| act1_painted_wall_panel_charcoal_v2.webp | v2 | ba30df3eb73816893735b3acd0d1f3d23b6c78b93d1ee3f90c10a88654ad2e2d | New modular building asset, not installed |
| act1_painted_concrete_precast_v2.webp | v2 | a4a7d00e80c1b7a9c416cee6570d3bb2485b2b22ad2ce054d8603a8b6e8f9a5e | New modular building asset, not installed |
| act1_painted_roof_slab_v2.webp | v2 | 0786738816b63e0944f5b18cb831058e24d61298ba36ae239fb980fb08cafce1 | New modular building asset, not installed |
| act1_painted_frame_aluminium_light_v2.webp | v2 | adf8adafab5ed98be600f014e9971cdf6717b149a27bc5978b3ed09c5424b991 | New modular building asset, not installed |
| act1_painted_frame_aluminium_dark_v2.webp | v2 | 7bfc5be4d3f2f78f1bd357dca4c731a39e86cfa384b400a1477fd64ea039d0d9 | New modular building asset, not installed |
| act1_painted_frame_aluminium_sand_v2.webp | v2 | 553e0f38409aee0d6499593879bec4a1e5f279ad10cf429d4ae48d4397c74e06 | New modular building asset, not installed |
| act1_painted_door_panel_cream_v2.webp | v2 | 238cefb5d4813aa233135ba9f4a5c522f941572d0565713708ca2711e046e905 | New modular building asset, not installed |
| act1_painted_door_panel_slate_blue_v2.webp | v2 | 124eb9278a153fcd0be3e86ddd08caf400aff72290fbd4d231e96882ec1ed302 | New modular building asset, not installed |
| act1_painted_door_panel_rust_v2.webp | v2 | dda001b7d94122da0a2088784d1f02bb87361f65267241a5e1631bbb9372a421 | New modular building asset, not installed |
| act1_painted_glass_window_v2.webp | v2 | fb22a1ce8a1bf39101061f282bab39fec0467637618c173e2e98b728bca47ad1 | New modular building asset, not installed |
| act1_painted_glass_window_cracked_v2.webp | v2 | b40dc4dc4ca810e1ff54598e945d62c11dc2c3643eb31329e97ba1f6409ce88a | New modular building asset, not installed |
| act1_painted_step_concrete_v2.webp | v2 | 590dca73f5f09180e98f02241adb8e2adfe9229fa5ab5fc6a5d0ff9e63d3e9c2 | New modular building asset, not installed |
| act1_painted_wall_paint_warm_white_v2.webp | v2 | 363bc17d555cf3a25709593fcc6a1d5104a1811fcd7bbd585477a4d5528f7900 | New modular building asset, not installed |
| act1_painted_wall_paint_soft_sage_v2.webp | v2 | a4add55a2367db69f810f67ca04ff2959fa7efb90b595dbe701ca06b04d7744e | New modular building asset, not installed |
| act1_painted_wall_paint_soft_blue_grey_v2.webp | v2 | 812cecad528453706aa028c47b70f1b90737bfd5f6016b5048b6789990965155 | New modular building asset, not installed |
| act1_painted_floor_modern_light_v2.webp | v2 | dd5b5369904a38efbf150aab6a371ac1e035c4ce3df9e20bece8be5f5324063c | New modular building asset, not installed |
| act1_painted_floor_modern_dark_v2.webp | v2 | f8fd9d723843790a26400f405ea406a57a15190af15a34a29e49c64025a90917 | New modular building asset, not installed |
| act1_painted_ceiling_panel_v2.webp | v2 | face777a17a6cbdc812c7c55bfcf36b8bdf2b511bc986f6c23ace3d74134b63b | New modular building asset, not installed |
| act1_painted_trim_baseboard_white_v2.webp | v2 | 865808e5d9b9ff6380da71ab64dc7de17c041246b7f162a396ac469e8e8dde49 | New modular building asset, not installed |
| act1_painted_trim_baseboard_aluminium_v2.webp | v2 | 6574493f86b2634a6698dae76c912ce5d6341d37ece47ec31acb22fe4009c241 | New modular building asset, not installed |
| act1_painted_counter_laminate_v2.webp | v2 | 79041774454e954c9a84ee24ba90d0352a4da9381984f1d48519fd5b7398afac | New modular building asset, not installed |
| act1_painted_cabinet_painted_v2.webp | v2 | 3fabf0ed3a24881411b61aab946b13ff8d41cacbb464d27885445a20f217940c | New modular building asset, not installed |
| act1_painted_fabric_modern_sand_v2.webp | v2 | 0cd145794a9e87f8c1213618298bfea8101b8ab5f6e7c806df5482e9fb9d8eb5 | New modular building asset, not installed |
| act1_painted_fabric_modern_sage_v2.webp | v2 | 48e7432c231d4e1ac334b3fe6586bb50d5c7f48bd4a6b22b6f376fcd99a9484d | New modular building asset, not installed |
| act1_painted_fabric_modern_slate_blue_v2.webp | v2 | a2780acc149b506320613c434678b761fe3c75bc3f61a9ab8f7cf2f8b50197a2 | New modular building asset, not installed |
| act1_painted_wood_light_v2.webp | v2 | 98be26b9a13b3c58e688449233358c12a178dbf0d05b3b0963ad8b9d240bf40f | New modular building asset, not installed |
| act1_painted_metal_workshop_v2.webp | v2 | 29a49086f05fc104d75f85a36b2a4869b4c16dd668763c7cc9e1a9e041c7051d | New modular building asset, not installed |
| Test_World_Modular_Building_Material_Map_v2.pdf | v2 | a7a51814190c828284f3a0df4605ec5d0c9d2616097570194b0f690e630b6ac3 | New reference |
| HANDOFF_entry_2026-12-24_modular-building-textures.md | v1 | Final hash supplied alongside download | New handoff |
| Painted_Frontier_Modular_Buildings_v2.zip | v2 | Final hash supplied alongside download | New archive |

## Completion checklist
- [x] 31 texture files plus one mapping PDF created and verified.
- [x] One handoff entry made.
- [x] ZIP contains complete current files for this change in incoming/ and handoff/.
- [ ] Mitchell saves to the two authorized PC folders and confirms receipt.
- [ ] Claude independently verifies hashes, installs only in Test World, and tests.
- [x] No existing file, game or repository modified.