# Handoff for ChatGPT: choose an art style, then plan the Act 1 crater conversion (Outer Corefall: Second Earth)

You make images, designs and written specs only. You never edit the repo, any game file or any setting. Claude installs, builds, tests and commits. Follow the file handoff protocol: every image or document you make is saved as a file, and every delivery has a handoff entry (file names, sizes, SHA-256, where each file goes). The three tool repos (CB-assetslow, CB-human, CB-monster) are never edited by you.

## Why this is happening
The game runs about 19 FPS on the owner's laptop (Qualcomm Adreno X1-45, Windows on ARM) and the target is a steady 30. Testing showed the limit is mostly not the graphics card: with the crater wall off, grass off, shadows off, ambient occlusion off and half resolution the game only reached about 26 FPS. The likely costs are the number of separate objects and materials drawn each frame, and scripts. So the new art must be cheap in a specific way: few materials, shared texture atlases, few separate objects, simple lighting. The owner also feels a fully realistic look is hard to keep consistent with free resources, so he wants a cohesive hand-painted, semi-stylized look instead.

Rollback: the realistic version is kept on GitHub branch realistic-v1 (plus field-test-1 to 21). Nothing realistic is deleted.

## Stage 1 (do this first, then STOP and wait for the owner)
Show the owner 6 different game art styles so he can choose. Rules:
- Draw all 6 on the SAME test scene so they compare fairly: Shela's weathered farmhouse and a small shed, a dirt road and a patch of grass, a goat, the main character (a woman in dark work clothes and blue trousers) standing in front (characters and animals keep their current shapes and only take the new painted look), and a tarnished silver crater wall with a few glowing yellow-lime mineral veins in the background, under a blue sky.
- Styles to cover (originals only, not copies of any specific game, studio or character): a muted hand-painted semi-realistic look; a painterly storybook look; a clean low-detail flat-colour look; a gritty stylized survival look with strong shading and no outlines; a soft cel-shaded look; and one more of your choice that suits a lonely sci-fi frontier.
- For each style give: a name, a one-line description, and how cheap it is to draw (few materials? no normal maps? one 1024 atlas per building?). Say which style you recommend and why.
- Keep it semi-stylized with natural proportions, muted atmospheric colours, not exaggerated cartoon.
- Deliver the 6 images as files. Do NOT write the Stage 2 handoff yet. Ask the owner which style he chooses.

## Stage 2 (only after the owner picks a style)
Write ONE complete handoff for Claude that lets Claude rebuild Act 1 in the chosen style. It must contain:

1. Style bible: palette (hex codes, 12 to 20 colours), light and shadow rules, how metal, rock, soil, grass, cloth, skin, wood and glass are painted, line or edge treatment (if any), and what must never be used (photo textures, normal maps unless justified, reflections).
2. Texture plan with sizes and budgets. Hard limits: shared atlases of 512 x 512 or 1024 x 1024; one material per building where possible; no normal or roughness maps unless you justify it; the crater panorama may be reduced to 4096 x 512. Give a total texture memory estimate.
3. For every item in the inventory below: a design sheet (front, side, back or top as fits), a colour/material callout, and which atlas it uses. Characters and animals also need a model sheet with proportions.
4. Level-of-detail rules: what simplifies at distance for buildings, trees, characters, animals.
5. Production order for Claude, as small test batches (example: one house, one shed and the repair shop first; field test; then the rest). Claude field-tests each batch against FPS before the next.
6. A per-asset checklist table (name, file Claude must produce, atlas, status).
7. A rule on detail (decided by the owner): two detail levels.
   - Characters, NPCs and animals (main character male and female, all NPCs, all animals) keep their full current detail, shapes, proportions, skeletons, animations, clothing slots and customization. They get the new style through materials, palette and shading only. Do not ask for new shapes for them.
   - Everything else (all buildings, interiors and furniture, sheds, fences, props, items, weapons, rocks, trees, bushes, the shuttle, the crater wall) uses medium detail: roughly 15,000 to 30,000 triangles for a house or the repair shop, a few thousand for a shed or prop, 3,000 to 8,000 for a tree, 500 to 2,000 for a rock. Model real detail only where it shows in the silhouette (door frames, roof edges, window ledges, railings); paint everything smaller. One material and one shared texture sheet per building.
   - Keep proportions, doors, windows, layouts, collision and interactions exactly as they are now. Do not invent new gameplay. "Medium detail" is never an excuse for placeholder or blocky stand-in shapes: simplify materials first, geometry only where it is invisible.
   - Characters and animals must match the painted palette and shading of the world so they do not look photo-real next to painted buildings. Distant lighter copies (_lod1) of characters and animals stay.

## What exists now (inventory, Act 1 crater: Vespera Basin)
Everything keeps its position, size and function. Imperial units (feet) in design notes.

Landscape and ground: crater floor 2800 ft across, one wall ring about 600 ft tall (silver metal with sparse glowing yellow-lime veins, rim spikes, boulders at the foot, unclimbable), ground materials grass, dirt, gravel, soil, rock; gravel road with worn paths, repair-shop parking pad, farm field (200 by 140 ft), kidney-shaped pond with dock, reeds, cattails and lily pads, 900 ft fence, trees (crash tree and orchard trees), grass clumps near the player, sky with planet, moon and aurora.

Buildings (each currently one GLB plus interior layout): Shela's house with door and roof, houses A, B, C, a shed, the repair shop with door, a crashed shuttle (hull, wings, nacelle, door, debris, interior with seats, bags, grates, doors, screens), crash trail panels (6), fence pieces (pole, broken, open, closed, crossed, pile), pond dock.

Props and items: rocks (6), crates and barrels, item models (box, case, dagger, medkit, plank, radio, tin, vise), weapons (bat, crowbar, knife), furniture inside houses (wood allowed for furniture, buildings use brick, vinyl or plastic, metal).

Characters (GLB files, kept only on the owner's PC): main character female and male (customizable clothing, many animations), NPCs Shela, Brenna, Cade, Hollis, Rook, Tobias, Wren, plus Dario, Hale, Lena, Mae, Pilot, Hurley, Jake, Owen. Characters are built with CB-human and share one skeleton; the style must keep that skeleton, animations, proportions and clothing slots (full detail kept, restyled through materials and palette only).

Animals (GLB, PC only): goat (Quest 2), dog, cat, dachshund, German shepherd, mastiff, deer, rabbit; pond fish and plants are generated in code. Built with CB-monster (full detail kept, restyled through materials and palette only).

User interface and sky art already exist and are not part of this change unless you say they clash with the chosen style.

## Hard rules
- Preserve the world, story, quests, saves and gameplay. Act 1 and 2 documents are closed except approved fixes; Act 3 is on hold; Quest 2 work is on hold.
- Do not remove or overwrite original assets. New files get new names.
- Nothing copyrighted, no real brands, no text or logos in textures.
- Claude alone installs. Return every file with a handoff entry; ask the owner before you assume anything unclear.
