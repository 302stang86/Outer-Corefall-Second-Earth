# Outer Corefall: Second Earth — Enlarged glowing mineral pockets
Date: 2026-12-24
Status: Design recommendation for review; supplements Crater_Wall_Vein_Distribution_Correction.md. No implementation authorized.

## Visual direction
The user's annotated illustration shows selected thin green veins widening into irregular triangular or wedge-shaped luminous areas between fractured silver-metal plates. This is a useful variation: the small seams imply cracks, while the rare widened pockets suggest mineral exposed deeper within broken or displaced metal.
- Preserve long sections of completely unlit wall.
- Most active veins remain thin, irregular and interrupted.
- Occasionally widen a selected seam into a tapered, jagged pocket that follows the adjacent fracture edges, then narrows again. Some pockets can connect two branches.
- Vary size, shape, length, intensity and spacing. Use rare larger landmark pockets and smaller isolated ones, not a repeated triangle or a full glowing plate.
- Keep the exposed interior textured and uneven, with darker recesses, brighter core fragments and weathered metallic lips. Do not make it flat fluorescent paint. Retain yellow-lime emission, restrained by day and stronger at night.
- Suggested first trial: only a small minority (roughly 10–20%) of already selected active formations have a widened pocket. This is a tuning proposal, not an approved count. Keep overall glow sparse; reduce the number of other active seams if pockets raise coverage too much.

## Recommended method for Claude
Use the previously proposed fixed world-space activation field to choose sparse emitting formations, and select a second, rarer subset for widening. Retain the original tile layout and four existing maps. Where the generated cliff geometry has an appropriate cleft or separated plate, create an irregular recessed emissive interior using the existing material or geometry-driven mask; it should meet the thin vein at its edges. Prefer geometry attributes or a localized procedural mask using the current shader/material if supported; avoid extra texture or light allocations. If widening the existing mask alone cannot follow the actual fracture recess or creates apparent glow on intact metal, do not blindly dilate it: Claude should report the geometry/material constraints and request an aligned versioned mask only if needed. Do not independently rescale the vein texture.
Test the west-wall starting-crater prototype near (-1440, 300) ft in day and night. Check that the widened pockets are perceptibly larger, but are rare, vary organically and remain embedded in deep fractures rather than spilling over solid surfaces. Confirm the entire wall remains impassable, ordinary rock unchanged, and performance acceptable on existing settings.
No new texture or game change is made here; Claude verifies and implements only after user approval.

Source: user-supplied annotated design image, assessed visually (not reproduced or redistributed; original URL/license not supplied). Original written recommendation. No external assets.
