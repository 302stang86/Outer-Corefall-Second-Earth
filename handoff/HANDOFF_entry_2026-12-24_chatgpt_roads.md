# HANDOFF entry — 2026-12-24 — farm roads and paths review (ChatGPT)

**Status: read-only review and implementation brief. No game files changed. Claude implements only after the user confirms the interpretation and approves the scope.**

Session goal: make gravel roads and worn dirt paths naturally winding, connect the occupied houses and repair shop entrances with gravel, provide a gravel parking area at the repair shop, and connect the gravel network to the goat pen, Hurley's shed and the pond dock with worn dirt paths.

User wording interpreted: “not the repair shop should have a parking lot” likely means “note the repair shop should have a parking lot”; “she” likely means “shed.” Confirmation requested. “Each house” interpreted as Shela's house and the three survivor houses; do not extend gravel to the ruined houses without approval. Preserve the existing field access spur as a quest-related route unless the user specifically requests removal. Batch 2B texture variants remain on hold until separately accepted.

## Verified source and findings

Read-only review of GitHub branch `first-slice`, observed head `e1daf6533e9626178ecec46109619e8150cd3fa3`:
https://github.com/302stang86/Outer-Corefall-Second-Earth/tree/e1daf6533e9626178ecec46109619e8150cd3fa3

- `HANDOFF.md`: ChatGPT does not edit the repo; Claude alone implements, tests and commits. Batch 2A textures are installed by Claude, but the log does not record field-test acceptance.
- `scripts/world_data.gd` lines 31–57: road definitions in feet (X east, Z south). Four gravel polylines and three local worn paths; the current worn-path list does not include a dock connection. The existing paths originate near Shela's front door; the current field spur is intentional. The main/wreck road and ruins road are separate and must stay as-is.
- `scripts/terrain.gd` lines 176–254, 373–406: path_weights() uses distance to straight polyline segments, with seeded _wobble() only perturbing edge distance, not centerlines. Gravel uses smoothstep(5.0,7.6) feet and worn dirt 2.6–5.4 feet; these are half-widths/edge bands. The 2048 RG8 mask covers 3600 ft and uses per-segment bounding boxes with 11 ft padding. R=gravel/G=worn dirt; gravel takes priority. grass_ok() separately checks those weights and extra gravel clearance. This explains angular alignments and why a parking lot must also be included in the mask and grass exclusions.
- `shaders/ground.gdshader` lines 48–76 and `scripts/ground_look.gd`: existing gravel/albedo + normal and grass/albedo + normal are already wired in. Keep their appearance, tile scale and fallbacks. Shader rock/worn/grass blending means coverage should be checked in play.
- `scripts/crater.gd` _build_house(), _build_house_door(), _build_shed(), _build_survivor_houses(); generated `building_house_a_layout.gd`, `building_house_b_layout.gd`, `building_house_c_layout.gd`, `building_shed_layout.gd`; `scripts/free_play.gd` _build_repair_shop(), _build_fishing(); `scripts/quest2.gd` _build_pen(); `scripts/pond_shape.gd`: derive road endpoints from actual doors/gate/dock rather than building centers. Current survivor house endpoints are not all door-aligned.

### Anchors for Claude to verify against the visible scene
Coordinates below are approximate X/Z feet derived from source; local building offsets in the layout files are meters (divide by 0.3048). Door thresholds and exterior landing geometry must be visually checked, not simply copied as final centerline endpoints. These are not proposed building relocations.

| Destination | Current code-derived anchor (X,Z ft) | Notes |
|---|---|---|
| Shela front entrance | (-200,1069) | South wall; actual depth 38 ft in code despite stale comment. Existing gravel begins (-200,1068). Keep front access; preserve kitchen back door and existing interactions. |
| Survivor A | (~394.4,975.0) | South door x+4.40 m from (380,960); current endpoint (380,1003) is offset and short. |
| Survivor B | (~502.0,1027.0) | South door x+0.60 m from (500,1010); current endpoint (500,1049) is short. |
| Survivor C | (~613.8,981.0) | South door x-1.90 m from (620,965); current endpoint (620,1004) is offset and short. |
| Repair shop front door | (~745.7 west,243.5 north), i.e. (-745.7,-243.5) | Center (-760,-260); exact offsets +4.359 m X and +5.029 m Z. Existing endpoint (-746,-238) is close. |
| Goat pen north gate | (-210,1145) | Fence gap; gameplay gate point is (-210,~1141.7), 1 m outside. Keep both gate and fence unchanged. |
| Hurley's shed north door | (~125.1 west,1091.0), i.e. (-125.1,1091.0) | Center (-130,1100), offsets +1.488 m X and -2.743 m Z. Existing path ends (-125,1086). |
| Pond dock | (~-248.3,922.9) | Generated shore point at DOCK_ANGLE=-0.35 and 5% outward from shore radius, from existing free_play.gd. Verify actual landward end/shore barrier gap and end path on dry land at the deck, not into water. |

