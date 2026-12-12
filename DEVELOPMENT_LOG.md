# Development log

## 12 December 2026

1. Located Godot 4.7.2 and matching export templates in the local Flatpak installation. Used a temporary Xvfb server, an isolated Godot profile and Mesa software rendering because the sandbox exposed no graphics device.
2. Built the rules and tested early matches headlessly before completing player controls. Three initial matches reached HQ destruction. Game state stayed independent from scene nodes so the same rules could later drive automated tests and the playable build.
3. Built the low-poly mesh generator and custom HUD. Initial captures revealed washed-out terrain, reversed palm faces and shadow banding. Corrected winding, exposure and camera clipping. Replaced the shared Guard/Lancer identifier and tested Lancer training.
4. Implemented the production, combat and technology loops across three command styles. Initial AI economic logs showed production starving research. Added spending reserves and local drop-off expansion. Retuned faction bonuses using repeated matches. One intermediate balance run stalled beyond 15 minutes. Added separation for stopped units after a congested bridge test, then repeated the match suite.
5. Compared a scripted opening and an idle control. Easy initially defeated the scripted opening. Limited Easy to smaller waves, delayed technology and expansion, and made it the default. Preserved equal prices, faction rules and starting resources per difficulty.
6. Exported Linux and Windows x86-64 packages with embedded game data. Exercised Linux with dummy audio and software rendering. Separated audio shutdown from scene teardown after intermittent resource cleanup diagnostics.

## 0.2.0 camera and environment pass

Mouse zoom now preserves a ground point throughout interpolation. Panning uses projected mouse grabs and an integrated velocity curve for keyboard and edge input. The first close-up renders exposed riverbank geometry on the deck. Cleared it, added crossing lights and markings, and tied selection overlays to the displayed unit positions.

The first revised stress run measured 7.47 FPS on software rendering. A baked noise tile alone made little difference. Simplifying infantry and vehicle meshes at wide zoom raised the final run to 12.86 FPS. The previous release recorded 10.87 FPS on the same renderer. Treat the results as individual samples. Crowd size changes during combat and these tests do not represent hardware-accelerated graphics.

## 0.3.0 camera and model pass

Added zoom, rotation and tilt buttons to the skirmish and the main menu. The preview pivots around the command building. A mouse grab uses both axes for orbiting in the preview and while Shift or Alt is held in battle. The placement test now waits for the prior selection's camera movement to settle before calculating the screen coordinates of a fixed construction site.

Added three levels of ground unit detail, curved geometry for the animated dish, mechanical fittings, new aircraft profiles and ridgeline pumping stations. The first detailed 1080p software render stress run measured 8.22 FPS. Skipping small props and fine surface shading at strategic zoom raised the next run to 10.77 FPS. A subsequent screenshot review led to softer soil shading at that distance. The verification report records the final run.

## 0.4.0 camera, movement and high-DPI controls

The perspective lens changes its distance with zoom so the pivot retains its scale when switching projection. The first render showed that the longer distance removed shadows. Extending the directional shadow range restored them. Follow mode tracks the displayed group center and average height. Manual panning releases it.

Added formation assignment and a queue of movement legs. Bridge tests revealed that several blocked slots could collapse onto neighboring cells and later arrivals could push parked units away. The planner now reserves enough space around unobstructed positions before assigning alternatives. Parked members stay near their slots. The preview uses visible occupancy and known terrain.

Added persistent interface scaling. The HUD uses local panel transforms and applies the same transforms to its input rectangles. Large sizes use shorter menus and move the command tabs above the cards. The first large-size screenshot revealed a crowded formation icon, which now uses tighter spacing. Tested scale changes at 1080p and 4K and checked persistence in a separate graphical session.

## 0.4.1 GPU selection and full interface scaling

The application logs showed one hardware-accelerated launch followed by a failed GLX context and software rendering. The machine was running NVIDIA kernel module 595.99.02 with newer system libraries 595.112.07. Using an already installed matching Flatpak runtime restored the RTX GPU for this process. The Linux launch script applies this workaround only on a detected mismatch and leaves the operating system unchanged.

The renderer now shares immutable meshes across transitions and uses two instanced batches for particle colors and transforms. Software fallback keeps native text and reduces the 3D pixel count. The renderer is listed in Settings and F3. A cleanup warning during rapid automated captures led to using a wall-clock interval for audio shutdown.

The 75% interface previously left the command grid stretched to fill the screen. The dock now shrinks as a unit and leaves playable margins. Tactical indicators share the interface transform with positions converted from the projected viewport. The largest layouts use a four-column grid. Checked selectable targets, world anchors, letter sizes and 4K screenshots at multiple scales.

## 0.4.2 · Display sizing and frame pacing

The last two launches before the driver restart used llvmpipe. The earlier CPU path removed antialiasing and reduced 3D detail to 720p. After restart the NVIDIA module and userspace libraries both reported 595.112.07. A visible 1080p run of the previous release reached 59.1 FPS with synchronization and 370.0 FPS with it disabled. The two displays were operating at 240 and 60 Hz. The new defaults preserve 4× edge smoothing and let the game draw up to 240 frames per second.

The old 4K canvas applied a 2.4× multiplier before the user's scale. The new automatic multiplier stops at 1.5×. At a saved 75%, the 4K command dock now uses about 47% of the screen width. The display test sends simulated clicks through the window input transform after six resizes, including 16:10 and ultrawide layouts.

Cached visibility stamps preserve the old circle geometry and explored regions. All twelve seeded duels retained the previous finish ticks and winners. Desktop measurements and test limitations are in TEST_REPORT.md.

## 0.5.0 · Eight skirmish maps

The original two maps share a desert setting. Six additional regions use distinct ground materials, architecture, vegetation and crossing layouts. The menu presents a strategic preview before constructing the selected landscape. Two terrain entries stay cached to bound memory when browsing. A first visit can briefly pause the menu while geometry is built.

Early screenshots revealed dark speckles left by distant, culled pebbles and houses overlapping roads. Reduced small ambient stains, repositioned the affected sites, trimmed new approach roads to their junctions and changed wooded mesas to sloping terrain. The battlefield remains stylized. Match rules and navigation still use the flat playable plane.
