# HANDOFF - Outer Corefall: Second Earth

Master log of work done by every assistant (Claude, ChatGPT) so nothing lives only in a chat.
Newest entry first. Claude keeps this file; ChatGPT's session entries are pasted in by Claude.

## Rules
- GitHub (this repo, branch first-slice) is the master copy. Only Claude commits code.
- ChatGPT makes plans and image/texture files only. It never edits this repo, the tool repos (CB-assetslow, CB-human, CB-monster) or any game setting.
- Player, NPC and animal GLB models are NOT in GitHub (.gitignore). The PC folder is their only copy.
- Before merging outside assets Claude makes a rollback branch (field-test-N). Latest: field-test-13 (before the road redesign).
- Every ChatGPT change must exist as a saved file plus a handoff entry. Claude installs only after the user says so.

## 2026-12-26 (Claude): Test Inventory installed on the PC
Installed scripts/main.gd, main_menu.gd, test_inventory.gd and assets/equipment_pack_1-5.zip. The game unpacks the packs into assets/equipment/ the first time Test Inventory opens, then removes them. Checked on a clean copy (headless, Linux): 126 items and 11 chests load, one item equips. Not yet checked on the PC.

## 2026-12-26 (Claude): Test Inventory screen, and ChatGPT equipment art direction received
- Title screen: "Test Pad (small flat area)" replaced by "Test Inventory" (scripts/test_inventory.gd; small changes in main.gd and main_menu.gd). The test pad code is still in the project.
- Chests by slot; opening one shows the character (left) and the chest items (right). 126 items (54 ready, 72 stand-in) plus both base bodies, male boxers, female bra and briefs.
- Models: assets/equipment/ (gzip GLB with shared textures, exported from CB-equipment, loaded at run time; .gdignore keeps Godot from importing them, so they would need an export include filter in a built game).
- Checked in a Linux Godot 4.7 run: all 183 item/body pairs load and equip, click a chest, put an item on, Esc back to title. Screenshots viewed for a few outfits only. NOT checked: on Mitchell's PC, controller, frame rate, clipping item by item.
- ChatGPT art direction "highly stylized painted equipment" saved in handoff/ (spec, handoff entry, concept sheet). Not applied; waiting for Mitchell's approval of the look.

## Where things live on the PC (updated 2026-12-24 after the Downloads cleanup)
Base folder (the clean folder, same place as before): C:\Users\mitch\Downloads\Outer world game files\
- Outer World Game\            the Godot project (project.godot, scripts, shaders, assets, docs). Claude deploys here.
- Outer World Game\assets\models\   29 GLB files that are NOT in GitHub (player, NPCs, animals). Only copy: back up.
- Save folders\                 original source GLBs, map documents, map scripts, old pictures. Back up.
- Outer Corefall documents\     story, dialogue, NPC and phase documents. Back up (not in GitHub).
- Hand off 12-20-26\            older handoff files.
- ChatGPT handoff 12-24\        ChatGPT work. incoming\ = files it makes (textures, images). handoff\ = its handoff entries (.md).
- Old versions\                 old field-test zips and the first-slice copy.
- Terrain\                      Vespera heightmap files and the TerreSculptor program.
- Voice Booth\                  Voice Booth app files.
- Tools\                        Character Studio, Creature Studio, CB-human zips, Backup_Outer_Corefall.ps1.
- Reference pictures\ and Reference videos\   shuttle photos, ortho views, intro and test recordings.
- Loose model copies\           stray copies of main-female.glb and shuttle GLBs (the game copies are in the project).
- Keep safe\                    github-recovery-codes.txt. Do not delete or share.
Not game files: C:\Users\mitch\Downloads\_Review\ holds everything else from Downloads (work files, installers, asset packs, Stronghold Architect, GAME files.zip) until the user deletes it.
GitHub repos: 302stang86/Outer-Corefall-Second-Earth (branch first-slice), CB-assetslow, CB-human, CB-monster.
Backup: run Tools\Backup_Outer_Corefall.ps1 (makes a dated zip on the Desktop, skips the .godot cache). Last full backup: 2026-12-24, redo after the cleanup.
Local clone used by Claude: /home/claude/outer-world-second-earth (cloud workspace, not the PC).

## Entry template
Date and time:
Session goal:
Files created or changed (exact name, size, format, source, license, URL):
Files the user must save, and where:
Finished and checked (how):
Finished but NOT checked:
Unfinished or blocked:
Decisions made and why:
Questions the user still needs to answer:
Anything the next AI must not change:

---

## 2026-12-24 - Claude: Downloads cleanup and folder map
User backed up, then ran Clean_Downloads_Outer_Corefall.ps1. Game project path unchanged. See 'Where things live on the PC' above.
New ChatGPT rule set (9 rules) pasted by the user: every ChatGPT change must be a saved file plus a handoff entry in ChatGPT handoff 12-24\\incoming and \\handoff.

## 2026-12-24 - ChatGPT Task 2 batch 2A, installed by Claude
Four new 2048x2048 CC0 webp, pixel-exact per ChatGPT: ground_gravel (+_n) = ambientCG Gravel 035 (ambientcg.com/view?id=Gravel035);
ground_grass_patch (+_n) = Poly Haven Grass Ground (polyhaven.com/a/grass_ground). Rollback branch before install: field-test-12.
Wired in by Claude: gravel roads use ground_gravel; the green ground cover uses ground_grass_patch (shaders/ground.gdshader, scripts/ground_look.gd; falls back to old look if files missing).
NOT checked in Godot: appearance, scale (gravel 2.4 m tile, grass 2.5 m tile), FPS, memory (+about 32 MB of files, decoded to uncompressed textures at start).
Batch 2B (soil_b, dirt_b, rock_b variants) waits for the user to accept 2A.

