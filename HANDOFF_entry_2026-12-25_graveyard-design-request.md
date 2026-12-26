# HANDOFF entry, 2026-12-25: graveyard design request (for ChatGPT)

For ChatGPT. Reference only: ChatGPT does not edit the repo or any game setting. Claude installs, tests and commits. Anything designed from this goes into the Test World first and reaches the real game only after Mitchell approves it.

## What Mitchell asked for (his idea, in his words, tidied)

A graveyard in the crater:
1. Older graves: tombstones laid out like a graveyard, no mounds.
2. Fresh graves from the raid: tombstones with mounds of earth, showing recent deaths.
3. A nice fence around the whole graveyard.
4. A path through the center that leads to a small mausoleum.
5. Site: the land between the repair shop and the dry pond, which feels empty and should be filled by this.

The raid is the one described in HANDOFF_entry_2026-12-25_ruined-survivor-homes.md (the ruined homes in the east). The fresh graves are the people lost in it.

## Site facts (feet; X east, Z south; crater center 0,0)

- Repair shop (locked up "since the raid"): about (-760, -260). Its gravel parking pad is at (-738, -228).
- Dry pond: (0, -150). Its dip is 70 ft in radius, and the ground stays unchanged out to 115 ft.
- The empty land between them is open floor: roughly x -700 to -100, z -400 to 0. The midpoint is about (-380, -205). Recommended graveyard center: near (-400, -200) so it is clearly nearer the shop side than the pond, with the fence line (z -520) well to the north.
- Already nearby, so keep clear or work around: a low ridge at about (-490, -195) to (-406, -156); a dirt mound at (-387, -7); a rock cluster at (-100, -380); a hidden cache at the fence corner (-380, -510); a worn dirt path that starts near (-283, -95) and heads north-east; the long gravel road from Shela's house reaches the shop from the south at about x -690 to -740, west of the site.
- Wolves: a wolf zone is centered at (-680, -250) with a 300 ft radius, so the west edge of the site is inside it. Animals stop at fences and buildings, so a solid fence keeps them out. Wolves never go for the player on story ground, and a graveyard may be treated as story ground.
- The ground is gently uneven (mounds, ridges, mud hollows). A graveyard needs flat ground, so Claude will flatten a rectangle for it.

## Size and layout to design (ChatGPT proposes; these are starting suggestions)

- Footprint: about 120 to 160 ft wide and 160 to 200 ft long. Big enough to walk through and look around, small enough to read as a modest settlement graveyard.
- Fence: a full perimeter with one gate. A path runs from the gate straight through the center to the mausoleum at the far end. Suggest the gate on the south side (toward the road) and the mausoleum at the north end, but ChatGPT may choose.
- Older section: tombstones in loose rows, no mounds. Mixed heights and slight lean, a few cracked or toppled, grass grown up around the base. Roughly 24 to 40 stones is a good range. Row spacing about 6 to 8 ft, stone spacing about 4 to 5 ft.
- Fresh section: its own area (a clear block, not mixed in), so the player can tell old from new. Each fresh grave is a raised earth mound, about 3 ft wide, 7 ft long and 1 to 1.5 ft high, bare dark soil, with a tombstone or a simple stone at the head. Add recent touches: cut flowers, a cooking pot, a lantern or a toy left behind (this connects to the toy on the bed in the ruined houses). Count is for Mitchell to decide (see questions), suggestion 6 to 10.
- Mausoleum: small, a roughly 10 to 14 ft by 12 to 16 ft stone building with a door on the path side and a plain pitched or flat roof, in modern-era materials and the painted look. Interior and door are Mitchell's decision (see questions).
- Path: dirt or gravel strip about 4 to 5 ft wide, with a stone edge or a worn look, matching the existing gravel and worn-dirt roads.
- Landmarks: a sign or an arch at the gate, a bench near the mausoleum, and a couple of trees outside the fence if wanted.

## Assets that already exist (CB-assetslow library, CC0)

No tombstone, headstone, grave marker or mausoleum model exists. What is there and could be reused:
- fences: wooden fence, white picket fence and gates, metal fence and gates, drystone walls and capped columns, plaster walls with fenced tops, brick walls (corner, gate, pole variants).
- ruins/medieval: broken, whole and fallen columns, a column drum, a wall doorway, a cooking pot (also a house pot and restaurant pots).
- city: a plain cross model and low-poly cross.
- plants and trees: the usual set used around the crater.
So the fence, path edging, pots, a broken column or two and plain crosses can come from the library. The tombstones (several shapes), the fresh-grave mounds, the mausoleum and any gate sign are new work.

## What ChatGPT should deliver

1. A one-page layout plan with a labeled top-down sketch or ASCII plan, all sizes in feet, showing the fence line, the gate, the path, the old section, the fresh section, the mausoleum and any benches or trees.
2. A tombstone set: five to seven (5 to 7) distinct shapes for the old section (for example upright slab, rounded top, cross, low marker, leaning, cracked, toppled) and two to three (2 to 3) for the fresh section, with height, width and thickness in feet, plus weathering notes (moss, chips, lean).
3. The fresh-grave mound spec (size, soil colour, surface detail, objects left on it).
4. The mausoleum design: footprint, height, roof, door, materials, weathering, and whether the inside is enterable.
5. A paste-ready asset request list for Mitchell and his asset builder (Tactical Asset Forge, CB-assetslow), naming each model and texture needed, with sizes. Claude does not build textures.
6. A short optional set of examine texts (one line each) for a few stones, the mausoleum and the fresh graves. Quiet and respectful; no names unless Mitchell supplies them.
7. Placement rules Claude can follow in code: spacing, rows, lean limits, how the fresh block is placed, and what stays clear of the path.

## Constraints (standing rules, please respect)

- Test World only to begin with. No changes to the real game until Mitchell approves.
- No new bones or rig changes. Do not touch characters, ragdoll, quad physics or the terrain globally.
- Detail rule: medium detail for props and buildings (no blocky or low-poly stand-ins for new content), full detail only for characters.
- Modern-era materials for the mausoleum. Imperial units. Painted look to match the rest of the game.
- ChatGPT never edits the repo or any game setting. Mitchell passes the files to Claude.
- Keep it modest: about 80 to 120 objects is a sensible ceiling (the game targets about 30 fps on a laptop with an Adreno X1-45). Prefer repeating a few stone models with variation over many unique ones.

## Open questions for Mitchell (ChatGPT should ask these; none are answered in the game files)

1. How many fresh graves, and does the player know any of the people (the five survivors, Shela)? Any family markers?
2. Are the older graves from before the raid, from the first settlers or from the colony voyage? How old do they look?
3. Is the mausoleum for someone important (a founder, a leader) or a common place for the dead?
4. Can the player walk into the mausoleum? Should something be inside (a quiet scene, a note, a quest item)?
5. Do survivors visit the graveyard during their routines (for example Wren or Tobias at dusk)? Claude can add a visiting stop to a survivor's routine if so.
6. Any names, dates or short messages on the stones, or keep them unreadable?
