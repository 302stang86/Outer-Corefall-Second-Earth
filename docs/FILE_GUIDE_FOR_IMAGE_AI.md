# Outer Corefall: Second Earth - File Guide (for an image-creating AI helper)

Game: open-world sci-fi survival game, built in Godot 4.7 (GDScript). 3D, third/first person.
Everything below is a plain file you can open, view or replace. You do not need Godot to look at images.

## 1. Where the files are

On the PC (main copy):
  C:\Users\mitch\Downloads\Outer world game files\Outer World Game\

On GitHub (backup, always the latest):
  https://github.com/302stang86/Outer-Corefall-Second-Earth   (branch: first-slice)
  Any file can be opened in the browser, e.g.
  https://github.com/302stang86/Outer-Corefall-Second-Earth/tree/first-slice/assets/textures

Related tool repos (also on GitHub, same account 302stang86):
  CB-assetslow  - Tactical Asset Forge: builds weapons, tools, props (exports .glb 3D models)
  CB-human      - Character Studio: builds the player and NPC characters and clothing
  CB-monster    - Creature Studio: builds animals and monsters

## 2. Folder map (inside "Outer World Game")

  assets\textures\          flat image files (the ones an image AI can redraw or fix)
  assets\textures\crash\    crash-site images: soot_a.png, soot_b.png, leaf_burnt_a.png, scar_ground.png
  assets\textures\shuttle\  inside the crashed shuttle: wall.png, grate.png, seat.png, bag.png,
                            door_exit.png, door_cockpit.png, star_porthole.png,
                            screen_left.png, screen_right.png, screen_top1.png, screen_top2.png, screen_radar.png
  assets\textures\outer\    sky and distant scenery: planet.jpg, earth.png, moon.png, grass.png, cliff.png
  assets\textures\          ground_dirt / ground_rock / ground_soil (.webp) plus matching *_n.webp
                            (the "_n" files are normal maps = bump detail; they are NOT colour pictures)
  assets\ui\menu_background.jpg   main menu background picture
  assets\models\            3D models (.glb). Not images. Open with Blender, or a free viewer such as
                            https://gltf-viewer.donmccurdy.com (drag the file in)
  assets\terrain\vespera_heightmap.r16   ground shape data (raw numbers, not a picture)
  shaders\                  small programs that draw ground, grass, leaves, bark, reeds, fish, water
  scripts\                  the game logic (.gd text files)
  data\dialogue\            the spoken lines / story text (text files)
  docs\                     design notes
  main.tscn, project.godot  the Godot scene and project settings (do not edit by hand)
  CREDITS.md                credits

## 3. What each kind of thing is, and how to fix it

Textures (images): easiest to hand to an image AI. Keep the SAME file name, same pixel size and the
same format (PNG stays PNG, WEBP stays WEBP) so the game picks up the new one without code changes.
Ground textures should be seamless tiles (edges must match when repeated).
Normal maps (_n.webp) must stay purple/blue bump maps; do not recolour them.

3D models (assets\models\*.glb) carry their own paint inside the file. Groups by file name prefix:
  bld_*      buildings: Shela's house, houses A/B/C, shed, repair shop, doors, roof
  shuttle_*  crashed shuttle pieces (hull, wing, nacelle, door, debris)
  crash_tree.glb   the tree the shuttle hit
  trail_panel_*    scattered shuttle panels along the crash trail
  fence_*    fences (open, closed, broken, crossed, poles)
  prop_*     dock, lily pads, six rocks
  item_*     pick-up items: box, case, dagger, medkit, plank, radio, tin, vise
  weapon_*   bat, crowbar, knife
  main-female.glb  main character; park.glb
To retexture a model, export its textures from Blender (or the glTF viewer), have the AI redraw them
at the same size, and re-import. Tell me which model and I will re-pack it into the game.

## 4. Things with NO image file (drawn by code)

These look the way they do because of code, so an image AI cannot fix them by editing a picture.
Describe the problem to me and I will change the code:
  water (pond), reeds/cattails/bulrushes, fish, grass blades, leaves and bark colour,
  sky glow, scorch trail on the ground, the pond mud edge, the round "E" button prompt,
  menus and on-screen HUD (drawn with code, except menu_background.jpg).

## 5. How to hand things to me

Send the new image with: the file name it replaces (e.g. "wall.png"), and where it is used.
Put replacements in the same folder with the same name. I copy them into the game folder and GitHub.
If the AI makes something new (a new texture), give it a clear name, e.g. "ground_grass.png".

## 6. Tips for the image AI

- Style: weathered, realistic, sci-fi survival; muted dusty colours; no cartoon look.
- Use real detail: scratches, rust, dirt, wear. No flat colours or low-detail placeholders.
- Textures that repeat on surfaces (wall, grate, ground) must tile seamlessly.
- Keep screen_*.png as glowing monitor displays; star_porthole.png as a view of stars.
- Do not put text or watermarks in textures.