## 2026-12-24 - ChatGPT Task 1 delivery, installed by Claude
Six Poly Haven CC0 2048x2048 webp (pixel-exact conversions, per ChatGPT's check): ground_soil (Stony Dirt Path), ground_dirt (Gravel Road),
ground_rock (Rock Face 04) with _n normals. Sources: polyhaven.com/a/stony_dirt_path, /gravel_road, /rock_face_04. License CC0.
Installed by Claude into assets/textures/ (old versions are in git; rollback branch field-test-11 = state before install).
Claude also changed shaders/ground.gdshader: soil x1.55, dirt x0.72, rock x1.2 brightness balance (new soil was much darker, dirt brighter), normal depth 1.1 -> 0.9.
NOT checked: Godot appearance, FPS and memory (textures are 4x larger). Texture scale unchanged (soil/dirt repeat every 10.5 ft, rock 13.1 ft).
Task 2 on hold until the user accepts Task 1.

## 2026-12-24 - ChatGPT (verification session, no changes made)
Session goal: read the user's ChatGPT instructions and verify this HANDOFF.md before any asset work.
Files changed: none (only its own handoff log). No game files, textures, settings, code or branches touched.
Checked by ChatGPT, then re-checked by Claude against the repo: branch head matches (edf556b), field-test-10 matches (6daf0adf),
.gitignore excludes most GLBs so GitHub is not a full backup, ground.gdshader has anti-tiling, backdrop default is off.
Not checked: Godot F5 run of the graphics, rut, step-up and anti-tiling changes.
Blocked/waiting on the user: Task 1 (six 2048x2048 webp: soil, dirt, fractured rock, colour + normal) not started; Task 2 on hold.
Needs the user to confirm: (1) full PC folder backed up elsewhere, (2) incoming and handoff folders created, (3) Task 1 approved.
Rule kept: ChatGPT delivers files only; Claude alone installs, tests and commits.

## 2026-12-24 - Claude
Session goal: graphics quality, anti-tiling, handoff setup.
Changed: GameSettings.quality (Medium default/High/Ultra) with menu buttons; rut depth lowered to about 1.2 ft;
StepUp loaded by path in npc.gd and player.gd (fixes "StepUp not declared"); anti-tiling in shaders/ground.gdshader and
scripts/crater_backdrop.gd (cliff and backdrop grass no longer stretched); docs/FILE_GUIDE_FOR_IMAGE_AI.md, docs/IMAGE_FIX_BRIEF.md.
Finished but NOT checked: everything above (no Godot run on Claude's side; waiting on user's F5 test).
Unfinished: Quest 2 changes (on hold by user), ground texture test via ChatGPT (Task 1: ground_soil, ground_dirt, ground_rock + _n, 2048x2048).
Decisions: crater wall seen in play comes from the rock channel of ground.gdshader (ground_rock.webp), not cliff.png
(the procedural backdrop using cliff.png/grass.png is off by default; docs/IMAGE_FIX_BRIEF.md section 1 is superseded by this).
Must not change: storyline, quests, heightmap, collision, skeletons, saves.
Rollback points: field-test-1 .. field-test-10 (field-test-10 = automatic step-up commit).

## 2026-12-24 Claude: road and path redesign (field-test-13 = state before)
- Source: ChatGPT brief handoff/HANDOFF_entry_2026-12-24_chatgpt_roads.md (read-only). Assumptions: "shop should have a parking lot", "she" = shed, worn route gravel -> pen -> shed -> pond dock.
- world_data.gd: GRAVEL_CTRL_FT / WORN_CTRL_FT control points smoothed with Catmull-Rom (smooth()); PARK_* parking pad (45x30 ft) at the shop door.
- terrain.gd: _bake_path_mask rebuilt (RGB8; blue = no grass strip, includes pad), width variation, grass_ok uses mask. No heightmap, collision, NPC, quest or model changes.
- Not yet tested in Godot.

## 2026-12-24 - ChatGPT crater wall design approved; Claude technical report written
ChatGPT's approved design (yellow-lime veins, restrained day / stronger night glow, rim spikes, impassable boundary, starting crater only, localized geometry) saved in handoff/ (Crater_Wall_Approved_Design.md and entry). Nothing installed, no game files changed.
Claude's report: Crater_Wall_Technical_Report_for_ChatGPT.md (copied to handoff/). Key findings: wall is 1200 ft tall over about 320 ft at 75-83 degrees on a coarse 8 ft grid; current wall is climbable (oxygen mechanic) with a hard rim limit at 1718.5 ft; rock channel is shared with terrain rock; wreck sits at the north wall foot; proposed prototype on the west wall. Awaiting the user's answers before any build.

## 2026-12-24 - Claude: crater wall lowered and made unclimbable
User decisions: whole crater wall cannot be climbed (player.gd: terrain beyond 1340 ft excluded from climbing); wall height cut to about 600 ft (half), same footprint (floor 1400 ft, rim 1722 ft). Done in code at load: terrain.gd WALL_HEIGHT_SCALE = 0.5 applied beyond 1380-1420 ft; vespera_heightmap.r16 is unchanged. Rollback: field-test-14 (before climb change), field-test-15 (before height change).
Effect for ChatGPT's wall design: wall is now about 600 ft tall over about 320 ft, average slope about 62 degrees (steepest about 70), not 75-83. The crater_wall textures are unaffected; Claude's skin pieces will add near-vertical faces. Not tested in Godot.

## 2026-12-24 - ChatGPT crater wall textures delivered; Claude installed the west wall prototype
ChatGPT entry: handoff/HANDOFF_entry_2026-12-24_chatgpt_crater-wall-textures.md. Four original 2048x2048 lossless WebP, verified by Claude (byte sizes and SHA-256 match the entry): crater_wall_a (sRGB colour), crater_wall_n (OpenGL normal), crater_wall_orm (R AO, G roughness, B metalness), crater_wall_vein_mask. Installed to assets/textures/. No existing file replaced. Original work, no license needed.
Claude built: shaders/crater_wall.gdshader (triplanar, 16 ft tile, all four maps share one frame; veins glow yellow-lime, day_glow 0.35, night_glow 3.0, night_k from the game clock set in main.gd), scripts/crater_wall.gd (skin of about 26,000 triangles over the west wall near (-1440, 300) ft, 4 tall rim spikes plus 30 lower jagged pieces, 26 boulders and 18 pointed debris at the foot; all with trimesh collision in group no_climb), hooked from crater.gd. The heightmap, terrain mesh and ordinary rock material are untouched.
Rollback: field-test-16 (before this install). NOT tested in Godot: look, normal-map orientation, glow strength, collision, FPS.

## 2026-12-24 - ChatGPT enlarged mineral pockets design; Claude implemented in the wall shader
ChatGPT files: handoff/HANDOFF_entry_2026-12-24_chatgpt_crater-mineral-pockets.md and Crater_Wall_Enlarged_Mineral_Pockets.md (design only, no textures).
Claude: shaders/crater_wall.gdshader only. (1) Veins are gated by slow world-space noise (active_thr 0.50, about half the wall lit), so the lit formations no longer repeat every 16 ft. (2) A rarer second noise (pocket_thr 0.62, roughly 10-20 percent of lit areas) widens the vein into pockets using a blurrier level of the SAME vein mask, limited to the dark fracture bands of the base colour, with grain and a brighter core. No new textures or lights; the four maps are unchanged. Earlier brightness/distance fix (day_glow 1.6, night_glow 5.0) kept.
Rollback: field-test-17 (before this change). NOT tested in Godot. Tuning knobs (uniforms): active_thr, pocket_thr, pocket_gain, day_glow, night_glow.

## 2026-12-24 - ChatGPT vein density v2; Claude reduced the lit veins to five fixed formations
ChatGPT files: handoff/HANDOFF_entry_2026-12-24_chatgpt_crater-vein-density-v2.md, Crater_Wall_Vein_Density_Reduction_v2.md (design only).
Claude: removed the noise-based activation. crater_wall.gd places five fixed capsule-shaped formations (FORMATIONS list: across, height, angle, length, radius, pocket) on the west-wall prototype, at different heights, each 7 to 12 m long, tapered at both ends; exactly one (the middle one) also widens into a mineral pocket. The shader (crater_wall.gdshader) lights the vein mask only inside those capsules, so everything else stays dark, including the rim spikes and foot debris. Textures, geometry and collision unchanged.
Rollback: field-test-18 (before this change). NOT tested in Godot. To tune: edit FORMATIONS (add or remove rows, up to 8), day_glow / night_glow, pocket_gain.

## 2026-12-24 - Claude: crater wall theme extended to the whole wall ring
User approved the west-wall prototype and asked for the whole wall, and for the same theme on all other crater walls. scripts/crater_wall.gd now builds 26 sections around the full ring of Vespera Basin (radius 1385 to 1722 ft); section 0 is the approved prototype (same centre, same five hand-placed formations, same four landmark spikes). Other sections: noise offsets use world position (no seams), 4 seeded lit formations each (a mineral pocket in about one section in four), a landmark spike in about half, 26 lower rim pieces, 16 boulders and 10 pointed pieces at the foot. Each section has its own copy of the wall material (same textures, own formations); night_k is applied to all. Collision: skin only in its lowest band (the wall cannot be climbed), foot rocks as convex hulls; all in group no_climb.
Reusable: CraterWall.build(terrain, centre_ft, r_foot_ft, r_rim_ft, seed). Only Vespera Basin exists in the game today; other craters are not built yet, so a future crater just calls build() with its own numbers.
Rollback: field-test-19 (prototype only). NOT tested in Godot. Check the load time (console prints "CraterWall: 26 sections built in N ms"), FPS on Medium, and the look all around the crater.

## 2026-12-24 - Claude: rollback point and painted panorama brief
Rollback branch field-test-20 = full 26-section wall ring (aa856e2 + handoff log). User asked for Option 1 (painted panorama of the whole wall). Brief for ChatGPT: handoff/Crater_Wall_Painted_Panorama_Brief.md (albedo + vein mask, 8192x1024 each, u = angle from east toward south, wraps). Claude will wire it into crater_wall.gdshader when the files arrive.

## 2026-12-24 - Claude: painted panorama installed (ChatGPT entry HANDOFF_entry_2026-12-24_crater-wall-panorama)
Files verified (sizes and SHA-256 match): assets/textures/crater_wall_panorama_a.webp (5,864,554 B) and crater_wall_panorama_vein.webp (6,632 B), 8192x1024. shaders/crater_wall.gdshader rewritten: colour from the panorama (u = angle around the crater from east toward south, v = foot to rim by radius, seam handled with matching gradients), blended to the old tiled albedo inside 30 to 110 m; normal and ORM still tiled; glow only from the panorama vein mask (the old tiled vein mask and the capsule formations are gone, so crater_wall.gd lost _set_formations; one shared material per crater with crater_centre, r_foot_m, r_rim_m). Old textures crater_wall_vein_mask.webp is now unused (kept). Rollback: field-test-20. NOT tested in Godot.

## 2026-12-24 - Claude: wall build time
User recording of the panorama test: game runs, no shader error on screen, wall build was 12.2 s and 9.9 s in earlier runs, FPS 10 to 19 on Medium. Skin grid cut from 72x96 to 52x64 per section (about half the vertices and triangles, still finer than the 8 ft terrain cells); collision band kept at the same height (9 rows). Veins in the panorama show as small short dashes.

## 2026-12-24 - Claude: F4 speed test
Recording after the far-wall change: FPS still 15 to 17 even looking at bare ground, so the wall is not the bottleneck. Added F4 in main.gd: each press switches off one more thing (0 all on, 1 grass, 2 + sun shadows, 3 + ambient occlusion, 4 + crater wall, 5 + half resolution), cycling. crater.gd names the wall node CraterWallRing. Debug aid only; remove later.

## 2026-12-24 - Claude: rollback point and art-style handoff
Branch realistic-v1 = HEAD 13bd0dc (realistic art, panorama wall, F4 speed test, F3 draw-call overlay). User asked for a ChatGPT handoff to rebuild Act 1 in a chosen art style: handoff/Art_Style_Conversion_Handoff_for_ChatGPT.md (Stage 1: ChatGPT shows 6 style options and stops; Stage 2: full conversion handoff for Claude). Findings behind it: FPS limit is mostly CPU/draw calls, not GPU fill (F4 test: 19 FPS all on, 26 with wall, grass, shadows, AO off and half resolution).

## 2026-12-24 - Claude: detail rule added to the art-style handoff
Owner decision: medium polygon detail for everything except main character, NPCs and animals, which keep full detail and are restyled through materials and palette only. handoff/Art_Style_Conversion_Handoff_for_ChatGPT.md updated (rule 7, notes in Stage 1 and inventory).

## 2026-12-24 - Claude: Test World added under New Game
ChatGPT delivered the Act 1 muted hand-painted design specifications (Art Style 1) and its handoff entry; both only read, nothing installed yet (Batch 0/1 not started). Owner asked: change nothing in the game, just add a Test World under New Game for field testing. New: scripts/test_world.gd (a 240 m flat pad 700 m above the crater with houses A, B, C, the shed and the repair shop, same collision boxes and room lights as the crater); main_menu.gd (button "Test World (field testing)" on the New Game page, signal start_test_world); main.gd (_on_start_test_world hides and switches off the crater, no opening/quests/saving); game_state.gd (test_world_active); hud.gd (Restart the test returns to the title when in the test world). The real game flow is unchanged. Rollback: realistic-v1. NOT run in Godot.

## 2026-12-24 - Claude: Test World is now the full crater, with a muted painted-look PREVIEW
New Game > Test World = the real crater (same code), no opening, no saving, starts at the shed. The old flat pad is "Test Pad". New scripts/painted_look.gd (Test World only, nothing in the real game or on disk changes): at run time swaps materials of everything in the crater except skinned characters/animals for painted versions (textures cut to 128 px and pulled toward the 18-colour palette, no normal/rough/metal/AO maps, matte) and F8 swaps painted/realistic. This is a quick preview, NOT the ChatGPT atlas batches (Batch 0/1 not started). Rollback: realistic-v1. Not run in Godot.

Note 2026-12-24: the painted preview key is L, not F8: F8 is Godot's own Stop button and closed the game. (Earlier entries that say F8 mean L.)

## 2026-12-24 - Claude: Painted Frontier texture set installed in the Test World (ChatGPT handoff Painted_Frontier_Test_World_v1.zip)
ZIP SHA-256 aed5dfbf88cca77aee292f3f06dab30c74aab248c46722903171279db725c3aa; all 40 members matched the hashes in the packaging entry. 34 game textures installed to assets/textures/painted/ (new folder, original names, nothing overwritten); concept image, swatch sheet and the five handoff entries kept in handoff/painted_frontier/. scripts/painted_look.gd rewritten: materials are matched by name (brick, vinyl_a, concrete, wood, fabric, hull ...) to the painted tiles; ground, grass, bark, leaves, reeds, water and the crater wall (panorama, vein mask, plates) use the painted pictures; characters and animals untouched. New shaders: painted_grass, painted_leaves, painted_reeds (Test World only). L swaps painted/realistic. Not run in Godot yet; textures must be imported by Godot (reopen the project). Normal Start Game unchanged. Rollback: realistic-v1.

## 2026-12-24 - Claude: Test World fixes after the first Painted Frontier field test
Wall: painted copy of the crater wall shader (shaders/painted_crater_wall.gdshader) with a flat matte shine map (old map was ~81% metal and mirrored the sky), daytime vein glow 1.6 -> 0.6; swapped in place and restored by L. Ground: shaders/painted_ground.gdshader (smaller picture tiles: grass 0.9 m, soil 2.0 m, gravel 1.6 m). New Test World key T cycles game time midday / evening / night / dawn. F4 speed test gained step 6 (crater drawing hidden, scripts run) and step 7 (crater scripts stopped, drawing on). Shed floor green strip: present in realistic mode too (existing gap/terrain poking through); not fixed, cause not yet confirmed.

## 2026-12-24 - Claude: warm tints + F4 steps 8-10 (Test World)
F4 result from the field test: hiding all crater drawing (scripts running) = 60 FPS, 0.3M triangles; grass/shadows/AO/wall/half-res each gave only +2-5 FPS. So geometry drawing (~2.1M triangles left after wall/grass off) is the cost, not scripts. New F4 steps: 8 trees hidden, 9 terrain hidden, 10 everything except terrain/trees/grass hidden. Painted shed/house materials (metal_gray, vinyl_b, concrete, plaster_in, tile) tinted warmer; painted ground lawn colour less lime.

## 2026-12-24 - Claude: F4 test bug fix
Step 7 (crater scripts stopped) disabled the crater node, which also switched off its collision, so the player fell under the world and the step 8-10 readings were taken from below ground (not valid). Step 7 now stops only the per-frame scripts and keeps collision; each F4 step also puts the player back if they ever end up below the starting height. Valid results so far: step 6 (all crater drawing hidden) = 60 FPS, 0.3M triangles.

## 2026-12-24 - Claude: F4 field results (valid run) and steps 11-12
Valid run, standing still in the Test World: scripts stopped under the crater (step 7) = 60 FPS with all drawing on (2.7M triangles) and physics bodies 7 -> 1; all crater drawing hidden (step 6) = 60 FPS; trees hidden (step 8) ~35 FPS (1.3M triangles); ground hidden ~21-35 (noisy); everything but ground/trees/grass hidden ~21. So a per-frame cost owned by something under the crater (suspect: the 7 full-detail NPCs, animation/skinning) plus trees are the main costs. New F4 steps: 11 = only the people hidden, 12 = only the people frozen but drawn.

## 2026-12-24 - Claude: F4 run 2 result and tree LOD trial (Test World only)
Clean run: scripts stopped = 22 FPS (the earlier 60 was a stale counter reading), people hidden/frozen = 19-20 FPS, wall/buildings hidden = 22 FPS, ground hidden = ~22 FPS, TREES hidden = 29-39 FPS (triangles 2.6M -> 1.2M). Trees (150 x ~9k triangles) are the main cost. TreeMaker now also builds a far version of each tree (trunk + main branches, a third of the leaf cards drawn bigger; the generator already made these low-detail cards but never used them). TreeMaker.add_far_lod() is called only when the Test World (copy of the real crater) starts: trees farther than 110 m swap to the far version. Normal Start Game is unchanged.

## 2026-12-24 - Claude: tree LOD range 110 m -> 61 m (Test World)
Field result with 110 m: outer crater 28-33 FPS (1.5-1.8M triangles), inner crater (<360 ft from centre) 17-24 FPS (2.5M). Near range cut to 61 m (200 ft). User: no visible pop; painted look at midday looks right; crater wall looks odd at a distance but good up close (far wall uses the painted panorama only).

## 2026-12-24 - Claude: painted wall, simpler far look
User: far wall looks like oversized unneeded detail; wants silver, grey, shadow, some green, not blotchy. shaders/painted_crater_wall.gdshader (painted look only; the real wall shader is untouched): beyond about 70-220 m the panorama is read blurred (mip +4.6), turned to silver-grey keeping its light/shadow, with green only where the picture is green; far vein glow reduced to 55%. Close-up wall unchanged.

## 2026-12-24 - Claude: shed floor patch trial (Test World only)
main.gd _shed_floor_patch(): lays a solid floor box (mesh + collision) over the shed interior (4.66 x 5.26 m) at the height of the highest terrain under the footprint (+1 cm), skipped if that would be more than 0.4 m above the old slab top. Prints the raise in the Output panel. Normal game untouched. Also received ChatGPT modular-building theme sheet v2 (reference only; user wants a modern painted look inside and outside; texture request list drafted for ChatGPT).

## 2026-12-24 - Claude: modular building textures v2, first install (shed + Shela's house) - Test World only
Verified Painted_Frontier_Modular_Buildings_v2.zip: all 31 WebP match the handoff SHA-256 and byte sizes (1024x1024 RGB). Approved: theme 5 homes (cream, light aluminium, warm-white interior, sand fabric), theme 2 repair shop (slate), theme 4 shed (rust, sand frames, cracked glass shed only). Installed to assets/textures/test_world/painted_frontier/. painted_look.gd apply_modern(): per-building table (source material name -> v2 picture) applied on top of the painted look; shed, Shela's house and Shela's roof done. Brick base mapped to concrete_precast plinth (map said wall panel; easy to flip). Houses A/B/C, repair shop, Shela's door not yet. L still swaps painted/realistic. Not field tested.

## 2026-12-24 - Claude: modular building textures v3 (shed + Shela's house) - Test World only
Verified Painted_Frontier_Modular_Buildings_v3.zip: 10 WebP match SHA-256 and sizes. Installed next to the v2 files. painted_look.gd: texture names may end in "@v3". Shela's house vinyl_a/vinyl_b -> wall_panel_cream_rot90_v3 (U runs vertical on those faces), wood_gray (boards/shutters) -> shutter_board_rot90_v3. Shed metal_gray/metal_rust -> wall_panel_rust_v3 (standard orientation, majority U horizontal), glass_cracked -> glass_window_cracked_v3. Not yet used: slate/clean glass v3 (houses A-C, shop, not applied yet), standard cream/shutter variants. Shela's house has no glass slot. Shed smear (collapsed UVs) and no door slab unchanged. Not field tested.

## 2026-12-24 - Claude: modular look on houses A, B, C and the repair shop - Test World only
painted_look.gd apply_modern(): houses found by door colour (A green, B blue, C orange) + Bin Wheel; shop found by Car_01. Houses: cream rot90 v3 walls (U is vertical on vinyl, 82-85%), precast concrete base, dark aluminium on metal_gray (this slot is also the roof and fascia, so the roofs go graphite), roof_slab on metal_rust, ceiling_panel on steel_dark, clean glass v3, slate door panel, interior paint/fabric A warm white+sand, B soft sage+sage, C soft blue-grey+slate. Shop: slate panel v3 (standard orientation) on metal_gray/metal_rust, dark aluminium on steel_dark (garage door slats), clean glass v3, blue-grey interior. Not field tested.

## 2026-12-24 - Claude: shadow test key K (Test World only)
Diagnosis (Claude_Shadow_Diagnosis_Test_World.md): game starts on Medium (2048 shadow map, one cascade, 90 m, FSR 0.85, FXAA, default low soft-shadow filter); sun updates every frame (no clock stepping); recording shows ordered-dither dots on shadow edges. main.gd: K cycles 7 run-time shadow settings (0 shipped, 1 filter medium, 2 filter high, 3 +4096, 4 +4 cascades, 5 +full resolution, 6 painted soft fade: blur 2, opacity 85%). Reset on step 0 and in _exit_tree. Nothing saved; normal game unchanged.

## 2026-12-24 - Claude: shadow test steps 7 and 8 (Test World only)
User liked step 6 (painted soft fade) but sees flicker. Frame-difference check of Recording_2026-12-24_233746.mp4 shows the shadow edge itself changing frame to frame. Added K steps 7 (step 6 + sun turns in 0.25 degree steps instead of every frame; _sun_rot gated by _steady_sun, off by default so the normal game is unchanged) and 8 (step 7 + full resolution, no upscaling).

## 2026-12-24 - Claude: window shutters on all buildings, shadow look 6 as Test World default (Test World only)
Cause of the wrong shutters: the models contain no shutters. Shela's house has, per window, two flat horizontal planks (about 4.3 ft x 1.6 ft), one diagonal brace and four nail heads; other buildings have plain cracked glass. Texture rotation could not change that. Mitchell approved a model-level change in the Test World (all buildings, random side / both sides / one open one closed, cracked glass kept).
painted_look.gd: apply_shutters() trims the boards from a COPY of Shela's house meshes (original mesh kept, H swaps back), adds cracked glass panes there, and adds upright shutter leaves (shutter_board_rot90 v3) beside every window on Shela's house, houses A/B/C, shed and shop. Five looks picked from window position: left open, right open, both open, left open + right closed, right open + left closed. Open leaves skipped where they would hit the next window. A/B/C and shop glass now uses glass_window_cracked v3. H = shutters on/off.
main.gd: Test World starts on shadow look 6 (painted soft fade); K still cycles looks 0-8.

## 2026-12-25 - Claude: shutter fixes after field test
Mitchell: shutters look great on houses; none on the shed; none beside Shela's kitchen back door. painted_look.gd: shed skipped; open leaves skipped where they overlap the kitchen back door (north wall) or front door (south wall) of Shela's house.

## 2026-12-25 - Claude: shadow look 6 stripe fix
Mitchell keeps look 6; flicker seen only up close on house walls (stripes) and at the wrecked ship = shadow acne. Look 6 (and 7/8) now also sets shadow bias 0.3 (default 0.1), normal bias 3.5 (default 2.0) and cascade blending on; _shadow_reset restores Godot defaults for looks 0-5. Test World only.

## 2026-12-25 - Claude: wrecked ship rear flicker (Test World only)
Mitchell's recording: white/grey flicker at the rear of the wrecked ship. Cause: shuttle_hull.glb has ship_burnt cap triangles lying exactly on ship_light_old (119) and ship_dark (25) triangles at hull z 5.5-5.8 (z-fighting), found by comparing coplanar triangle pairs. painted_look.gd fix_hull_overlaps(): on mesh copies, drops the light/dark plate triangles under the burnt cap (output line "hull overlap fix: removed N ..."). Other coplanar overlaps in the hull (about 100 tris, trim/steel/glass under plates in the middle) are left alone.

## 2026-12-25 - Claude: wrecked ship engine collision (Test World only)
Mitchell approved (Test World only). Diagnostic: visible rear engine cluster spans hull z 5.52-7.60, x +-3.5, y -1.0..2.65; shuttle_layout HULL boxes stop at z 5.55, so the back ~2 m of each casing had no collision (matches both recordings). main.gd _ship_engine_colliders(): StaticBody3D "EngineCasings" under ShuttleHull with three cylinders along z: centre (0,1.03,6.5) r1.45 len2.0; sides (+-2.25,0.53,6.4) r0.8 len1.8. Small lower thrusters (r about 0.5 at y -0.47) left without collision. Mitchell: likes the Test World; may promote everything to the real game later.

## 2026-12-25 - Claude: engine casing stuck fix
Recording_2026-12-25_004712: player pinned at the starboard casing's rear face (hull-local about x 2.8, z 7.8) in the climbing pose, HUD position unchanged for 27 s, jump animation looping. Cause: casings counted as climbable walls (player.gd _climbable_wall), but a round casing has no flat top for _try_mantle, so the player climbed, lost the wall, fell and re-grabbed. Fix: EngineCasings body joins group "no_climb". Other hull parts unchanged (still climbable).

## 2026-12-25 - Claude: engine casings use convex prisms (second stuck fix)
Mitchell: the same pin/jump loop happened again after the no_climb change, so the climb grab was not the (only) cause. Godot's CylinderShape3D is known to jitter and catch a walking capsule, so the three casings are now 12-sided convex prisms (ConvexPolygonShape3D) with the same centres, radii and lengths. no_climb group kept. Needs a field test; if it still pins, record where (hull-local) and what the player did.

## 2026-12-25 - Claude: engine casings as plain boxes (third try)
Mitchell: the character hops by itself (no jump key) and loops at the starboard casing, also with prisms. The only shapes proven with the walking capsule here are boxes, so the three casings are now BoxShape3D: centre 2.6 x 2.6 x 2.0 at (0,1.03,6.5), sides 1.5 x 1.5 x 1.8 at (+-2.25,0.53,6.4), hull space. no_climb kept. Cause still unproven; if it persists the collision should be taken out and diagnosed in the editor (Debug > Visible Collision Shapes).

## Test World props pass (Dec 25)
- New scripts/tw_props.gd + 22 assets/models/tw_*.glb (built by tools/tw_props). Test World only: stand-in boxes tagged with TwProps.tag are hidden and replaced by medium-detail models; collision kept.
- Also new in Test World: hand pump at the pond shore, repair shop fence yard with old truck, old car and corrugated shed.
- painted_look roles added: soil, straw, toy_red. main.gd also paints free_play and quest2 nodes.

## 2026-12-25 - Claude: Test World fence, goat pen, survivor houses, remaining Act 1 objects (1eb82d8, 51d37f4)
Low door fence (reads as a fence, not a small wall), bigger goat pen, two more survivor houses, and painted-style models for the remaining Act 1 crater objects. Test World only; normal Start Game unchanged.

## 2026-12-25 - Claude: Test World quad (55f81d6 .. 772c996, quad model tw_quad_bike.glb v3)
- Drivable two-rider quad beside the shed (E to board; Space / A to get off). Shela is called when within range, finds a route round obstacles (TwPath A*), sits behind the driver with her hands on the driver's waist; she gets off with the player. Riders use RidePose (SkeletonModifier3D: pelvis on seat, feet on pegs, hands on grips); lean from the pelvis, neck shortened while riding (reset on exit).
- Lights: one headlight (driver aboard and dark only), brake lights, exhaust puffs.
- Physics (Path B, 772c996, damper sign fixed in ba57e78): TwQuad is a RigidBody3D with a custom raycast vehicle (not VehicleBody3D): four independent spring wheels, tyre forces with a friction ellipse, weight transfer, wheel lift, rollover. Mass 300 kg + 70 kg per rider. Speeds: normal 20 mph, full 35 mph (Shift / run, or right trigger on the Xbox pad). Standing start with boost held: rear wheels spin and throw dirt. Checked offline in a standalone simulation only; field feel confirmed by Mitchell ("happy with the quad"). The older kinematic controller is at commit 7e2919c. The quad model stays in the Asset Forge.
- Xbox pad: left stick throttle/brake/steer, A get off, X board, L3 or RT boost, right stick camera.

## 2026-12-25 - Claude: Test World terrain relief (ca5b95d, 45d6381)
tw_relief.gd: banked sunken roads and paths, dirt mounds, ridges, mud hollows, natural paths, applied during terrain build over the whole crater floor; Test World start reloads once so the ground is built with it. Normal game unchanged.

## 2026-12-25 - Claude: crater wall-to-floor blend (91ded32)
Soft transition at the crater wall foot in the painted look (Test World).

## 2026-12-25 - Claude: quad crashes, ejection and get-up (91ded32, c092c29, 446a093, 8385828)
- Impact severity from closing speed into solids (minor 15 percent of full speed, normal 35, severe 75); severe head-on or a rollover (body tipped past about 72 degrees for 0.2 s) throws both riders. No damage, no quest effects. Empty tipped quad: interact recovers it upright.
- People standing in the way are nudged, knocked down or thrown (TwThrown).
- Fixes after field tests: riders are stood upright when they leave the quad (they used to land tilted into the ground); at release they are pushed out to opposite sides with a hop, tumble forward about the hips in the air, and slide clear if they end up inside the quad's footprint (the quad is ignored by their collision so it cannot snag them).
- Get-up (TwThrown, state 3): built from the character's own Defeated, Crouch and Idle clips (no files edited). Hips pitch from 90 degrees to a crouch then upright, legs fold, hands stay planted with two-bone arm IK. Random: straight push up (about 2.4 s) or roll onto a side first (about 3.1 s). Falls back to the old reversed fall if the clips or bones are missing.
- Not built: a true ragdoll (PhysicalBone3D). ChatGPT docs (unified character ragdoll proposal, quad ejection review) are reference only.

## 2026-12-25 Real game updated with the Test World work
- Start Game, Continue and Load now build the same upgraded crater as the Test World: relief ground (hills, banked roads, mud), painted look and painted-style props, quad, wildlife (rabbits, deer, dogs, cats, foxes, wolves), survivor daily routines, soft shadow look 6.
- main.gd: TwRelief.enabled is always true (no reload needed); everything else moved from the Test World start into `_apply_world_upgrades()` (runs once in `_ready`). Test World stays in the menu; T, K and H keys are still Test World only; L swaps painted and realistic for everyone.
- Rollback: branch `before-real-game-upgrade` (the commit just before this change).
- Not done: other craters (ship jump), ragdoll prototype.

## 2026-12-25 Ragdoll, wildlife, survivor routines
Full entry (for ChatGPT) is saved as HANDOFF_entry_2026-12-25_ragdoll-animals-survivors.md. Summary: tw_ragdoll.gd (Main Character, Shela, survivors; G key, severe quad crash, some wolf bites, wolf knock-down of survivors), tw_wildlife.gd (rabbits, deer, dogs, cats, foxes, wolves), tw_npc_life.gd (survivor chores, meeting, home at night, run from wolves). Wolves never go for the player on story ground. Rollback branch before-real-game-upgrade.

## 2026-12-25 Real game: ragdoll added
Ragdoll falls (quad crashes, some wolf bites, survivors and Shela thrown or struck by the quad) now work in the real game too. The G key stays Test World only. Rollback branches: before-ragdoll-real-game (just before this update) and real-game-ragdoll-v1 (this update). Standing rule: anything from ChatGPT goes into the Test World first, and goes to the real game only after Mitchell approves.

## 2026-12-25 ChatGPT design batches 1-6 put into the Test World (not the real game)
1 Ragdoll joints (tw_ragdoll.gd): knees and elbows held to the natural hinge direction by a per-frame angle limit on the physical bones (plus sideways and twist limits), legs and arms 15 percent fuller. 2 Rocks: loose rock at the wall foot is grey mineral stone (rock_mode in painted_crater_wall.gdshader), rock props get a warmer tint. 3 Fox and wolf: tw_animal_coat.gdshader maps the existing vertex-colour markings onto the palette. 4 Chores: two extra chores each (existing places and clips, no props). 5 Sounds: tw_sfx.gd plays CC0 effects from CB-assetslow (assets/audio/sfx): wolf bite and knockdown, fox yelp, body thuds, quad bump, severe impact and roll. 6 Animals: non-lethal hits cause a flinch, stagger or side fall (picture only). All gated by GameState.test_world_active. Rollback: git revert of this commit or branch real-game-ragdoll-v1.

## 2026-12-25: ruined homes in the east (Test World only)
ChatGPT spec: Test_World_Ruined_Homes_Boarded_Fire_Damage_Lot_Design_v1.md. Mitchell's answers: five (5) homes, the three furnished scenes stay as yard displays, one or two homes scorched.
- scripts/tw_ruin_homes.gd (new, no class_name, preloaded by main.gd): build() runs only when GameState.test_world_active. It removes the seven random wall pairs from Crater._build_ruins (queue_free of direct crater children tagged tw_ruin_wall_*), plans five 70 by 68 ft lots inside the flat ruins rectangle (clear of the ruins road, the cache at 562,338, trees read from the crater multimeshes, other lots, and ground that is not level within 1.6 ft), spawns house models A/B/C with their original collision boxes (rotated), builds a fence per lot with a 14 ft gate gap, and adds terrain.clear_rects so no grass grows under the houses and footpaths. dress() (after the painted look) adds clean plank boarding on every door and window, cold soot decals, ash and burnt-earth ground decals, and a worn footpath decal. Homes 2 and 4 are scorched more heavily.
- Landmarks.ruin_picks() is a new static function holding the unchanged scene-position logic; the three furnished scenes (bed, dinner table, kicked door) and their examine texts did not change or move.
- Terrain.clear_rects (new, empty by default) is checked in grass_ok. PaintedLook.apply_ruin_homes() gives the new homes the camp houses' wall, roof and door materials (no shutters).
- The real game is unchanged (build only runs in the Test World). Not run in Godot.
Update, same day: the ruined homes now have gravel lanes like the survivors' houses. scripts/tw_ruin_plan.gd (new, no dependencies, preloaded by WorldData, Crater and Landmarks) holds the layout as pure maths: five lots, each with a lane (door, yard gate, 12 ft out, nearest point of the ruins road). WorldData.gravel_lines() adds those lanes only when GameState.test_world_active, so the ground paints them as gravel (and TwRelief leaves the flat ruins area unbanked, as in the camp). Crater._build_trees keeps trees 52 ft clear of each lot in the Test World. The worn footpath decals were dropped. Landmarks.ruin_picks() now delegates to the plan script (same logic).
Bug fixed in the same commit: since the real game started building the same world as the Test World, GameState.test_world_active was still false while the world was built (it was set afterwards), so every build-time Test World addition was silently skipped (ruin homes, painted rock tint, fox and wolf coats, extra chores). Main._ready now sets the flag from GameState.pending_test before the crater is built, and a Test World start reloads the scene once with the flag on (as the relief world used to).

## 2026-12-25: community cemetery (Test World only)
Built from ChatGPT's Graveyard Layout and Design v1 and Asset Request v1. The site moved 25 ft east of ChatGPT's candidate (centre -285,-250 ft; fence X -375..-195, Z -360..-140) because the ridge ending near (-406,-156) touched the west fence. Pond (220+ ft), repair shop, mound, cache and north fence are clear.
- tw_cemetery_plan.gd: layout numbers (40 graves in 5 rows with grouped couples and families, path, gate, mausoleum, benches). Read by WorldData (gravel path inside, worn dirt spur from the gate to the worn path near (-283,-95)), TwRelief (flat pad), Crater (no trees within 160 ft of the centre) and TwWildlife (wolves do not go for the player inside or within 25 ft of the fence).
- tw_cemetery.gd: builds it after the painted look (Test World only): fence panels (20 ft), stone pillars (corners, gate posts, every second joint), two gate leaves swung open, 32 older and 8 fresh headstones (fixed layout, seeded shape assignment: 8 slab, 8 arch, 4 cross, 5 low, 4 cracked, 3 fallen; fresh 5 arch, 3 slab), grave mounds (3 variants) on the fresh graves, tributes on some (flowers, pot, unlit lantern), enterable mausoleum (door 3.5 x 7 ft, collision on walls and roof only), two benches, nameless inscriptions as Label3D on each stone's inscription_anchor (older ones faint). Grass is kept off mounds, mausoleum and benches.
- Models: assets/models/tw_grave_*.glb (not in git, like all models). Made in the Tactical Asset Forge (CB-assetslow: "Cemetery pieces" in the asset list; exported files in library/cemetery/). Flat painted colours; the game puts the painted foundation and concrete textures on them (triplanar) and vertex colours on the mounds.
- Not done: the hidden collectible. The mausoleum model has a collectible_anchor marker on the rear shelf; nothing is placed there until the egg cards exist in the game.
- Not engine-tested. Look for: fence on level ground, gravel path width (about 12 ft, wider than the design's 6 ft because it uses the shared gravel width), headstone text readable close up, door clearance for the player and camera.

## 2026-12-25 cemetery painted textures (Test World only)
ChatGPT's Painted_Frontier_Cemetery_Textures_v1 (10 WebP, SHA-256 verified against its handoff) installed in assets/textures/test_world/cemetery/. tw_cemetery.gd binds them per GLB material name (MAT_TEX table: file and tiles per metre), triplanar, no flat tint on top, no vertex colour on the earth. A missing file falls back to the earlier foundation/concrete look. Geometry, collision and inscriptions unchanged. Not verified in engine.

## 2026-12-25 Test World additions merged into the real game
Rollback point: branch before-test-world-merge (commit e2f0bb4, pushed). GameState.test_world_active is now true everywhere (ruined homes with lanes, cemetery with painted textures and levelled ground, painted rocks, fox/wolf coats, survivor chores, extra sounds, fuller ragdoll, crater wall transition, relief). New GameState.test_play is true only for the Test World start (debug keys T/G/K/H, Restart returns to title). The reload-once step for the Test World start is gone because the flag is on before the crater is built. To undo: git checkout before-test-world-merge -- scripts/ and redeploy.

## 2026-12-26 Act 1: goat herd and tilled field (real game)
Rollback point: branch before-act1-goats-field. Goats: the single always-visible idle goat is gone. Quest 2 builds three goats hidden at world build and shows them only when Shela gives the seeds and feed (the gather task); they graze and wander until then-after, shy away from the player, and follow the feed to the pen gate one by one (objective "Get the goats into the pen (n of 3)"); no goat exists to interact with before that. GOAT_COUNT, GOAT_SPOTS and PEN_SPOTS in quest2.gd. Saves keep goats_in. Field: the six plot squares and the 560 dead-crop stalks are gone; the six planting spots are invisible interaction points on row crests; Crater._build_tilled_field lays a fine mesh (4 ft rows, 5 inch ridges, darker furrows) over the field using the ground material, so the painted soil covers it. Rows are visual only (ground collision stays flat). Not verified in engine.

## 2026-12-26 (Claude): painted footwear style test
Added two test items to Test Inventory only, next to the originals: worn_canvas_sneakers_painted and chunky_platform_combat_boots_painted (Equipment Studio js/painted.js). PC install: assets/equipment_pack_6.zip. Awaiting Mitchell's approval of the style before any further items. Not checked: walking and animation fit, frame rate, night lighting.

## 2026-12-26 (Claude): approved painted footwear, male hats, no rarity
Mitchell approved the painted style. All 21 footwear items rebuilt with it (chukka, titanium assault and crampon boots are new). Male hats now carry fitted hair and the base hair hides under them. Rarity and stats removed from game data and the inventory list (do not set them yet). PC install: assets/equipment_pack_7+.zip and test_inventory.gd. Not checked: walking and animation fit, night lighting, frame rate.

## 2026-12-26 (Claude) - Character inventory screen and painted hats
- Test Inventory now opens Mitchell's character inventory layout (scripts/test_inventory.gd): top tabs (only Character built), Explorer 01/02 switch (Q/E), slot tiles with leader lines, glowing platform, item grid with filters, hover details, sort (F).
- Item pictures: assets/equipment/icons, made by tools/render_icons.gd (skips existing pictures; pass -- all to redo).
- Rings, necklaces and watches equip and add weight but are NOT drawn on the character (Mitchell's choice). Two ring slots.
- No stats or rarity yet: credits, core energy and armor values show a dash.
- Hats and helmets use the approved painted style; boonie reshaped; fitted hair now ships with headgear for both bodies.
- Not checked: controller, walking fit, night lighting, frame rate, Mitchell's PC.

- Bra is hidden under shirts, full outfits and jackets/vests with a built-in undershirt (plate carriers alone keep it). The starting body's chest print is always hidden.
- Briefs are hidden under pants, coveralls and full outfits; skirts keep them.

- 2026-12-26: Equipment Visual Construction Library group 1 (head and face) added to Test Inventory only: Colony Survey Monocle, Echo-Survey Visor, Atmosphere Filter Mask, Pathfinder Target Helm. Weights are estimates. New Face Mask slot tile. Helm hides hair and cannot be worn with a mask or eyewear. Awaiting Mitchell review before group 2. Shoulder slot not implemented (needs his approval).

- 2026-12-26: Mitchell change: Underwear tile and chest removed, Neckwear tile in its place; starting bra and briefs are automatic. Swim trunks, long johns and bikini bottom are Lower Body; bikini top is Chest / Shirt. Bandana and neck gaiter removed. Added Thick Steel Curb Chain (male) and Thin Silver Chain with Bead (female), equip only, not drawn.

- 2026-12-26: Library group 2 added to Test Inventory: Rangefinder Optics, Comms-Filter Collar, Colony Field Terminal (drawn), Trailfinder Wristband (equips, not drawn), Weather Mantle (Jacket slot). Weights are estimates.
- 2026-12-26: Mitchell rule: slim or form-fitting long pants tuck into footwear taller than the ankle; all other long pants cover the tall part. Flags in items.json: footwear "top", pants "long" and "slim" (leggings, long johns, two slim-fit pants). Footwear top over 0.2 m counts as tall.
- 2026-12-26: Outer layers (overalls, vests, jackets, mantle, packs) are lifted at run time by the thickness of what is worn under them (test_inventory.gd _layer). Models are still built on the bare body.
- 2026-12-26: Library group 3 added (forearm bracers and field-shield bracer in Arms; impact gloves and combat wraps in Gloves). With Arms armor worn, the wrap sleeves, impact cuffs and field terminal are put away. Weights are estimates.

- 2026-12-26: Backpacks set inventory slots (Mitchell): no backpack 3, canvas school 6, 40L hiking 9, MOLLE assault 18. Worn items take no slot. Shela: small backpack only (NPC_BAGS in test_inventory.gd; she has no equip screen yet). Test Inventory shows empty slot boxes; storing items in them is not built. PC install: assets/equipment_pack_16.zip.

- 2026-12-26: A backpack with anything stored in it cannot be taken off or swapped (Mitchell). Test Inventory can now store items: Shift+click (controller X) stores, click a filled slot takes out. Stored weight counts. PC install: scripts/test_inventory.gd only.

## 2026-12-26 — Equipment library group 4 (EVCL 13-16), Test Inventory only
- Added: Dockworker Servo Bracer (Arms), Repair Technician Gauntlet (Gloves, right hand only), Modular Tool Belt (Belt), Surveyor Shoulder Lamp (new Lamp slot). Weights are estimates. Belt pouches give no storage; the lamp gives no light.
- Pack 17. Belts now layer over clothing. Arm armor hides the gauntlet's forearm fixture (single-glove fix in _arms).
- Checked in the cloud only: renders on both bodies, inventory screen, backpack test (12 checks). Not run on the PC; walking/animation not checked.

## 2026-12-26 — Equipment library group 5 (EVCL 17-20), Test Inventory only
- Added: Bastion Composite Chestplate, Colony Weighted Training Vest, Flex-Web Support Harness (Chest Armor); Salvage Shoulder Guard Set (Arms slot, items.json "shoulders_only" so it leaves gloves and terminal alone). Mitchell chose the slots. Weights are estimates.
- Pack 18. Chest rigs and guards use the averaged lift in _lift. Jackets still go over chest armor.
- Checked in the cloud only: renders on both bodies, outfits with jacket, backpack and gauntlet, backpack test (12 checks). Not run on the PC; walking/animation not checked.
- Next pack is 19, the last number _unpack reads; raise that limit before pack 20.

## 2026-12-26 — Equipment library group 6 (EVCL 21-24, plus boot 40), Test Inventory only
- Added eight items: Quick-Access Utility Vest, Ridgeguard Chest Plate, Wayfarer Lamellar Vest, Field Investigator Harness (Chest Armor); Ridgeguard Mantle, Wayfarer Glider Mantle (Jacket slot); Ridgeguard Wrist Guards (Watch slot, drawn); Quiet-Step Boots (Footwear). Mitchell chose the mantle and wrist guard slots. Weights are estimates. Boot 40 is done; skip it in group 10.
- Pack 19. _unpack now reads pack numbers up to 99. Mantles and wrist guards use the averaged lift in _lift.
- Checked in the cloud only: renders on both bodies, layered outfits, icons, backpack test (12 checks). Not run on the PC; walking/animation not checked.
- Open: chest rigs poke through jackets worn over them.

## 2026-12-26 — Equipment library group 7 (EVCL 25-28), Test Inventory only
- Added: Mineral-Field Stabilizer Harness, Medical Rescue Harness (Chest Armor; pouches give no storage); Core-Cell Field Power Pack (Back, 3 inventory slots), Mineral Sampling Backpack (Back, 9 inventory slots). Mitchell chose the slot counts. Weights are estimates.
- Pack 20. New pack straps (PackHarnessEvcl*) use the averaged lift. items.json "rear_icon" draws a back item's icon from behind.
- Checked in the cloud only: renders on both bodies, layered outfits, icons, slot counts, backpack test (12 checks). Not run on the PC; walking/animation not checked.

## 2026-12-27 — Equipment library group 8 (EVCL 29-32), Test Inventory only
- Added: Twin-Line Survey Rig, Folding Ridge Glider, Utility Manipulators, Mini Hydration Pack (Back, 6 inventory slots each, Mitchell's choice); Cooling Neck Wrap (Neck, items.json "collar" so closed helmets hide it). All static, no new function. Weights are estimates.
- Pack 21. No script change.
- Checked in the cloud only: renders on both bodies, layered outfits, icons, slot counts, backpack test (12 checks). Not run on the PC; walking/animation not checked.

## 2026-12-27 (Claude) - Equipment library groups 9 and 10 (EVCL 33-39), Test Inventory only
- Added 13 items from the last 7 entries: Kinetic-Weave Longcoat (Jacket); Impact-Cell Reactive Suit, Sealed Atmosphere Liner, Fold-Cell Expedition Suit, Orbital Service Coverall (Full Body); Fold-Cell Expedition Shells (Chest Armor); Orbital Service Boots, Vector-Assist Boots (Footwear); Civic Formal Shirt, Jacket, Trousers; Civic Signal Cuff (Watch slot, drawn); Vector-Assist Greaves (Leg Armor). Looks only. Weights are estimates.
- Script change: test_inventory.gd lifts the new coat and jacket lapels and pocket flaps evenly (EvclCoat, EvclSuit* names) so the garment does not poke through them.
- Pack 22.
- Checked in the cloud only: renders on both bodies, icons, backpack test (12 checks). Not run on the PC; walking/animation not checked (longcoat tails over pants may clip in motion).
- All 40 EVCL entries are now built.

## 2026-12-27 (Claude) - Painted clothing test set (PF-GS 01/14/16/24, PF-FL 01/03/10/20), Test Inventory only
- Waiting on Mitchell's approval of the look before the other 40.
- Unisex: both bodies. Shirt slot and pants slot. No rarity or stats. Weights are estimates.
- Made in CB-equipment js/prints.js (print and fabric mapping). Art in CB-equipment assets/prints/.
- PARTIAL: PF-GS-14 is a fitted tee with elbow sleeves, not the roomy drop-shoulder cut. PF-FL-10 buckle straps are flat painted bands. PF-GS-24 has no true high stand collar.
- Checked in the cloud only (renders on both bodies, icons, backpack test). Not run on the PC; walking, sitting and ragdoll not checked. Shela fit not checked.
- Pack 23. No script change.

## 2026-12-27 (Claude) - Painted clothing: other 40 items (PF-GS and PF-FL), Test Inventory only
- Mitchell approved the eight-item test look. All 48 painted items are now built. Unisex, shirt and pants slots, no rarity or stats, weights are estimates.
- Made in CB-equipment js/prints.js. New: loose drop-shoulder cut (PF-GS-08, 14), tall stand collar (PF-GS-20, 24), gathered paperbag waist (PF-FL-07). PF-GS-14 and 24 no longer partial.
- PARTIAL: GS-06 no dark cuff wear; GS-07 binding not distressed; GS-10 no side vents; GS-15 no raglan seams; GS-21 cut as a tee, not a high-hip bodysuit top; FL-02 no plain dark ankle band, pattern twists at seat; FL-07 legs straight, not A-line; FL-09 no mineral pockets; FL-10 flat straps; FL-13 holster loop painted flat; FL-14 no side pockets; FL-19 no shin panels; FL-20 short, not tiny; FL-22 no flat-lock seams or seat patch.
- Seen, not new: some pant belt loops and waistbands show over an untucked shirt.
- Checked in the cloud only: renders on both bodies, icons, backpack test (12 checks). Not run on the PC; walking, sitting, ragdoll and Shela fit not checked.
- Pack 24. No script change.

## 2026-12-27 (Claude) - Unisex designer denim PF-DN-01..18, Test Inventory only
- All 18 jeans built from Mitchell's denim construction library. Pants slot, both bodies, no rarity or stats. Weight 1.5 lb each is a placeholder that needs Mitchell's approval.
- CHAOS wordmark on the wearer's right rear pocket (DN-05 small, DN-07 large with moon patch on the other pocket, DN-15 large with lime vein). Not mirrored. No other logos.
- Made in CB-equipment js/denim.js (leg cuts, pockets, details). Art in CB-equipment assets/prints/. DN-10 is flagged slim (tucks into tall boots), the rest cover tall boots.
- Waistbands sit just outside the hem of the default tank tops, using radii measured from those two models.
- PASS (cloud renders): DN-02, 03, 05, 06, 07, 08, 12, 14, 17, 18.
- PARTIAL: DN-01 small pockets, hammer loop stands out from the leg; DN-04 rips are flat painted patches; DN-09 straps hard to see; DN-10 and 16 knee ribs are flat bands; DN-11 patches are plain stitched rectangles; DN-13 knee reinforcement is a flat band; DN-15 vein reads as thin lines, not embroidery.
- Not done: motion (walk, run, crouch, jump, quad, ragdoll), belt/holster layering, FPS comparison, separate Shela fit. Not run on the PC.
- Pack 29+. No script change.

## 2026-12-27 (Claude) - Waist fit, gradual taper and floor-length wide jeans
- Waists: new tools/snug_waist.py pulls every pants-slot waistband to about 7.5 mm off the skin on both bodies (median 10 mm or less after). MUST be re-run after any pants re-export. Equipment Studio preview does not include this step.
- Taper: 17 designer jeans (all but the parachute cargo, which keeps its balloon shape), the pleated skirt and the mini skirt now run in straight, gradual lines from hip to hem.
- Floor length: the wide jeans reach the floor. A bit of boot toe shows in front; Mitchell said that looks fine.
- Note: an untucked tank top now covers the top of the waistband.
- Icons re-rendered. Cloud renders only, not run on the PC; motion not checked.

## 2026-12-27 - Painted unisex headwear PF-HW-01..27 (Test Inventory only)
- Mitchell approved 1.5 lb each for the 18 jeans (replaces the placeholder note above).
- Built all 27 hats from the headwear construction library v2 (js/headwear.js in CB-equipment). Head slot, male and female fits, hair pressed under the hat (circlet keeps normal hair height). No rarity, stats or motion.
- Weight 2 lb each is a placeholder that needs Mitchell's approval (same as the earlier hats).
- Checked with offline renders of both bodies and icons. Not yet run or walked on the PC.

## 2026-12-27 - Staged run, group 1: unisex face masks PF-FM-01..18
- Added 18 face items (slot face, rarity blank, both bodies). Builder: CB-equipment js/facemasks.js; tiles assets/prints/fmt_*.png.
- Test Inventory only. Visual only: no filtration, protection, glow, HUD or flip action. atmosphere_filter_mask kept as a separate item.
- scripts/test_inventory.gd: transparent materials no longer cast shadows (clear visor was greying the face; also applies to existing lenses).
- Weights are placeholders pending Mitchell's approval (0.1 to 2.2 lb).
- Rendered on both bodies in Godot 4.7 on Claude's copy. Not run or walked on the PC.
- Remaining groups and held questions: see the staged run (rings, necklaces, missed catalog items, then the Test World item workbook).

## 2026-12-27 - Staged run, group 2: unisex rings PF-RG-01..27 (17 retired)
- Added 26 ring items (slot ring, rarity blank, both bodies, 0.05 lb placeholder). PF-RG-17 not built. Builder: CB-equipment js/rings.js; tiles assets/prints/rgt_*.png.
- Rings are modelled on the left ring finger but, per the standing rule, not drawn on the character. tools/render_icons.gd now pictures items flagged "icon_model" from their own model; the 5 older rings keep the plain band picture.
- Test Inventory only. Visual only; no functions, emission or motion. Not run or walked on the PC.

## Staged run, group 3: unisex necklaces (2026-12-27)
- PF-NK-01..28 added to the Test Inventory neck slot (CB-equipment js/necklaces.js, tiles assets/prints/nkt_*.png). No stats or rarity; placeholder weight 0.2 lb.
- Not drawn on the character, including the chokers and collars: items.json "no_show": true (honored by _shows in scripts/test_inventory.gd). Removing the flag draws a piece; fit on the body has not been checked in renders.
- Inventory pictures are rendered from the models face on ("icon_front": true, tools/render_icons.gd).

## Staged run, group 4: missed catalog rings and necklaces (2026-12-27)
- 13 rings and 13 necklaces from the original catalog added to the Test Inventory (CB-equipment rings.js / necklaces.js, ids mx01..mx13). Gender compatibility follows the catalog. No stats or rarity; catalog placeholder weights.
- Necklaces and chokers are not drawn on the character ("no_show").

## Staged run, group 5: missed eyewear, belts and wrist items (2026-12-27)
- 8 eyewear, 5 belts and 2 wrist items added (CB-equipment js/accessories.js; wrist pieces in js/evcl.js as gpspad / kcuff). Rendered on the matching bodies; belts over jeans.
- The GPS scanner pad is drawn ("show": true); the charger cuff is not (small wristband rule).
- Crossbody Courier Sling Bag skipped: its inventory slot count is an open question.
- No stats or rarity; catalog placeholder weights.

## Staged run, group 6: missed shirts and gloves (2026-12-27)
- 11 shirts (CB-equipment js/shirts2.js, ids gx01..gx11) and 9 gloves (js/gloves.js) added to the Test Inventory. Mesh, fishnet, halter and open fronts use real cut-outs; female see-through tops keep an opaque band under the mesh.
- Rendered on the matching bodies. Bare fingers on both equipment base bodies look very thin (existing base model, visible with fingerless gloves); not changed, to be raised with Mitchell.
- No stats or rarity; catalog weights.

## Staged run, group 7: missed arm armor (2026-12-27)
- 16 arm armor pieces added to the Test Inventory (CB-equipment js/armarmor.js, hooked from js/evcl.js as aa_*). Drawn on the body and rendered on the matching bodies.
- Archer's armguard and mercenary pauldron are left arm only; the rest are pairs.
- No stats or rarity; catalog weights.

## Staged run, group 8: missed leg armor (2026-12-27)
- 16 leg armor pieces added to the Test Inventory (CB-equipment js/legarmor.js, hooked from js/evcl.js as lg_*).
- Pieces worn over trousers are sized to clear the faded jeans, so they stand off a bare leg. Thigh garters and thigh socks fit the bare leg and are meant for skirts or shorts (hidden under jeans).
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.

## Staged run, group 9: missed chest armor and harnesses (2026-12-27)
- 13 chest armor pieces added to the Test Inventory (CB-equipment js/chestarmor.js, hooked from js/evcl.js as ca_*).
- Part names start with EvclVest / EvclGuardCap (spread evenly over the shirt), EvclGuardRigid (moves as one solid piece) or EvclApron. Parts that share a paint are joined on export, so a rigid part needs its own paint shade.
- Rendered on the matching bodies over a tank top and jeans; not run in the game. No stats or rarity; catalog weights.
- Mitchell removed the schedule on 2026-12-27: later groups run when he asks.

## Staged run, group 10: missed lower body, head items and one harness (2026-12-27)
- 16 items added to the Test Inventory: 6 lower body (CB-equipment js/lowerwear.js, plus lx05/lx06 in js/denim.js), 9 head items (js/headwear2.js) and the Tactical Dual-Strap Utility Harness (js/chestarmor.js), which was missed in group 9.
- Dirtbike, full-face, recon cowl and hazmat helmets are closed (no eyewear or face mask with them) and hide the hair. The scooter helmet hides the hair but leaves the face open.
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.
- Packs must be named equipment_pack_<number>.zip. Pack 47 was first sent with the wrong name and re-sent with pack 48.

## Group 11: short jackets and cloaks; long coats removed (2026-12-27)
- Mitchell: "jackets that would be considered long coats do not look right. skip long style coats. and remove existing long style coats."
- Removed the Kinetic-Weave Longcoat from the Test Inventory, this repo and the CB-equipment catalog (still in git history). It was the only coat below the hip.
- Skipped, not built: Cyberpunk LED-Trimmed Trench Coat, Arctic-Spec Heavy Fur-Collared Trench Coat. In group 12 also skip the Budget Retro Detective Trench Coat & Fedora and the Ornate Dark Fantasy Vampire Lord Tailcoat & Cape.
- Added 5 items (CB-equipment js/jackets.js, jk_*): filament parka, recon jacket, ghillie poncho, chameleon cloak, plague doctor mask and short cloak. All end at the waist or hip.
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.

## Group 12: costume sets (2026-12-27)
- Mitchell: "proceed in groups but do not wait to proceed on each group when finished with a group". Groups 12 to 14 run back to back.
- 29 costume sets added to the Test Inventory (CB-equipment js/costumes.js, costumes1.js to costumes3.js, cs_*). Full sets use the full-body slot; armor-only sets use the chest armor slot.
- Skipped with the long coats: Budget Retro Detective Trench Coat & Fedora, Ornate Dark Fantasy Vampire Lord Tailcoat & Cape.
- scripts/test_inventory.gd: a full-body set can hide the hair (hides_hair). Its own head, face, foot and hand pieces hide when a separate item is worn in that slot.
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.

## Group 13: nightlife and beach (2026-12-27)
- 18 items added to the Test Inventory (CB-equipment js/costumes4.js, cs_*): 15 full sets and 3 chest pieces (tailored vest, velvet rig, underwater scooter harness).
- Tops worn over a swimsuit are eased out (clearBase in js/costumes.js) so the swimsuit does not poke through.
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.

## Group 14: winter outfits and heavy suits (2026-12-27)
- 11 items added to the Test Inventory (CB-equipment js/costumes5.js, cs_*; the plaid trapper hat is hw27p in js/headwear.js).
- All staged groups (1 to 14) are done. Skipped at Mitchell's request: long coats.
- Rendered on the matching bodies; not run in the game. No stats or rarity; catalog weights.

## Dromak and Vaelith in the Test World (2026-12-27)
- Mitchell approved the look of both creatures. scripts/tw_natives.gd places one of each near the start of New Game > Test World only. They wander, turn and play through all of their motions with expressions on top. No attacks, damage, stats, drops or saves; behaviour is still his decision.
- Models: assets/models/dromak.glb and vaelith.glb (PC only, from CB-monster creatures/Dromak_v1.glb and Vaelith_v1.glb). Colours are lifted in the script because the crater light is more contrasty than Creature Studio.
- Run and photographed in the Test World in the cloud (OpenGL): no script errors.
- Heights set by Mitchell: Youngling Alegsa 5 ft, Adult 7 ft, Alpha 9 ft (replaces the 9 ft Adult in the ChatGPT handoff). Mature Minsect stays 3 ft.
- Faction answers: player and Shela may wear faction uniforms (changes how factions treat them; small warning when faction gear is equipped). Hollow Choir emblem B. Free Horizon satchel and Crossbody Courier Sling Bag: 3 slots each.

## Redline Cartel uniforms (2026-12-27)
- First of the ten factions, awaiting Mitchell's approval before the others. 19 separate items (CB-equipment js/redline.js, cs_rl_*): Enforcer, Raider and Taskmaster. Unisex, both bodies. No lettering. Two red bands on every striped plate, front and back.
- items.json: "faction" marks faction gear; "over_jacket" lets the chest plates go on top of a jacket, as in the approved art. Other armor still goes under jackets.
- scripts/test_inventory.gd: a small notice shows when faction gear is equipped. Parts named EvclSolid<letter> move as one stiff piece over the clothes below.
- Rendered as full outfits on both bodies in the Test Inventory. No stats or rarity; catalog weights. Not connected to how factions treat the player yet.

## Workbook comments, full-size fingers and the courier sling bag (2026-12-27)
- Mitchell approved the Redline Cartel look: "1. yes". The other nine factions can be built.
- Fingers: scripts/model_util.gd pulled all skin in 6 mm so it sits under clothes, which left fingers like sticks. Hand and finger points are now marked (UV2.x) and pulled in very little. Applies to the player, Shela, other characters and the Test Inventory. Body models are unchanged.
- From his returned workbook: removed from the item list Open-Face Scooter Helmet, Waterproof Snow Bib Overalls and Surveyor Shoulder Lamp (model files kept). The Lamp slot stays, empty for now.
- Bag slots he set: 40L frame 6, school 9, power pack 9, glider 6, sampling 6, hydration 9, assault pack 18, survey rig 9, manipulators 9. Shela stays capped at 6 (NPC_MAX_SLOTS).
- Built the Crossbody Courier Sling Bag (CB-equipment js/slingbag.js), female, 3 slots.
- His rarity picks are in the workbook only, not in the game.

## Aurelian Commonwealth and Aegis Mandate uniforms; workbook 2 notes (2026-12-27)
- 23 items (CB-equipment js/factions.js holds the shared faction parts): 8 Commonwealth, 8 Aegis and 7 plain duty items with no faction flag (belts, knee pads, gloves, boots, shoes) that several factions share. The Official also uses the existing Civic Formal Shirt and Pleated Charcoal Dress Slacks.
- Name plates carry engraved lines instead of a serial number.
- Mitchell's notes from workbook 2: everything in the Neckwear slot and all rings are hidden on the character (stats and weight still count). items.json "designer" marks the 17 designer jeans; leg armor is hidden while they are worn, and still counts.
- Test Inventory: EvclSolidP0 to P9 are small stiff pieces (badges, pockets) that follow the cloth where they sit.
- Shela stays capped at 6 slots. Civic Formal Jacket and Faded Olive Drab Field Jacket stay. Trailfinder Wristband and Combat Wraps unchanged.
- Rendered as full outfits on both bodies. No stats or rarity in the game.

- Mitchell: "automatically set all faction items as uncommon." Applies to every faction, including the plain gear made for the uniforms. Set in the workbook and the CB-equipment catalog; the game still has no rarity.
- Mitchell: plain gear, or faction gear nobody could identify, does not affect how other factions treat the wearer. items.json "unmarked" marks 17 faction pieces with no emblem, stripes or rank marks; marks_you() in scripts/test_inventory.gd is the one check to use for the warning and, later, for faction reactions.

## Field test chests in the Test World (2026-12-27)
- Mitchell: chests near Shela's house with a few wearable items from uncommon to legendary, the new creatures (non attacking), and a six-slot backpack for the main character in the shed.
- scripts/tw_gear.gd (New Game > Test World only): five chests, the 40L Frame Hiking Backpack on a crate in Hurley's shed, and dress(), which copies the dressed body onto the player's own skeleton (same bones and bind pose), so gear follows every animation, the ragdoll and the quad.
- scripts/tw_field_inventory.gd: the Test Inventory screen with real items. Each is in a chest, worn, or in a slot. I opens it anywhere (keyboard only). The rarity strip on chest items uses Mitchell's workbook picks and is for this test only.
- Dromak and Vaelith now wander between the house and the shed. Still no attacks.
- Played in the cloud as both characters: no script errors, 38 items accounted for after every swap. Nothing is saved.
- Fix: main.gd failed to load on Mitchell's PC ("TwNatives / TwGear not declared") because Godot had not scanned the new class names. Rule for new scripts: load them with preload("res://scripts/x.gd"), and do not use a new script's own class_name inside it. Test new scripts with their entries removed from .godot/global_script_class_cache.cfg.
- Freeze on Mitchell's PC while driving in gear (21:24): his log ends with "Couldn't submit to Vulkan queue (VkResult error -3)" on a Qualcomm Adreno X1-45 at about 15 fps. A graphics failure, not a script error; not reproduced in the cloud (OpenGL). Reduced the load: worn gear now has levels of detail (about 40% fewer triangles for the player), small quad and gear parts cast no shadow, unworn gear is freed. tw_gear.gd logs a "load:" line every 5 seconds.
- Open: the crater itself uses about 1.7 GB of graphics memory, already at the title screen (textures are uncompressed). Next step if it freezes again.
- Pack 68: 12 equipment textures earlier packs left out or had old. The install packs must be checked against git ls-files, not only the last diff.
- Correction: the "1.7 GB crater" figure came from the cloud copy, whose model pictures import uncompressed. On Mitchell's PC they are already compressed. The real gap was pictures built or repainted while loading (ground, crater wall, painted look): scripts/texture_pack.gd now compresses the colour ones, about 240 MB less with his settings. Gear pictures are compressed as they load. Looks compared side by side: no visible change.

## 2026-12-27 (night) Claude: the last seven factions
- 57 new items: Dustborn Collective, Verdant Compact, Free Horizon Guild, Obsidian Directorate, Cinder Order, Hollow Choir and Zenith Syndicate, three (3) roles each, both bodies, plus four (4) plain shared pieces. All ten factions with uniforms are now built. 627 items in the game. All of them are Uncommon in the item workbook; the game itself still has no rarity or stats.
- `faction` and `unmarked` are set in items.json as before. Horizon Courier Satchel: bag_slots 3.
- scripts/test_inventory.gd: jackets now measure the clothes under them (`_clear_field`, `_clear_move`) and move out evenly. This closed a crease and a gap down the front of every jacket on the female body, a ragged back hem on both, and clothes showing through a jacket. It covers slot outer_torso only.
- Equipment Studio source: js/factions2.js (uniforms), js/factions.js (shared parts, `zip`, `armhole`, `hemBody` in js/prints.js). factions.js and factions2.js must load after denim.js.
- Still small: a thick hoodie under a jacket shows a sliver at the waist sides on the female body.

## 2026-12-27 (late night) Claude: Alegsa and Minsect in the Test World
- Rebuilt from Mitchell's own source models in Creature Studio at his heights, measured to the top of the head without horns: Youngling Alegsa 5 ft, Adult 7 ft, Alpha 9 ft, winged Minsect 3 ft. Presets and GLBs: CB-monster creatures/*_v1. New Creature Studio options: Alegsa hide and Chitin skins, war paint, woven wrap, insect shell plates, insect face (js/tribal.js). The other 30 presets build exactly as before.
- His Alegsa source models have a tapering, handless upper arm pair; the approved concept shows four hands, so all four arms have hands.
- scripts/tw_natives.gd places all six natives near Shela's house, New Game > Test World only. They wander and show motions. No attacks, damage, stats, drops or saves.
- Godot turns a comma in a clip name into "_" ("Hit_ chest"). Their fur casts no shadow, and they are drawn only within 60 to 75 m, to spare Mitchell's graphics chip.
- Models are PC only: assets/models/youngling_alegsa.glb, adult_alegsa.glb, alpha_alegsa.glb, minsect.glb.
- Weapon review list sent to Mitchell: Outer_Corefall_Weapon_List_v1.xlsx (builder /home/claude/plan/workbook/build_weapons.py). Nothing changes until he returns it.

## 2026-12-28 Claude: jackets hide the shirt
- Mitchell: when a jacket is equipped, the shirt under it is not visible. It stays equipped and still counts. scripts/test_inventory.gd `_jacket_on`: applies to outer_torso items that have a body ("Top" parts), all of which bring their own undershirt. Cloaks, mantles and ponchos still show the shirt. This also removes the hoodie sliver noted above.
- Hold: he asked for nothing else until he has field tested and returned the weapon list.

## 2026-12-28 Claude: Youngling head, weapon rules
- Mitchell: the Youngling Alegsa's head was too large for its body. Head size 1.2 to 0.88 (Creature Studio), still 5 ft tall. CB-monster creatures/Youngling_Alegsa_v1, assets/models/youngling_alegsa.glb.
- Mitchell: no weapons use E2-Bio-1203. Sci-fi and energy guns appear after Act 1. Weapon list is at v2, waiting for his picks; then one ChatGPT styling handoff.

## 2026-12-28 Claude: rollback point field-test-23
- Branch field-test-23, made at Mitchell's request. Holds everything up to the smaller Youngling head. The one before it is field-test-22-before-natives.
- Not yet field tested on his PC: the texture compression and the hand fix, which the real game also uses.
- Player, people and animal models are not in GitHub, so the branch does not hold them. The creature models are in CB-monster.

## 2026-12-28 - Claude: aiming, firing, ammunition and reloading (Test World only)
- Mitchell: "start building aiming, firing, ammo and reloading".
- scripts/tw_guns.gd (carrying, aiming, shots, ammunition, reloading, effects, bench and range), tw_gun_pose.gd (both hands on the gun over any clip, SkeletonModifier3D), tw_gun_hud.gd (aiming mark, scope, count). Started from main.gd for a full Test World start only. player.gd, main.gd and hud help have small hooks that are skipped when player.gun is null, so the real game plays as before.
- Four guns on a bench beside Shela's house with an ammunition box and three swinging steel targets: Handgun, Carbine Rifle, Pump Shotgun, Scoped Rifle. Carry one handgun and one long gun. Keys: right click aim, left click fire, R (controller Y) reload, 7 and 8 or the mouse wheel to change.
- Peaceful people cannot be shot. Animals can be hit, and gunfire scares those that do not fight. Dromak, Vaelith, Alegsa and Minsect only flinch.
- DAMAGE, MAGAZINE SIZES, RANGE AND CARRY LIMITS ARE TEST NUMBERS, all in GUNS and AMMO at the top of tw_guns.gd. Mitchell has not decided any of them.
- Models: assets/models/tw_gun_*.glb from CB-equipment js/firearms.js with moving parts (tools/export_guns.js). The Handgun uses the old wearable pistol model as a stand-in until Mitchell approves the ChatGPT design. tw_gun_bench, tw_target_*: tools/tw_props/set4.py. tw_ammo_box: CB-assetslow scifi_essentials/prop_ammo. Sounds: CC0, see assets/audio/sfx/CREDITS.txt.
- Checked in Linux Godot 4.7, both bodies: real mouse and key input, all four guns, reloads, switching in the middle of a reload, walking, crouching, running, worn gear, inventory, quad mount, death. No script errors; chests still hold 38 items. NOT checked: on Mitchell's PC, frame rate, controller, how it feels to play. Nothing is saved.
- Also received: ChatGPT weapon styling Batch 1 (partial). Three designs (Handgun, Combat Knife, Pulse Pistol) wait for Mitchell's approval; Pump Shotgun picture was not made. Nothing built from them.

## 2026-12-28 - Claude: gear, guns and creatures added to the real game
- Mitchell: "lets add all updates to the real game". Rollback branch: field-test-24-before-real-game-gear.
- main.gd _add_gear() starts tw_gear.gd, tw_guns.gd and tw_natives.gd for a new game, a restart and a loaded save. Same chests, shed backpack, gun bench and targets as the Test World.
- Saved: worn, carried and chest items, the backpack, guns, loaded and spare ammunition, the gun in hand and the bench position ("gear" and "guns" in the save file). Saves from before today load as before, with the starting clothes and full chests.
- Creatures stand out in the wild in the real game (WILD in tw_natives.gd), away from every story place. Still no attacks, damage or drops.
- Rounds from hidden caches become light rounds. Raw meat is now kept in saves. Restarting keeps the chosen character.
- Controller: bumpers only change weapons now (they used to use up rations and first aid). D-pad left eats a ration, D-pad right uses first aid, Back opens the inventory, Y reloads.
- Checked in Linux Godot 4.7: new game through the wake-up, both bodies; save, load, a second save right after loading, an old save; the Rook fight with a gun; Shela walking to the shed; talking and dying with a gun out; Test World again. No script errors. NOT checked: on Mitchell's PC, a full play through both quests, a real controller.
- Test numbers for the guns and the test chests (with Legendary items) are now in the real game too, until Mitchell decides placement and stats.

## Weapon Batch 1, and test chests out of the real game (2026-12-28)
- Mitchell: "chests are for testing only", and approved the four Batch 1 looks. The five chests are built only when GameState.test_play is true. A real-game save made while the chests were there keeps what was left in them (gear.chests in the save), so nothing is lost. The gun bench is still in the real game; asked Mitchell whether it should be.
- Without chests a taken-off item needs a free inventory slot (3 with no backpack), and a worn backpack cannot be put down.
- Handgun, Pump Shotgun, Pulse Pistol and Combat Knife are painted models from the approved sheets. Shapes: CB-equipment js/firearms.js (handgun, shotgun, pulse, knife). Paint: tools/gun_paint (dump.js KEY OUT.json, then paint.py IN.json OUT.glb small). paint.py also writes a _paint.png beside the GLB; delete it.
- Pulse Pistol: Test World only ("test": true in GUNS), because energy weapons come after Act 1. Blue bolt, no casing, new ammunition "cell". Its numbers are for testing only, like the rest.
- The knife in the wreck now uses the same model as the knife in the hand. It was hidden under a hull panel before.
- Checked in Linux Godot 4.7: both bodies in the real game (new game, save, load, older save with chest contents), Test World chests, firing and reloading. NOT checked: on the PC, controller, frame rate.

## 2026-12-28 Claude: guns and range back to Test World only, quad locked, dimmer house
- Mitchell: some testing items reached the real game. Rollback branch: before-real-game-fixes-dec28 (the state just before this).
- Guns, gun bench, practice targets and firing range: main.gd `_add_gear` no longer starts tw_guns.gd, so the real game does not build them. The Test World start (`_on_start_test_world`, full) still does. A real-game save made earlier still loads; its "guns" entry is unused and is dropped at the next save.
- Hurley's quad: `TwQuad.is_locked()` is true in the real game until the flag "act1_done" is set (Act 1 decision: the quad unlocks after Act 1). While locked there is no ride prompt and `board()` does nothing. Nothing sets "act1_done" yet because Quest 3 is not built; set it with GameState.set_flag("act1_done", true) at the end of Act 1. The Test World start (`GameState.test_play`) is never locked.
- Shela's house lamps: `HOUSE_LIGHT_SCALE` 0.5 in crater.gd (was 1.0). One number, raise it for brighter rooms. Other buildings are unchanged.
- Gear (clothing), creatures and test numbers for the rest are unchanged. Not run in Godot (no Godot in this session; syntax checked with gdparse only).

## 2026-12-28 Claude: wake in underwear, Shela lends clothes, wardrobe tutorial (real game)
- Mitchell: the player wakes in undergarments; Shela says there are clothes in the bedroom to borrow; this is where the inventory tutorial starts; the player is given a common shirt, pants and shoes. Rollback branch: before-wardrobe-start. His answers: the three pieces are the old starters (Standard Cotton Crewneck T-Shirt, Ripstop Multi-Pocket Cargo Pants, Colony-Issue Rubber Work Boots, both bodies); the door stays shut until the player is dressed; with the mature filter on the start is a tank top and shorts (male Sleeveless V-Neck Club Tank, female Sleeveless Ribbed Tank Top, both Khaki Paperbag Shorts); step prompts, and the I key stays locked until the tutorial is done.
- tw_gear.gd: a new real-game game wears nothing (the bare body's base layer: boxer briefs, or sports bra and briefs; Test World start still starts in the three pieces). `_build_wardrobe()` adds a chest named "Wardrobe" to the screen's chest list, with an Interactable "Open the wardrobe" on the first-bedroom dresser (WARDROBE_AT, metres from the house centre); it only answers after Shela's offer (`enable_wardrobe`). Saved: "tutorial_done", "wardrobe_on", and the wardrobe contents under chests. Saves from before this load as before (tutorial counted as done, no wardrobe). `is_dressed()` = footwear plus shirt and pants, or a full-body outfit plus footwear. The I key (and controller Back) is locked until `_tutorial_done`, which becomes true when the screen is closed while dressed.
- tw_field_inventory.gd: `tutorial` flag and a gold step-hint panel (916, 790) shown only in the wardrobe while the tutorial is not done; it lists what is still missing, then explains right click, Esc and the I key.
- main.gd `_talk_to`: Shela's first talk plays scene "intro" (now ends with the offer of the wardrobe clothes), `_clothes_offered()` enables the wardrobe and the objective becomes "Get dressed" with a compass marker on the dresser; talking to her undressed gives a short bark; dressed, scene "intro_dressed" (bat, directions) plays and `_intro_done` opens the door. "intro_full" is the old single scene, used for the Test World and for old saves already past the tutorial. data/dialogue/shela.json holds the three scenes.
- Not run in Godot (none in this session); gdparse only. Unverified: dresser interact point, hint panel position on the screen, wardrobe-to-body clipping, controller.

## 2026-12-28 Claude: wake-up scene is first person until the pull-back
- Mitchell: getting out of bed showed a stretched neck and body, and the camera showed the player instead of the first-person view of getting up. wake_up.gd now keeps the camera at the player's eyes (`_eye_view()`: lying looking up, sitting up, a glance down at the legs going over the east edge, standing, eye height about 1.62 m to match the normal camera) and leaves the body hidden; at the start of the pull-back (p > 0.3) the body appears standing and the camera blends to the third-person view as before. The WakePose bending still runs on the hidden body (not seen). Not run in Godot.

## 2026-12-28 Claude: Shela repeated the whole intro after dressing
- Closing the wardrobe while dressed sets `tutorial_done`, and `_talk_to` treated that as "old save / test play" and played "intro_full" again. Now `intro_full` is used only for no gear, Test World, or tutorial done with no wardrobe (older saves); wardrobe offered + dressed always plays "intro_dressed" (bat, directions, door opens).

## 2026-12-28 Claude: optional crowbar in the shed
- Mitchell: Shela keeps giving the bat; she also says there is a crowbar in the shed that helps with searching the wreckage; picking it up is optional and the player can then switch between it and the bat. Shela's "intro_dressed" last line mentions the crowbar on the shed workbench. main.gd: inventory["crowbar"] (saved), `_build_crowbar()` puts assets/models/weapon_crowbar.glb on the west workbench (real game only, with a "Take the crowbar" prompt), picking it up equips it (damage 22, bat 18); slot 1 pressed again swaps Bat and Crowbar (`_melee`, `_melee_label()`). The crowbar has no extra effect at the wreck yet. Not run in Godot: lying position and angle on the bench, hand grip angle unverified.

## 2026-12-28 Claude: weapon Batch 2 in the Test World
- Mitchell approved all six Batch 2 looks (Claude drew them; ChatGPT's image tool refused) and said Claude should make the pictures for Batches 3 to 7 too. ChatGPT is no longer needed for weapon pictures.
- New on the Test World gun bench: Holdout Pistol, Salvage Rifle, Lever-Action Rifle, Double-Barrel Shotgun. New painted models replace the old Carbine Rifle and Scoped Rifle. The real game still has no guns (tw_guns.gd is not started there).
- tw_guns.gd GUNS has new optional keys: hinge + swing (the moving part turns on a pin instead of sliding), lever (the right hand goes with it), opens (barrels swing down to load, empties jump out, no work between shots), twin (two barrels take turns), mag_turn, over (left hand loads from above). tw_gun_pose.gd reads lever, hinge, swing, mag_turn and over.
- All numbers are for testing only. Shapes: CB-equipment js/firearms.js keys holdout, doublebarrel, lever, salvage, hunting, survivor. Paint: tools/gun_paint.
- Checked in Linux Godot 4.7 with both bodies: aim, fire, hit, reload, animals, death, real game start and save. NOT checked: on the PC, controller, frame rate.

## 2026-12-28 Claude: "Test World: play the opening" on the title screen
- Title screen > New Game page (where Test World is): new button "Test World: play the opening (cutscene only)". It plays only the shuttle crash cutscene (OpeningScene) and returns to the title screen when it ends or is skipped (Enter). No game, no story, no saving. Used to look at each batch of the opening restyle (handoff/opening_cinematic). main_menu.gd signal play_opening; main.gd `_on_play_opening`. Not run in Godot.

## 2026-12-28 — Opening cinematic Stage 2 Batch A installed (preview only)
- ChatGPT's Batch A (16 shuttle textures + motif) checked against SHA256SUMS (all OK), stored in handoff/opening_cinematic/stage2/batch_a/, textures copied (new files, nothing overwritten) to assets/textures/shuttle/oc_shuttle_*_v1.png.
- ShuttleInterior.new_look (static) is true ONLY during Title > New Game > "Test World: play the opening". tex() then prefers oc_shuttle_<name>_v1.png; seat back and cargo bags now use the seat/bag maps; at the crash OpeningScene._wreck_cabin calls apply_crash_look() which swaps wall/grate/seat/bag to the *_crash_v1 maps. Normal Start Game and the crash-site wreck are unchanged.
- Not done: crew tints (shared textures with skin, no safe material slots known), mission motif (omitted per spec), cockpit bright diagonal (still undiagnosed, needs a screenshot from the real run).
- 2026-12-28: shuttle wall ribs moved to z -3.4, -1.8, -0.2, 1.4, 3.0, 3.9 so each round window (PORT_Z -2.6, -1.0, 0.6, 2.2) sits centered between ribs (was cutting through two windows).
- 2026-12-28: cutscene.gd _step() guards against the scene being reloaded mid-wait (debugger error 'paused on null instance' when the preview opening ended).
- 2026-12-28: ChatGPT Stage 2 Batch B (planet panel, Earth, moon, cliff, grass; checksums OK, Earth/moon alpha verified identical) stored in handoff/opening_cinematic/stage2/batch_b/ and installed as assets/textures/outer/oc_outer_*_v1.png. CraterBackdrop._otex() uses them only while ShuttleInterior.new_look (Test World play-opening preview). Fallback sizes (1920x1080, 1344x756) only to be made if FPS drops.

## 2026-12-28 — Opening cinematic Stage 2 Batch C installed (preview only)
- ChatGPT's Batch C (overlay recipe, subtitle/name plate, title card, effect colors, 4 fonts) checked against SHA256SUMS (all OK), stored in handoff/opening_cinematic/stage2/batch_c/. Fonts: assets/fonts/opening_batch_c/ (DejaVu Mono/Sans/Bold, Space Grotesk Bold, licenses).
- Only active while ShuttleInterior.new_look is true (Test World "play the opening"). cutscene.gd: GRADE_C shader (desaturate/tint/scanlines/noise per camera, glitch bands per the table, no vignette or lens warp), 1920x1080 scaled overlay (_build_c), live subtitle + plate with 2-line fit (34 px, 32 px fallback, warning if still too long), title card as live text (OUTER COREFALL / SECOND EARTH). Effects: alarm red #BD3039, flash #FFF1D6, smoke/spark/dust colors; smoke and spark sizes unchanged (recipe sizes would thin the smoke).
- Normal Start Game still uses the old grade, panels and title.
- 2026-12-28: Batch C's faint camera grade (GRADE_C) is NOT used: Mitchell wanted the original CCTV look and crash tearing back. Overlay box, subtitles, title card, effect colors from Batch C stay in the preview.
- 2026-12-28: preview opening now ends with a menu (Play again / Back to title screen / Close game) instead of auto-returning to the title.

## 2026-12-28 — Opening cinematic Stage 2 Batch D installed (preview only)
- ChatGPT's Batch D (46 SFX + 2 music, WAV masters, 40 MB) checked against SHA256SUMS, stored in handoff/opening_cinematic/stage2/batch_d/ (docs) and assets/audio/opening/ (WAVs). Nobody has listened to them yet (ChatGPT could not audition); Mitchell is the first.
- scripts/opening_audio.gd (OpeningAudio): one player per sound, fades, ducking under subtitles, loops set at load. OpeningScene hooks (security_cam, set_glitch, shake, flash, set_black, title_card overrides + a few explicit calls) are active only when ShuttleInterior.new_look (Test World play-opening). Skip/scene end calls stop_all() at once; pause pauses the players.
- Left out on purpose: atmospheric_rush (no atmosphere-entry event in the scene), breath_stunned (cannot be checked for human-likeness), cctv_switch.

## 2026-12-28 Claude: Stage 2 Batch E installed (family-safe opening voices, Test World preview only)
- Mitchell: voice files for the FAMILY-SAFE version only (generated by ChatGPT); the normal version will be recorded later in his Voice Booth.
- 8 WAVs (mono 48 kHz PCM16, 3.06 MiB) in assets/audio/opening/voice/family_safe/ (oc_open_vo_<id>_v1.wav). Checksums OK. Nobody has listened yet (ChatGPT could not): words, one-vs-two "Park!", pronunciation of E2 and the last syllables are unverified.
- scripts/opening_scene.gd `_vsay()`: when ShuttleInterior.new_look and ParentalControls.swearing_blocked() (family-safe), the pass-1 family wording is shown and its clip plays; the subtitle waits clip length + 0.12 s (never less than before). Otherwise the old line and timing play unchanged. Advance, skip and scene end stop the voice (scripts/opening_audio.gd `voice()` / `stop_voice()`, -4 dB, 30 ms fade).
- The preview subtitle text for these 8 lines is the new Dialogue Pass 1 wording only when family-safe is on; normal mode keeps the old text and has no voice.
- Rollback: git revert of this commit.

## 2026-12-28 Claude: crew wardrobe in the opening preview (Test World "play the opening" only)
- Mitchell chose to dress the six crew from the game's equipment pieces, like the player and NPCs. scripts/opening_scene.gd `_dress_crew()` + `CREW_LOOK`: skin, eyes, hair and brows stay; the old built-in clothes are hidden; equipment pieces from assets/equipment (items.json ids) are copied onto each crew skeleton (same 49-bone skeleton and bind pose; checked on hale.glb, main-male.glb and base_m).
- Outfits: Hale commander tunic, cargo pants, patrol boots, duty belt; Park hazard-stripe polo, mechanic coverall bottoms, steel-toe boots; Pilot horizon flight coverall, orbital service boots; Dario raglan shirt, jeans, field boots, belt; Lena teal v-neck tee, recon cargo pants, trail shoes (female files); Mae flannel work shirt, colorblock cargo pants, field boots, olive field jacket (female files). Lena and Mae female and Dario male are assumed from the names.
- Not run in Godot. Unverified: fit and clipping on each body, load time at scene start, ChatGPT crew palette not applied (pieces keep their own colors).
- Rollback: git revert of this commit.

## Dec 28: weapon Batches 3 to 7 are in the Test World (28 weapons, all approved by Mitchell)
- Test World only. The real game still never starts `scripts/tw_guns.gd`. Batches 6 and 7 are marked `test` (story: after Act 1; Legendary only as side-story rewards).
- `scripts/tw_weapon_chests.gd` (replaced the wall rack the same day; Mitchell could not pick weapons off it): seven chests in a half circle behind the gun bench hold all 37 weapons, sorted by kind. E opens one; the screen shows a picture card per weapon, click to take, click again to put back. The guns no longer lie on the bench; it keeps the ammunition box. Pictures: assets/weapon_icons, made with tools/gun_paint/weapon_icons.gd.
- `scripts/tw_guns.gd`: 23 more guns in GUNS, 5 hand weapons in MELEE (key 9). New spec keys: burst, spin, charge, arc, beam, color, leaves, heavy, turns, loader, blade, near, nocase, big. New ammo: rivets, spikes, heavy rounds, Astrinium slugs. EVERY damage, magazine and ammo number is a TEST number until Mitchell decides.
- `scripts/tw_melee_pose.gd`: closes the hand round any hand weapon (bat and knife included), in the Test World only; two-handed carry for the Fire Axe.
- Models: `weapon_dagger/machete/hatchet/fireaxe/shockbaton.glb` (along +Y, edge at +Z) and `tw_gun_*.glb`, painted from CB-equipment `js/firearms.js` with `tools/gun_paint`.
## 2026-12-28 Claude: fire in the opening crash (preview only)
- Mitchell: "the crash scene needs fire and smoke". ShuttleInterior.fires()/start_fires(): four soft additive flame emitters (36 particles each) with dark smoke columns (14 each) and flickering orange lights, at FIRE_SPOTS (left wall, right bench, aisle, rear left). Started at the first crash flash, lights ramp up over 2.5 s; they keep burning in the wreck view. Preview look only (ShuttleInterior.new_look); normal Start Game unchanged. Existing sparks and smoke unchanged. About 200 extra particles, 4 lights without shadows. Not run in Godot: positions and size unverified. Rollback: git revert.

## Face expressions (Character Studio blend shapes + game driver)
- Character Studio (CB-human, commit c502a04) now exports face blend shapes on Skin, Brows, Teeth and Tongue: JawOpen, MouthSmile, MouthFrown, MouthWide, MouthPucker, BrowUp, BrowDown, BrowAngry, BlinkLeft, BlinkRight, EyesWide. The head has a real mouth interior with teeth and tongue. Characters must be re-exported from the studio to get them; old GLBs keep working unchanged.
- scripts/face_rig.gd: add as a child of a model, `setup(model)` (false when no blend shapes), `set_look("Panic")`, `speak(level)` each frame. Safe on models without blend shapes.
- Opening preview (new_look only): each crew member gets a rig; mouth follows the loudness of the voice clip (OpeningAudio.voice_level), laugh after Park's joke, Hale annoyed at "Park!", pilot worried then panic, all crew panic at the crash, eyes closed after the wreck.
- ModelUtil._mark_hands skips meshes with blend shapes (the hand marking is lost on re-exported characters; nothing else changes).

## NPC faces (Test World and free play)
- npc.gd creates a FaceRig for every person whose model has the Character Studio expression blend shapes (otherwise nothing happens). The dialogue box calls npc.say_line() for each line: the mouth moves for about as long as the line takes to read. Looks: Angry when hostile, Panic when fleeing, Surprised for 0.9 s after a hit, Talking while speaking, otherwise Neutral (auto blink).
- Opening preview voices are off (VOICES_ON := false in opening_scene.gd); mouths flap with the subtitles.

## 2026-12-28 (Claude) - Real game inventory and looting screen (two panes, strict ownership)
- New scripts/rg_inventory.gd (extends tw_field_inventory.gd). Used by tw_gear.gd only when GameState.test_play is false; the Test World and the title-screen chest yard keep the old screen untouched.
- Every item is in exactly one place: worn (`worn`), backpack (`stored`, shown as exactly inventory_slots() boxes: 3 pockets with no pack, otherwise the pack's bag_slots), weapon slot (`weapons` a/b), or the open container (`_chests[i]["list"]`, "cap" = slots). Equipped items never show in the backpack grid. Left pane: character (Inventory mode) or the container (Loot mode, with Take All [R] and Show Character [Tab]). Tab or I opens and closes; ESC closes. Bottom keybind bar changes with the mode.
- Weapon A and Weapon B slots under the character are quick slots 1 and 2. Hotkeys 3 and 4 take a ration or first aid kit dragged from the backpack (the item stays in the bag). Quest items (badge, device, radio, plank, vise, bolts, jacket, seeds, goat feed) are a Key Items line with no slots.
- Tools and supplies (bat, crowbar, knife, first aid, rations, cloth, rounds, spare parts, raw meat, small repair kit) are backpack items with stacks (kit 5, ration 10, cloth 10, rounds 30, parts 10, meat 5). main.inventory stays the count store the quests read: `sync_in()` fills the backpack from it when the screen opens, `sync_out()` writes it back (and `weapon_slots`) when it closes. Carried things that do not fit sit in `_over` until there is room. Weights are estimates. Supply icons are coloured letter tiles (no art yet).
- main.gd: `weapon_slots`, `_weapon_seen`, `hotkeys`, `auto_weapons()`, `after_inventory()`; `_use_slot` real-game branch (the old fixed slots are `_use_slot_legacy`, still used in the Test World); inventory gets "repair_kit"; save keys weapon_slots, weapon_seen, hotkeys. The workbench crowbar is gone (`_build_crowbar` is no longer called).
- tw_gear.gd: wardrobe holds 6 slots (three clothes); new Toolbox container (9 slots) on the shed workbench, stand-in model tw_ammo_box (no toolbox model in CB-assetslow), holding crowbar, 2 spare parts, cloth, a ration and a small repair kit. Saves chests as ids, or "s:key:count" for supplies. Tab also opens the screen. The wardrobe tutorial is now: click the pieces to take them, press Tab, click each to wear it.
- data/dialogue/shela.json: the crowbar line now says toolbox.
- Not run in Godot (no binary here): syntax checked with gdparse only. Check on the PC: dresser flow, Tab toggle, drag and drop, weapon slots with keys 1 and 2, toolbox, save and load.

## Dec 28: every item and weapon has a rarity
- `scripts/item_rarity.gd` holds all of them: 627 clothing and gear items (item catalog v4), 40 weapons (weapon list v5) and 15 supplies and ammunition kinds. Mitchell asked Claude to set the blank ones by judgment. Legendary stays with his six named weapons and his catalog picks. Fists and key items have none.
- Shown in the Test World only (gear screen strips and tips, weapon chest cards). The real game shows none until Mitchell says so; `rg_inventory.gd` can use the same file.
## 2026-12-28 (Claude) - Weapon special bonuses V1 (Test World only, magnitudes proposed)
- Source: Outer_Corefall_Weapon_Special_Stats_v1.md. New scripts/tw_weapon_bonus.gd holds the fixed bonus list for all 40 weapons (57 bonuses; Common 0, Uncommon 1, Rare 2, Legendary 3; rarity counts audited at start-up, problems go to the Godot output as "Weapon bonuses: ..."). Sheet ids are mapped by name to the game ids (listed in the file's header). Aether Bore and fists are not in it. Rarity is not stored anywhere else yet.
- Base stats in tw_guns.gd GUNS and MELEE are untouched. `tw_guns.eff(id)` returns the stats with the active bonuses applied once from the base (cached, so equip, put back and save/load never stack). `spec()`, the loaded-ammo clamp and the full-ammo fill use it.
- Active now: damage, spread (accuracy), recoil (view kick), reload time, magazine size (rounded to the nearest whole number, never below the base) and effective range. Stored but not active (game has no system for them yet, nothing invented): critical chance and damage, armor ignored, stun, knockback, durability, attack speed, ready time, electric damage, energy use. The weapon chest cards list only the active ones.
- The Paradox magazine bonus (+20 percent, 8 to 10 rounds) is applied; the sheet calls it provisional until the mechanism is approved. Melee weapons have no active bonuses yet (all theirs are deferred). Not run in Godot.

## 2026-12-28 (Claude) - Act 1 monsters in the real game, creature rules
- Source: Outer_Corefall_Creature_Stats_v1.xlsx (Mitchell's edits and answers). Rollback point before this: branch field-test-25.
- New scripts/tw_monsters.gd (no class_name; main.gd preloads it): Dromak (2) and Minsect (6, one swarm) stand and wander in their zones in the real game. Vaelith and the three Alegsa are Act 2 and are no longer in the real game (they still stand in the Test World, scripts/tw_natives.gd, display only).
- Rules built: watch ring turns the monster toward the player; warn ring gives a threat display (Dromak steps back after 4 s); defend ring, or any hit, makes it attack; one Minsect hit alerts the whole swarm; it never retreats and gives up 150 ft past the edge of its own wander zone, walks back and heals; it never attacks on or near story places (TwWildlife.story_safe); armor (percent of damage ignored), health and damage from the sheet; Dromak lunge sometimes knocks the player down (ragdoll); body stays 3 real minutes, then respawns (Dromak 15 min, Minsect 5 min); harvest gives sell-only items.
- Real game only: wolves are not spawned (a crater has wolves or foxes, the first crater keeps its 3 foxes). The Test World keeps both. Wolf chase now also ends 150 ft past its zone (tw_wildlife.gd).
- New inventory items (sell only, no crafting): claw, tooth (Dromak), stinger, wing plate (Minsect). main.gd inventory, rg_inventory.gd SUPPLY, item_rarity.gd SUPPLIES.
- Not built: experience points (no level system yet; the xp number is kept in KINDS), attacks on NPCs, day and night activity, Minsect flight, a sell screen. Not run in Godot. Models are PC only (assets/models/dromak.glb, minsect.glb).

## 2026-12-28 (Claude, later) - Phase 1: levels and experience, people can die, Minsects by night
- Rollback point before this: branch field-test-25 (state before the monsters); the monsters commit is 1657450.
- Levels and experience (new scripts/tw_levels.gd, numbers are mine and live there): 100 x level experience to the next level, max level 30. Each level adds 10 lb carry allowance (inventory shows it, base 100), 5 maximum health, 5 maximum stamina, 3 percent melee damage, 2 percent less damage taken (cap 50 percent). A level up heals fully. HUD shows "Level N   XP a / b" under the clock. Saved (level, xp). Experience only from kills the player caused (Player.credit is true during the player's melee and quad hits): deer 4, fox 3, wolf 20, Dromak 40, Minsect 6, rabbit/dog/cat 0 (XP in tw_wildlife.gd, "xp" in tw_monsters.gd). No quest experience yet.
- People can be killed by animals and monsters (Npc.creature_hit in npc.gd): wolves now bite people instead of only knocking them down; monsters attack any person inside their defend ring; a swarm joins in. A dead person lies 25 s, then is gone and comes back at their own spot after 10 real minutes at full health (waits if the player stands there). Survivors run home when a monster is within about 85 ft (tw_npc_life.gd reads the "predator" group).
- Minsects: 12 in the swarm; 2 are about by day, all 12 between sunset and sunrise (WorldData SUNRISE_HOUR and SUNSET_HOUR). The night ones are hidden and cannot be hit by day, and come back on a fresh spot at sunset.
- Still to do (Mitchell's phases 2 and 3): Minsect flight, then a screen to sell the drops. Not run in Godot.

## 2026-12-28 (Claude, later) - Phase 2: Minsect flight
- tw_monsters.gd: Minsects lift off while chasing (hover 1.2 m, about 4 ft), fly at 24 ft/s (they run at 18), drop to about 1.7 ft to bite, settle when calm; wings flutter while up. Only the picture rises, the body stays on the ground so hits, steering and the chase limit behave as before. Spec keys "fly" and "fly_h". Not run in Godot.

## 2026-12-28 (Claude, later) - Test World Minsect horde
- Test World start (full crater) now spawns 8 Minsects about 200 to 320 ft from the player start (a message shows the spot). They graze (Crouch_ still clip where the model has it, else Idle), wander, and sometimes take a short hop-flight to a new spot; the rings, chase, flight and attacks are the same as the real game. Always about, day and night. Real game unchanged. tw_monsters.gd: spawn(..., test_horde), _make_horde, state "hop". Not run in Godot.
- Fix: the Test World horde was placed inside the story-safe middle strip (|x-40| < 170 ft), where monsters ignore the player and few spots were free. It is now placed 340 to 520 ft east or west of the strip, with 8 validated spots, and a message says where it is.

## 2026-12-28 (Claude, late) - Fixes from Mitchell's horde recording
- Idle arms: new scripts/tw_pose.gd relax_idle() swings the upper arms in 20 percent further than the Idle clip (from the T-pose) for Minsect and the Alegsa (monsters and Test World natives), once per loaded model. Number is "relax_arms" 1.2 in the Minsect spec.
- Death: the Minsect had no "Collapse" clip, so it never played one. Minsect now uses "Fall down" (Hit_ chest added to its hit clips); any monster with no death clip falls back to "Fall down", then tips over smoothly. Test World natives show "Fall down" too.
- Bodies no longer get in the way: dead monsters disable their collision shape and mask; bullets skip anything not alive; monsters now use a body-sized hit box (follows the picture up in flight) instead of a box measured once from the model with its wings out; swarm members push apart (no more piling onto one spot).
- Not run in Godot. Could not see a corpse block shots in the code beyond the above, so if it still happens, send a clip.

## 2026-12-28 (Claude, late) - Minsect swarm flight rules (Mitchell)
- Flight height is at most 6 ft (fly_h 1.83 m); each Minsect hovers at its own 3 to 6 ft. Air travel is 20 to 30 ft at a time (fly_min / fly_max), then it lands and runs for 2.5 s before it can take off again; wander hops are capped the same.
- Attack order: fly in, swarm the target (state "swarm": circle close for 1 to 2 s, then every 6 s at most), then land low and strike with the piercing arms (the Jab clip). Not run in Godot.
- Arms straight out (recording 23:14): the Minsect showed a T-pose with wings open while flying. Cause suspected: the "Wings ·" and "Face ·" clips run on a second player over the body motion; if they hold keys for the arms (a whole-rig sample) they pull the body to the rest T-pose. tw_pose.gd strip_body_tracks() removes arm, hand, finger, leg, back and tentacle tracks from every "Face" and "Wings" clip at load (Minsect, Alegsa, Dromak, Vaelith). Idle arm tweak lowered to 1.1. Not run in Godot, and the GLB copy I have here lacks the Wings clips, so this is unverified.

## 2026-12-29 (Claude) - Wrecked quad replaces the roadside tractor
- landmarks.gd: the burned tractor at (-68, 560) ft is now a wrecked quad (assets/models/tw_quad_wreck.glb, built from tw_quad_bike.glb with a script: flipped onto its side, burned colours, front-right wheel torn off and lying nearby). One solid box for collision. Examine text changed. tw_tractor.glb is no longer used.
- Not seen in Godot.
- 2026-12-29: RULE (Mitchell): no object is placed in the real game until it has been stylized and approved. New or changed props go into the Test World first. Open items still plain: planted crop sprouts (quest2.gd _make_sprout), night passing ship (free_play.gd _start_ship), shed floor patch (main.gd _shed_floor_patch). Handoff for these three written for ChatGPT.
- 2026-12-29: Three props stage 1 from ChatGPT (handoff/three_props_stage1/). Installed in the TEST WORLD ONLY (GameState.test_play): tw_crop_plant_v1.glb replaces the planted sprout shape in quest2.gd _make_sprout (same 0.12 to 1.0 growth scale); tw_shed_floor_v1.glb replaces the grey box in main.gd _shed_floor_patch (collision box unchanged). Real game keeps the old shapes until Mitchell approves. Night ship: marking B (Dustline Cargo, DL-084) chosen; final model not yet delivered. Not run in Godot.

## 2026-12-29 - Claude: crater transfer ship, first slice (Test World only)
User design: the Aurelian Patrol (government ship) is the ship MC and Shela use to jump between craters; it is found in the repair shop needing repairs. Choosing it opens the world map; after the destination crater loads, a short scene shows MC and Shela beside the ship while the canopy closes and the camera pans back to third person. The first Act 1 jump shows the government ship; later jumps (after MC and Shela strip the markings) show the civilian Dusk Plum look (ChatGPT's Patrol Dusk Plum package, decals applied in the asset builder).
Built (Test World start only, GameState.test_play): scripts/tw_ship.gd (parks the Patrol on the repair shop pad, E prompt "Fly the Patrol", collision, fade and travel text, arrival), scripts/tw_ship_map.gd (world map screen: click a crater, FLY or CANCEL; test checkbox "markings removed"), scripts/tw_jump_scene.gd (arrival scene extending Cutscene). main.gd: preload, spawn in the Test World start, F8 teleports to the ship.
Models: assets/models/tw_transfer_sport_patrol_v1.glb (government) and tw_transfer_sport_patrol_civ_v1.glb (modified), both from CB-assetslow library/vehicles (commit ce52b9e).
Not built: the repair quest (the Patrol is ready in the Test World), the "strip the markings" quest step (flag patrol_markings_removed is set from the map screen checkbox for testing), saving ship state, sound, flying itself, departure scene, other craters (Orrery Pit is a stand-in that lands at the east flats of Vespera Basin). When a crater exists, add "built": true to its DESTS row in tw_ship.gd and call main.load_crater(id) in _arrive(). Autosave on arrival is not wired yet (rule: autosave only when traveling crater to crater).
NOT tested in Godot (no binary here): gdparse only. Check: shop pad position and ship yaw (DESTS vespera yaw -1.77), canopy hinge (HINGE in tw_ship.gd), where MC and Shela stand, camera shots in tw_jump_scene.gd, nothing clipping the pad.

## 2026-12-29 - Claude: Act 1 changes batch 1
- Fishing removed (free_play.gd): the dock stays as scenery, the E fishing spot and its code are gone. Pond fish (pond_life.gd) are still code-made meshes shown only within about 520 ft of the pond, fading out with depth; not tested why none were visible.
- Quad (tw_quad.gd): locked until flag quad_repaired is true; the prompt reads "Needs repairs" and E shows "Needs repairs." Replaces the old rule (unlocked after act1_done). Real game and Test World. Test World only: F9 flips quad_repaired. The crater 2 parts quest will set it.
- Wreck graves (tw_wreck_graves.gd, Test World only): three fresh mounds (assets/models/tw_grave_mound_a/b/c_v1.glb) replace the three covered bodies (crater.covered_bodies). No headstones.
- Agreed but NOT built yet: Rook as cemetery keeper after the wreck encounter (tension if fought); Tobias's photo quest in a burned ruin home (3 searchable containers, Common ring and gloves); Brenna's package to Rook (reward by rook_path); Hollis's repair-shop restoration (fix the door, gather materials), then merchant selling Common only, buying anything; survivor chat lines; searchable items from the asset builder only. Nothing run in Godot.

## 2026-12-29 - Claude: cutscene list on the Test World title page
Title screen > New Game page: a "Test cutscenes" dropdown with a "Play the selected cutscene" button (replaces the single "play the opening" button). Rows live in MainMenu.TEST_SCENES; to add a scene, add a row and handle its id in Main._on_play_scene. Current rows: Opening (shuttle crash, unchanged), and the crater-jump arrival scene as MC alone / MC and Shela, each with the government or civilian Patrol (tw_ship.gd play_preview, tw_jump_scene.gd). After a scene the same small menu as the opening preview appears (Play again, Back to title, Close game). Nothing saved, no story flags touched, Shela hidden for MC-alone. Not tested in Godot.
In-game jumps (E at the Patrol) still bring Shela along; an MC-alone in-game jump is not wired to a flag yet.

## 2026-12-29 - Claude: GP2 currency, price list, Hollis's shop (Test World)
- Currency is GP2, 1 GP2 = 1 US dollar. Held as main.inventory["gp2"]; main.add_gp2(n, why) adds and shows a toast. Real-game inventory screen lists it under key items. It is lootable: hidden caches (5 to 15 each), the three burned-house containers (12, 9, 6), and side-quest rewards. Not yet in creature drops, wreck loot, or as a stackable item inside containers.
- data/item_prices.json: a standard (base) price for all 19 supplies, 40 weapons and 627 clothing and gear items, generated from slot and rarity (Common x1, Uncommon x2.5, Rare x6, Legendary x15). rates.sell 0.4 (merchant pays) and rates.buy 1.25 (merchant charges) are PLACEHOLDERS: Mitchell's earlier planned selling adjustments were not found in the repo or uploads; edit the file when known. scripts/item_prices.gd reads it.
- scripts/tw_vendor.gd: shop screen. Hollis sells Common supplies (ration, cloth, parts, meat, rounds) and buys supplies, creature drops and ammunition. Selling or buying clothing, gear and weapons is not wired yet. Opens from Hollis's dialogue once the shop quest is done (OPEN_VENDOR:hollis).
- NOT run in Godot.

## 2026-12-29 - Claude: Hollis's shop trades clothing, gear and guns; creature drop rule
- tw_vendor.gd: Hollis now sells two Common pieces for each of eight slots (pants, shirt, footwear, gloves, head, belt, eyewear, wrist) plus four Common guns (holdout pistol, double barrel, salvage rifle, lever rifle), and buys clothing and gear stored in the bag, carried guns, supplies and creature drops. Worn pieces must come off first. A gun can only be bought into an empty gun slot (side or long). Prices come from data/item_prices.json. Columns scroll. NOT run in Godot.
- Stock changes every game day (main.day picks which two Common pieces per slot and which three of the four guns). Mitchell chose this on Dec 29.
- Design rule (Mitchell, Dec 29): creatures never drop GP2. They drop equipment, items and quest-specific items only. GP2 comes from containers, caches and quest rewards.
- Shop tiers by player level (Mitchell, Dec 29): gear and guns stocked by Hollis unlock by level (TIER_LEVEL in tw_vendor.gd: Common always, Uncommon level 4, Rare level 8, Legendary never). Levels are placeholders. Supplies stay Common only. Guns: four per day.
- Max player level is now 50 (Mitchell, Dec 29; tw_levels.gd MAX_LEVEL). Experience to next level is still 100 x level. Defense hits its 50 percent cap at level 26, so levels 27-50 add no more defense unless the cap or per-level rate changes.

## 2026-12-29 - Claude: monster levels
- New scripts/tw_monster_levels.gd. Every monster rolls a level when it spawns (tw_monsters.gd), from a range per crater and kind: Vespera Dromak 4-6, Minsect 1-3; Orrery (not built) Dromak 14-18, Minsect 10-13. Same kinds come back in later craters at higher levels. main.crater_id (set in load_crater) picks the range. Numbers are my placeholders.
- A level changes health (+12 percent per level above the sheet's base level: Dromak 4, Minsect 1), attack damage (+6 percent) and experience (+15 percent); never below half of the sheet value. Name tag over the monster shows "Dromak  Lv 5" (green well below the player's level, yellow near, red 5 or more above), visible within 40 m.
- Loot: higher level monsters sometimes carry a piece of gear (chance 10 percent + 2 percent per level, max 60), rarity weighted by level (Uncommon from level 4, Rare from 13, Legendary from 31). It goes into the bag when collecting (Test World inventory only). Never GP2. Quest-specific drops are not built yet.
- Foxes and wolves are levelled too (Mitchell, Dec 29): max level 20 (ANIMAL_MAX). Vespera fox 1-3, wolf 3-6; Orrery fox 8-12, wolf 12-16 (placeholders). Same stat steps, name tag and XP scaling as monsters; wolf bites scale with level. Deer, rabbits, dogs and cats have no level. NOT run in Godot.

## 2026-12-29 - Claude: balance pass (Mitchell approved after a paper comparison)
- Legendary guns pulled toward Rare: Astral Judgment base damage 240 -> 160, Titanbreaker 110 -> 100 (tw_guns.gd). The other four Legendary guns unchanged (they already sit near the top Rare guns: Bolt Launcher 140, Sci-Fi Sniper 95). Special bonuses still apply on top.
- Monster steps raised (tw_monster_levels.gd): health +25 percent per level above the kind's base level (was 12), attack damage +10 percent (was 6). Experience step unchanged at 15.
- Paper result for an Alpha Alegsa 25 levels above its sheet vs a level 50 player with Legendary guns: about 33-37 s to kill, player survives about 19 s alone, so cover, dodging or Shela is needed; a Common Handgun cannot win (126 s). Gear has no armor values yet and Shela has no combat yet, so these are not field-tested. NOT run in Godot.

## 2026-12-29 - Claude: quest XP, quest log, gear defense (paper only, NOT run in Godot)
- Rollback branch before this batch: field-test-26-untested (pushed). It holds everything up to the balance pass and has not been field tested.
- Quest experience (main.QUEST_XP, placeholders): Black Box 150, Making Do 250, photo 60, package 60 (30 if Rook was fought), repair shop 120. Kills still give experience too.
- Quest log: J key (tw_quest_log.gd). Main quest, optional quests and finished ones, read from the quest stage, quest 2 and the dialogue flags. Works in the real game and the Test World. Esc, J or Close leaves.
- Gear defense (tw_levels.gd): each worn piece ignores a share of damage by rarity: Common 0.5 percent, Uncommon 1, Rare 2, Legendary 3. Armor slots (torso, arm, leg, full body) count double, backpacks and capes give none. Gear alone is capped at 40 percent, level plus gear at 75 percent. Recomputed when the inventory closes (main.apply_level). The item tooltip shows "Defense: +x% when worn" in the Test World (where rarity shows). Real game applies the defense but shows no rarity. All numbers are placeholders. Clothing and gear still has no other stats.
- docs/ACT1_ENDING_DRAFT.md: a proposed Quest 3 (Static) and the way out of Act 1, for Mitchell to react to. Not built.

## 2026-12-29 - Claude: Shela's opening dialogue rewritten (Mitchell's text)
- data/dialogue/shela.json scenes "intro" (one line: borrow clothes from the spare room dresser), "intro_dressed" (the long exchange after getting dressed) and "intro_full" (both in one go, for the Test World and old saves) now use Mitchell's rewrite, verbatim. The player-choice lines are gone (the MC speaks fixed lines). REVEAL_NAME fires on the line where she gives her name. GIVE_BAT stays on her last line (the bat decision is unchanged, no dialogue mentions it). "Oh, fuck" is normal mode; Family mode filters it.
- Repeat lines while the player is not dressed: shela.json "repeat_undressed" (weights 24, 24, 24, 24, 4), picked in main.gd _repeat_line().
- Settled (Mitchell): the word is "dresser" and the room is the spare room. Objective text, the E prompt, the container title and the tutorial hints now say dresser (the internal chest name "Wardrobe" is unchanged so saves still load). Shela ends the exchange with "There's a crowbar in the shed that might help you." (the bat is handed over on that line). NOT run in Godot.

## 2026-12-29 - Claude: the updated opening is the real opening
- Mitchell: put the updated intro scene in the real game. main.gd `_start_opening()` now sets ShuttleInterior.new_look = true, so a real New Game plays the same opening as the Test World preview (Stage 2 shuttle textures, Batch B outside pictures, Batch C grade and fonts, Batch D sound and music, fire, crew in game clothes, mouths following the subtitles). `_opening_done()` turns new_look off again. Voices are still off (VOICES_ON false in opening_scene.gd). The Shela dialogue changes were already in the real game (dialogue files are shared). NOT run in Godot; the real game now depends on files that were preview-only (assets/textures/shuttle, assets/audio/opening, assets/fonts/opening_batch_c, handoff batches), which are in GitHub but unconfirmed on the PC.

## 2026-12-29 - Claude: ChatGPT's painted Act 1 props installed (TEST WORLD ONLY)
- Package Outer_Corefall_Act1_Painted_Props_Claude_Handoff_v1.zip: SHA256 all OK, copied to handoff/act1_painted_props/. 16 repeating maps, 5 decals, 2 icons, 1 photo world texture, in assets/textures/test_world/act1_burned/.
- New scripts/tw_burn_paint.gd: swaps the picture on a model's materials by material name (duplicates onto the mesh instance, originals untouched) and places projected Decal nodes.
- Burned house (tw_burned_house.gd): walls/floor/roof/furniture painted by role (HOUSE_MAP, ROOF_MAP; roles matched by how each house texture looks, NOT verified in engine); unmapped appliances stay charcoal. 14 decals: 5 floor ash, 2 scorch halos, 5 wall soot, charred door frame outside and inside. Decal positions are guesses (window positions unknown); tune in engine.
- Footlocker and medical case painted (FOOT_MAP, CASE_MAP, triplanar); faded red cross decal on the case's +Z face.
- Fresh graves (tw_wreck_graves.gd): fresh soil, triplanar (mounds have no UVs), shifted per mound.
- Shop door (free_play.gd): locked texture at build, repaired texture in unlock_shop(). The model has no chain/padlock mesh, so none was painted. Scrap piles (tw_side_quests.gd): rust texture, triplanar; the mesh is wood-shaped, may need a metal pile.
- Not installed: family photo / Rook package icons (the Test World inventory screen has no key item display) and the photo world texture (the photo is a key item, no world pickup). Files are in the texture folder.
- NOT run in Godot. Mitchell has not approved the look yet: nothing goes to the real game.

## 2026-12-29 - Claude: stylized Act 1 content promoted to the REAL game (Mitchell: "if it was stylized, then it goes into the real game")
- Rollback branch: before-act1-promote (state just before this; has ChatGPT's props in the Test World only).
- The real game already has the painted world (the added content runs in both), so only the Act 1 spawns were missing. main.gd `_add_act1_extras()` (called at the end of `_add_gear()`, real game only): fresh crew graves (tw_wreck_graves.gd) and tw_side_quests.gd (burned house, Tobias photo, Brenna package, Hollis shop and vendor, Rook as keeper, scrap piles).
- Ungated for the real game: tw_crop_plant_v1 (quest2.gd), tw_shed_floor_v1 (main.gd), painted shop door (free_play.gd). Key item icons (photo, Rook package) now show beside the key items line of the real inventory (rg_inventory.gd `_key_icons`).
- Still Test World only: guns and bench, test chests, natives, Minsect horde, the Patrol ship and world map, debug keys. Night passing ship still has no final model.
- NOT run in Godot. Risk spots: add_world_chest on the real two-pane screen (burned dresser/footlocker/case), real-game save of those chests, shop on the real inventory (no guns: vendor skips them).

## 2026-12-29 - Claude: quad audio, stage 1 (TEST WORLD ONLY, needs Mitchell's ears)
- Sources: handoff/quad_audio (ChatGPT's plan) + Outer_Corefall_Quad_Sound_Files_CC0.zip (7 Freesound CC0 clips, MP3 previews). Cut/looped by handoff/quad_audio/build_quad_audio.py into assets/audio/vehicles/quad/*.wav (27 files, mono 48 kHz, 6 MB). Because the sources are MP3 previews, the WAVs are NOT lossless. Nobody has listened to them (I can only measure level and tone): engine idle = ATV clip 4-11 s; low/mid/high = clips of the drive recording 14-18 s, 90-96 s, 42-50 s (woods noise included); tires from the gravel clip; impacts built from thud + smash + crash (crash lowpassed at 4.5 kHz to tame glass), 4 variants each of minor/moderate/severe.
- scripts/tw_quad_audio.gd (child of TwQuad, only when GameState.test_play): engine band crossfade from an audio-only RPM proxy, start/stop one-shots, gravel/dirt/grass tire loops (grass via terrain.grass_ok), skid loop, suspension bumps, landing and bottom-out, 6-voice impact pool with a 0.22 s debounce; classes by closing speed 3 and 7 m/s (audio only). tw_quad.gd: reads values and calls tick()/impact(); physics untouched. Without it (real game) the old tw_sfx impacts play.
- Not done: wind, scrape loop, uphill-specific samples, NPC contact sound, per-material sample layers (wood is only duller), acceleration/decel one-shots, exhaust pops, 53-file target (about 27 built). Not run in Godot. Import note: loops are set at run time from the imported WAV.

## 2026-12-29 - Claude: quad audio fixes
- Sound node was never created (quad is built before test_play is set): now made on first physics frame in the Test World. Test World quad is never locked (is_locked false when test_play).
- Mitchell: start too long, hits sound like a metal pole. engine_start cut to 1.7 s, idle fades in after 0.6 s. All 12 impacts rebuilt: crash recording (lowpassed 2-5.5 kHz) is now the main body, the metal smash only a short transient, severe adds a heavier slowed copy and a second thump. Not auditioned (cannot listen).

## 2026-12-30 - Claude: electric bike (Test World only) and ChatGPT handoff
- Session goal: a rideable electric bike, faster than running and slower than the quad's normal speed, black with accent colours, one speed, motor hum that rises with acceleration.
- Files created or changed: scripts/tw_ebike.gd (new), scripts/main.gd (2 lines: preload and spawn in the Test World start), assets/models/tw_ebike.glb (new, about 1.9 MB GLB, made by Claude, original design), docs/HANDOFF_EBIKE_STYLIZE_SOUND.md, handoff/ebike/ (pictures and temporary hum preview). Model source: CB-assetslow tools/ebike_kit.py; six colour copies in CB-assetslow library/ebike/.
- Files the user must save, and where: none. Pull first-slice.
- Finished and checked (Godot 4.7 on Linux): six bikes spawn beside the quad; top speed 7.0 m/s reached in about 2 s; steering, lean, camera follow, braking, slow reverse, dismount; hum starts on boarding and stops on dismount; seated pose checked with a Character Studio export.
- Finished but NOT checked: on Mitchell's PC with the real main-male model and its SitIdle clip; the sound by ear in game; hills, building doorways and hitting people or animals.
- Unfinished or blocked: stylizing and final sounds wait for ChatGPT. Not in the real game (rule: stylized first).
- Decisions made and why: speed 7.0 m/s (run 5.0, quad cruise about 9.4); one rider; cannot tip over; hum is made in code until real audio arrives.
- Questions the user still needs to answer: none.
- Anything the next AI must not change: the material name "Accent" (the game tints it) and the node names steer_pivot, wheel_front, wheel_rear, kickstand, Seat_Driver, grip_l/r, peg_l/r, Headlight.

## 2026-12-30 - Claude: e-bike stylized (ChatGPT ebike_assets_v1) and moved into the real game
- Session goal: install ChatGPT's painted textures and sounds for the electric bike.
- Files created or changed: scripts/tw_ebike.gd, scripts/main.gd (bikes now spawn in _apply_world_upgrades), assets/models/tw_ebike.glb (rebuilt with the seven textures at 512 px, gold fork tubes), assets/audio/ebike/ (22 WAV, 48 kHz mono, generated by ChatGPT, subject to OpenAI terms), handoff/ebike/chatgpt_v1/ (textures, concept, notes, manifests). CB-assetslow: library/ebike, library/textures/ebike, tools/ebike_kit.py.
- Files the user must save, and where: none. Pull first-slice.
- Finished and checked (Godot 4.7 on Linux, headless): six bikes in the real game and Test World; power and mount cues; motor silent at rest and rising with speed; tyre loop follows grass/gravel; wind; brake scuff; lamps and brake light; get off.
- Finished but NOT checked: nothing heard by ear; minor/medium impact and landing sounds not triggered in a test; not run on Mitchell's PC.
- Installed but not used yet: acceleration, deceleration, both skids, suspension, ground slide, heavy impact, pavement tyre loop.
- NOT done, waiting for Mitchell: the handling and crash rework in CLAUDE_HANDOFF_EBIKE_v1.md (suspension, wheelies, ejection and ragdoll, righting a fallen bike, speedometer, level-of-detail models).
- Decisions made and why: ChatGPT's note says "Test World only"; Mitchell's standing rule (Dec 29) is that stylized props go into the real game, so the bikes are in it. To undo: remove the _Ebike.spawn_row line from _apply_world_upgrades.
- Anything the next AI must not change: material name "Accent" and the bike node names.

## 2026-12-30 - Claude: e-bike rental rules written down (nothing built)
- Rules and open questions: docs/HANDOFF_EBIKE_RENTAL.md. Waiting for Mitchell to answer before building.
