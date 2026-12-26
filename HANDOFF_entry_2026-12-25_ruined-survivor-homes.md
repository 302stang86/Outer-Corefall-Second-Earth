# HANDOFF entry, 2026-12-25: the ruined homes (destroyed in the raid), layout and description

For ChatGPT. Reference only: ChatGPT does not edit the repo or any game setting. Claude installs, tests and commits. Anything ChatGPT designs from this goes into the Test World first and reaches the real game only after Mitchell approves.

## Read this first: what the game files say and what they do not

Confirmed in the game files:
- The survivors' camp (Vespera Basin, about 500 ft east and 900 ft south of the crater center) has three lived-in houses (A, B, C). Those are NOT destroyed. See "The intact camp houses" at the end, for contrast only.
- The destroyed homes are the ruined houses in the east of the basin, between the main road and the crater's east side. Shela points the player there ("try the ruined houses to the east"). They are built as one cluster of broken walls plus three small furnished scenes.
- The repair shop is described as locked up "since the raid" (Shela's line). It is intact but shuttered, so it is not one of the destroyed homes.

Not in the game files (Mitchell has to supply these before anything story-specific is drawn):
- Who lived in each ruined home, how many homes there were, and what the raid was (who, when, how it ended).
- Whether any of the five current survivors (Hollis, Brenna, Tobias, Wren, Cade) lost a home here.
- Whether each home should have a named owner or family.
Questions for Mitchell are listed at the end. Please do not invent names, owners or events in the design; mark them "to be confirmed".

## Where it is (feet unless noted; X east, Z south, crater center 0,0)

- Ruins zone: x 230 to 550, z 120 to 320 (about 320 ft by 200 ft), on the east side of the floor.
- Ruins road (worn dirt): from the main road at (-50, 300) to (250, 250) to (450, 150). It ends inside the ruins.
- The ruins sit on flat ground (the Test World relief keeps the rectangle x 220 to 580, z 110 to 350 flat).
- About 600 ft north of the survivors' camp at (500, 900). Hidden cache "Search behind the wall" at (562, 338), seeds.
- Nothing else lives there: no survivors, no wildlife zone of its own.

## What is built, piece by piece (meters, from the game code)

A. Scattered broken walls (seven (7) pairs)
- Each pair is two (2) wall pieces forming a loose corner:
  - Long wall: 5.0 m long, 0.3 m thick, 1.0 to 2.8 m tall (random per pair).
  - Short wall: 4.0 m long, 0.3 m thick, 0.8 to 2.3 m tall, placed 2 m east and 2 m south of the long wall and turned a quarter turn.
- The whole pair is rotated a random angle.
- Position of each pair is random inside the ruins zone (fixed seed, so it is the same every run).
- Colour: dusty tan-brown (0.38, 0.33, 0.28). Textured with the "ruin wall" textures (tw_ruin_wall_a and tw_ruin_wall_b, alternating).
- They are solid (the player and quad collide with them). No roofs, no floors, no doors, no windows, no foundations.
- Read as: the lower parts of exterior walls that were knocked or burnt down. The seven corners do not yet read as seven distinct houses.

B. Three small furnished scenes (the story props)
Each scene is one corner room: a low back wall (4.5 m long, 1.2 m tall, 0.25 m thick) and a low side wall (4.0 m long, 1.0 m tall, 0.25 m thick) at the left. They sit at the first three of these spots that clear the random walls by at least 22 ft and each other by at least 40 ft: (300,150), (360,280), (430,200), (500,300), (270,300), (540,150), (330,220), (470,250). The scenes are turned slightly from each other (about 0, 63 and 126 degrees).

1. The bed room. A small wooden bed 1.9 m by 0.9 m, a plain pale blanket on it, and a small red toy on the pillow. Examine text: "A small bed, still made. A toy rests on the pillow, as if it is waiting." Meaning: a child's room, left as it was.
2. The dinner room. A wooden table 1.8 m by 1.0 m, 0.75 m tall, four (4) plates set on it, and a small box tipped over beside it (a chair or crate on its side). Examine text: "A table set for dinner. The food is long gone, but nobody cleared the plates." Meaning: the raid came during a meal.
3. The door yard. A front door (1.0 m by 2.1 m) lying flat on the ground, and a bare door frame post (2.0 m tall) standing slightly tilted beside it. Examine text: "The front door lies in the yard, kicked off its hinges." Meaning: the attackers forced the house open.

Nothing else is in the scenes: no ash, scorch, bullet or blade marks, bodies, blood, belongings or debris, no fence or yard, no plants or paths. The Test World gives them the painted ruin-wall and furniture textures, nothing more.

## Layout summary (plan view, not to scale)

```
                    north
   main road ........|........
      \              |
       \   ruins road (worn dirt) ----> (450,150)
        \          ______________________________
         (-50,300)|  x230..550  z120..320        |
                  |  [broken wall corners x7]    |
                  |  [bed room] [dinner] [door]  |
                  |______________________________|
                                 cache (562,338)
                    south  (camp at 500,900, about 600 ft further south)
```

## What the player sees and does there

- Walks in along the ruins road, sees low wall corners in dusty tan, three little furnished corners.
- Three "Examine" prompts, one per scene (text above). No fighting, no loot except the hidden seed cache.
- Shela sends the player here for a plank and bolts, which gives the place a purpose.
- Mood: quiet and sad, not frightening. Mitchell has not asked for gore or danger here.

## Known gaps ChatGPT can help with (design only, Test World first)

1. The seven wall pairs do not read as seven separate houses. A clearer plan (for example four to six lots, each with a footprint, a doorway gap, a chimney or stove base, and a yard edge) would help.
2. No sign of the raid itself beyond the kicked door: no scorch, no fallen roof beams, no scattered belongings, no tracks. Needs a restrained list of small additions (scorch marks, ash patches, a broken window frame, a spilled crate, a cold fire pit).
3. No signs of who lived there: no names, family marks, garden beds, laundry line or toys beyond the one on the bed.
4. Ground: the dirt around each lot is the same as the rest of the floor. A worn yard patch, burnt grass or foundation outline would help.
5. Wall texture variation (soot streaks, collapsed edge, exposed framing).
Keep: detail level medium for props (no blocky stand-ins), modern-era materials, imperial units in notes, and no new bones or rig changes. Any art asset needed should be requested from Mitchell as a paste-ready list (Claude does not make textures).

## The intact camp houses (for contrast and scale only)

The survivors' camp is at (500, 900). Each house is a generated building model with a fenced yard and a south-facing front door. Doors stay shut.
- House A: 13.41 m by 9.14 m, door south at x +4.40, at camp +(-120, 60). Hollis and Tobias go home to its gate.
- House B: 12.19 m by 10.36 m, door south at x +0.60, at camp +(0, 110). Brenna and Cade go home to its gate.
- House C: 14.02 m by 9.75 m, door south at x -1.90, at camp +(120, 65). Wren goes home to its gate.
The ruined homes should look like they once matched these (same era, similar size).

## Questions for Mitchell (ChatGPT should ask these, not assume)

1. How many homes were destroyed, and whose were they? Any link to the five current survivors?
2. What was the raid (who attacked, when, and how long ago in game time)? Did anyone die or get taken?
3. How burnt or broken should the homes look: knocked-down walls only, or fire damage too?
4. Should the player find more story items there (a note, a photo, a name on a door), or keep it quiet?
5. Is the repair shop part of this story (the raid hit it too, locked since)?
