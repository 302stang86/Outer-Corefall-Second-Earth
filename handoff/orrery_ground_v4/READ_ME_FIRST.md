# Outer Corefall — Orrery Pit ground, new buildings and signs V4
**Installation scope: Test World only.** Source: Mitchell/Claude HANDOFF_ORRERY_GROUND_V4.md.
Art and construction references only. Claude installs, tests and commits. No game or tool repository has been modified.

## 1. Ground assets
All new ground files are 1024×1024 RGB, sRGB WebP (quality 95), periodic wrapping base color. No baked illumination, normal, height or roughness texture, roads, kerb lines, structures or objects. They are separate world-space tiles, not overlays. Use repeat/mipmaps and normal terrain blending already implemented. Preserve current world-space coordinate origin and road/path masks.

| ID | file | world repeat | direction |
|---|---|---:|---|
| sidewalk_paving | `textures/orrery_painted_sidewalk_paving_basecolor_v1.webp` | 6 ft / 1.8288 m | 2×2 subtle 3-ft concrete slabs; joints part of flat color, no physical relief |
| lawn_wellkept | `textures/orrery_painted_lawn_wellkept_basecolor_v1.webp` | 8 ft / 2.4384 m | healthy short grass, subtle mowing/brush variation; no dirt patches |
| city_asphalt | `textures/orrery_painted_city_asphalt_basecolor_v2.webp` | retain current installed scale | recommended replacement, even charcoal-gray aggregate without cracks, fixed tracks or markings |

**Versioning:** the asphalt is an optional v2 replacement of the existing v1, not a duplicate ID or destructive overwrite. Switch the material reference only after comparing screenshots. New sidewalks and lawn use the exact requested v1 names. Keep kerb line, painted road edges and all lane marking masks in terrain painter, not baked into tile. Do not add overlay strips or raised kerbs. If desired, add faint lane wear using an existing paint mask following actual road centerlines (not a periodic directional tire mark).

### Review of existing shipped ground art
Reviewed all seven actual v1 textures from the previous painted art ZIP. Current in-game shader/tile placement cannot be verified from images alone.

| Existing ID | Decision | Reason |
|---|---|---|
| crater_floor_soil | Keep outside walls | Rough rusty mineral ground with distinct cavities contrasts with the maintained city; mirror pattern visible at long range, optionally improve later if distracting. |
| city_asphalt | Replace with supplied v2 | Existing tile contains dark cracks and obvious repeating patch symmetry. New tile is flatter, cleaner and suitably even. |
| gravel_path | Keep for alleys | Natural subtle pebbles communicate secondary routes; watch repetitive pebble clusters on long runs. |
| dirt_track | Keep outside walls | Warm dusty soil communicates unpaved travel; not for maintained city streets. |
| tilled_crops | Keep on farm | Deliberate furrow rows suit cultivated soil, not lawns. Align existing UV orientation to planting direction. |
| cemetery_grass_stone | Keep in cemetery only | Grass/stones have useful memorial character, but visible browning and rocks are wrong for city lawns. If a more maintained cemetery is wanted, use its existing mask and discuss with Mitchell before redesigning. |
| landing_pad_concrete | Keep for pad only | Moderate mottling and joint detail suit operational landing surfaces, not pedestrian sidewalks. No new pad marking art needed. |

No terrain height changes. Flatten only where the existing building system already requires it; avoid vegetation within footprints. Maintain current cemetery boundary, grave layout, crater wall and quest/map layouts.

## 2. Sign textures
All eleven exact-size 1024×256 RGB WebP, opaque, original wordmarks and small pictograms, matching previous Orrery double-border sign graphics. No invented real trademarks or faction crest. The seven required signs are supplied, plus the four optional labels (ship/shuttle station, farm, pump, quad for sale). Use 4:1 sign board aspect ratio; retain text labels for interaction UI where already used. Replace world floating labels only where a sign actually functions. Signs are albedo only; no emissive unless already configured. Diner uses cream ground and blue lettering/border in the previous Diner style. Full text and file index in SIGN_SCHEDULE.csv.

## 3. Seven new building concepts and front elevations
Each per_building/ID contains building.json, front-only openings.csv, details.csv, and painted concept crop. Front elevations are in elevations/ and show common 14 px/ft scale. Actual approved plan coordinates and geometry: seven footprints and NW positions from V4, exact story count, facade, roof type, eave/wall and peak heights retained. T1 is two stories, other six single story. Roof material recommendation: existing roof_charcoal_standing_seam; no new wall art required.

