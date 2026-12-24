# Image Fix Brief - Outer Corefall: Second Earth
(Read together with FILE_GUIDE_FOR_IMAGE_AI.md. Keep file names, formats and pixel sizes the same unless told otherwise.)

Overall look: weathered realistic sci-fi survival. Dusty, muted, natural colour variety. Real detail (cracks, pebbles,
roots, strata, stains). NO flat colours, NO cartoon/painted look, NO text, NO visible repeating "stamp" features
(one big rock, one bright flower, one obvious crack) because those make the tiling obvious.

## 1. Crater wall (the big cliff ring around the crater)
File: assets\textures\outer\cliff.png   Now: 2080 x 780, RGB.
Problem: it is a painted strip, stretched across hundreds of feet, so the wall looks smeared and repeats.
Make: a seamless TILING rock-cliff photo-style texture, square, 2048 x 2048 PNG, layered sedimentary strata,
cracks, ledges, rust/ochre and grey stone, with a few faint thin glowing green mineral veins (the game
finds the green veins by colour, so keep them a clear green on dark rock and keep them thin and sparse).
Must tile seamlessly left-right and top-bottom. Horizontal strata lines are good (the wall is vertical).
Also welcome (optional extra files, I will wire them in): cliff_b.png and cliff_c.png, same size, different
rock patterns, so the wall can mix three textures and stop repeating. Plus cliff_n.png (normal map) for bump detail.
Tell me the final size and I will adjust the scale in code.

## 2. Distant grass / hillside on the crater slopes
File: assets\textures\outer\grass.png   Now: 920 x 340, RGB.
Problem: short wide strip, stretched, obvious repeat.
Make: seamless tiling 2048 x 2048 PNG, top-down view of wild dry alien-earth grass: mixed greens, yellow-straw,
brown patches, tiny dirt gaps, clover/weed specks. Even lighting (no strong shadows or sun spots).
Optional: grass_b.png (different pattern, same size) and grass_n.png (normal map).

## 3. Ground under the player (the repetition you see walking around)
Files (all 1024 x 1024, seamless): assets\textures\ground_soil.webp, ground_dirt.webp, ground_rock.webp
and their normal maps ground_soil_n.webp, ground_dirt_n.webp, ground_rock_n.webp.
Each one repeats every 10.5 ft (soil, dirt) and 13 ft (rock), so any single standout feature repeats visibly.
Make, keeping the same names and format (webp):
 - 2048 x 2048 versions are fine and preferred (more detail up close).
 - Even, "busy-but-uniform" detail: pebbles, twigs, dry leaves, cracks, tiny roots. No big single rock or puddle.
 - Normal maps must match the colour image exactly (same features), standard purple-blue OpenGL style.
Optional extras to break repetition (name them ground_soil_b.webp, ground_dirt_b.webp, ground_rock_b.webp,
with matching _n): a second, different pattern for each, same size. I will blend A and B across the ground.
Also useful: ground_grass_patch.webp (+ _n) = grass-over-dirt ground, and ground_gravel.webp (+ _n).

## 4. Crash site (small, lower priority)
assets\textures\crash\: soot_a.png, soot_b.png (512 x 512), leaf_burnt_a.png (512 x 512), scar_ground.png (1024 x 512).
Keep alpha (transparency) and soft edges. Burnt, torn-up earth with scorched edges and charcoal speckle.

## Not fixable by image (I change these in code)
Close-up grass blades, leaves, bark colour, water, reeds and fish are drawn by code. I can also add automatic
"anti-tiling" in code (random rotation and blending of the same texture) which hides repetition even with
the current images, so you get improvement even before new images arrive.

## Delivery
Send each finished file named exactly as above. Tell me which ones you made and I will copy them into the game
folder and GitHub, adjust scale, and send back test steps.
