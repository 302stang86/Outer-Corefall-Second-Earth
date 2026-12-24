# Outer Corefall: Second Earth - Crater wall technical verification
Date: 2026-12-24.

## UPDATE (later the same day) - user decisions that override the numbers below
- The crater wall can NOT be climbed anywhere (already changed in the game).
- The wall is now about 600 ft tall (half), same footprint (floor 1400 ft, rim 1722 ft), average slope about 62 degrees, steepest about 70. Wherever this report says 1200 ft or 75 to 83 degrees, use the new figures. Textures are not affected.
- Prototype section: west wall near (-1440, 300) ft. Claude builds the geometry in code; ChatGPT makes the textures only.
- Skip the optional macro texture (ChatGPT's choice, to save memory).
 Author: Claude. Answers the six items in Crater_Wall_Approved_Design.md.
Checked against GitHub branch first-slice (commit ed269ed) by reading the code and measuring the real heightmap file. Not run in Godot. Nothing was changed by this report.

## 1. Starting crater: geometry, units, source, boundary
- There is one playable crater: Vespera Basin. The whole ground is one 4096 ft square heightmap (assets/terrain/vespera_heightmap.r16, 1024x1024, 16-bit, height = value / 65535 x 1300 ft), resampled to a 513 x 513 grid (cell about 8 ft) in scripts/terrain.gd. One mesh, one material.
- Units: the data is in feet (X east, Z south, crater centre 0,0). The engine is in metres (1 ft = 0.3048 m).
- Radii (scripts/world_data.gd): flat floor to 1400 ft, thin-air line 1561 ft, top of wall / playable limit 1722.5 ft.
- Measured from the heightmap (mean of 16 compass directions):
  radius 1300 ft: height 4 ft, flat
  radius 1400 ft: 4 ft (wall foot; slope starts)
  radius 1450 ft: 146 ft, slope 55 degrees
  radius 1500 ft: 335 ft, slope 74 degrees
  radius 1600 ft: 768 ft, slope 79 degrees
  radius 1650 ft: 973 ft, slope 77 degrees
  radius 1700 ft: 1142 ft, slope 52 degrees
  radius 1722 ft: 1201 ft (rim), then flat plateau about 1203 ft beyond
- So the wall is about 1200 ft tall over only about 320 ft of ground distance, 75 to 83 degrees for most of its height, with a short curved foot (1400 to 1450 ft) and a short rounded top (1650 to 1722 ft). Rim height varies by about 10 to 40 ft between directions.
- Mesh and collision: the wall is the same coarse 8 ft grid as the floor, so each grid square rises roughly 30 ft. It looks faceted and the texture stretches on it. Collision is a HeightMapShape3D (group "terrain") on the same grid.
- Boundary today: there is NO impassable wall. The player CAN climb the crater wall (it is a designed mechanic): hold forward against a steep face with stamina, climb speed constant, stamina drains slowly. Above 1561 ft the air is thin (60 seconds of oxygen, then damage). A hard limit in scripts/player.gd pushes the player back at 1718.5 ft, so the rim cannot be crossed.
- Procedural backdrop (scripts/crater_backdrop.gd): OFF in play. It is used only for the opening scene (crash approach). The playable wall is just the terrain mesh with the rock channel of the ground shader.

## 2. Placing localized wall geometry without touching the heightmap
Recommended method (Claude builds it): add separate MeshInstance3D "wall skin" pieces in front of the existing wall, parented to the crater scene. The heightmap, terrain mesh and ground collision stay exactly as they are.
- Skin pieces are slightly displaced shells and bump-outs (plates, ledges, clefts, rim spikes) generated in code from noise, placed just proud of the existing wall surface (0 to 30 ft outward) so they hide the faceted terrain beneath. Rim spikes sit on the plateau edge at radius about 1700 to 1722 ft. Foot debris (boulders, slabs, small spikes) sits between radius 1395 and 1460 ft on the curved foot.
- Collision: each skin piece gets a simplified trimesh StaticBody3D in group "no_climb". The player's climb code ignores colliders in that group, so skinned sections cannot be climbed. The existing 1718.5 ft rim limit stays as the hard boundary. No gaps: skin pieces overlap each other and the terrain so nothing can be squeezed through.
- Impassable requirement: the approved design says "preserve the existing boundary and do not create climbable escape routes". The existing boundary is climbable (see item 1) but cannot be crossed. Please confirm with the user whether "impassable" means (a) keep as is (steep, climbable, oxygen-limited, rim blocked) or (b) make the whole wall unclimbable. For the prototype section only I will make it unclimbable (no_climb group) unless told otherwise. Making the whole wall unclimbable is a separate gameplay change and needs the user's approval.
- Navigation: NPCs and animals never go beyond the floor (radius 1400 ft), so there is no navigation mesh to update. Foot debris must stay outside radius 1395 ft only if it would block movement; boulders placed at 1400 to 1460 ft are on the slope, not on walkable floor.
- Prototype location: west wall, bearing about 270 degrees, centred near (-1440, 300) ft and spanning about 300 ft along the wall (roughly z 150 to 450). Reasons: no road, building, quest spot or spawn within about 600 ft (nearest: repair shop at -760,-260; pond at -350,960). Avoid the north wall: the crash wreck (100,-1350) sits right at the wall foot. Avoid the south, where Shela's house, the pond and the field are, and the east, where the ruins and survivor road are. I will re-check this against the quest list before building.

## 3. Dedicated crater-wall material
- Today the wall and the ordinary terrain rock share ONE material: the rock channel of shaders/ground.gdshader (assets/textures/ground_rock.webp + ground_rock_n.webp, 2048x2048, Poly Haven Rock Face 04). It blends in wherever the ground is steep. Separation is needed and easy: the wall skin pieces get their own new shader material (shaders/crater_wall.gdshader) and the old rock channel stays untouched.
- Texture set proposed (all new files; none replace existing files):
  assets/textures/crater_wall_a.webp : albedo/base colour, sRGB, 2048x2048, WebP lossless or quality 95+. Tarnished silver-metal, blue-grey faces, charcoal crevices.
  assets/textures/crater_wall_n.webp : normal map, OpenGL convention (+Y up, green channel up), linear (not sRGB), 2048x2048.
  assets/textures/crater_wall_orm.webp : packed linear: R = ambient occlusion, G = roughness, B = metalness, 2048x2048.
  assets/textures/crater_wall_vein_mask.webp : single-channel (greyscale) linear mask of the green-lime crack network, white = emits, black = none, 2048x2048. Keep it sparse: most cracks stay black (design says only selected fractures glow).
- All four must tile seamlessly in both directions and share the same UV layout (the vein mask must line up with the normal map cracks). Color-space: albedo sRGB; normal, ORM and mask linear. Godot handles this from the shader sampler hints, so no import settings are needed in the files.
- Tile size: the wall is read from a distance and very tall. Proposed world tile 16 ft (4.9 m) for the base, projected triplanar (the skin meshes need no UV unwrap). A second detail texture is not needed for the prototype. A larger macro-variation texture is optional: crater_wall_macro.webp, greyscale, 1024x1024, tile 160 ft, multiplies colour to hide repeats. Please say if you want to make it.
- Anti-repeat: the shader will blend a second rotated sample, as the ground shader does.
- Memory: each 2048 texture is about 16 MB uncompressed in video memory (the game decompresses WebP at load). Four textures is about 64 MB. Please keep to these four (plus the optional macro) for the prototype; the laptop is already near its limit at 18 FPS.

## 4. Day and night emission
- The game clock is in scripts/main.gd: 18 game hours a day, sunrise at hour 4, sunset at hour 14, 1 game hour = 2 real minutes. The wall shader will get one value, night_k from 0 (day) to 1 (night), set once per frame from that clock. It affects only the wall material. Global lighting and graphics settings are not touched.
- Planned emission: veins at about 0.15 to 0.25 strength by day, rising smoothly to about 1.0 (soft glow, with a slow subtle pulse) at night. Emission is multiplied by the vein mask only, so cracks without mask stay dark. Glow on the real light cast on the ground is not planned (cost); a faint bloom comes from the existing environment if enabled.
- Colour target: yellow-lime green, about RGB (190, 235, 60) at full strength; the user's reference image was not available to me, so the user should confirm the final shade in a test screenshot.

## 5. Geometry: build in code or request modular models?
Recommendation: Claude builds the first prototype in code (noise-displaced plates, spikes, boulders), using only the textures above from ChatGPT. Reasons: the wall is 1200 ft tall and any hand-made module would repeat visibly; code can vary every piece; there is no UV or import work; and nothing else in the game changes. If the prototype is approved and more variety is wanted, original modular models can follow. Specification if requested later:
- Format: .glb (binary glTF 2.0), Y up, metres, origin at the base centre of the piece, -Z toward the wall face.
- One material slot named crater_wall (Claude replaces it with the shader material). No embedded textures needed.
- Budget: 3,000 to 12,000 triangles per piece, 12 to 20 different pieces, each at least 40 ft (12 m) wide. No collision in the file; Claude generates simplified collision.
- Saved by ChatGPT to the ChatGPT handoff folder, then installed by Claude to assets/models/ (names starting prop_ are kept in GitHub; larger files stay on the PC only and need backup).

## 6. Performance and test points
- Measured by the user: 18 FPS at BUILD 10b on the laptop (Qualcomm Adreno X1-45, Windows ARM64), before several later texture changes. Target is a steady 30 FPS.
- The wall is always in view from the floor, so any wall change costs every frame. Prototype budget: under 60,000 triangles visible, one material, no extra lights, no transparency. Emission only; no new real-time shadows from the veins.
- Quality setting exists (Medium default, High, Ultra); test the prototype on Medium.
- Test points: (a) crater floor at (-1300, 300) ft looking at the wall, day (hour 8) and night (hour 17); (b) wall foot at about (-1400, 300) for boulders and the curved foot; (c) walk along the wall foot 300 ft to check seams with the untouched wall; (d) climb attempt at the skin section (must fail) and at the untouched section (current behaviour); (e) FPS overlay (F3) before and after.
- Rollback: Claude makes branch field-test-14 before any wall work. Existing rollback points up to field-test-13 are unchanged.

## What Claude needs from the user before building
1. Confirm item 2 wording: only the prototype section becomes unclimbable; the rest of the wall stays as it is.
2. Confirm the prototype location (west wall near -1440, 300 ft) or choose another.
3. Confirm Claude may build the first geometry in code, with ChatGPT supplying the four textures.
4. Send me the ChatGPT-made textures once saved, and say when the test of the road changes is finished.
