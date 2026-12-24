# HANDOFF — Outer Corefall: Second Earth

Date and time: 2026-12-24, Eastern time (verification session)

Session goal: Read the user's ChatGPT instructions and verify the GitHub master HANDOFF.md before starting any asset work.

Files created or changed (exact name, size in pixels, format, source, license, URL):
- `HANDOFF_entry_2026-12-24.md` — Markdown text, not an image; pixel dimensions not applicable. Original session log prepared for the project owner. No third-party asset or license applies.
- No game files, texture files, settings, code, branches or repositories were changed.

Files the user must save, and in which folder:
- Save this entry in `C:\Users\mitch\Downloads\Outer world game files\Outer World Game\handoff\` and pass it to Claude for the master log.
- No files for `incoming` in this verification-only session.

Finished and checked (how):
- Read the attached `ChatGPT_Instructions_Outer_Corefall.docx`, including all nine rules, handoff template and Task 1/Task 2 requirements.
- Read [HANDOFF.md](https://github.com/302stang86/Outer-Corefall-Second-Earth/blob/first-slice/HANDOFF.md) on `first-slice`; branch head `edf556ba2ce650f28dc5bcf7e1fc59ed2dacba22` (Add HANDOFF.md master log).
- Verified `.gitignore` excludes general GLB model files with specified exceptions. GitHub is not a complete backup of local character and goat models.
- Verified `field-test-10` exists at `6daf0adfc7fb9dd868ab8c028e26b93ee08eae3e` (automatic step-up).
- Verified `shaders/ground.gdshader` already uses ground anti-tiling and rock on steep slopes. `scripts/crater_backdrop.gd` defaults its procedural backdrop to false; the handoff supersedes the previous cliff texture priority.
- Confirmed the nine rules and handoff template; ChatGPT's scope is planning, review and texture delivery only. Claude alone installs assets and edits/commits the game.

Finished but NOT checked:
- Existing graphics, rut depth, step-up and anti-tiling changes are reported in the master log but have not been verified by an actual Godot F5 run in this session.

Unfinished or blocked:
- Task 1 not started: six 2048 x 2048 WebP files, comprising soil, packed dirt and fractured bedrock color/normal pairs.
- Task 2 on hold until the user accepts Task 1.
- Local full project backup and incoming/handoff folders cannot be verified from GitHub; user must confirm them.

Decisions made and why:
- No repository or game modifications. The latest instructions supersede the earlier audit's broader implementation proposals.
- Use free, license-clear photographic materials where available, with matched OpenGL normals. Record actual source name, URL, license and seam-check results for each future asset.
- Deliver files to the user for staging in `incoming`; Claude is responsible for installation and rollback branch creation. Do not start until explicitly authorized.

Questions the user still needs to answer:
- Has the entire local game folder, including excluded GLBs, been backed up to a separate location?
- Are `incoming` and `handoff` folders created?
- Is Task 1 authorized to begin?

Anything the next AI must not change:
- Storyline/dialogue, quests, heightmap/world layout, player movement, NPC behavior, character skeletons, collision, inventory, saves, the three tool repositories and game settings/code. Do not directly edit GitHub. Preserve existing filenames, formats and original files until Claude installs approved replacements.
