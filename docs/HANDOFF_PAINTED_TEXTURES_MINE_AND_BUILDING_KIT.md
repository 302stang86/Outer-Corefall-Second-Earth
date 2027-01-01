# Handoff for ChatGPT: painted textures for the Orrery Pit vein mine and the new building kit

Which building document to use: Outer_Corefall_Building_Handoff_v3_1.docx (version 3.1). Do not use the older v3 or docs/HANDOFF_ORRERY_BUILDINGS_V3.md. Version 3.1 adds the confirmed decisions this handoff depends on: patrol stations at all three city gates, sage green reserved for the Verdant Compact, and the abandoned mine and depot on a separate site from the active underground mine. Mitchell attaches the v3.1 file with this handoff.

Rules (same as before): ChatGPT never edits the repo or any game setting. Send finished art to Mitchell; Claude installs and tests it. Everything goes into the Test World first, and nothing goes into the real game until it is stylized. Painted style matches the Act 1 props and the Vespera Basin prefab look (docs/STYLE_MODERN_PREFAB.md). Imperial units on any printed text.

Format for every material: a tileable 1024 x 1024 base color image, a matching normal map (name ending _n) and a roughness/metal map (ending _orm) where possible. Signs are single images, 1024 wide, transparent background where the sign is not a full rectangle. Name each file exactly as listed.

## Part 1. Underground vein mine (Test World only, in the game now)

Look: a cold silver-gray faceted rock mine, dim and industrial. The glowing green-yellow stone is always called E2-Bio-1203 in game text. Astrinium is the base rock and is never mined; the glowing veins are what gets mined.

1. mine_rock_a, mine_rock_n, mine_rock_orm: faceted silver-gray metallic rock, blue-gray shadows, broad painted facets, a few dark cleft lines. Must not show repeating blobs at 8 ft scale.
2. mine_rock_seam_mask: black and white mask of thin, interrupted, wandering vein cracks (white = glowing). Sparse. Tileable. Claude tints the white areas E2-Bio-1203 yellow-green.
3. mine_vein_face_a, mine_vein_face_n: a large solid E2-Bio-1203 deposit face, chunky crystalline, bright yellow-lime core, darker olive edges, about 6 ft across when placed. Three variants (a, b, c) for the five deposits.
4. mine_bare_astrinium_a: the same rock where a vein has been mined out (pitted, dull, scarred), for later.
5. mine_floor_dirt_a, mine_floor_dirt_n: packed dark dirt and crushed rock, sparse tiny glowing flecks, footpath wear.
6. mine_panel_alu_a, mine_panel_alu_n, mine_panel_alu_orm: modular brushed aluminum wall panel with reveal joints, for the prep room and shack. Panels about 4 ft square.
7. mine_floor_plate_a, mine_floor_plate_n: dark gray anti-slip floor plate, for the prep room.
8. mine_ceiling_tile_a: flat light-gray ceiling tile with dark grid joints, prep room.
9. mine_concrete_a, mine_concrete_n: precast concrete for the water-overlook parapet wall, matte, chipped edges. Also a dark metal cap strip (mine_parapet_cap_a).
10. mine_rail_a: dark steel rail and worn timber sleeper strip.
11. mine_water_n: dark still-water normal map, slow small ripples, tileable.

Signs (each a single image):
- sign_mine_elevator: "VEIN MINE ELEVATOR" with a down arrow, on a slate background with an amber stripe. Mounted on a post at the elevator headhouse beside the mine road.
- sign_mine_prep_room: "PREP ROOM, SIGN OUT LAMPS HERE".
- sign_mine_shack: "SHIFT SHACK".
- sign_mine_overlook: "WATER OVERLOOK. STAY BEHIND THE WALL." with a hazard stripe.
- sign_mine_level_1: a small level marker plate "LEVEL 1".
- sign_abandoned_mine_v2: the existing abandoned mine and depot sign, repainted to match the new set (it stays at the old sealed portal).

Props to build in Tactical Asset Forge (Mitchell builds these, not ChatGPT; listed so the textures fit): mine cart, rail and sleeper set, lockers, tool rack with tools, elevator doors and call panel, armored work lamp, ore bin, parts crate.

## Part 2. Building kit (Building Handoff v3.1)

One construction system: silver aluminum ribs, molded PVC panels with charcoal gaskets, precast concrete feet. Narrow bright edges on metal, soft broad highlights on polymer, chipped matte faces on concrete. Sage green is reserved for the Verdant Compact.

1. kit_rib_alu_a, _n, _orm: brushed silver aluminum rib with bolt heads.
2. kit_pvc_panel_a, _n, _orm in seven finishes, named kit_pvc_cream, kit_pvc_slate, kit_pvc_russet, kit_pvc_rust, kit_pvc_canvas_sand, kit_pvc_timber (timber-look), kit_pvc_sage (Verdant only).
3. kit_gasket_charcoal_a: charcoal rubber gasket strip.
4. kit_concrete_foot_a, _n: precast concrete foot, chipped.
5. kit_roof_shell_a, _n: curved roof shell panels, seams visible, in cream, slate and dark steel.
6. kit_glass_a: smoked blue glazing with a slight reflection gradient.
7. Construction stage boards: sign_cs_01 through sign_cs_05, yellow panel with dark lettering, a simple building outline and a progress strip showing 10, 30, 50, 75 and 90 percent, with "CS-01 Residential house" and so on.
8. Gate signs: sign_gate_west, sign_gate_south (east exists), arched lintel style.
9. Patrol station signs for the three gates, Verdant Compact, sage and dark steel.
10. Verdant emblem decal for the Verdant office.

Priority order: Part 1 items 1 to 6 and the elevator sign first (so the mine looks right), then Part 2 items 1 to 5 (so Shela's house, the shed and Hollis's shop can be restyled first), then the rest.

Send each as a separate image set named as above, plus a short note saying what style you used so Claude can match new ones.
