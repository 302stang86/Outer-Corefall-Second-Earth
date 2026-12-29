# Handoff for ChatGPT: stylize the Act 1 side-quest props (Test World)

Written by Claude, Dec 29 2026, for Mitchell to pass to ChatGPT. Everything below exists in the Test World now with plain, unstyled materials. Nothing here is in the real game yet: per Mitchell's Dec 29 rule, nothing is placed in the real game until it is stylized and he approves it.

## Rules (unchanged)
- Art style: Art Style 1, muted hand-painted, the same look as the existing Test World set (see assets/textures/test_world/painted_frontier/ and the cemetery textures in assets/textures/test_world/cemetery/).
- ChatGPT never edits the repo, any game setting, or the tool repos (CB-assetslow, CB-human, CB-monster, CB-equipment). Deliver textures (and any replacement GLB) as files plus one handoff entry. Claude installs, tests and commits.
- Keep file names in the existing pattern: act1_painted_<thing>_v1.webp, one set per material, 1024 or 2048 px, tileable where the surface repeats.
- Imperial units. Medium detail for everything here (these are not characters).
- Wood is scarce on E2: walls and structures are brick, siding, metal, concrete. Furniture and small items may be wood.

## 1. The burned-out house (biggest item)
Where: the east ruins. It replaces one of the five boarded homes (the one facing south). Code: scripts/tw_burned_house.gd.
What it is: the same shell model as Shela's house (assets/models/bld_shela_house.glb and bld_shela_roof.glb, 50 by 38 ft with the kitchen bump-out), walkable, no lights.
Right now: every material is multiplied to charcoal and made fully rough. That is only a placeholder.
Needed from ChatGPT: a burnt variant of each material the Shela house model uses (list them by opening the GLB; typical set: exterior wall, interior wall, floor, ceiling, roof sheets, trim, furniture wood, fabric). Each should read as fire damage that is old (months): charred and blistered wall surfaces with blackened ceilings, soot streaks climbing from window openings, burnt-through floor patches with ash, scorched and bare metal on the roof, warped paint. Interior darker than exterior (the house has no working lights). Furniture baked into the model (couch, beds, kitchen set, shelves) should look burnt and collapsed-looking through texture only; Claude will not remodel it.
Also: one ash and soot decal sheet (floor ash, wall soot plumes, scorch halos) like the existing ruin home decals, and a burnt-through door frame look for the open front doorway.
Requirement from Mitchell: inside, "no working lights, burnt and damaged furniture".

## 2. Three searchable containers (all built from the asset builder)
Models come from CB-assetslow library/storage (copied into assets/models with the tw_ prefix).
- Bedroom dresser: already inside the house model (the low dresser in the first bedroom). Needs the burnt wood look; drawers half open or warped is fine if achievable by texture.
- Footlocker (tw_storage_footlocker.glb): burnt, scorched metal and canvas trim. Sits where the living room table used to be.
- Medical case (tw_storage_medical_case.glb): soot-blackened, paint blistered, red cross faded.
Also give each a matching "searched" feel if cheap (nothing required).
Each container opens the existing looting screen; the dresser holds a family photo (key item, no model needed) and a Common ring, the footlocker holds Common work gloves, the medical case gives a first aid kit and cloth.

## 3. Items that need icon or world art (Common)
- Ring: knotted_minimalist_rose_gold_ring (already in the equipment catalog, nothing to build unless the icon looks wrong).
- Gloves: canvas_utility_work_gloves (already in the catalog).
- Family photo (key item): a scorched, curled-edge photograph of a family of four standing in front of a house. Faces unreadable (soft, small, hand-painted). One 512 px icon plus one 1024 px texture for the world pickup.
- Package for Rook (key item): a small bundle of cloth and wire tied with twine. One 512 px icon.

## 4. Fresh crew graves at the wreck
Three plain dirt mounds with no headstones (tw_grave_mound_a/b/c_v1.glb, Claude placed them beside the wreck). Needed: fresh turned soil texture, darker and damper than the cemetery's old mounds, a few loose stones. Same mound models are fine; textures only.

## 5. Repair shop restoration (Hollis)
- The locked steel front door and chain (free_play.gd, bld_shop_door.glb): a rusted chain and padlock look, and the same door after repair (chain cut, hinge freed).
- Three scrap piles around the shop (assets/models/fence_pile.glb): rusty sheet metal, pipe and broken hinges, painted style. Optional: three small variants of the same pile.
- The shop interior when open (lights on) already exists; no new art needed unless ChatGPT wants to improve the shelves for a merchant look.

## 6. Rook at the cemetery
No new model. If ChatGPT wants, a small groundskeeper look for Rook: a work apron or old canvas jacket using existing CB-human clothing is Claude's job, so ChatGPT only needs to say so in the handoff.

## 7. Needs no art
The Hollis shop screen (buy and sell menus) and the quest logic for Tobias (photo), Brenna (package), Hollis (shop restoration) and Rook (cemetery keeper) are menus and code only. Claude handles them. They depend on items 1 to 5 above.

## Suggested order
1. Burned house materials and decals (unlocks the photo, ring and gloves quest).
2. Three containers.
3. Family photo and package icons.
4. Fresh graves soil.
5. Shop door, chain and scrap piles.

## Delivery
One zip, a handoff entry (what changed, which file replaces which), and an updated file list. Claude will test everything in the Test World before Mitchell decides what moves to the real game.
