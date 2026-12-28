# OUTER COREFALL: SECOND EARTH
## Opening cinematic — Painted Frontier style bible v1
**December 28, 2026 · Mitchell · Test World only · STAGE 1 APPROVAL PACKAGE — not installation authorization**

### Source and decisions
Based on Claude's Opening_Crash_Scene_Stylization_Handoff_for_ChatGPT.md, the supplied 55.57-second recording, active Painted Frontier Art Direction v1, Painted Equipment Art Direction v1, the existing hull/prop texture handoff, and Mitchell's approved eleven preferences. The recording contains effectively silent audio; existing in-game audio inventory is not verified. The 90–120-second runtime is Claude's estimate depending on dialogue advance; do not retime from a recording.

Approved: modern subtly tinted color CCTV; mixed civilian contractor workwear with shared mission markings; used industrial survey shuttle; readable dark aftermath; realistic cinematic sound enhancement; voice all existing dialogue; subtle original score during descent and title only; violent realistic non-graphic crash; temporary muffled hearing, breathing and faint ringing; sparse existing yellow-lime veins plus violet atmospheric glow; minor camera framing corrections solely to remove obstruction. Preserve all other camera positions, movements, shot order, crew, seating, timings, dimensions, story and controls. No new scene or rescuer reveal. No game/asset/tool repository modifications by ChatGPT. Claude alone implements after Stage 2 approval; normal Start Game untouched.

## 1. Art direction
**Near-future civilian industrial transport, painted not photographic.** The scene should look as if the same people, materials and technology from the Act 1 settlement were transported aboard a working survey shuttle. Utility over spectacle. Paint broad three-value shapes and spare meaningful highlights; no global outlines, noisy photographic grunge, neon-covered surfaces, cartoon proportions, glossy plastic or copied media. Distinguish shapes at normal gameplay distance. Medium environment detail; keep characters' complete current GLBs, anatomy, rigs, clothing silhouettes and animations.
 
### Palette: 20 sRGB anchors
These are visual anchors, not mandated shader parameters or skin colors. Color grade modulates art; never bake the grade or directional cast shadows into textures.
| ID | Color | Hex | Primary role |
|---|---|---|---|
| P01 | Charcoal crevice | #30333D | Deep material shadow, rubber |
| P02 | Violet slate | #49546C | Cool indirect shadow |
| P03 | Steel blue | #64798A | Painted metal shade |
| P04 | Tarnished silver | #899DA4 | Aluminum, hull, frame |
| P05 | Pale silver | #C0C9C3 | Restrained bevel highlight |
| P06 | Warm composite | #C3B5A0 | Wall panels, cabinet, ceiling |
| P07 | Ceramic ivory | #D5CFC0 | Light walls, trim, typography |
| P08 | Rubber graphite | #303439 | Seals, floor edge, equipment |
| P09 | Sand cloth | #A89B82 | Bags, upholstery variation |
| P10 | Denim blue | #466B91 | Workwear |
| P11 | Workwear slate | #444851 | Uniform pieces, seats |
| P12 | Safety ochre | #C77B3C | Latches, markings, warning amber |
| P13 | Instrument blue | #65B5C9 | Display accent, title tint |
| P14 | Emergency crimson | #BD3039 | Red practical light |
| P15 | Deep emergency red | #6A2633 | Red indirect light |
| P16 | Violet atmosphere | #7957A3 | Descent horizon haze |
| P17 | Mineral lime | #B6D94B | Sparse E2 mineral veins |
| P18 | Mineral accent | #E1F18C | Small selected fissure highlights |
| P19 | Smoke gray | #797D84 | Smoke base/dust |
| P20 | Flash ivory | #FFF1D6 | Momentary crash flash/white spill |

