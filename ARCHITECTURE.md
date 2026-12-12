# Architecture

## Runtime

The main scene creates a camera, world, audio mixer and canvas overlay. A fixed-step accumulator in `scripts/main.gd` runs `simulation.gd` at 10 Hz. Presentation interpolates the last two positions. Pausing stops the accumulator. Neither combat nor movement reads from meshes, camera or audio. A RefCounted simulation can run directly from a SceneTree test.

| Module | Responsibility |
| --- | --- |
| simulation | Entities keyed by increasing IDs, orders, spawning, sight, construction validation, spatial buckets, state transitions |
| formation | Directional layouts, relative slot assignment and terrain-aware destination reservations |
| navigation | 112-unit battlefield, terrain and building occupancy, AStarGrid2D costs and reachable endpoints |
| economy | Power and production, finite seams, timed loading, hauler trips, repair and research |
| combat | Visibility and class filters, cooldowns, delayed hits, splash, multipliers, kills |
| commander | Scheduled analysis, base planning, expansion, research, production and operations |
| storage | Versioned Variant snapshot, temporary-file replacement and restoration |
| view, main, hud | Camera transforms, input dispatch, selection, menu flow, 1600 × 900 logical canvas |
| geometry, models, fabrication, landscape, world | Procedural surfaces, cached team meshes, materials, animated attachments, transient effects |
| sound | Pooled players, WAV overrides and gain control |

A tick refreshes dirty power and production indexes, updates vision every third tick, schedules AI commanders on different phases, partitions units into eight-unit cells, advances actors and resolves shots. A structure can change occupancy immediately. Route caches invalidate on a map revision or a moved destination. Local steering adjusts each step, with a second separation pass for stationary combat units. The ground is planar and uses circular clearance approximations. Aerial movement ignores the grid. Shots do not raycast against scenery.

Each team's R8 image records unexplored, explored and currently visible areas. The player's image drives the fog shader and minimap. Contacts require current sight. The map explicitly discloses all starting HQ positions and seam locations. Scenery and terrain remain faintly visible through fog.

## Data and persistence

- `resources/catalog.json` holds product and research definitions, queue options, costs, prerequisites and combat classes. Time is in seconds except attack cooldowns, which are in ticks.
- `resources/balance.json` supplies faction coefficients and matchup multipliers. Some special rules and difficulty timings live in code.
- `maps/basins.json` defines each region's palette, light, river bend, road alignment, crossings, seams, hills and settlement footprints. Seams, hills and sites mirror around the map center. Map indices are part of the save format. Append new entries to preserve references.
- `user://skirmish.ch` stores the simulation, seeded random generator state, AI memory, fog, path state, shots and camera. Restoring regenerates the obstacle grid. UI selection, hotkey groups, mixer playback and transient effects reset. No cross-version migration is promised.

## Strategic provider

Each commander exposes an optional `provider: Callable`. It receives a copy of observations and planning memory, current credits and army size. It can return a Dictionary containing a Vector2 objective and integer rally_size, bounded by the commander. Returning an empty dictionary leaves the conventional plan in place.

A future local or remote adapter should asynchronously cache a validated recommendation, poll that cache from this callback and record accepted recommendations with their tick. Keep network traffic and model inference out of the tick loop. No model or service is connected. The standard AI handles legal actions, production costs and fog-limited contact checks.

## Reproducibility and scale

Simulation and visual randomness are separate. Tests use seed 1729 or a logged offset. Player actions currently execute directly between ticks. A future network mode would need a tick-indexed command queue, ownership checks, a canonical order, snapshot hashes and cross-platform arithmetic validation. Current determinism is tested within one engine build.

Meshes are shared per model and livery. The landscape uses one ground mesh and 24-unit spatial batches of scenery. Small ground props are grouped separately for distance culling. Up to 450 particles share two MultiMesh batches for shaded and emissive effects. Terrain meshes and baked soil shading are cached for the two most recently built landscapes, with per-match fog and materials. Wreckage expires after 19 seconds. The performance overlay reports frame rate, latest simulation time, entity and effect counts, shots and draw calls. Main lifecycle events are logged as JSON.

## Camera and surface detail

The camera integrates a screen-space velocity using exponential damping. Ground movement compensates for pitch and heading. Wheel steps accumulate logarithmically. The camera samples the cursor's ground intersection before and after each interpolated zoom step, then translates by the difference within the permitted map bounds. Middle-drag compares successive ground intersections directly. The HUD uses the displayed unit positions to avoid 10 Hz jumps in selection indicators.

Static minimap colors are cached per match. Changed sight cells update the texture. A pooled MultiMesh holds up to 512 fading track segments and the track shader checks the sight texture. The ground, road and water shader samples a deterministic packed noise tile. To regenerate it, run `godot --headless -s tools/sand.gd` and reimport assets. The game loads the baked texture directly.

