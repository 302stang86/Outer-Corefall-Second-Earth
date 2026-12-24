# HANDOFF - Outer Corefall: Second Earth

Master log of work done by every assistant (Claude, ChatGPT) so nothing lives only in a chat.
Newest entry first. Claude keeps this file; ChatGPT's session entries are pasted in by Claude.

## Rules
- GitHub (this repo, branch first-slice) is the master copy. Only Claude commits code.
- ChatGPT makes plans and image/texture files only. It never edits this repo.
- Player, NPC and goat GLB models are NOT in GitHub (.gitignore). The PC folder is their only copy:
  C:\Users\mitch\Downloads\Outer world game files\Outer World Game\
- Before merging outside assets Claude makes a rollback branch (field-test-N).
- Assets arrive in the PC folder "incoming" and are installed by Claude only after the user says so.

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
