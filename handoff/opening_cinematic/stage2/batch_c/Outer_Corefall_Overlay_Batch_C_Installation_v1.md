# Outer Corefall | Opening cinematic — Stage 2, Batch C v1
**Test World only · December 28, 2026 · Design recipe, not code**

Batch A passed Mitchell's field test; Batch B is being field-tested. Batch C is independent of B's outcome. Use the existing opening scene and its existing signals. Do not replace the main game, change settings, shots, seats, timing, camera controls, dialogue, audio or voices. Do not add readable markings to screens, cargo or doors. Nothing here authorizes Batch D. Review images are reference only, not game textures. All text is live, including the title. This package creates only font files and reference/doc files; no source code or scene is supplied.

## 1. CCTV overlay (1920 × 1080 reference)
Use logical coordinates (top-left origin), uniformly scale by min(viewport width/1920, viewport height/1080), anchor within the cinematic viewport, and preserve its aspect ratio and bars. Scale fonts and margins together; validate smaller/letterboxed resolutions. Coordinates refer to top-left unless specified; vertically center glyphs within the stated line heights. The CCTV label appears only where an existing CCTV camera is used (no new labels on aftermath/title).

| Element | Position or dimensions (px) | Styling |
|---|---|---|
| Backing | x56 y44, 422 × 112, radius 4 | #14191D, 74% opacity; no blur |
| Camera | x72 y53, line 30 | 24 px DejaVu Sans Mono, #D5CFC0; existing name (e.g. CAM 01 CABIN, CAM 03 COCKPIT, CAM 05 HULL PORT, CAM 04 CARGO) |
| REC dot | center (80,96), radius 5 | #E15D60 (readable accent derived from alarm red), 600 ms on / 400 ms off, repeat every 1 s; use existing recording state; independent cosmetic blink, not cinematic timing |
| REC text | x94 y84, line 24 | 18 px Mono, #D5CFC0, stays visible while recording, only dot blinks |
| Live timestamp | x72 y117, line 24 | 18 px Mono, #C0C9C3; exact format `E2  SPRING  DAY 01 hh:mm:ss`, retain existing time source/clock, zero-pad |

Colors are sRGB values; respect engine color management. No solid black bars across the game image, analog/VHS distortion, heavy green wash, fake damaged lens or artificial vignette. Keep camera label, REC and timestamp above the post-process; subtitles and title never distorted.

