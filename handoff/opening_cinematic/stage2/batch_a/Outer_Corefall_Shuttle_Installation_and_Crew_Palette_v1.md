# Outer Corefall: Second Earth — Stage 2, Batch A
**2026-12-28 · Test World opening preview only · v1 · field-test required before Batch B**

## Scope
All 12 existing shuttle texture roles are covered using original painted-style color PNGs. Four matching crash-state color textures and one optional transparent unlettered mission motif are included (17 PNGs total). No old file is overwritten; map these new files only in the isolated opening-preview instance that Claude creates. No shader, model, animation, code, repo, game setting, geometry, collision, camera sequence, quest, dialogue or normal game change is delivered. No voices generated or auditioned; voice decisions remain held. Outside, overlay/effects, audio and music are separate remaining batches. Only proceed after Mitchell and Claude review this batch.

The handoff supplied exact dimensions and usage but no source textures or GLBs, so all assets are new from scratch, not paintovers of the source UV layout. Face maps follow the supplied aspect ratios and are deliberately general. Keep actual geometry/UVs authoritative, inspect on models; do not reconstruct shapes from the artwork. Actual art appearance, material slot assignment, rendering and FPS remain unverified. 

## Texture mapping and implementation
Copy new files under assets/textures/shuttle/ without replacing anything. All PNGs are sRGB color data; use normal color-texture import (not scalar data). Use existing filtering/mips unless Claude identifies a reason to tune, and test the same renderer and hardware. Keep repeating wall and grate sampling unchanged (0.8 per metre, 1.0 per metre respectively), repeat enabled. All seat/bag/door/porthole/screen maps are single-face UVs, not repeat maps. Motif is transparent and optional, not a faction logo; if existing chest UV/overlay support is unavailable, omit rather than adding geometry or modifying shared textures.
| Existing file or role | New filename (prefix oc_shuttle_; suffix _v1.png) | Intended treatment |
|---|---|---|
| wall.png | wall | Broad warm neutral composite with restrained inset seams, fasteners and large brush values. One tile covers panel module; neutralized for existing cream/gray tint. |
| grate.png | grate | Slate metal and dark elongated inset grille, no glow, no alpha cutouts. |
| seat.png | seat | Slate padded fabric face, seam and restrained stitching. |
| bag.png | bag | Sand/taupe canvas, two muted webbing bands, stitch marks. Existing actual cargo case remains black and secured. |
| door_cockpit.png | door_cockpit | Silver/cream face, quiet center, small unlettered ochre accent. |
| door_exit.png | door_exit | Same visual family, restrained segmented lower safety accent, no readable text. |
| star_porthole.png | star_porthole | Cool dark view with sparse muted star points, no opaque green disc, no bright diagonal or baked reflection. Existing shape/mask remains. |
| screen_left.png | screen_left | Dark monitoring chart, cyan trace, muted amber status. |
| screen_radar.png | screen_radar | Quiet circular range schematic, minimal marks, no text/labels. |
| screen_right.png | screen_right | Simple status bars and amber caution block. |
| screen_top1.png | screen_top1 | Subdued horizontal power bars. |
| screen_top2.png | screen_top2 | Quiet status-block face. |
| wall.png (wreck state only) | wall_crash | Match original new wall; irregular gray soot, scuffs, restrained dent-like tonal marks. |
| grate.png (wreck state only) | grate_crash | Match original new grate; uneven scuffing and soot. |
| seat.png (wreck state only) | seat_crash | Same upholstery layout with local soot and abrasion. |
| bag.png (wreck state only) | bag_crash | Same webbing layout with local dirt and grime. |
| Optional isolated chest graphic | mission_motif | Two offset pale silver and ochre rectangles; alpha outside. Original civilian survey-team motif, not a faction insignia. |

Bag was originally 1040×720; supplied 1024×709 (ratio 1.4443 vs 1.4444, essentially unchanged) to respect 1024 cap. Crash bag uses same dimensions. Other 15 maps follow handoff dimensions (including motif 256×256). Tile integrity: wall/grate/crash variants are edge-equal and verified in both directions; also check adjacent samples in-engine at distance. No directional cast shadows, baked grade, black outlines, new normal/AO/metal/roughness maps or text. Material-intrinsic insets and seams are intentionally depicted in color; use existing scene lighting.

### Cockpit/readability diagnostic
Screen faces are intentionally dark; the strongest accents occupy small areas, and the stars are subdued. Verify both CAM 03 views (calm and warning), not just a still. The bright diagonal could be geometry/screen emissive or windshield/console lighting; cause still unverified. Existing screens glow at 55% in current scene. Test the new textures with that existing value first. If still washed out, diagnose each candidate in Test World only, inspect mesh visibility and emission separately; adjust only the minimum required under approved obstruction correction, or report if more scope needed. Do not apply full-screen grade or brightness into these maps. Verify both normal and wreck state; preserve current material identity and existing lighting. The crash maps already add local soot, so test with existing 50% darkening; if unreadable, document and propose an isolated adjustment rather than stacking additional darkness blindly. At red pulse, surfaces should remain legible without new lights in every screen.

## Crew color sheet: proposed per-character material values
Interpret primary/secondary/trim/hardware as **functional roles**, not literal GLB slot names. Use existing GLB material list and verify on actual models. Only Hale was inspected by Claude; exact labels and shared texture-region composition unknown. Preserve skin tone, hair, eyes, character proportions, fit, existing clothing shape and any original identity. The scene-local material instances only should change; never edit common material resources, texture images or canonical character assets. For tint, multiply normalized RGB rather than replacing skin; sample under actual lighting. If a single texture or material includes skin/hair together with cloth, leave tint WHITE; never recolor skin/hair accidentally. If cloth uses a shared image and a distinct existing material, use the lightly varied tint below. Tint is deliberately lighter than plain-color values to avoid dark-on-dark multiplication.

