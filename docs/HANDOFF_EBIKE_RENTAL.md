# Handoff: e-bike rental rules and suggestions
Date: Wednesday 2026-12-30. For another chat working on Outer Corefall: Second Earth.
Repo: 302stang86/Outer-Corefall-Second-Earth, branch first-slice.

Status: rules given by Mitchell. Nothing below is built yet. The suggestions and questions are NOT approved.

## Mitchell's rules (his words, grouped)
Renting
- The e-bike can only be used if rented.
- Renting in one crater does not carry over to another crater.
- If the player leaves a crater where an e-bike was rented, the rental agreement starts over when the player returns.
- The main character (MC) and Shela both receive an e-bike when rented.

Parking
- There are multiple points spread around the city with 2-4 e-bikes parked.
- Once rented, the MC and Shela can use any e-bike in the city.
- If the MC and Shela dismount, the e-bike stays until the player returns.
- If the player interacts with a different e-bike, the previous e-bikes respawn to their original location.

Shela
- When the MC mounts an e-bike, Shela finds the closest e-bike, mounts it and follows the MC.
- Shela can always catch up to the MC.
- If the MC gets out of range, Shela and her e-bike refresh or spawn within range, so the MC does not lose her while traveling.

Mitchell then asked: "ask and suggest".

## Claude's questions and suggestions (waiting for Mitchell)
1. Price and length: 25 GP2 (game money), paid once, good until the player leaves that crater.
2. Where to rent: a small rental terminal at each parking point. It is a new object, so it needs styling before it goes into the real game.
3. Which craters: Orrery Pit with 5 points of 3 bikes, plus 1 point by the shed in Vespera Basin. These would replace the six free bikes.
4. Before Shela joins as companion: only the MC gets a bike, at the same price.
5. Getting off: Shela parks beside the MC and follows on foot, then remounts the same bike. If the MC switches bikes, both old ones return to their spots and she takes the one nearest the new one.
6. Catching up: her bike runs slightly faster than the MC's. If she is more than 100 feet behind, she and her bike reappear about 30 feet behind the MC, out of camera view.
7. Saving: the rental and both parked bikes are saved while the player stays in that crater.

Optional: show rental points on the mini map after the player has walked past them. Hold the crash and ragdoll rework until following works.

## What exists now
- The e-bike is rideable by the MC only: scripts/tw_ebike.gd. Six colour designs, black base.
- One speed, 7 m/s (about 16 mph). Running is 5 m/s. The quad's normal speed is about 9.4 m/s.
- Six free bikes are parked by the shed in Vespera Basin, in the real game and the Test World (`_Ebike.spawn_row` in `_apply_world_upgrades`, scripts/main.gd).
- Painted textures and sounds from ChatGPT are installed (handoff/ebike/chatgpt_v1/).
- There is no rental, no Shela riding and no parking points yet.
- Craters in the game: vespera (Vespera Basin) and orrery (Orrery Pit), listed in scripts/tw_ship.gd. Crater travel is only set up from the Test World so far.
- Money: GP2 is held in main.inventory["gp2"].
- Shela following on foot: scripts/npc.gd `follow_target`; she already teleports to the player beyond 30 m. She follows only after the flag shela_companion is set (main.gd `_shela_follow`).
- Shela already rides as a quad passenger (scripts/tw_quad.gd, scripts/ride_pose.gd). Riding her own bike is new.

## Not decided
ChatGPT's handling and crash rework (suspension, wheelies, ejection and ragdoll, righting a fallen bike, speedometer, lower-detail models) is not built and Mitchell has not asked Claude for it: handoff/ebike/chatgpt_v1/CLAUDE_HANDOFF_EBIKE_v1.md.

## Repo rules to keep
- Only Claude commits code. ChatGPT makes plans and image, texture and audio files only.
- New objects go into the Test World first and into the real game once stylized.
