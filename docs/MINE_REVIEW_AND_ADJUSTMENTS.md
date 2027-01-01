# Underground Vein Mine: Claude review, adjustments and build plan (Orrery Pit)

Reviews: Outer_Corefall_Mine_Approved_Handoff_v2. Nothing here changes what Mitchell approved on Dec 31. Items marked ASK need his answer before building.

## 1. What is already in the game
- A surface mine site already stands far south-west on the crater floor (about 235, 590 ft): a dirt yard, rock mound, dark timber portal, two rails, one broken cart, and a painted "abandoned mine" sign. Miners row (four houses) and a gravel mine road lead to it.
- Problem: the new design is an active, worn mine with an elevator. The timber portal and the "abandoned" sign no longer fit. Plan: keep the yard, road and mound; replace the portal with a modular aluminum elevator headhouse; retire the abandoned sign (ChatGPT makes a new sign, for example "Orrery Vein Mine").
- The Pit is in the real game now. The mine is Test World only until stylized, so in the real game the surface site stays as it is (portal closed) and the elevator works only in the Test World.

## 2. Adjustments to the handoff
1. Scale and the 3 to 5 minute walk. Normal walk is 3.5 m/s, so 3 minutes is about 630 m (2,060 ft) and 5 minutes is about 1,050 m (3,440 ft) of route. First pass target: about 3 minutes 15 seconds (about 680 m, 2,230 ft). One constant sets the schematic scale, so it can be tuned after a timed walk.
2. Width and camera. The 8 ft minimum is kept. The game uses an over-the-shoulder camera, which will press against walls in an 8 ft tunnel. Adjustment: 8 ft only at short pinch points; normal tunnels 10 ft or wider; tunnels with rails 12 ft or wider (rails take about 2 ft). Clear height 10 ft minimum where the camera passes.
3. Mineral name. In game text the glowing stone is always E2-Bio-1203, never "mineral" or "ore". Mined-out spots already show bare Astrinium (standing rule). ASK: the handoff says deposits replenish. Should a mined-out deposit show bare Astrinium first and then slowly grow back, or does Astrinium stay bare (and the replenish rule apply only to some deposits)? Not needed for the visual build; decide before mining.
4. Map images. The schematic (Untitled(1).png) and the rock reference (Screenshot 2026-12-31 190557.webp) were not attached to this chat, only the text. The route cannot be traced without the schematic. ASK: please attach both.
5. Isolation. The mine is its own zone, like a crater: built far from the Pit on first use, entered through a fade (reusing the Patrol's fade), with its own sun-off dark environment, player limits and oxygen turned off inside. Saving inside loads back on the surface at the elevator.
6. Vehicles and Shela. E-bikes and the quad stay at the surface (rental bikes return on leaving). ASK: should Shela walk in with the player (she needs a simple follow path through the tunnels) or wait at the elevator?
7. Mini map (standing rule: streets, walls, NPC buildings, important items, fog of war). Inside the mine the M key shows the mine schematic with fog of war, labels on hover. Plan unless Mitchell says otherwise.
8. Shack size. 10 x 14 ft is tight for a desk, bench and storage next to a doorway. Suggest 12 x 16 ft.
9. Nobody works there. "Active" with no people will feel empty. ASK: add two or three miner NPCs (one near the shack, one in the prep room, one in the east chamber), or keep it empty for the first pass? Names and lines would follow the usual NPC rules.
10. Story hook. Crater 2 has a quest that gives the parts to repair the quad. The mine is a natural place for those parts (for example a parts crate in the east production chamber or the shack). ASK if he wants that.
11. Deposits need ids. Each of the 3 to 5 solid deposits gets a node id and a state now (full, depleted), so later mining and replenishment attach without rebuilding.

## 3. Performance budget (his laptop: Adreno X1, Windows ARM64, target 30 fps)
- Real light sources near the player: at most 8 at once, only the prep room lamp and the nearest fixtures cast shadows (one or two). Distant fixtures are emissive strips only, with no light.
- Flicker: about 12 percent of fixtures (about 1 in 8), slow and irregular, done on light energy and emission only, never shadows. Entrance, exit and the overlook stay steady.
- Tunnel rock is generated from centerline paths as one angular faceted mesh per section, with trimesh collision; modular rooms reuse panels.
- Water: a dark shader with fake fresnel, slow normal ripples and a few faint yellow-green streak reflections. No screen-space or planar reflection.
- Seams and deposits: mask-driven emission in one rock material; deposits are separate patch meshes with an emissive noise shader.
- Target: under about 250,000 triangles in view and no more than 12 lights loaded at once.

## 4. Build order (Test World only)
1. Blockout from the schematic (needs the image). Automatic checks in the headless engine: minimum clear width at sampled points along every tunnel, clear height, and the timed walk from the elevator to the overlook.
2. Rock, seams, dirt with flakes, and the 3 to 5 deposits (procedural shaders first; ChatGPT textures replace them later).
3. Elevator headhouse on the surface, fade transition, prep room, shack.
4. Rails and stationary carts.
5. Water cavern with the parapet wall and continuous collision.
6. Lighting and the slow-flicker subset.
7. Screenshots of each area, width and timing report, and a frame-rate check, delivered to Mitchell before any further step.

## 5. Assets
- Already in CB-assetslow: crates, rail pieces (scifi kit), lamps, clamps. Not found: mine cart, lockers, pickaxes and drills, helmets, workbench, elevator doors, status panels.
- Suggest building the missing props in Tactical Asset Forge (CB-assetslow) so they can be reused: mine cart, narrow-gauge rail and sleeper set, lockers, tool rack with tools, elevator doors and call panel, armored work lamp, ore bin.
- ChatGPT handoff list for stylizing: metallic faceted rock, thin seam mask, deposit face, dark dirt with flakes, modular aluminum panel, precast concrete, track metal, dark water normal, and the new mine sign.
