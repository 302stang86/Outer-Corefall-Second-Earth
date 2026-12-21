# Cut scenes

Scripts: scripts/cutscene.gd (the toolkit) and scripts/opening_scene.gd (the shuttle crash, Act 1 Scene 0).

A scene is a script that extends Cutscene and calls these, one after another, with `await`:

- `shot(pos, look, fov)` puts the camera at a spot looking at a point.
- `move(pos, look, seconds)` glides the camera to a new spot.
- `say("Name", "Line")` shows a subtitle with a name plate. It waits for reading time or a key press.
- `wait(seconds)`, `fade_to(alpha, seconds)`, `flash(color, seconds)`, `shake(amount, seconds)`, `spin(angle, seconds)`.
- `title_card("Text", seconds)`.

Space, E or a click moves to the next line. Enter skips the scene. Esc pauses.

Hale, Park and the pilot are placeholder figures. Put `hale.glb`, `park.glb` and `pilot.glb` in assets/models/ and they replace the figures.
The cabin is built 4000 m above the crater so it never mixes with the game world.
