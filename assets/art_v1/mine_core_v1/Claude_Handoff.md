# Outer Corefall — Mine Core v1
Test World only. Mitchell supplies the art. Claude handles installation and in-engine checks. Preserve the normal game and existing assets. Stage each set in its own versioned folder.

Astrinium is the silver host rock. Tile mine_rock over approximately 8 ft. Use mine_rock_seam_mask at identical UVs for sparse yellow-lime E2-Bio-1203 emission. Keep dark areas unlit. The mineable mineral is E2-Bio-1203 only. Use mine_vein_face_a / _n / _orm as set A. Sets B and C use mine_vein_face_b and mine_vein_face_c before the map suffix. Distribute A, B, C, A, B across five roughly 6 ft faces, rotating repeat placements. Reserve mine_bare_astrinium for later depletion. Match the dirt emission mask to the flecks. Use mine_panel_alu at 4 ft per tile. Place the elevator sign by the active mine road. Verify at walking distance and under dim industrial light.

## Art and import
Lightly weathered Painted Frontier. Narrow silver highlights, broad polymer bevels, cool slate shadows, restrained chips and amber wayfinding. These are original procedural textures and drawn signs. The revised painted-texture brief supplies the three confirmed site and palette rules. A standalone building v3.1 document was unavailable.

Use _a as sRGB base color. Import _n as tangent-space OpenGL (+Y). Read _orm as linear data with red occlusion, green roughness and blue metallic. Masks are linear. Enable repeat on tiles. Signs and decals use sRGB with transparent edges and no repeat. Check tiled surfaces, scale, mipmaps and grazing angles in Test World. No in-engine tests have been performed.

The manifest lists all 24 PNGs with pixel dimensions, byte sizes and SHA-256 hashes.
