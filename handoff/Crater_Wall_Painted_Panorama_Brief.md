# Brief for ChatGPT: painted panorama of the whole crater wall (Option 1)

Project: Outer Corefall: Second Earth. You make images and designs only. You never edit the repo or any game setting; Claude installs and tests everything. Follow the handoff protocol: every image must be saved as a file, with a handoff entry listing file names, sizes, SHA-256 and how each file is used.

## Task
Use the attached image as the style and content reference, and paint ONE continuous wall image that wraps around the entire inside wall of the Vespera Basin crater. It replaces the tiled wall look for far and mid distance. It must keep the approved theme: tarnished silver-metal plates, ledges and vertical clefts, almost all dark, with sparse glowing yellow-lime mineral veins in a few clustered formations (follow the approved vein-density v2 rules: mostly dark, a few lit formations, one widened mineral pocket every few formations).

## Layout of the image (important)
- The image is the wall unrolled into a strip. Left edge and right edge MUST match seamlessly (it wraps all the way around).
- Horizontal axis (u) = angle around the crater. u=0 is due east, then increasing toward south, west, north and back to east. (u 0.25 = south, 0.5 = west, 0.75 = north.)
- Vertical axis: bottom of the image = foot of the wall, top = rim.
- Real size of the wall: about 9,760 ft around by about 690 ft up the slope. At the size below, one pixel is about 1.2 ft across and 0.7 ft up.
- Wall plates and ledges should run roughly horizontal (stepped ledges about every 41 ft, i.e. about every 60 px); clefts and cracks vertical.
- Darken the bottom 6 percent (boulders and debris hide the foot) and the top 4 percent (the rim spikes sit there). No glow in those bands.
- The wreck sits at the north wall foot (u about 0.75) and the approved prototype section is on the west wall (u about 0.467, about 14 degrees wide): keep that region close to the approved textures.
- Vary the look around the ring so it is not repeating: different plate sizes, a few big collapsed or scarred areas, a few darker and lighter bands.

## Files to deliver (lossless WebP, no text, logos, people, symbols or watermarks)
1. crater_wall_panorama_a.webp, 8192 x 1024, sRGB colour (albedo only, no lighting baked in beyond subtle surface staining).
2. crater_wall_panorama_vein.webp, 8192 x 1024, grayscale mask: white = glowing vein, black = none. Veins thin and sharp, with a slightly wider soft core inside the few pocket areas. Same placement as the glowing veins you painted into the albedo (albedo veins should look dark-dormant, glow comes from the mask).

Close-up detail (normal, roughness, metalness) stays on the existing tiled textures, so do not make normal or ORM maps now.

## Rules recap
No low-poly or placeholder look; high detail, realistic metal. Nothing copyrighted. Do not change the existing four approved wall textures. Return a handoff entry (same format as before) plus the two files.