The camera stores heading and a manual tilt offset. Its vertical span at the pivot is 5–76 in play and 5–38 in the menu preview. The perspective lens varies from 27° close up to 11° at wide zoom. Its distance follows the pivot span divided by twice the tangent of half the vertical field of view. The preview uses a screen-space offset to keep the HQ to the right of the menu as it turns. Saved camera arrays without a fourth field restore with zero tilt offset.

Ground units omit fine fittings above a span of 36 and regain them below 34. Combat units switch to simplified silhouettes above 42 and return below 39. That second transition also hides small ground props and skips fine surface shading. The gaps prevent repeated switches near each threshold. These presentation changes leave pathfinding and simulation rules intact.

## Orders and display scaling

The formation planner rotates local offsets toward the destination. It matches members by relative position and reserves space for the ground units before relocating obstructed slots. Previews ignore unseen structures. The active leg stores the shared pace and arrival direction. Further legs sit in each unit's waypoint array until the previous leg finishes. The pathfinder drops intermediate collinear cells. A changed occupancy revision forces a fresh path. Older saves receive empty queues and default movement fields.

Godot expands the 1600 × 900 reference canvas to cover the window. The camera, edge scrolling, pointer positions and projected HUD anchors share that canvas. The pixel scale of the interface is the user percentage times the smaller of the canvas stretch and the display density. The latter uses DPI in quarter steps, accounts for the OS scale and stays between 1× and 1.5×. Dividing by the stretch before drawing prevents a second enlargement. Window resizes and monitor changes refresh this transform independently of camera zoom. Hit rectangles and minimap navigation use the same transform as the visible controls.

The viewport renders 3D at full resolution with 4× MSAA by default. The graphics panel can change the sample count and VSync at runtime. Software rendering raises a warning in the menu. The GPU and CPU paths share the same image quality settings.

Each simulation caches a circular mask for each sight radius. Two masked copies per entity mark current visibility and permanent exploration. Each sight update starts from exploration history. Restoring a save rebuilds that history from the existing 8-bit sight data, preserving the save format.

## Landscapes

Navigation samples the river centerline at each row. Crossings flatten the curve under the decks. Ground meshes, water shading, site checks, tracks, road weights and minimap display use the same course. The selector loads just the map geometry for its diagrams and skips building navigation grids. Clicking a card generates that region in the live menu. Settlements use circular occupancy like hills. Decorative trees sway in the vertex shader. Destructible lots have intact and ruined meshes. The simulation saves collapsed lot indices and keeps the original navigation footprint. The walkable plane remains level.

The landscape builder bakes separate batches for distant silhouettes and close detail. It creates ridged sandstone, rounded wooded slopes, snow caps, shore rocks and basalt pillars. The scenery builder supplies branching deciduous trees, firs, cottages, yard clutter, silos, cargo stacks, gantry cranes and timber or arch bridges. The terrain shader mixes a second soil color, ground cover, field boundaries, concrete seams, animated water and cloud shadows. The simulation uses its own RNG independently of the visual generators.

Geometry reserves UV.x for joint IDs and UV.y for wheel pivots, stride signs, tread offsets and wind weights. Each unit shares cached meshes and has a material that stores travel, stride, damage and suspension. Animation uses match time. Detail presets adjust the thresholds for switching meshes and hiding small scenery while preserving resolution and MSAA.

## Climate and industry

Climate derives local time, sun direction and the regional forecast from the simulation tick plus the interpolation fraction. It publishes darkness, wetness, weather strength and time through the sky_state shader global. One instanced precipitation layer and a moving haze layer sit behind the HUD. Wet surfaces use specular highlights and a sky approximation. The four projected lights are pooled and limited to visible entities.

Industrial prerequisites refer to completed research IDs. The simulation computes effective power, vehicle capacity and production duration for both teams. Factory exits and supply deliveries carry tick stamps in the existing entity save data. The renderer uses them to animate shutters, vehicle rollouts and parcels without advancing game state.

## Operations

The optional simulation settings dictionary selects the campaign, Frontier arena or a sandbox map. Starts are instance data. Alliances use alternating commander indices and share vision while orders remain owner-specific. A commander drops out on HQ loss. Losing the human HQ ends play immediately. Save data embeds the scenario options, bot states, fog images, ability timers, eliminated sides, bridge hits and terrain scars. Original duel saves fall back to their existing two-team data.

The workshop uses the navigation preview for the river profile. Before deployment the editor checks HQ clearances and complete routes to ore and the opposing start. The landscape cache includes the region and start positions. Bridge meshes are separate from ground batches so collapse can remove a deck while the grid revision reroutes ground traffic.

## Facilities

The simulation creates facilities after deploying the starting armies. Neutral structures use side -1. They occupy the navigation grid, provide no sight or team benefits and are excluded from automatic targeting. A capture changes ownership on the existing entity. Its operator ID, progress, first-claim flag and next payout tick are stored alongside normal entity state. The economy refreshes ownership bonuses on the next tick. Each production queue records paid prices so a later refinery transfer cannot change the refund.
