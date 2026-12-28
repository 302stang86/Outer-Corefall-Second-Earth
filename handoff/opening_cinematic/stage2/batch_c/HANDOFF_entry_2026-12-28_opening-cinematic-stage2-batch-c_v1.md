# HANDOFF — Outer Corefall opening cinematic Stage 2 Batch C v1
2026-12-28 · Test World opening only

Batch A passed Mitchell’s field test. Batch B is installed; its test is ongoing. Batch C is delivered in parallel by authorization. Claude alone applies the recipe and field-tests. No code, repo changes, game changes, audio, voices, timing, seats, shots, dialogue or controls provided or edited. No new game textures. Do not start Batch D.

## CURRENT FILES — new Batch C files only
A and B manifests remain authoritative for their batches; no replacement or re-delivery is intended. All new payloads below are version v1. Only fonts and associated notices are installable assets; the rest is reference or documentation.

| File | Bytes | Dimensions/format | SHA-256 | Role | Proposed path |
|---|---:|---|---|---|---|
| Outer_Corefall_Overlay_Batch_C_Installation_v1.md | 14267 | N/A  | 7e5b38fc6efe416196de4b230916534ceb421c7a85c8e3028600cf2f010644e0 | installation specification | do not import into game |
| Outer_Corefall_Overlay_Batch_C_Review_v1.jpg | 1059438 | 2036x1998 RGB | c4b313c69ead1fcd56781bc27a867d075574a5468d3acbff20759ae7d90f26a3 | reference only | do not import into game |
| fonts/DejaVuSans-Bold.ttf | 708920 | N/A  | a4c5bc453ca281d90ea079e596da7ae0dfeb5777497c29ec254e76d97ff6f890 | font | assets/fonts/opening_batch_c/DejaVuSans-Bold.ttf |
| fonts/DejaVuSans.ttf | 759720 | N/A  | 57f73e11f51999432bf7ab22ce55b6f945d5eca1bf824404cfa9ec2e3718c84e | font | assets/fonts/opening_batch_c/DejaVuSans.ttf |
| fonts/DejaVuSansMono.ttf | 343140 | N/A  | 54bf827eb99404e8f430c330ad30f063334f637eba0109b6a18d4f566a8e9dd8 | font | assets/fonts/opening_batch_c/DejaVuSansMono.ttf |
| fonts/DejaVu_License.txt | 3859 | N/A  | 63d3ba759d12804c5b31a9d5940d855c1820d1f5999e6b0872eb1c7ff045fbc9 | license | assets/fonts/opening_batch_c/DejaVu_License.txt |
| fonts/SpaceGrotesk_700Bold.ttf | 86516 | N/A  | 8fb63865c6afd083723dc1775548306b7751f20397bebcb79646032c598c81b9 | font | assets/fonts/opening_batch_c/SpaceGrotesk_700Bold.ttf |
| fonts/Space_Grotesk_OFL.txt | 4495 | N/A  | 564ce565c371c5e5bbf286006565a7c9aa55a9f56e7ca58d56e05d649dd61a72 | license | assets/fonts/opening_batch_c/Space_Grotesk_OFL.txt |
| review/oc_open_aftermath_reference_v1.png | 1820282 | 1920x1080 RGB | 1878cd9e4faedf68dae57d2c2684434c13a5c7e55e21f992314c52c6eaae8cb7 | reference only | do not import into game |
| review/oc_open_cabin_reference_v1.png | 2416108 | 1920x1080 RGB | ec9d3322a5ffec4f9f268a898094248a1bb1155dc07b23d56c2ac54390997e28 | reference only | do not import into game |
| review/oc_open_cockpit_reference_v1.png | 2412380 | 1920x1080 RGB | f9a143e706b3518bd35fefe7c2936bd64b720b06b22316335a13d3c6d4798d13 | reference only | do not import into game |
| review/oc_open_contrast_reference_v1.png | 17186 | 1920x1080 RGB | 3e9b9fe56fcb90681f8240c40e1c17c529ed1baa98ee7cdde9f592c2c80c5acf | reference only | do not import into game |
| review/oc_open_crash_reference_v1.png | 2365787 | 1920x1080 RGB | b1b96de7519312b635ee3f29c89d88e96cffe60591b2ae83391ecaa2c24e0463 | reference only | do not import into game |
| review/oc_open_hull_reference_v1.png | 2495733 | 1920x1080 RGB | 554cde1d327af7bcb93941ce5761a03f66f0e265d7fd798066f3935dfb1491e2 | reference only | do not import into game |
| review/oc_open_title_reference_v1.png | 27446 | 1920x1080 RGB | 238a1508b4de18fa73dd9a37f2c04986f523a46a86f70929fe4449357414fc1b | reference only | do not import into game |
| Outer_Corefall_Overlay_Batch_C_Manifest_v1.csv | 2636 | N/A  | 83e1daf187b1ba575d8adebe4e7fc863c716be2cc2022fb54b0c05a6a9171434 | manifest | do not import into game |

## Implementation and validation
- Four free font binaries and their notices are bundled, plus exact 1920×1080 CCTV/subtitle/title layout and color/size effect recipe. No runtime image imports. All text in-engine; abstract bars in previews are not dialogue.
- Reviewed the 6-view sheet and validated all image sizes/formats. The mockups are not live screenshots, and the crash source art has inherited colored artifacts not specified for production. Actual font import, rendering, timing and 30 FPS Adreno X1-45 performance remain untested. See installation note for cost estimates, fallback, profiler checks and field test gate.
- Existing particle counts, rates, scene timings and dialogue remain unchanged; Mitchell’s future rewritten/family-safe lines use same live layout.
- No Batch D, audio, voices or main world modifications. Return PASS/PARTIAL/FAIL with actual mappings, screenshots, frame timing, limitations, and mitigation before further work.

SHA256SUMS includes every package payload plus this handoff, excluding only itself. Manifest excludes itself, this handoff and checksum to avoid circular references.
