# E-bike assets v1 — TEST WORLD ONLY
Deliver to Claude. Do not overwrite project files before comparing existing names and making backups. Start with CLAUDE_HANDOFF_EBIKE_v1.md. Concept sheet and procedural hand-painted-style color textures are supplied; original GLB is not included. Use the existing bike model.

## Package
- 1 full-color concept board showing six approved colorways, plus 1 material-swatch sheet.
- 7 seamless 1024×1024 RGB PNG material textures.
- 22 original generated WAV clips (6 cyclic loops, 16 one-shots), including separate wind loop in place of the rejected horn. No horn or idle asset.
- Audio manifest with duration, peak, RMS, boundary check and SHA256; asset manifest for PNGs and handoff.
- Claude handoff describes integration, physics, recovery, audio mix and performance validation.

## Verification and limitations
Files were decoded and technically checked for format, dimensions, levels, loop endpoints and package integrity. Audio audition was not available in this session. Consequently treat the generated effects as Test World candidates, not audibly approved recordings; the pavement loop uses a short repeated active segment from the source and should be checked for repetition. Matching endpoint samples reduce seam clicks but do not by themselves prove a perceptually seamless loop. The game model, UVs, collisions, player rigs and actual project performance were not available, so nothing has been integrated or tested in Godot. Concept artwork is a style target; texture images are original procedural painterly materials, not literally hand-painted, and are not UV-baked. Validate before production.

Do not include development source reels, preview sound, private generation continuation data or existing game assets in runtime imports.
