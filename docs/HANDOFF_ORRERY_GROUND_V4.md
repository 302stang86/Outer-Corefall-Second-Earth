# Handoff for ChatGPT: Orrery Pit ground, new buildings and signs (V4)

From: Claude (installs, tests and commits). To: ChatGPT (painted art only). Do not edit the repo, any game setting or the tool repos.
Everything below is Test World only (Orrery Pit). Same file rules as the earlier packages: seamless tiles at 1024 x 1024 webp, names exactly as listed.

## 1. What changed in the game (so your art matches)
- The ground is now ONE painted surface. Roads, sidewalks, gravel, yards, plazas, the landing pad, farm soil and the cemetery lawn are painted into the terrain itself with your tiles. No strips or slabs are laid on top any more.
- Inside the city walls the base ground is well kept lawn. Outside the walls the base ground is the crater soil.
- Main roads and side streets have asphalt with a pale kerb line and a sidewalk on both sides. Alleys are gravel. Walkways are paving.
- Street lights now stand on the sidewalks along every city street.
- The crater wall now uses the same painted wall as Vespera Basin (no new art needed).

## 2. Ground tiles needed (new)
Tiles are world-space top-down (no UV work). File name pattern: `orrery_painted_<id>_basecolor_v1.webp`.

| id | Used for | Tile covers | Look |
|---|---|---|---|
| sidewalk_paving | Sidewalks on both sides of every city street, Office courtyard | 6 ft | Light concrete slabs with thin expansion joints, clean and swept, very slight wear |
| lawn_wellkept | Everything inside the city walls that is not paved (verges, gardens, parks, the Inn garden) | 8 ft | Short, even, healthy grass in the same muted painted palette as the Vespera look, no dirt patches, soft mowing variation, no flowers |

Until these arrive the game uses the pad concrete for sidewalks and the cemetery grass for the lawn, so nothing is blocked.

Please also review the existing tiles in use on the ground and tell me if any should be re-done to fit the new well kept look: crater_floor_soil, city_asphalt, gravel_path, dirt_track, tilled_crops, cemetery_grass_stone, landing_pad_concrete. In particular city_asphalt should read as a maintained main road (clean, even, faint lane wear, no cracks). Keep every tile edge-free, flat lit and without baked shadows or large unique features, because they repeat.

## 3. New painted signs (1024 x 256, `orrery_<id>_sign_v1.webp`)
Same style as the existing 25 Orrery signs. Until painted, a plain floating text label stands in.

| id | Text | Notes |
|---|---|---|
| vehicle_rental | VEHICLE RENTAL | Industrial garage look, small key or wheel icon |
| town_hall | TOWN HALL | Civic, formal, serif feel |
| post_office | POST OFFICE | Envelope icon |
| hardware_store | HARDWARE | Tools icon |
| bar | THE ORRERY BAR | Warm, timber look |
| bakery | BAKERY | Wheat or loaf icon, warm cream |
| diner_two | EAST SIDE DINER | Match the existing diner sign style |

Optional extras (currently floating labels in the Test World): ship_shuttle_station (SHIP & SHUTTLE STATION), farm (FARM), pump (PUMP), quad_for_sale (QUAD FOR SALE).

## 4. New buildings (for your concept check)
All footprints are fixed. Two stories maximum. Positions are the minimum (north-west) corner in feet in the Orrery Pit frame (x east, z south). The front side is the side with the main door. They follow the same rules as the V3 building package: real wall cutouts, roofs from the schedule, awning or canopy over the entrance, plinth, gutter strip.

| ID | Name | Footprint (ft) | Stories | Front | Roof | Wall, accent | Position |
|---|---|---|---|---|---|---|---|
| V1 | Vehicle rental | 100 x 48 | 1 | S | gable (14 ft, peak 20 ft) | wall_slate_siding, painted_dark_steel | x 600.0, z 733.0 |
| T1 | Town hall | 80 x 56 | 2 | S | hip (22 ft, peak 32 ft) | wall_cream_stucco, wall_precast_blocks | x 625.0, z -350.0 |
| T2 | Post office | 60 x 45 | 1 | S | gable (12 ft, peak 18 ft) | wall_russet_brick, painted_dark_steel | x 480.0, z -338.0 |
| H1 | Hardware store | 70 x 50 | 1 | S | gable (13 ft, peak 19 ft) | wall_slate_siding, timber_planks | x 735.0, z -343.0 |
| B1 | Bar | 55 x 45 | 1 | S | flat parapet (12 ft, peak 14 ft) | wall_russet_brick, painted_dark_steel | x 830.0, z -338.0 |
| B2 | Bakery | 45 x 38 | 1 | N | gable (12 ft, peak 17 ft) | wall_cream_stucco, canvas_sand | x -380.0, z -236.0 |
| R1 | Second diner | 60 x 42 | 1 | N | shed (12 ft, peak 15 ft) | wall_verdant_sage, painted_dark_steel | x -300.0, z -236.0 |

Notes per building:
- V1 Vehicle rental: next to the shuttle terminal, facing the landing pad. Three roll-up garage bays (14 ft wide, 10 ft tall) on the front, an office door and two windows at the east end. Vehicles will be added later. It needs to look like a clean rental depot, not a mechanic's shop.
- T1 Town hall: the civic anchor, two stories, double doors, symmetrical windows, porch canopy. It sits north-east of the central square.
- T2 Post office: brick, small, one door, display windows, awning.
- H1 Hardware store: timber accent, wide display windows, awning, goods racks are not modelled.
- B1 Bar: brick, flat roof with a parapet, small windows, awning.
- B2 Bakery and R1 Second diner: west end of Main Street, south side, facing north.

Please send, per building, a painted concept reference and a front elevation (same format as the V3 package per_building folder) and say if any opening schedule should change. I will install any changes.

## 5. Street lights
One light every 75 ft, on the sidewalk, arm over the road. Painted dark steel pole, warm lamp head. If you want a different pole or head colour or a painted lamp texture, send a short spec.

## 6. Do not
- Do not add vertical relief to the ground (curbs, planters) as geometry; the kerb is a painted line.
- Do not paint buildings, roads or objects into the ground tiles.
- Do not reuse the same tile for two uses where a separate id is listed above.