**Opening schedule status:** No current front opening data other than V4's verbal descriptions were supplied. The 33 opening positions/dimensions are proposed reference schedules, not confirmed changes to existing geometry. Compare actual game data first; install only necessary approved visual adjustments. No changes to other walls, doors' gameplay/state or interior layout. The three V1 bay sizes (14×10 ft) are fixed by source. No additional building placements, populations, interiors or interactive functionality authorized.

Front positions are measured from the viewer's left corner looking straight at the front from outside. S front = SW corner, coordinate x increases east. N front = NE corner, coordinate x decreases west. Sill is vertical height from existing finished floor; width and height are cutout sizes, all feet. Convert using project scale (1 ft = 0.3048 m if meter-based). Windows remain separate actual wall openings; preserve existing interaction mapping and collision.
- V1: Three spaced roll-up bays; office door and two windows all in east portion. No mechanic shop clutter or vehicles yet. Office canopy only, sign above middle garage bay.
- T1: Symmetry, centered double doors, 4 lower and 5 upper windows, civic canopy. No external stair/raised entrance implied by illustration: threshold flush and accessible on existing grade. Fixed source wall height 22 ft, peak 32 ft.
- T2: Center door, two display windows, awning; red-brick gable facade.
- H1: Center door and broad paired glazing, timber accents, practical awning. No goods rack model.
- B1: Smaller windows, centered door, restrained dark awning, 2-ft brick parapet. Flat roof hidden; no roof access changes.
- B2: Central entry, twin display windows, sand awning, cream stucco.
- R1: Proposed right-hand (west end, viewed from north) door, two display openings, small canopy over entrance. Shed high edge at rear/south; straight street-facing front silhouette preferable to a diagonal stylized concept. If existing door centered and quest/access already depends on it, retain existing placement rather than forcing this alternative.

Concept board is style guidance: stylized architectural scale, some extra vents, lights, props and doorstep details are illustrative only. Exact position, number, roof orientation, boundary, heights and openings in V4 source and the dimensioned schedules supersede the concept image. Do not model depicted extras automatically. Front-only drawings are not full 3D building meshes. Side/rear schedules not changed. Resolve canopy depth within existing parcel/sidewalk clearance and do not block passage. Sign board dimensions preserve 4:1 aspect.

## 4. Streetlights
Keep installation interval of 75 ft (22.86 m) along sidewalk, arm over road. Use existing pole scene if possible. Visual proposal: one dark painted-steel tapered pole, 13 ft overall nominal, 0.45 ft pole diameter at base, 3-ft lateral curved arm ending in a shallow industrial metal shade 1.2–1.5 ft across and warm pale diffuser. Reuse existing painted_dark_steel and simple warm diffuser tint #f1d8a0 (color proposal only). No separate painted pole texture needed; no unique material per instance. Mount base inside sidewalk, avoid doorway or crosswalk obstruction, point arm toward road. No changes to fixed spacing. Actual light properties, optimization and visibility set by Claude only after field check. A concept image is supplied in reference/.

## 5. Field checks
1. Test on copied Test World only; compare same camera and time-of-day before/after. Ensure no raised terrain slabs, edge flicker or new collision objects from textures.
2. Inspect lawn and sidewalks at ground level and elevated view; repeat across tile boundaries in both directions, mip-map at distance. Sidewalk joints are subdued and intentional; no broken seam.
3. Inspect asphalt for clean, maintained road; preserve existing kerb and line masks. If v2 fails on-screen compare, retain v1.
4. Check each facade against fixed footprint and source coordinates; signs readable and no stretching, actual openings fit existing geometry; canopy, door frame and collision don't obstruct the sidewalk.
5. Keep vehicles, NPCs, quest triggers, maps, navigation and game behavior untouched. No production branch changes. No additional asset needs assumed. Validate performance with the MC and Shela in city.
6. Confirm texture imports as sRGB, repeat, mipmaps; avoid additional texture copies for signs; same shared materials otherwise.

Checksum manifest included. Art created in this package is original. Previous source art only referenced for review, not duplicated except the new assets and concepts.