## Proposed implementation (Claude only)
1. Back up full local PC project (GitHub excludes important GLBs); verify backup and create a new rollback branch before edits. Re-read latest HANDOFF and check branch diff. Do not modify the master log history.
2. Update only the local road layout in world_data.gd and corresponding terrain path mask/grass exclusion logic as needed. Use safely sampled smooth curves (e.g., centripetal Catmull-Rom or cubic curves) with asymmetric gentle bends and subtle width variation; keep entrance, intersection and gate/dock anchors fixed. Sample densely enough to avoid visible corners or mask gaps; avoid repeating zigzag/sine patterns and overshoot into obstacles. Retain existing gravel and worn-path width ranges as a starting point.
3. Gravel: one connected winding network from Shela's front entrance to all three survivor front entrances and the repair shop entrance. Branch smoothly as needed, with short tapered approaches meeting the actual landings without gravel passing under walls, through buildings, fences, the field, or water. Check the initial shop-bound segment around Shela's house for clearance. Keep the occupied-house road hierarchy obvious. Preserve access to the main and ruins road without changing their centerlines.
4. Repair shop: proposed unmarked gravel parking pad around 45 x 30 ft (size is a starting suggestion, subject to actual slope/clearance). Place outside the south front face where terrain permits; route continuous gravel into the pad and from the pad to the actual pedestrian entrance. Use a rounded irregular outline, feathered edges, no curb, no paving/paint marks, no new props. Check clear door swing/threshold and adequate walkable room. If the existing slope cannot support a plausible parking area without grading, stop and ask rather than touch the heightmap.
5. Worn local dirt route: start at the gravel road, reach the goat pen's north gate, continue via connected exterior paths to Hurley's shed north door, then to the landward pond dock entrance. Prefer an intuitive connected trail with short spurs or shared junction where necessary so it does not force a crossing through the pen, shed, house, crops or pond. Do not duplicate a path where gravel already provides the shared segment. Keep the existing field spur unless separately approved for removal. Check current Shela walking route visually; never change NPC waypoints/behavior to match aesthetics under this scope.
6. Keep the same evaluated smooth road/path shapes for both masks and grass placement. Parking pad requires a shape-aware weight and its full bounds in _bake_path_mask(); a larger radius alone is insufficient if existing 11 ft bounding boxes omit pixels. Include the pad in grass_ok() exclusion. Preserve deterministic noise; check that gravel wins at intersections, dirt has no grass in traveled center, shoulder transitions remain natural, and existing gravel/grass albedo/normal materials do not change. Avoid per-pixel resampling or unnecessary resolution increase; cache sampled curves if needed.
7. This is surface appearance only: no terrain carving/flattening, no mesh/collision edits, no movement, AI, story, quest, save, item, gameplay, buildings, props or model changes. Do not touch rut_at/_carve_rut (crash gouge), pond shape/barriers or major world roads. No edits to CB asset repositories, no new paid assets or textures.

## Test checklist before commit / user field test
- Godot scene loads with no parse/runtime errors. Inspect overhead at full farm and shop scale to confirm visible curved centerlines, smooth junctions and continuous connectivity.
- Walk from gravel to Shela front door, survivor A, B and C door thresholds, shop parking and shop door; do not change locked-door states. No visible gaps, routes through walls, abrupt corners or grass clipping. Confirm parking visually plausible on current slope and continuously connected.
- Walk gravel -> goat pen gate -> shed entry -> landward end of pond dock; verify the existing field path still reaches the field. No fence/water crossings, dock collision changes or blocked entrances. Confirm Shela's existing route and quest interactions remain unaffected.
- Inspect path mask coverage, particularly parking corners and curves, confirm no grass on traveled surfaces; compare old/new screenshots in same graphics settings and camera positions. Confirm main/ruins roads, crash rut, heightmap, terrain collision, saves, and existing content unchanged. Compare startup time and FPS with the pre-change build. Report actual results, not assumed passes. User field test and acceptance before further tasks.
- Record exact changed filenames, rollback branch, and test outcomes in master HANDOFF; commit only via Claude after authorization.

## Files created / changed / source / license
Only this Markdown handoff entry, generated from the user's request and verified source review. UTF-8 Markdown; no externally sourced or new image assets; source URLs above, asset license/seam metrics N/A (no texture files created or edited). Save to local handoff folder and provide to Claude for review and append to master HANDOFF (do not overwrite previous entries).

Finished and checked: source definitions and door/gate/dock formulas reviewed; read-only GitHub access, no GitHub edits.

Finished but NOT checked: nothing implemented. No Godot execution, visible terrain clearance, exact GLB door/landing alignment, parking terrain suitability, FPS, field test or in-game path/collision checks. Screenshot/top-down gameplay map not available for this review.

Unfinished/blocked: user confirmation of parking lot and shed wording, Claude local implementation and verification, user field test. Batch 2B remains separately on hold. Do not infer acceptance of Batch 2A from this request.
