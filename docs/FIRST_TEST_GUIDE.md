# First test run: step by step

You do not need to know Godot. Follow these steps in order.

## 1. Get the project onto your computer
1. Open GitHub Desktop (or any Git tool) and clone `302stang86/Outer-Corefall-Second-Earth`.
2. Switch to the branch called `first-slice`.

## 2. Add your models
1. Open the project folder and double-click `copy_models.bat`. It copies your GLB files into `assets\models`.
   - If a folder name is different on your computer, right-click the file, choose Edit, fix the two paths at the top, save, and run it again.
2. Model names the game looks for (without `.glb`): `main-male`, `shela-npc`, and later `rook`, `hollis`, `brenna`, `tobias`, `wren`, `cade`.
   - The game tries the light copy first (for example `shela_npc_lod1.glb`), then the full file.
   - Any model that is missing shows as a colored capsule with the name above it. The test still runs.
   - To use a different model name for a person, change the name in quotes in `scripts/crater.gd`, in `_build_people`.

## 3. Open it in Godot
1. Start Godot 4. In the Project Manager press Import, pick `project.godot` in the project folder, press Import and Edit.
2. The first time, Godot imports all the model files. Wait for the progress bar at the top right to finish. This can take a few minutes.
3. Press F5 (Play). If Godot asks for a main scene, choose `main.tscn`.

## 4. Controls
- W A S D move, Shift run, Ctrl or C crouch, Space jump
- E talk or search, left mouse button attack, 1 to 6 quick slots
- Hold W against a steep wall to climb. It uses stamina.
- F3 shows debug info (position in feet, frames per second, which terrain was loaded)
- Esc frees the mouse. Click the window to capture it again.

## 5. What to test (Quest 1: Black Box)
1. Wake in Shela's house and talk through the opening. She gives you a bat.
2. Go out the south door, then follow the dirt road north past the dry pond and the fence gap to the wreck.
3. Search the wreck items (E): first aid kit, weapon, radio, device. Watch the thin air near the wreck.
4. Rook (the scavenger) is at the wreck. Talk to him, attack him, or sneak. He runs at low health and never dies.
5. Walk back to Shela with all three items to finish the quest.
6. Check lag, size of people, speed, and anything that looks wrong. Send the notes and F3 screenshots back.

## Terrain
The game reads `assets/terrain/vespera_heightmap.r16` (16-bit RAW, square, little-endian). To use your TerreSculptor version, export it as RAW 16-bit at 4096 by 4096 (or any square size), name it `vespera_heightmap.r16`, and replace the file. The maximum height must stay at 1,300 ft. See `docs/vespera_heightmap_notes.txt`.

## What this slice does not have yet
Quests 2 and 3, crafting, the Aether Bore, stealth detection, saving, the other craters and the transport ship jump, and animals. Only the crater the player is in is loaded; the loader is already built that way.
