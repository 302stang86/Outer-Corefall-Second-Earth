# Outer Corefall: Second Earth — Crater vein density reduction v2
Date: 2026-12-24
Status: Field-test recommendation; supersedes prior emission-density recommendations only.

The latest screenshot (133703) shows improved dark areas, but active sections still contain dense networks of tiny yellow-lime cracks. Reducing the number of activation patches alone is not enough: the individual seams within those patches are too frequent.

## Recommended correction for Claude
- Make the base wall non-emissive by default. Disable repeating 16-ft texture emission as the primary wall-wide glow source. Preserve original dark cracks, albedo, normal, ORM and geometry.
- Use individual, stable world-space selected seams following actual deep geometry fractures where feasible. For the 300-ft-wide west-wall prototype near (-1440,300) ft, start with 3–5 separated visible formations at different elevations and distances apart, including at most one widened mineral pocket for the first test. Keep broad sections completely dark.
- Use a few longer broken, approximately horizontal or diagonal seams and occasional short branching connectors. Taper and vary widths. Avoid cellular webs, glowing patches, full plates, evenly spaced markings or dense glow on rim/debris.
- Target a further approximately 90% reduction in visible seam count relative to latest screenshot as an initial visual tuning goal, not a measured current value. Start with fewer and add individually only if requested.
- Retain the original aligned vein mask (can be used as local breakup detail inside a selected seam, or remain unused for rollback). Do not independently rescale its UV; prefer narrow geometry-following emissive surfaces, mesh attributes or localized world-space paths matching real fractures. No new texture or real-time lights if existing material and geometry support this.
- Keep yellow-lime colour, day/night behavior, and rare widened irregular recessed mineral pockets. HUD shows 14:30; verify actual night_k/day mapping and restrained daytime glow rather than infer time behavior from screenshot.
- Claude must inspect current shader and geometry to choose a compatible approach. Do not just dim all existing veins or randomly enable dense patches.

## Field test
Compare same camera view and time before/after, then day/night wider shots from crater floor. Dark tarnished metal should dominate; a handful of isolated legible seams, no small glowing lattice even inside enabled sections. Check stable placement, alignment, existing Medium FPS, impassable boundary and no other crater, original heightmap, ground rock or gameplay changes. User approves before expanding.

No game change or new asset is made in this recommendation. Claude alone implements and tests after user confirms files saved and approves. Actual shader behavior, counts, coverage and FPS unverified. Source: latest user screenshot and earlier crater recommendations; screenshot inspected not reproduced, original URL/license not supplied. Original text; no external assets.
