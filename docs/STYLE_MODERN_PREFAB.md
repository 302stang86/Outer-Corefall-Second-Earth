# Building style: modern prefabricated (all craters)

Decided Dec 30, 2026 (Mitchell): the settlements on this planet are built from premanufactured parts. New world, modern look, not an old-world look.

Exteriors
- Smooth satin composite, fibre-cement and precast panels with fine reveal joints. No brick, stucco, rusty corrugated or plank cladding.
- Roofs: standing seam or membrane in graphite or light grey.
- Doors and trim: light oak laminate and powder-coated graphite.
- Orrery Pit: the old painted tile names are swapped in one place (`MODERN` in scripts/tw_orrery_pit.gd). New craters reuse the same `prefab_*` tiles (assets/textures/orrery/orrery_painted_prefab_*).

Interiors
- Light resin floors, white ceiling tile with flush light panels, white and graphite fittings, one accent colour per shop.
- Equipped for what the place does: lit coolers, glass cases, tills with screens, stools and tables, pegboards, cubbies, gun rails, produce tables.
- Goods are mixed in size, colour and spacing (no repeating pattern) and drawn as two multimeshes per room.

Crater wall
- Every crater uses the Vespera wall (scripts/crater_wall.gd, 600 ft high). Boulders and spikes are placed relative to that crater's own foot and rim radius.