### Five states
| State | Palette emphasis | Appearance and lighting rule |
|---|---|---|
| Calm cabin (01, 02, 04, 05) | P01–P13 | Warm cream ceiling practicals; cool charcoal recesses; readable faces. 65% midtone, 25% shadow, 10% highlighted areas as art guideline, not pixel quota. Keep light strip brightness modest; no glowing floor panels. |
| Descent (03 and porthole spill) | P02–05, P10, P16–18 | Curved dark silver E2 terrain, blue/violet atmosphere and sparse yellow-lime fissures, dark sky. E1 and moon distinct. Blue-violet reflected light through round ports only; no blanket magenta or green. |
| Alarm (06–07 start) | P01–05, P12, P14–15, P19 | Warm primary lighting flickers, then red emergency practicals dominate selected areas; keep some cool or neutral fill for silhouette. Amber instrument warning preceding full alarm. Slow readable pulses; not strobing. |
| Crash (07 peak) | P01–03, P12, P14–15, P19–20 | One short warm-white impact flash, red returns before signal loss if timing permits. Layer small warm sparks and debris; gray smoke; shake and restrained signal corruption tied to the crash event. No graphic injury or prolonged flashing. |
| Aftermath (08) | P01–05, P08, P14–15, P19–20 | Removed CCTV filter. Low red practicals with a little neutral localized spill; retain recognizable aisle, bodies and damaged surfaces. Smoke pockets not a full-screen gray blanket. Fade to black on the existing cue. |

## 2. Cabin layout and material rules
Existing cabin 10.5 ft wide (3.2 m), 7.9 ft high (2.4 m), passenger section 25.6 ft (7.8 m); four round portholes each side. Cockpit about 15.1 ft (4.6 m). Retain doors, seats, aisle, cargo, bench locations, pilot offset, current functional surfaces and prop dimensions. Left Lena / unmodeled player position / Dario; right Mae / Hale / Park / two empty seats. No player model during flight. Cargo case remains closed and strapped at rear, no explanatory labels or reveal.

| Element | Paint and visual construction |
|---|---|
| Wall panels / ceiling | Broad cream-gray composite sheets separated by modest slate seams. Slightly rounded painted bevels, sparse fastener marks and wear around real handles. Avoid wallpaper-like tiny repeating panels. |
| Grate and floor | Dark matte steel grating, readable grouped marks and pale abrasion, rubber border. Small recessed existing guide lights rather than glowing full floor squares. |
| Metal / hardware | Tarnished silver with blue-gray shading, pale selected edges, sparse warm dirt. No mirror chrome or baked directional shadows. Reuse previous approved hull/prop palette. |
| Seats | Slate fabric, broad soft folds and seams, sand accents as variation; restrained metal frame. No changes to seats or posture. |
| Doors | Existing exit/bulkhead geometry; pale composite, slate rubber perimeter, ochre latch marks at actual handle locations. No extra openings. |
| Rubber | Charcoal matte value group, subtle warmer worn contact patches. |
| Glass | Clear enough to read orbital views, broad muted blue reflection, no opaque neon circles. Avoid heavy real-time reflection effect. |
| Screen faces | Functional-looking blue/cyan and amber shapes, dark inactive area, no baked readable text; maintain actual instrument function. Do not add moving screen content at Stage 1. |
| Cargo | Graphite black case, broad bevel, pale strap contrast with dark sand canvas. Readable without a spotlight or revealing contents. |
| Crash wear | Broad soot at existing damaged panels, scratches, dent-like painted seams, restrained ash on crew materials; no new wounds or geometry, no extra fire. |

Crew: all six retain actual skin tones, hair, garments, body shapes and animation. Proposed material cues (verify actual fit with Claude): Hale dark slate/chalk trim, Park muted denim/ochre accent, Pilot steel-blue/sand trim, Lena sand/denim, Dario charcoal/silver, Mae warm taupe/slate. Shared small original unlettered mission motif: twin offset geometric rectangles in neutral pale silver/ochre, not a government faction badge. No new clothing mesh. Markings are concept placeholders and must fit available material regions; no identifying real names stamped on gear. No changes to actor stats, equipment systems, voices/dialogue text or animations. 

## 3. Camera/presentation
Modern color CCTV: tentative design target 10–15% neutral cool/olive tint rather than heavy green, 5–10% saturation reduction, fine single-pixel scanline pattern at very low opacity (2–4% starting point), low noise, no big grain. Hull camera almost untreated (0–3% grade); post-crash none. These are review targets, not engine-proven parameters. Retain timestamp E2 SPRING DAY 01 hh:mm:ss, blinking red REC and camera names (01 CABIN, 03 COCKPIT, 05 HULL PORT, 04 CARGO). At 1920×1080 concept proposal: camera label 22–24 px, time 16–18 px, REC 16–18 px; use a free monospace font such as locally verified DejaVu Sans Mono, pale ivory with dark backing. Subtitle 32–36 px, up to 2 lines, compact dark translucent panel and name tag with simple pale cyan edge, sans using locally verified free font, keep skip/advance behavior. Camera overlays should not include developer debug in release presentation. Normal game UI is out of scope. Title: OUTER COREFALL on one line, SECOND EARTH smaller below, warm ivory/silver with restrained instrument-blue accent. Keep title beat/fade timing, no extra line, animation or identity logo unless approved. Title artwork is a visual reference; build exact text in engine to avoid generated-text artifacts.