| Crew | Primary clothing plain color | Secondary clothing plain color | Mission trim / cuff accent | Metal / neutral gear | Cloth-only shared image tint | Skin/hair/eye or ambiguous shared texture |
|---|---|---|---|---|---|---|
| Hale | #444851 slate | #64798A steel blue | #C0C9C3 pale silver | #899DA4 | #E2E7EE | #FFFFFF unchanged |
| Park | #466B91 denim | #444851 slate | #C77B3C ochre | #899DA4 | #E0E7F3 | #FFFFFF unchanged |
| Pilot | #64798A steel blue | #444851 slate | #A89B82 sand | #899DA4 | #E5E8EC | #FFFFFF unchanged |
| Lena | #A89B82 sand | #466B91 denim | #C0C9C3 pale silver | #899DA4 | #F0E8DA | #FFFFFF unchanged |
| Dario | #30333D charcoal | #64798A steel blue | #C0C9C3 silver | #899DA4 | #D9DDE3 | #FFFFFF unchanged |
| Mae | #B2A28D warm taupe | #444851 slate | #C0C9C3 pale silver | #899DA4 | #F2E8DE | #FFFFFF unchanged |

Common rubber/soles if a plain material is explicitly identified: #303439, not a force-apply to skin or all slots. Worn clothing appearance via existing texture detail, not global texture edits; if garments already have non-neutral colors, do not replace them until material test confirms harmony. Keep crew varied, not six matching uniforms. If trim has no distinct material role, skip it; no new clothing, meshes or stats. See the loose motif at 256×256: use a small 1.5–2.5 in (3.8–6.4 cm) visual chest marking if the existing chest material supports separate overlay without modifying shared resources; do not introduce new mesh or new draw call solely for motif. It consists of two offset bars with transparent background, no lettering and no faction affiliation.

Wreck-state crew: use existing state-specific shading and pose; if character material tint already changes on wreck, keep as is. Do not repaint texture or fabricate wounds. Optional soot only if isolated material role can be safely tinted in scene; test contrast and keep identity. 

## Optional atlas plan and memory
Standalone exact-dimension PNGs are the implementation-ready option for existing whole-face references and tiled geometry. Do NOT pack repeat walls/grates into shared atlas with clamped sampling: it risks bleeding and changes UV repeats. Do not rescale original geometry to fit. Texture storage and RAM depend on Godot import/compression; estimates use RGBA8, full mip chain (4 bytes per pixel for each mip down to 1×1), worst practical accounting not measured GPU. See the manifest for every file's estimate. Keep all images at <=1024 longest side. Review art and docs are not imported.
- Wall, grate, seat, bag each separate because already distinct texture roles, with corresponding same-size wreck map; preload only as practical, switch bindings at current wreck event. Both states resident count is in manifest as upper bound; unloading or deferring depends on observed stutter, not assumed safe.
- Doors and porthole separate at current dimensions. An optional dedicated 1024×1024 display sheet could pack five screens at native pixel sizes with >=8 px extrusion/gutters and mip-safe boundaries. Proposed positions for content rectangles (pixels from top-left; x,y,w,h): left=(8,8,240,180), radar=(270,8,420,210), right=(8,244,240,224), top1=(270,244,330,192), top2=(622,244,321,201). Geometry UV transforms/engine sampler changes required; no atlas image delivered because native face references must continue working. At current sizes standalone screen images are collectively smaller than 1024 atlas; atlas may help draw submissions only if existing materials actually share it, and would increase memory. Recommend standalone first. Never use atlas merely because it sounds faster.
- If shared face atlas required in future, first measure bottleneck and request approval for revised UV/material approach. Avoid extra normal, metallic, roughness or AO textures. Optional motif may be omitted to avoid extra material/sampler.
- See Batch A handoff totals for normal-only and both-states upper-bound residency. No separate lights, complex shader passes, or geometry delivered.

## Claude's field-test checklist (stop before Batch B)
1. Setup isolated Test World "Play opening" path without modifying normal Start Game content. Confirm original file paths and prior values retained for rollback.
2. Compare old vs new presentation at existing lighting/quality resolution on Mitchell's Adreno X1-45 laptop, with identical sequence, same dialogue advance, no timing change. Repeat at least three times if practical; capture median FPS, 1% low or p95 frame time, visible stutter, draw calls and memory if available. Target steady 30 FPS, not a claim this batch attains it.
3. Verify seams in a tiled cabin plane/floor, normal and crash, from third-person cinematic camera and close distance; note platform texture filtering/compression seams if any. No pink/missing maps, UV stretch or newly visible gaps. Check emissive screens and porthole independently to locate cockpit obstruction; preserve original frame except explicitly approved minimum fix.
4. Verify material tint only on six opening-scene character instances. Capture cabin/crew before and after, compare actual skin/hair and clothing, ensure canonical characters unaffected. If any slot unknown, send Claude's actual material labels and a screenshot before a revised palette.
5. Trigger smoke, alarm, flash and wreck; confirm only four intended maps swap and wreck remains readable. Keep actual poses, particles and camera events unchanged. Skip/advance/pause as before and confirm previous appearance/state clears on replay.
6. Test normal Start Game remains untouched. Report measured FPS and visual findings to Mitchell. If regression, restore prior Test World bindings without deleting originals; request revised assets if required. Do not proceed to Batch B until field-test result and Mitchell's approval.
