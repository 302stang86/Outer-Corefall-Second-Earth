# Outer Corefall: Second Earth — Stage 2 Batch B
**2026-12-28 · v1 · Test World opening preview only · Field test required before Batch C**

## Authorization and boundaries
Claude reports Batch A passed Mitchell's field test. Batch B authorized for five new exterior color textures. No code, game settings, repository, mesh, gameplay, camera, timing, HUD, character, audio or normal Start Game modifications are included. Do not overwrite or remove originals. The five reference files in Batch_B_Reference_Textures.zip were inspected as composition, dimensions, alpha and layout references; they remain unchanged and are not included in the deliverable. RGB art is newly created, not a copy of reference RGB pixels. Earth and Moon retain the supplied alpha masks exactly as specifically requested. Stage 1 Painted Frontier direction and approved Stage 2 Batch A remain active: neutral steel/charcoal/violet shading, moss/sage floor, rare lime mineral veins, restrained violet atmospheric rim. No readable text, no logo or baked CCTV overlay (existing reference planet.jpg has camera overlay; new panel deliberately excludes it). Retain all existing in-engine live overlays.

## Map and proposed install (new paths only)
All assets are color PNGs in sRGB. No normal/roughness/AO/emissive mask, texture atlas or game script. Existing geometry and shader UVs are authoritative; this package does not authorize changing terrain/positions/scale/geometry or sky outside the isolated opening preview. Use new files only in that preview through Claude's approved isolated binding. Preserve previous textures and settings for rollback.

| Source role (do not overwrite) | New file | Pixels | Alpha | Purpose |
|---|---|---:|---|---|
| planet.jpg / orbital panel | oc_outer_planet_v1.png | 2688×1512 | RGB opaque, matches source | Painted E2 orbital view, many irregular steel crater bowls, mossy largest valley, subtle violet horizon, sparse lime veins. No tiling needed. Earth/Moon remain separately placed, not baked into this panel. Preserve camera extents. |
| earth.png / E1 sprite | oc_outer_earth_v1.png | 512×512 | RGBA, existing 8-bit alpha channel identical pixel-for-pixel | New painted Earth color disk, existing silhouette and feathered limb preserved. |
| moon.png / Moon sprite | oc_outer_moon_v1.png | 256×256 | RGBA, existing 8-bit alpha channel identical pixel-for-pixel | New painted lunar color disk, same transparency and existing visual scale. |
| cliff.png / crater wall strip | oc_outer_cliff_v1.png | 2080×780 | RGB opaque, matches source | New slate cliff painted in matching orientation, mirrored at horizontal and vertical centers just as existing source. |
| grass.png / crater floor strip | oc_outer_grass_v1.png | 920×340 | RGB opaque, matches source | New sage/olive floor and dark rocky edge painted in matching orientation and reflected in the source layout. |

Proposed destination: `assets/textures/outer/` with new filenames exactly as above, but confirm actual source maps in Claude's repo; source names are not overwritten. Keep E2 non-repeating, keep original texture repeat and mirroring shader behavior for strips, no new tiling assumptions. Use standard color import (sRGB), existing intended transparency for discs, original filtering/mip settings for first comparison. Preserve celestial billboard positioning, size and ordering. No additional glow lights or shader passes. Violet edge and lime veins are painted color values only; existing environment lighting remains unchanged. Exterior captures should not be saturated electric green. Do not use these opening textures on Test World crater terrain or normal gameplay sky.

## Memory and laptop performance
Per-file exact theoretical RGBA8 full mip-chain byte count (all dimensions halved, rounding down, until 1×1, 4 bytes/pixel). These are texture payload estimates, not measured GPU residency; actual Godot import compression, alignment, original texture residency, scene transition and driver vary. PNG disk bytes do not represent memory cost.

| Role | Full mip-chain bytes | MiB |
|---|---:|---:|
| E2 panel | 21,675,360 | 20.67 |
| E1 Earth | 1,398,100 | 1.33 |
| Moon | 349,524 | 0.33 |
| Cliff strip | 8,651,724 | 8.25 |
| Grass strip | 1,667,780 | 1.59 |
| Total Batch B | 33,742,488 | 32.18 |

E2 alone rises from ~5.17 MiB (1344×756 old RGBA8 mip estimate) to ~20.67 MiB: **+15.50 MiB, 4× area**, assuming comparable import. Other four dimensions unchanged, no extra texture roles. If all Batch A variants/motif plus B resident during the opening, theoretical total ~61.01 MiB (28.83+32.18), excluding originals and other assets. This is not a performance result. On the target Adreno X1-45 ARM laptop, large panel may be affordable but only Claude's field test determines 30 FPS.

If high-resolution panel causes frame spikes or memory pressure: optional 1920×1080 (same 16:9, ~10.55 MiB, saves ~10.13 MiB vs full size) or original 1344×756 (~5.17 MiB, saves ~15.50 MiB). Generate the fallback from the **new** painted panel only, not the original, and give it a new versioned filename if subsequently approved. No lower-resolution extra variant included in this five-file delivery. Prefer keeping one active panel resource rather than retaining both fallback and full resolution.

## Source alignment / review risks
- Both source cliff and grass were verified exactly mirrored horizontally and vertically by comparing pixel arrays. New quarter artwork is assembled into the same 2×2 reflection arrangement; the shared axis pixels and opposite outer edges therefore match exactly. The originals are not conventional flat top-down tiles. Keep their existing shader stretch/orientation and cliff/floor placement. This retains the source symmetry, not a claim of invisible repeated features in the actual 3D view.
- Planet composition and visible land/ridge framing are reinterpreted from the supplied reference, not geometric registration to every crater or rock. Generated painting has new visual details; original world map/terrain geometry is not changed. Claude verifies actual panel appearance and horizon position with camera 05 and descent.
- Earth/Moon are new RGB painted disks aligned to the existing sprite bounds; their exact 8-bit alpha masks have been copied without resizing alpha. Test silhouette edges under scene color grade; do not add halo effects.
- Image generation delivers concept-style art, not an exact render of the world. Any visual discontinuity with previously modeled terrain or existing shaders should be reported; do not move geometry to match the art.

## Field test and approval gate
1. Confirm Batch A pass and isolated Test World "Play opening" route. Retain source textures and rollback bindings. Do not modify gameplay sky.
2. Review camera 05 exterior approach with identical timing, camera extents, and lighting. Verify planet framing and rim orientation, no baked/doubled CCTV text, Earth/Moon silhouettes intact and separately positioned, actual live overlay unchanged.
3. Review atmospheric descent to rim/floor. Verify source-like 2×2 orientation and center axes, no strip flip/cropped horizons or brightness clipping; check for mirrored repeats, alpha fringes, stretched brushwork, color contrast. Confirm no unintended edge lines on the actual geometry.
4. Test at same resolution and quality on Mitchell's Adreno X1-45 Windows ARM laptop. Compare before/after minimum three runs if practical with same playback and advance sequence; capture median FPS, p95 frame time or 1% lows where available, frame spikes around orbital and descent shots, memory / texture residency, draw calls. 30 FPS target, not claimed.
5. Check skip, rewind/replay, finish and existing main game untouched. If visual or perf regression, revert only Test World preview binding; do not remove originals. Document whether lower-res panel is needed. Return PASS/PARTIAL/FAIL and screenshots, then await Mitchell's approval before Batch C. No audio, voice or overlay assets were produced in this batch.