Minor camera correction permission: diagnose cockpit bright diagonal obstruction (specific cause unverified) first; fix its visibility/exposure/clipping where feasible; if necessary use the smallest position/framing correction that makes pilot visible. Do not replace shot or introduce camera cut. Any other framing change requires Mitchell approval. Preserve same CCTV/camera context, speed and timing. No added orbital cutaways or plot events.

## 4. Storyboard and continuity checks
Nine independent concept renders are review art, **not screenshots or geometry blueprints**. Keep actual scene authoritative where concept art differs. In particular character appearance/count, porthole count, seating, case location, geometry and camera placement in generated illustrations can differ; verify against current scene, never rebuild to match incidental generated geometry. Use these files to judge lighting, material contrast, atmosphere and composition only. Claude's source list and Mitchell's approved changes control.
| Beat | Camera / visual target | Acceptance |
|---|---|---|
| 01 | CAM 01 calm cabin | Readable people, bench rows, warm practicals, dark floor grate; no visible MC. |
| 02 | CAM 03 pilot | Pilot and console readable; diagonal obstruction gone. |
| 03 | CAM 05 hull | E2 curved rim, green veins + violet atmospheric edge, distant E1 and moon. No dialogue. |
| 04 | CAM 04 cargo | Black case strapped down, visible but unexplained. |
| 05 | CAM 01 dialogue | Hale and Park readable in existing seats, distinct clothing tones. |
| 06 | CAM 03 failure | First localized smoke and pilot warning, same cockpit. |
| 07 | CAM 01 crash | Red practicals, brief flash/tearing, non-graphic chaotic impact. |
| 08 | Floor perspective | Smoke layers, crew down, no CCTV, no newly revealed rescuer. |
| 09 | Black title | Readable 2-line typography with exact title. |

## 5. Performance and approval gate
Target steady 30 FPS / 33.3 ms frame budget on Mitchell's Qualcomm Adreno X1-45 Windows ARM laptop. Actual FPS and current scene resources not verified. Keep environment shared 512 or 1024 color atlases; reserve high-resolution 2688×1512 E2 panel for later approved stage. A single uncompressed RGBA8 1024 atlas with full mip chain costs ~5.33 MiB; 512 ~1.33 MiB; 2688×1512 ~20.67 MiB if full uncompressed mip chain (actual import/compression may vary). No normal/roughness/AO additions by default. Use broad painted contrast, existing functional material roles, minimal dynamic lights, existing shared emissive/particles with small count and alpha-overdraw control. Do not add a light to every screen or spark. No new shadows/global rendering passes as an assumption. Reuse existing approved hull and bag appearance where feasible. Future Stage 2 texture inventories, cost estimates per actual asset, file-level replacement mappings, overlay recipes, effects implementation and benchmark procedure follow approval. Do not import this storyboard as game textures. 
Test prior and revised on identical settings with same playback/advance sequence; compare frame times, 1% lows if available, draw calls and memory. Isolate Test World cutscene preview, preserve normal Start Game, original files and rollback path. No changes to saves, geometry, AI, controls, quests, equipment statistics or CB tool repos. Stop now for Mitchell to approve this look and sound plan or request changes.

### Illustration-specific cautions
In calm storyboard renders, clothing sometimes looks more coordinated than the intended mixed civilian contractor wardrobe; keep the existing garment shapes and the individual palette notes above. An illustrated headset, cap, new fastening detail, porthole/seat arrangement, or gesture is not permission to add that geometry or animation. Preserve existing character identities including actual faces. The floor-level aftermath has a large nearby foreground silhouette; keep the underlying camera action but improve visibility of wreckage as possible within that framing. The title design is a typography reference rather than authorization for new game branding. All CCTV labels and subtitles remain live overlays, deliberately not baked into concept art.
The pilot-warning illustration still includes a dark diagonal console edge; it demonstrates removal of the blinding emissive brightness rather than proving the actual framing is corrected. Claude must verify the face and controls are unobstructed during both cockpit shots. The actual source framing, not the illustrated angle, remains authoritative. 
