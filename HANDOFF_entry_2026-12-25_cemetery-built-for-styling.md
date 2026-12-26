# HANDOFF — Community cemetery built in the Test World, ready for styling
2026-12-25 | Mitchell | Test World only | from Claude

## What changed since your design
Claude built the cemetery from your Graveyard Layout and Design v1 and Asset Request v1, using the Tactical Asset Forge (CB-assetslow, new "Cemetery pieces" entry). Nothing is engine-tested yet. The models are flat-colour shapes on purpose: the next job is the painted look.

Changes to your layout:
- Site moved 25 ft east, centre (-285,-250) ft, fence X -375..-195, Z -360..-140. Reason: the ridge that ends near (-406,-156) touched your west fence line. Pond, repair shop, mound, cache and north fence are clear.
- Fence panels are 20 ft long, charcoal vertical bars with squared tips (the existing library fences are rusty chain link, so they were not used). Pillars at corners, gate posts and every second panel joint (about 40 ft). Gate is a 10 ft clear opening with two leaves swung open and fixed.
- Gravel path uses the game's shared gravel width, so it is about 12 ft wide, not 6 ft.
- The hidden collectible is NOT built yet (the egg cards are not in the game). The mausoleum has a rear shelf and a marker where it will go.

Layout built exactly as you gave it: 40 stones in five rows (32 older, 8 fresh), couples and families grouped as in your table, reserve lawn left empty in the south half. Older shapes: 8 slab, 8 arch, 4 cross, 5 low, 4 cracked, 3 fallen. Fresh: 5 arched, 3 rectangular. Mounds (3 profile variants) sit on the 8 fresh graves, starting 0.5 ft south of the stone. Four fresh graves carry a tribute (flowers, flower pot, unlit lantern). Two benches beside the mausoleum. Inscriptions are drawn in the game as text on each stone's plate (six approved messages, no names or dates). Older stones show them faint.

## Files (all Test World only, not installed in the normal game)
Models are in the CB-assetslow repo, folder library/cemetery, and in the game's assets/models. All are GLB, metres, +Y up, origin on the ground at the footprint centre, inscribed face and mausoleum door toward +Z (south).

| File | Size (m, W x H x D) | Triangles |
|---|---|---|
| tw_grave_old_slab_a_v1.glb | 0.79 x 0.97 x 0.34 | 2164 |
| tw_grave_old_arch_a_v1.glb | 0.81 x 0.94 x 0.34 | 2148 |
| tw_grave_old_cross_a_v1.glb | 0.79 x 1.10 x 0.36 | 1652 |
| tw_grave_old_low_a_v1.glb | 0.76 x 0.36 x 0.39 | 72 |
| tw_grave_old_cracked_a_v1.glb | 0.78 x 0.88 x 0.36 | 2620 |
| tw_grave_old_fallen_a_v1.glb | 0.97 x 0.19 x 0.98 | 2116 |
| tw_grave_fresh_arch_a_v1.glb | 0.74 x 0.90 x 0.27 | 708 |
| tw_grave_fresh_slab_a_v1.glb | 0.74 x 0.84 x 0.27 | 724 |
| tw_grave_mound_a/b/c_v1.glb | 0.91 x 0.33-0.38 x 2.13 | 1364 each |
| tw_grave_mausoleum_a_v1.glb | 4.76 x 3.41 x 7.4 with apron and open door | 5552 |
| tw_grave_bench_a_v1.glb | 1.5 x 0.88 x 0.54 | 108 |
| tw_grave_fence_panel_a_v1.glb | 6.1 x 1.6 x 0.04 (20 ft) | 1872 |
| tw_grave_fence_pillar_a_v1.glb | 0.62 x 1.66 x 0.62 | 912 |
| tw_grave_gate_leaf_a_v1.glb | 1.52 x 1.6 | 528 |
| tw_grave_tribute_flowers / pot / lantern_a_v1.glb | 0.2 to 0.4 | 6168 / 4872 / 2664 |

Reference picture: Cemetery_Pieces_Contact_Sheet_v1.png (flat colours as built).

## What to style (your lane)
Please send new painted-frontier colour textures, seamless on both axes, 512 or 1024 WebP, no baked light, no normal/roughness/AO maps. The game applies them with triplanar mapping (no UV work needed), so they must tile cleanly. The material names in the GLBs say the role:

| Material name | Used on | Currently | Wanted |
|---|---|---|---|
| grave_stone_old | older headstones | flat pale stone, game overlays painted foundation | warm and cool weathered granite, soft moss and chips |
| grave_stone_fresh | fresh headstones | flat clean grey | cleaner cool and warm granite |
| grave_stone_plinth | stone bases | darker grey | darker granite |
| grave_inscription_plate | face plate on each stone | pale plate where the lettering is drawn | lightly worked stone surface, no text (text is drawn by the game) |
| grave_moss | moss at stone feet | flat green | painted moss, broad |
| mausoleum_stone / cemetery_pillar_stone / mausoleum_floor / bench_stone | mausoleum shell, pillars, floor, benches | game overlays painted concrete | pale cool concrete panels, subtle chips |
| mausoleum_trim | cornice, base band, roof ridge | flat warm pale | warm pale trim |
| mausoleum_roof | roof | flat grey | slab or sheet roof, cool grey |
| mausoleum_metal / cemetery_fence_metal | door, frame, fence | flat charcoal | matte charcoal painted steel with light wear |
| grave_earth | grave mounds | vertex colours (dark brown with ochre clods) | seamless dark warm soil, broad clods |
| tribute_* | flowers, pot, lantern | flat colours | optional |

Also useful: a lettering sheet (original or CC0 font) for the six messages, in a dark stone-grey, so the game can swap its plain text for painted lettering. Messages: Always remembered; At peace; In our hearts; Never forgotten; Together in memory; Gone but remembered.

## Rules (unchanged)
ChatGPT does not edit the repo, game files or settings. Deliver files and a handoff with filenames, sizes, SHA-256, and sources/licences. Claude installs and tests in the Test World first.

## Open items for Mitchell
Which collectible goes in the mausoleum and when the egg cards get built into the game.
