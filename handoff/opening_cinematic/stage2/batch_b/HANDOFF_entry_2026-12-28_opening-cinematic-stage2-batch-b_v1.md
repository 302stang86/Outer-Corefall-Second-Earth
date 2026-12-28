# HANDOFF — Outer Corefall opening cinematic Stage 2 Batch B v1
2026-12-28 · Test World opening preview only · Batch A passed by report · Batch B ready for field test.

## Delivery
Five new exterior color PNG textures, review sheet, mapping/installation note, CSV manifest and SHA256SUMS. All original reference files unchanged; no code, scene, repo, game settings, HUD, model, normal game or audio changes; no old file replacements. Created new painted RGB imagery from the supplied composition/layout references. Earth and Moon preserve exact existing alpha channel as requested. Claude alone installs and tests. Stop before Batch C.

## CURRENT FILES — Stage 2 opening cinematic (Batch B addition; Batch A remains approved unchanged)
Batch A manifest remains authoritative for A. The following lists new Batch B payloads; no other files are authorized. All image color data is sRGB; no readable text or logos on game textures. All checks use delivered bytes. Source role is a mapping suggestion, never an overwrite.

| File | Version | Bytes | Dimensions / format | SHA-256 | RGBA8 full mips MiB | Alpha / layout | Replaces | Proposed install path |
|---|---|---:|---|---|---:|---|---|---|
| textures/oc_outer_planet_v1.png | v1 | 5259958 | 2688×1512 PNG RGB | 4152a1a536d00234d87575ad0256de1355252de16502ccc8e857165b16e9f4a6 | 20.671 | RGB opaque; matches source; Non-tiled face/panel | None | assets/textures/outer/oc_outer_planet_v1.png |
| textures/oc_outer_earth_v1.png | v1 | 362215 | 512×512 PNG RGBA | d0d5537876df78404c1dcf729035e486ac6ae74d4dfa0d3644d0cb6f89ebf1e8 | 1.333 | 8-bit alpha identical to source (verified); Non-tiled face/panel | None | assets/textures/outer/oc_outer_earth_v1.png |
| textures/oc_outer_moon_v1.png | v1 | 70277 | 256×256 PNG RGBA | 16858500b4ebfe7aab81ab218bae55da6299c3831bd3587f25939e44e73e085e | 0.333 | 8-bit alpha identical to source (verified); Non-tiled face/panel | None | assets/textures/outer/oc_outer_moon_v1.png |
| textures/oc_outer_cliff_v1.png | v1 | 1803798 | 2080×780 PNG RGB | aaef5014a72f025dc1a7f21cc1b7a51bc50389b7a751efba2c79cc0c23e01264 | 8.251 | RGB opaque; matches source; Mirrored x/y and edge-equal (verified) | None | assets/textures/outer/oc_outer_cliff_v1.png |
| textures/oc_outer_grass_v1.png | v1 | 394365 | 920×340 PNG RGB | f31e65e6ec6842f59fc3b94f907248fed59b7b6087beba378c4a1c2c6b534f7e | 1.591 | RGB opaque; matches source; Mirrored x/y and edge-equal (verified) | None | assets/textures/outer/oc_outer_grass_v1.png |
| Outer_Corefall_Outer_Batch_B_Installation_v1.md | v1 | 8038 | N/A / UTF-8 | 0affa651d3ced0216fd9c5ebab046798704ae645d8121f34237f1becd6f97637 | 0 (not game) | N/A | None | handoff/opening_cinematic/stage2/batch_b/Outer_Corefall_Outer_Batch_B_Installation_v1.md |
| Outer_Corefall_Outer_Batch_B_Manifest_v1.csv | v1 | 1461 | N/A / UTF-8 | e826fc8d28caee2745cd3515b039c68554f0249c511b9b463255d481f8a4cdc9 | 0 (not game) | N/A | None | handoff/opening_cinematic/stage2/batch_b/Outer_Corefall_Outer_Batch_B_Manifest_v1.csv |
| Outer_Corefall_Outer_Batch_B_Review_v1.jpg | v1 | 539559 | 2052×950 JPEG review | 89190cb14f955fed94977290deec490420d7f443bb419627388bc900d458922f | 0 (not game) | N/A | None | handoff/opening_cinematic/stage2/batch_b/Outer_Corefall_Outer_Batch_B_Review_v1.jpg |

## Memory and validation
- 5 maps total 32.18 MiB RGBA8 with full mips; planet 20.67 MiB vs old 5.17 MiB (+15.50 MiB). Actual GPU memory/FPS untested. Optional fallback 1920×1080 (~10.55 MiB); original-size 1344×756 (~5.17 MiB), both to be made from new panel after approval if needed.
- Exact dimensions, modes, 8-bit disc alpha arrays and mirrored strip pixel symmetry were checked. Opposite strip edges match. Orbital panel does not tile. No original RGB returned.
- Planet RGB generated at 1672×941 and resampled to 2688×1512 delivery resolution; not native high-resolution detail. Cliff and grass quarter artwork resized to source quadrant extents and reflected; Earth/moon color art aligned to source disk bounds; mask copied exactly. Visual placement is approximate to reference in painted RGB, not geometric registration.
- Supplied reference planet has baked CCTV label; deliberately omitted, live game overlay remains as-is. No separate Earth/Moon baked into planet panel. New settlements/terrain details are visual only and may not match actual world geography or buildings; verify before use.
- In-game camera, strip stretching and actual 30 FPS target remain unverified. See installation note for same-hardware field test, revert if necessary, and return report plus Mitchell approval before Batch C. Voice hold unchanged.

SHA256SUMS.txt includes these payloads and this handoff, but not its own checksum.
