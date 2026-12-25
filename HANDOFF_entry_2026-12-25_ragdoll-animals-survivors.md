# HANDOFF entry, 2026-12-25: ragdoll, wildlife, survivor routines, real game update

For ChatGPT. Reference only: ChatGPT does not edit the repo or any game setting. Claude installs, tests and commits.

## What now exists (all in the Test World; the real game also has everything except the ragdoll, see the end)

Ragdoll (scripts/tw_ragdoll.gd)
- Built at run time on each character's own skeleton (15 physical bones: hips, spine, chest, neck, head, both upper and lower arms, thighs, shins, feet). No model, rig or animation file was changed.
- The Main Character goes down: G key, a severe quad crash (thrown off), and about 4 in 10 wolf bites. Shela and survivors go down when thrown off or struck by the quad. Survivors can be knocked down by a wolf (never hurt).
- Bodies carry the speed they had (capped at about 27 mph), tumble over ground and buildings, do not collide with the quad they came from, settle, roll face down if they land on their back or side (at most two tries), then get up with the same get-up as the quad crashes (blended out of the real lying pose). Lie time is capped at 5 seconds.
- Safety net: if a bone ever gets more than about 8.5 ft from the hips, the ragdoll stops and the character stands where the hips are.
- The player's camera stays behind the body while down (never closer than about 6.5 ft).
- Known rough spots: knees and elbows can bend the wrong way; legs can dip into the ground; only shown on the Main Character, Shela and the five survivors so far.

Wildlife (scripts/tw_wildlife.gd, models fox_lod1.glb and wolf_lod1.glb)
- 10 rabbits, 6 deer, 4 dogs, 4 cats, 3 foxes, 2 wolves. All wander inside zones, run from the player (sooner when the player is on the quad), stop at buildings, fences, pond and crater wall, can be hit with weapons, can be hit by the quad (hurt or killed by speed), can be harvested (rabbit 1 raw meat, deer 3), and come back after 5 real minutes.
- Foxes hunt rabbits and avoid people. Wolves hunt rabbits and deer, attack the player within about 72 ft, bite 9 damage every 1.2 s, back off after 8 bites. A predator that kills rests 5 real minutes.
- Wolf zones are away from the main road. Wolves never go for the player on story ground (crash site and trail, Shela's farm, survivors' camp, pond, field, main road).
- Fox and wolf models are the draft (no fur) exports from the Creature Studio presets, about 35,000 triangles each.

Survivor routines (scripts/tw_npc_life.gd)
- Hollis works the field, Brenna mends yard fences, Tobias works the pond shore, Wren checks around camp, Cade (night lookout) keeps watch at three posts at night and rests by day.
- Now and then they gather at the camp middle and talk. In the evening everyone but Cade goes to their house gate and stays. A survivor runs home when a wolf is within about 85 ft. Shela is not part of this.
- They use their own Idle, Walk, Run, Interact, PickUp, Crouch and Talk clips.

Real game update
- Start Game, Continue and Load now build the same world as the Test World: relief ground, painted look and props, quad, wildlife, survivor routines, soft shadows. Test World is still in the menu. The ragdoll keys and triggers are Test World only.
- Rollback: GitHub branch before-real-game-upgrade.

## Asks for ChatGPT (art and design only)
1. Review the fox and wolf looks against the deer (fur, colouring, markings). Draft models have no fur.
2. Suggest a wolf bite or knock-down sound and a short yelp for a hit fox. Nothing for ragdoll impacts exists yet.
3. Rock props look dark blue and unfinished in the painted look: send a corrected texture set or colour notes.
4. Survivor chores: suggest one or two more per person (and props for them, such as a bucket, a hoe or a toolbox) if wanted.
5. A hurt, limping or lying-down look for a knocked-down animal is not made.

Not done: ragdoll for animals, wolves attacking survivors with damage (survivors never die), Act 3, Quest 2 extras.
