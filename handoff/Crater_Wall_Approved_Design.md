# Outer Corefall: Second Earth — Approved crater wall design
Date: 2026-12-24
Status: User-approved visual direction; technical verification required before asset production.
This document supplements the prior crater wall design review, without replacing or modifying it.

## User-approved direction
- Veins: yellow-lime green like the provided reference.
- Brightness: subtle by day and stronger at night; not a continuously bright grid.
- Rim: occasional large landmark spikes, surrounded by irregular lower jagged ridges, notches and collapsed sections.
- Accessibility: impassable natural boundary. Preserve the existing boundary and do not create climbable escape routes.
- Scope: starting crater first for field testing. Other craters are out of scope.
- Geometry: new localized wall geometry while preserving the original heightmap.

## Required appearance
Nearly vertical, irregular tarnished silver-metal formations with charcoal crevices, variable blue-gray/silver faces, broad raised plates and deeply recessed fractures, real shading and weathered roughness. Selected fractures emit broken branching green light; most cracks remain unlit. Vary wall elevations, angles and protrusions around the rim. At the foot, transition into a more gently curved slope with angular boulders, slabs and smaller spikes.

## Claude — verify and report before ChatGPT creates assets
The previous project handoff identifies the active rock channel of shaders/ground.gdshader and ground_rock.webp, but the current repository and game have not been inspected by ChatGPT. Please verify against the current first-slice branch and the local game, as applicable. This is a request for a report, not authorization to edit.
1. Identify the actual starting crater geometry, dimensions and world units, heightmap/mesh source, wall height and gradient, exact material/shader and texture paths, and boundary collider behavior. Confirm whether the procedural backdrop is active.
2. Explain how to place localized wall-face meshes, deep clefts, ledges, rim spikes and curved-foot debris without modifying the original heightmap or creating accessible routes outside the crater. Confirm any collision or navigation constraints. Identify a representative prototype location, keeping existing paths, structures, quests and spawn areas clear.
3. Confirm how a dedicated crater-only material or mask can be used without changing ordinary terrain rock. Identify the required texture types, exact proposed filenames and game paths, dimensions, tile size/UV scale, file formats, roughness/metalness packing, normal convention, color-space import expectations and whether textures must tile. If the same material currently covers both terrain rock and cliffs, propose separation first.
4. Confirm how available day/night state can drive emissive intensity without changing global lighting or graphics settings. Prefer selective restrained emission rather than whole-wall glow.
5. Recommend whether Claude should create the localized geometry from the existing terrain tools or request separate original modular assets from ChatGPT. If the latter, report model file format, dimensional targets, origin/axis convention, material slots, polygon budget and collision approach.
6. Report existing performance constraints and recommended prototype test points. Establish a fresh rollback point before any later authorized implementation.

## Prototype acceptance criteria
- Distinct tarnished metallic finish, not ordinary gray stone or chrome.
- Nonuniform skyline with a few memorable spikes, dark fractures, visible bump-outs and believable shadows.
- Green seams are limited to selected cracks, clearly visible but restrained in daytime and stronger at night.
- Curved cliff foot, coherent boulders and pointed debris, no obvious repeating assets or terrain seams.
- Boundary is impassable; no new route outside, collision traps or obstruction of existing playable paths.
- Original heightmap, existing ordinary rock material, gameplay, models, saves, scenes not required for the prototype, and game settings remain unchanged.
- Before/after screenshots from the crater floor in daytime and nighttime, plus performance and collision checks, to be provided by Claude/user before expansion.

## Next action
Return Claude's technical verification to ChatGPT. ChatGPT can then propose/create compatible original material assets and, if requested, modular model files with exact filenames, byte sizes, install paths and rollback notes. Claude alone installs, tests and commits, after the user confirms the files are saved. No game change is authorized by this document alone.

Source: user-approved preferences supplied on 2026-12-24, original written review, user-provided visual reference (not reproduced; original URL/license not supplied). No external assets included.
