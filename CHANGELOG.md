# Change history

## 0.9.0 · Capture and control

- Added seven capturable facilities, animated pumpjacks, ownership flags, capture progress and minimap symbols.
- Added barracks research, AI capture and defense orders, passive income, healing, grid bonuses, vision and refinery discounts. Cancellation refunds the original purchase price.
- Added mirrored facility placement to the workshop and persistent capture progress and payout timers to match saves.

## 0.8.0 · Operations

- Added three linked campaign missions, persistent unlocks, timed reinforcements and staged research.
- Added faction audio, vehicle and building details, two exclusive research steps per faction and reusable HQ abilities.
- Added bridge collapse and rerouting, persistent craters and burning wreckage.
- Added custom AI matches with up to eight commanders, alliances, opening funds, personalities and income victory.
- Added the mirrored battlefield workshop with undo, validation, playtesting and three shareable JSON slots.

## 0.7.0 · 12 December 2026

- Added a six-minute day, regional forecasts, moving mist, rain, snow, blowing sand, wet terrain highlights, vehicle lights and rotating searchlights.
- Added construction phases, cranes, factory shutters, vehicle rollouts, loading animations and supply hub conveyors.
- Added Grid tuning, Freight and Automation to the shared research tree, with visible equipment on upgraded facilities.

## 0.6.0 · 12 December 2026

- Right-click now issues orders by default. Left-click selects units and right-drag scrolls. Classic and Alternate remain available in Settings.
- Added animated waterfalls, shoreline shading, swaying foliage, drifting sand and worn road surfaces.
- Added shops, parked civilian cars, utility lines, bridge lighting and rail portals in Breakwater. Area impacts collapse scenic lots. Rubble persists in saves and leaves navigation intact.
- Animated wheels, tread links, infantry strides, suspension and helicopter tail rotors. Added hull scorch marks, biome-specific dust and more detailed wrecks.
- Added three detail presets that change zoom thresholds independently of display resolution and anti-aliasing.

## 0.5.0 · 12 December 2026

- Added seven game speeds from 0.5× to 2× in Settings and under the match clock. The selected speed persists across launches.
- Added classic left-click orders, right-drag scrolling, selection shortcuts and an alternate mouse scheme.
- Added six skirmish levels and a battlefield selector with route, HQ and resource previews. The original two levels keep their save indices.
- Added curved river courses, new road layouts and occupied settlement footprints. The minimap follows each landscape's colors and routes.
- Added snowy firs, broadleaf groves, farms, cargo cranes, timber and arch bridges, basalt pillars, field textures and moving cloud shadows. Limited the terrain cache to two maps.
- Added automated route, deployment and save tests for all maps and expanded the AI suite to 24 games.

## 0.4.2 · 12 December 2026

- Capped automatic interface enlargement at 1.5×, added 50% and 60% presets and expanded the camera and HUD to the whole window on 16:10 and ultrawide displays.
- Restored native rendering for all devices and added 2×, 4× and 8× MSAA, a VSync switch and a visible graphics device readout on the main menu. The default is 4× MSAA with VSync off and a 240 FPS limit.
- Cached sight masks and exploration history to reduce simulation spikes during large battles. Existing saves and interface percentages remain compatible.

## 0.4.1 · 12 December 2026

- Restored hardware rendering on Linux when the running NVIDIA module and system OpenGL library versions differ and a matching Flatpak runtime is present. Settings and F3 identify the active renderer.
- Batched particle rendering, cached reusable meshes across deployments and reduced 3D resolution during CPU fallback.
- Applied interface scale to tactical overlays and the entire command dock. Smaller sizes now expose more of the battlefield. Larger sizes use a responsive grid.

## 0.4.0 · 12 December 2026

- Added a persistent interface scale with seven presets, keyboard controls and responsive layouts for menus and in-game panels.
- Added a perspective camera with the classic orthographic option, selection framing, unit tracking, three saved views and adjustable pan response.
- Added four formations, directional previews, queued moves, route markers, acceleration, braking and group pace. Ground units reserve separate slots around obstacles.
- Added crossing, save continuity, scaling, camera and deployment tests.

## 0.3.0 · 12 December 2026

- Added zoom, rotation and tilt buttons to the menu preview and minimap. The camera now reaches 6.4×, supports a full orbit and accepts keyboard zoom and wheel modifiers. Saved games remember tilt.
- Added paneling, wheel hubs, treads, cockpit details, swept wings, landing skids, packs, vents, railings, roof equipment and a rotating curved dish.
- Rebuilt the mesas and palm canopies. Added pumping stations, bridge trusses, grass, reeds, smaller mineral shards, soil shading and moving foam.
- Divided landscape details into spatial batches. Reduced the cost of drawing distant surfaces and added checks for camera controls and save continuity.

## 0.2.0 · 12 December 2026

- Added cursor-centered zoom, middle-button panning, Shift speed boost, gradual edge scrolling, direct minimap dragging, separate zoom sensitivity, and a compass with a reset button.
- Moved mouse rotation to Shift + middle drag. R now resets zoom and heading together.
- Improved details on units and structures, layered cliffs, palms and marked river crossings. Added moving water and fading vehicle tracks.
- Cached minimap terrain and baked surface variation. Added camera tests and close-up screenshot checks.

## 0.1.0 · 12 December 2026

First playable desktop skirmish build.

- Added HQ destruction matches with finite deposits, supply hubs, production queues, research, placement, repair and salvage.
- Added three factions, two desert layouts, ten building types, ten mobile types including the hauler, and four upgrades.
- Added sight memory, a tactical map, selection groups, three difficulty levels and single-slot saves.
- Added procedural models, terrain shaders, dynamic shadows, original audio, settings, a field manual and performance diagnostics.
- Added automated scenarios, fixed-seed duels and desktop export presets.
