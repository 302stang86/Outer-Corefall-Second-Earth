# HANDOFF — Three Props, Stage 1 — Outer Corefall: Second Earth
Date: 2026-12-29 | Test World only | Claude installs and tests.

## Delivery status
Two new importable GLB files, one approval-only ship livery sheet. The night ship final GLB is intentionally withheld until Mitchell selects a marking. No repo, game settings, scripts or original files were changed.

## Files and integrity
| Filename | Version | Bytes | SHA-256 | Format | Dimensions (feet) | Proposed install path |
|---|---|---:|---|---|---|---|
| models/tw_crop_plant_v1.glb | v1 | 32224 | e47aa7fc9822b7f9056d7f03e47d3b70318802af1b4afd98d4f36e4e62add636 | GLB 2.0 | 1.68 × 2.95 × 1.68 ft (W×H×D) | assets/models/tw_crop_plant_v1.glb |
| models/tw_shed_floor_v1.glb | v1 | 1982656 | 2c8c0db29f5d956216f662989100e12e85293e3303aff8932610a93981ba6ef6 | GLB 2.0 | 15.29 × 1.64 × 17.26 ft (W×H×D) | assets/models/tw_shed_floor_v1.glb |
| previews/Night_Ship_Marking_Options_v1.png | v1 | 2059674 | 0e3bee7b81b7045d31d6bf6f8761eb05d109af60822bdbfa216d7a5317fb36af | PNG | N/A; concept only | None — review only |

## Crop — tw_crop_plant_v1.glb
- New original three-shoot crop geometry with 15 curved, shaded green leaves and central veins; clustered compact stem base. Vertex colors in glTF, two matte double-sided materials. No alpha cards, bones, scripts, collision, or animation. 1,002 triangles. Fully grown height 0.900 m; measured width 0.5115 m, depth 0.5122 m; base exactly y=0 in glTF. Existing dry crop is a 64-triangle straw bundle ~0.58 m tall and ~0.61 m wide; same compact plant/bundle family, not an exact species reconstruction.
- Use in existing six planting slots; preserve growth scale 0.12 to 1.0 relative to base origin. Do not change growth behavior, field, soil or planting positions. Test at both scales and check contrast in midday and dawn; existing dead crop unchanged.

## Shed floor — tw_shed_floor_v1.glb
- Original worn poured-concrete albedo based on the project’s existing Painted Frontier concrete palette (generated with muted stains, dust and scuffs). Fully embedded texture. Single slab; 12 triangles, 4.66 × 5.26 m top, thickness 0.50 m, Y-up top center at (0,0,0), bounds x ±2.33, z ±2.63, y -0.50 to 0.
- The provided installation dimensions are authoritative; existing raw tw_corrugated_shed mesh bounds differ in width/depth before scene transformation. Claude must check actual interior installed transform/rotation and perimeter clearance before replacing placeholder; if floor extends beyond wall, do not resize silently, report fit conflict. Use current collision or a simple matching box, do not create duplicate colliders or z-fighting faces; top walking plane must stay at existing elevation.
- The texture is non-tiled, spans the full top, no scene-baked directional light; side uses a separate matte neutral material.

## Ship — decision pending
A: Rimway Freight, RW-217, worn rust-orange/cream stripe. B: Dustline Cargo, DL-084, slate-blue/cream stripe (recommended, avoids potential Redline confusion). C: Meridian Haul, MH-392, ochre/charcoal stripe. All original invented civilian brands. Preview is indicative livery only, not exact existing transport geometry.
After selection, build a clean intact ship family based on existing transport reference, nose −Z in glTF, centered hull at origin; requested footprint 112 ft long × 16 ft high × 39 ft wide; underside detail, red port tip, green starboard tip, white tail and belly lamp and separate emissive engine glow. Name nodes separately and preserve game behavior; do not change path, altitude, speed or settings. Confirm exact inter-crater transport source with Claude if not identifiable; existing retrieved shuttle_hull appears a damaged model and must not be treated as confirmed transport.

## Read-only reference review
- CB-assetslow commit 23c9cbcc96dbe6973a96a0a87e783e4796fd7432: checked library paths, retrieved library/plants/leaves_lowpoly.glb (large planar leaf asset) and library/house/floorstone.glb (flat modular panel). Neither directly fit the healthy crop silhouette or thick concrete slab. No CB asset geometry was copied.
- Outer-Corefall-Second-Earth first-slice commit eda96ddc7b06a810b357e4c80db1e167fb699569: inspected assets/models/tw_dead_crop.glb, tw_corrugated_shed.glb, bld_shed.glb, shuttle_hull.glb, shuttle_nacelle.glb, shuttle_wing.glb, and existing Painted Frontier concrete texture. New assets are original meshes (crop vertex-color painting, slab generated albedo); no source model overwritten.

## Acceptance / limitations
GLB headers, mesh indices, primitive attributes, triangle counts, node names, dimensions, and embedded textures inspected. Blender import verification performed during render. No Godot installation or in-game collision, scale, visual, performance, or save testing was performed. Claude installs only in Test World, confirms the floor edges do not show from exterior, verifies crop growth, and records any integration issues. No production changes until Mitchell approves.

## Actual GLB render previews
Both previews are 720 × 560 px Blender CPU renders from re-imported GLBs, not concept artwork. No in-engine claim. See Manifest_v1.csv for all delivered asset and review file hashes; SHA256SUMS.txt includes the manifest and handoff.
