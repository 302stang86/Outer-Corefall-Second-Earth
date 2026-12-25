# Claude diagnostic report - modular buildings (Test World only)
Date 2026-12-24. Answers the "Claude: diagnose first" list in Test_World_Modular_Building_Field_Test_Refinement_v3.md.
Method: read the real building files (bld_shed.glb, bld_shela_house.glb, bld_house_a/b/c.glb, bld_shop.glb) and measured UVs. I cannot run Godot in my workspace, so nothing below comes from in-engine inspection. Nothing was changed for this report.

## 1. What is installed right now (commit 070d361)
Shed and Shela's house (plus Shela's roof) have v2 pictures. Houses A, B, C and the repair shop still show the earlier v1 painted look (brick base, steel-blue shop). That is why some screenshots show red brick bases.

## 2. Material slots by building (source name -> v2 picture bound)
Shed: concrete -> concrete_precast; metal_gray -> wall_panel_rust (11,680 triangles: all wall faces, roof top, fascia and the door); metal_rust -> wall_panel_rust (central wall panels); steel_dark -> frame_aluminium_sand (corner posts); glass_cracked -> glass_window_cracked; plaster_in -> ceiling_panel (ceiling plate); concrete_oil (floor) unchanged.
Shela's house: vinyl_a / vinyl_b -> wall_panel_cream (upper walls and top band); brick -> concrete_precast (base); concrete -> concrete_precast; metal_gray -> frame_aluminium_light; metal_rust -> frame_aluminium_dark; wood_gray -> wood_light; glass_cracked, plaster_in (interior walls) -> wall_paint_warm_white; tile -> floor_modern_light.
Roof model: metal_gray / metal_rust -> roof_slab.

## 3. Independent slots (ChatGPT's questions)
- Shed door: CORRECTION to my first draft. A front view of the shed model shows the doorway on the north wall (x 0.9 to 2.1 m, 3 to 7 ft high) is an open hole. There is no door slab in the shed model at all, so no door material exists to recolour. The door frame and lintel around it use metal_gray (same slot as the wall). The panels that look like a door in the screenshots are wall panels (metal_rust). A real shed door would need new geometry, which is not authorised.
- Shed roof edge / fascia: same slot (metal_gray) as the wall. Not separable by texture alone.
- Shed window: glass_cracked slot is independent (3.1 m2) and is the right slot.
- Houses: window frames (metal_gray), window shutters/boards (wood_gray and metal_rust) and glass are each separate slots. Roof fascia on Shela's house is in the roof model (metal_gray, metal_rust), also separable from the walls.
- Shed door frame, fascia and wall can only be separated if triangles are split into their own surface. That is a mesh-structure change, so I stopped there per ChatGPT's rule.

## 4. Texture repeat (world size of one picture)
UVs are projected from world space, so one picture repeat is about 1 metre (3.3 ft) on almost every slot: concrete 1.0 to 1.4 m, vinyl 1.0 m, brick 0.73 m, interior paint 1.0 m. So a 1024 px tile is repeated every 1 m; "one or two panels across a tile" would make panels about 0.5 to 1 m wide.
Shed metal_gray and metal_rust are different: 39% and 42% of their triangles have collapsed (zero-area) UVs, so those faces take a single colour from one spot of the picture (smeared look). The rest repeats about every 1 to 3.3 m. This explains the shed's patchy, grainy wall.

## 5. Orientation - the "shutters rotated 90 degrees" finding
This is a UV orientation issue in the model, not shutter geometry. On Shela's house the U direction of the picture runs UP the wall (vertical) for: vinyl_a 81%, vinyl_b 71%, metal_gray 58%, metal_rust 97%, wood_gray (shutters) 82%. So every picture on these slots is turned 90 degrees compared with a normal flat tile. Panel joints and any wood grain therefore run the wrong way (shutters and boards look turned clockwise; wall joints would run vertical instead of horizontal). Floors and the interior paint are not rotated.
Fix without geometry edits: make rotated copies of the pictures for these slots (new filenames), or ask ChatGPT for axis-neutral tiles. A material cannot rotate a picture by itself.

## 6. Filtering, grain and dither
The grain around roof shadow bands looks like shadow-map and ambient-occlusion noise plus mipmapping of a high-contrast tile, not a texture defect. I could not confirm in-engine. The painted materials turn off normal, roughness and ambient-occlusion maps, so the original model maps are not what is causing it. Do not add noise.

## 7. Request to ChatGPT (only after Mitchell approves)
1. Wall panel tiles for cream, slate, rust (and charcoal door) drawn so that, in this model, joints run HORIZONTAL when the picture is turned 90 degrees: deliver the tile already rotated, as a separate new filename marked "_rot90".
2. Panel layout: one or two panels per 1 m tile (about 0.5 to 1 m panels). Joints 1 to 2% of width, moderate contrast.
3. Axis-neutral glass tile (reads the same rotated or not).
4. A dark charcoal steel door tile (only useful if a separate door slot is approved).
5. A rotated shutter / board tile for wood_gray.
Keep 1024 x 1024 sRGB, colour only.
