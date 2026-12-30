# Orrery Pit: building handoff v2 for ChatGPT (all buildings)

Replaces the building part of HANDOFF_STYLIZE_ORRERY_PIT.md. Rules: ChatGPT never edits the repo or any game setting; send art back to Mitchell and Claude installs it. Test World first. Imperial units. Every building is 2 stories or less (11 ft per story).

## What is already in the game
The painted textures from your first delivery are installed (walls, roofs, glass, steel, timber, signs). Every building is currently a plain box body with a flat roof slab, a plain door box, small window boxes, and your sign plate on the front. They look like boxes. The next step is real building shapes.

## What to deliver for each building
1. Four orthographic views (front, back, left, right) and one top view of the roof, flat-lit, on a plain background, same scale for all views.
2. Roof shape (gable, shed, hip, flat with parapet) with ridge height in feet.
3. Door and window positions and sizes in feet from the left corner of each wall. Doors and windows must stay real openings; do not paint fake ones.
4. Details to model: awnings, porches, balconies, chimneys, vents, pipes, gutters, steps. Give each its size in feet.
5. A trim-sheet or material list using the installed material ids (wall_cream_stucco, wall_slate_siding, wall_russet_brick, wall_precast_blocks, wall_verdant_sage, wall_rust_corrugated, roof_charcoal_standing_seam, roof_bronze_corrugated, timber_planks, painted_dark_steel, glass_smoke_blue). New painted maps only where none of these fit.
6. Keep the footprint below exactly. Claude builds the shapes in the game from your views.

## Buildings (footprint from the layout map, 5.5 ft per sketch pixel)

| Building | Footprint W x D (ft) | Stories | Height to eave (ft) | Door faces | Wall material | Roof material | Notes |
|---|---|---|---|---|---|---|---|
| Market | 561 x 352 | 1 | 11 | W (west) | wall_cream_stucco | roof_charcoal_standing_seam | Food and medical goods; canvas awning, open stalls out front |
| Weapons shop | 462 x 143 | 1 | 11 | N (onto Main Street) | wall_slate_siding | roof_charcoal_standing_seam | Barred windows, heavy steel door, counter inside later |
| Pawn shop | 484 x 143 | 1 | 11 | N | wall_russet_brick | roof_charcoal_standing_seam | Hanging sign bracket, display windows |
| Inn | 412 x 412 | 2 | 22 | E (onto the north-south street) | wall_russet_brick | roof_charcoal_standing_seam | Second-floor windows and a small balcony or porch roof |
| Diner | 418 x 182 | 1 | 11 | N | wall_cream_stucco | roof_charcoal_standing_seam | Large front windows, awning, side vent stack |
| Jake's Repairs (Owen) | 286 x 198 | 1 | 11 | N | wall_rust_corrugated | roof_charcoal_standing_seam | Roll-up garage door plus a personnel door, parking apron |
| Refinery (Mellissa) | 396 x 385 | 2 | 22 | N | wall_rust_corrugated | roof_bronze_corrugated | Working industrial look, pipes and tanks on the roof line, not a tall tower, 2 stories max |
| Clinic | 358 x 231 | 2 | 22 | S | wall_cream_stucco | roof_charcoal_standing_seam | Ground-floor entrance with ramp, no new emblems |
| Verdant office | 522 x 209 | 2 | 22 | S | wall_verdant_sage | roof_charcoal_standing_seam | Approved Verdant insignia only |
| Farm gate house | 231 x 182 | 1 | 11 | S | wall_precast_blocks | roof_charcoal_standing_seam | Small gatekeeper house at the north-west corner |
| Station terminal | 319 x 77 | 1 | 11 | S (onto the pad) | wall_slate_siding | roof_charcoal_standing_seam | Ticket window, waiting bench under a porch roof |
| Verdant patrol post | 88 x 88 | 1 | 11 | W | wall_verdant_sage | roof_charcoal_standing_seam | Small guard post by the east gate, approved insignia only |
| Farm store (quad for sale) | 231 x 121 | 1 | 11 | S | wall_cream_stucco | roof_bronze_corrugated | Open yard in front where the quad is displayed, crates and tools |
| Cemetery chapel | 99 x 165 | 1 | 11 | E | wall_cream_stucco | roof_charcoal_standing_seam | One story, small bell housing allowed |

## Houses (existing models, already painted)
Houses use the existing bld_house_a, b and c models (about 50 x 39 ft, one story): 18 in the four house blocks inside the wall, 19 homesteads outside. Please send three alternate painted looks for the colours (weathered tan, sage, dark brick) so the blocks are not all the same.

## Footprint notes
- The Market and Refinery are large (the market is 561 x 352 ft in the layout sketch). Treat each as one main building with a yard, stalls and loading area inside that area, not one giant box.
- The gate arches (west, east, south) are already built with stone posts and a steel lintel; they only need your painted look.
- The sketch city is about 2,400 ft wide; the older design doc said 1,300 ft. Still unanswered by Mitchell, so footprints may shrink later.

## Not in this handoff
Shop interiors, shelves, counters, vendors (Claude builds the logic; interiors come in a later handoff).

## Acceptance
Claude installs in the Test World only, checks doors and windows are usable, signs read at walking distance, and frame rate stays near 30 fps. Mitchell approves before anything goes near the real game.
