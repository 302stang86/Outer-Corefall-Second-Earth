# Outer Corefall: Second Earth — Highly stylized painted equipment
2026-12-26 | Mitchell | Test World only | v1

## Updated visual target
Mitchell requests high-stylized painted equipment, not flat vector technical diagrams or realistic recolored assets. Apply Painted Frontier's original art language to clothing, footwear, wearable accessories and carried gear. The character anatomy and existing rigs remain unchanged. All garments must look like real 3D game assets made from distinct materials, with clearly readable layered construction and a painterly finish.

This is the visual standard for all 17 equipment categories in Claude's request. It supersedes only the earlier flat visual reference treatment, not item IDs, slots, weights, rarity, existing equipment design or save rules. The existing Batch 1 JSON remains the dimensional reference; its diagrams are not the appearance target. Do not install or produce further batches before Mitchell approves the new style.

## Appearance rules
1. Silhouette first: distinct contours, rounded bevels, cuffs, flares, layered collars, straps and soles that read in third person. Exaggerate garment construction modestly, not body proportions. No blocky approximation.
2. Three or more broad painted values per material: midtone, colored shadow and restrained edge highlight. Cool slate/violet shadows, warmer pale edges. Use painted color variation to suggest volume; never bake a directional cast shadow into a game texture.
3. Paint intentional folds at elbows, knees, hips, shoes and shoulder seams. Soft brush transitions and selected hard accents create depth, not photographic noise. Maintain coherent texture direction.
4. Differentiate materials at a glance: woven cloth matte; leather softly burnished; rubber darker and broad; polymer satin; brushed metal small bright edge highlights; glass restrained. No global black outlines, excessive gloss, neon trim or uniform flat colors.
5. Preserve tactility and character at distance. Use larger design elements rather than dense micro-stitching. Design bright trim sparingly to communicate style, not rarity or gameplay. Preserve all cosmetic tint options.
6. Original colony aesthetic. User references supply generic construction ideas such as asymmetric layering, contrast panels, buckles, pleats, cropped garments and utility pockets, not recognizable costume copies. No real logos, brand marks or baked text. Intimate areas always covered by the approved base layer.

## Suggested palette (sRGB anchors; not fixed cosmetics)
| Material | Dark | Mid | Light |
|---|---|---|---|
| Sage canvas | #384B46 | #637B64 | #A3AD7D |
| Warm khaki | #735B43 | #AE9470 | #D8C3A0 |
| Slate denim | #323D55 | #466B91 | #849DB0 |
| Charcoal leather | #272D35 | #444851 | #79818B |
| Rust polymer | #804D40 | #B16F59 | #D89D76 |
| Silver hardware | #4F606A | #899DA4 | #C0C9C3 |
| Deep teal technical cloth | #31545B | #55959A | #92C1B8 |
| Cream rubber/trim | #938572 | #C3B5A0 | #E0D6BF |

All colors are proposed art anchors, not changes to saved selections. Preserve customization masks and material variants.

## Material-specific painting recipe
| Surface | Painted construction and wear |
|---|---|
| Shirts and jackets | Broad draped fold masses, seams with lighter piping, cuffs with a slightly different value, subtle pocket reinforcement, soft cloth grain. |
| Jeans, pants and skirts | Directional knee/hip creases, painted pocket outlines and hem abrasion, readable pleats or panel divisions. |
| Shoes and boots | Worn toe and heel edges, clear upper/outsole split, contrasting lace/eyelet details, visible tread silhouette, darker creases where upper flexes; no texture-only mock soles. |
| Armor and protective clothing | Strong plate boundaries, softened bevels, selective silver edges, broad inset material panels, restrained dents and scuffs; keep actual garment coverage and scope. |
| Belts, packs and harnesses | Distinct straps, hardware, seam construction, fabric pockets and webbing; avoid painted straps masquerading as floating 3D attachments. |
| Glass and hardware | Compact, deliberately positioned highlights; opaque color where required, no artificial directional cast shadows. |
| Formal, costume and alternative outfits | Deliberately designed silhouettes and contrasting panel/trim colors, stylized drape and distinct finishes; original independent wardrobe pieces where supported. |

## First approval pilot
Review the art direction concept only. Claude must then test a single existing ready footwear item and one close footwear item in Equipment Studio, subject to Mitchell approval. Suggested pilot: worn canvas sneakers and chunky platform combat boots (exact existing IDs worn_canvas_sneakers and chunky_platform_combat_boots). Use the Batch 1 complete JSON for dimensions and fit; the new art direction supersedes flat diagram coloration. Compare against current footwear at inventory zoom and normal third-person distance, day and night. Existing ready footwear should use materials only; new/close fitting items can use authorized new Equipment Studio assets only; no edits to CB libraries or original models. Before requesting actual painted files, confirm whether Studio supports UV-specific maps or only preset material/fabric colors, custom 1024 tiles on tops/bottoms/armor, and whether footwear can ingest reusable painted material maps. Generic tiling fabric cannot author garment-specific seams, toe wear or pockets without suitable UV mapping or masks. If it cannot, Claude should report precisely what a paint asset needs rather than pretend concept art is a texture. No scripts/settings changes under this handoff.

## Production once approved
- Batch 1: new v2 visual references for all required footwear views; preserve item IDs, fit, weights and statistics. Build a revised complete archive rather than loose deltas. Continue one approved category at a time per Claude's request.
- Use original material tiles where supported: seamless 1024 x 1024 or 512 where adequate, sRGB base color; masks linear only when already supported. Paint broad composition at the correct UV scale; no multi-map requirement or new shader passes. Use supported existing finishes. No global texture resolution increase; no textures exceeding existing authorized limits.
- Actual garment-specific painted textures require exact UV templates and material slot information from Claude; do not fabricate wrapped textures without them. A concept sheet is explicitly not a mesh, UV map, or importable game texture.
- For each item provide exact ID, all dimensions, separate body fit notes, color configuration, and required front/side/back original painted reference. Retain all protection/coverage checks and full previous architecture, including Shela's player-equivalent equipment options, current NPC cosmetic-only scope, current weight limit and existing save handling.

## Acceptance and performance
Compare actual renders, not a concept sheet alone. Confirm recognizable item silhouette at normal camera, painterly color grouping, material separation, no visible clipping or incorrect hidden skin, clean T-pose/run/crouch/ragdoll fit, safe underwear fallback, and preservation of rigs and animations. Record frame times, texture memory and draw calls at comparable workload; no FPS gain is promised. No game install or test performed. The prior archive remains unchanged and is retained for rollback. Original written art direction, no third-party artwork used.