### Grade
Use existing tint control 0–1: tint blends the desaturated source toward its component-wise cool grey-olive multiplied color (#A7B4AA as the multiplier, converted appropriately to the chosen working color space). For normalized sRGB reference: desaturate toward luminance by d; mix source with source × tint color by t. No exposure changes or new render pass. t=0 and d=0 preserve input. Scanlines are a fixed screen-space 1 px out of every 4 at 1080p; opacity is dark neutral #14191D; scale with output resolution and disable if aliasing. Noise is neutral zero-mean, deterministic screen-space variation with no new texture, +/- amplitude in normalized displayed RGB; refresh about 8 Hz, avoid temporal sparkle. Set all to zero for non-CCTV hero/aftermath/title images; for the hull only if it is currently CCTV use the minimal values. Emergency red remains dominant instead of tinting it green.

| Existing view | tint t | desaturation d | scanline alpha | noise amplitude |
|---|---:|---:|---:|---:|
| Cabin, cockpit, cargo, dialogue CCTV | 0.12 | 0.08 | 0.030 | ±0.006 |
| Hull CCTV | 0.025 | 0.02 | 0.012 | ±0.002 |
| Existing alarm/crash CCTV | 0.12 | 0.05 | 0.030 | ±0.006 |
| Aftermath, title, non-CCTV shots | 0 | 0 | 0 | 0 |

### Existing glitch amount (visual mapping only)
Use only existing glitch events; do not add, extend or re-time them. Horizontal strip displacement from the current frame, inside the existing grade pass if feasible. No previous-frame copy, no repeated bright flashes, no RGB separation or camera shake addition. Select strip sign deterministically per existing event, clamp source sample to the image. Interpolate max offset and strip height between rows; discrete bands rounded down, zero means none. Overlay text remains fixed. Leave existing loss-of-signal cut/black and crash flash timing untouched. If existing pass cannot support this cheaply, use existing glitch with lower strength and report the limitation.

| amount | max bands | band height px | max x offset px |
|---:|---:|---:|---:|
| 0.0 | 0 | 0 | 0 |
| 0.2 | 1 | 2–4 | 1 |
| 0.4 | 1 | 4–6 | 3 |
| 0.6 | 2 | 6–8 | 5 |
| 0.8 | 2 | 8–12 | 8 |
| 1.0 | 3 | 10–14 | 12 |

## 2. Live subtitle and speaker plate
Not a baked image; sample review bars are abstract capacity guides, never dialogue. Mitchell is rewriting the lines and their family-safe twins; both variants use the same layout. Do not change dialogue or timing. The bottom anchor is y1018 (62 px safe margin); x336, width 1248. For one line, height 70 (top y948); two lines, height 115 (top y903). Rounded corners 6 px, #14181C at 90% opacity; border #C0C9C3 at 20% (1 px). Text #FFF1D6, DejaVu Sans Regular 34 px, line height 45, left align with x364 and 28 px right padding, vertically center the line block. White-background worst-case backing is approximately #2C3033 so off-white remains clearly legible. No drop shadow needed. Wrap on words, up to two lines; start 34 px, allow 32 px minimum to fit. If still too long, flag the affected line for Mitchell to shorten, never silently truncate/rewrite/re-time it. Test regular and family-safe variants separately.

Speaker plate: x336, y = subtitle top minus 46, height 38; width based on measured name +24 px (min 120, target max 270; expand within subtitle width if required). #14181C at 94% opacity, 3 px left instrument-blue accent #65B5C9. Name live, DejaVu Sans Bold 22 px, #D5CFC0, x+12, centered vertically. Use the existing speaker metadata; no inferred or added speakers. Hide both plates when no line is active. Test over white hull, red alarm, dark aftermath. No obstruction of dialogue/menu controls; maintain their original behavior and visibility.

## 3. Title card — engine text only
Background #08090B. Title text exactly `OUTER COREFALL`, uppercase Space Grotesk Bold 156 px, tracking 8 px, #D5CFC0. Center visible glyph bounds at (960,474), maximum width 1640 px (reduce tracking then size if fallback requires). Horizontal rules y550: x400–870 and x1050–1520, 2 px #C0C9C3 at 55%; accent x880–1040 width 160, 4 px #65B5C9. Subtitle text exactly `SECOND EARTH`, DejaVu Sans Regular 48 px, tracking 12 px, #C0C9C3, glyph center (960,610). Do not add decorative words, logo, game controls, or additional subtitle. Keep original fade, duration, cut and skip. `review/oc_open_title_reference_v1.png` is a reference, not a full-screen game texture. Render the real live title in Godot.

## 4. Existing effects — colors and displayed sizes only
No new particles, emission counts/rates, lights, timing, behavior, textures, bloom, or sound. Values below are proposed displayed sizes in world meters (diameter unless otherwise specified; no change to collision or emitter locations). If a current effect is screen-space, keep its existing screen-space placement and use the stated color; preserve source size if adapting meters would alter behavior. Retain existing fade, opacity curves, blend mode, and performance settings.

| Existing effect | sRGB color | Visual size / application |
|---|---|---|
| Sparks | #FFF1D6 core, #C77B3C warm body | Width .015–.035 m; length .06–.14 m if existing streak supports it |
| Light smoke | #797D84 and #A3A7AB | .18–.45 m |
| Heavy smoke | #444851 and #5B5F69 | .40–.90 m |
| Existing crash flash | #FFF1D6 | Existing flash coverage / source extent unchanged; no new flash |
| Alarm red | #BD3039 direct, #6A2633 ambient/fill | Existing light source or panel footprint unchanged |
| Dust | #A89B82 and #C3B5A0 | .02–.06 m |

Use existing palette/particle material capabilities only. If only one color is supported, use first swatch. Never turn smoke into opaque fog or increase density; verify existing visibility and existing small particle counts. Preserve approved green veins / violet atmospheric glow from B.

## 5. Fonts and licenses
The exact unmodified static font files are included under `fonts/`. Use those first, no external download required. DejaVu Sans Mono, DejaVu Sans Regular, DejaVu Sans Bold: Bitstream Vera license (DejaVu changes public domain), bundled copyright/permission notice. Official distribution 2.37: https://github.com/dejavu-fonts/dejavu-fonts/releases/tag/version_2_37 ; direct ZIP: https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.zip ; license: https://dejavu-fonts.github.io/License.html . Extract corresponding TTF files. If Mono missing, use bundled DejaVu Sans Regular in fixed-width label/timestamp fields; if Regular missing, use Bold and measure wrapping; if Bold missing, use Regular. Space Grotesk Bold: SIL Open Font License 1.1, bundled static TTF from locally available font install. Upstream alternative direct Bold OTF: https://raw.githubusercontent.com/floriankarsten/space-grotesk/master/fonts/otf/SpaceGrotesk-Bold.otf ; source: https://github.com/floriankarsten/space-grotesk ; license: https://github.com/floriankarsten/space-grotesk/blob/master/OFL.txt . If unavailable, use DejaVu Sans Bold. Direct binary URLs not downloaded/verified in this session; bundled fonts are the verified local files. Keep license files with distribution, do not sell fonts by themselves. Verify font import and glyph support, no font substitution without a visual check.

## 6. Cost and performance (target 30 FPS, Adreno X1-45)
No benchmark claim; only Claude can run the actual scene. Use existing UI and existing effect/grade pass; no new draw-world objects or textures. Disk values exact for font binaries, GPU figures illustrative not guaranteed. A dynamic font atlas may allocate multiple pages per face/size; inspect actual memory and draws in Godot. Use on-demand glyphs and release opening-only resources when no longer needed, if existing lifecycle permits.

| Addition | Disk | Runtime cost / guardrail |
|---|---:|---|
| DejaVu Sans Mono | 343,140 B | CCTV 3 text labels; one initial 512² RGBA8 atlas would be 1 MiB |
| DejaVu Sans Regular | 759,720 B | Subtitle and title subline; may use separate size caches; 1 MiB per 512² page |
| DejaVu Sans Bold | 708,920 B | Name plate + fallback; 1 MiB per 512² page |
| Space Grotesk Bold | 86,516 B | Title only; 156 px glyphs may require a larger atlas or pages; 1 MiB per 512² or 4 MiB per 1024² page |
| CCTV labels, dot, backing | no new image | 3 text labels, backing and dot; batch simple UI where practical |
| Subtitle/nameplate | no new image | 2 live text labels, 2 backgrounds, 1 small rule, optional 1 border |
| Title | no new image | 2 live text labels, 3 rules, neutral background; not concurrent with CCTV |
| Grade / scanlines / noise / glitch | no new image | Reuse existing pass; one 1080p pass covers 2.074M pixels/frame (~62.2M/sec at 30 FPS); no added render target/pass. A new full-screen RGBA8 buffer would be 7.91 MiB, so do not add one |
| Effects recolor/size | no new image | No added count, rate, light or emitter; larger smoke increases overdraw, verify with profiler and choose lower end of range if needed |
| Licenses, review PNG/JPG, docs | manifest sizes | Reference/distribution only; zero runtime texture cost; never import preview images |

Total font binary disk 1,898,296 B (~1.81 MiB); initial illustrative four 512² RGBA8 pages = 4 MiB (actual cache may be larger; four 1024² pages = 16 MiB, not a prescribed allocation). Check renderer/batching, font atlas and worst-case overdraw; use no new full-screen post processes. Compare 30 FPS target (33.3 ms/frame), frame time and VRAM before/after on same hardware, resolution, camera path and settings; report median and p95 frame time, minimum observed FPS, draw calls, memory, stutters. If below target isolate grade/effects/text and report rather than silently changing unrelated quality settings.

## 7. Claude installation and field test
1. Verify SHA256SUMS, then copy only four fonts (and notices) into a new opening-specific Test World font location after checking for conflicts; maintain original assets. Proposed path `assets/fonts/opening_batch_c/` only, use project conventions if different. Do not drop preview JPG/PNG or docs into game resource imports. Map style to existing CCTV, text, title and effect parameters; no code supplied or installed by ChatGPT.
2. Capture before and after of each existing camera and title; verify seats, camera positions, controls, duration, timeline and all dialogue unchanged. Confirm REC blink and dynamic clock; no text on scenery. Check glitch amount 0 and 1 and actual event transition; no UI distortion. Compare alarm and aftermath brightness, title lettering and both subtitle line capacities, including family-safe once available. Check captions at 1080p and at laptop's native/resized/letterboxed viewport, safe margins and no clipping.
3. Check spark/smoke/dust coverage and existing count/rate unchanged; verify no added lights or textures. Test skip/replay, ending transition, performance with B installed if it passes. Compare with previous A/B build; if B fails, keep the diagnosis separate from C. Confirm B field-test result independently.
4. Report PASS/PARTIAL/FAIL, screenshots, frame-time measurements, actual mappings/import paths, any assumed settings or limitations and changed files. Stop after C for Mitchell's field test. Do not begin D, audio/voice, new dialogue, main world, or live game changes.

### Review-image limitations
The six storyboard-based mockups are composition demonstrations from the approved Stage 1 art, center-cropped to 16:9 for the 1080p review, not screenshots from the current build. The crash source illustration already contains some colored edge artifacts; these are not part of the new glitch recipe and must not be recreated. The hull review shows the overlay conditionally, only if the existing shot is CCTV. The static REC and sample timestamp simply illustrate placement and blink phases. The contrast reference uses a split white/dark background and abstract bars to verify panel coverage, not actual dialogue. These images do not authorize any camera/framing changes.
