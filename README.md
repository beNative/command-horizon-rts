# COMMAND HORIZON · 0.9.0

A single-player, 3D base-building RTS for Windows and Linux. Win by destroying the opposing command HQ. You lose when yours falls.

## Capture an oil derrick

Build a **Barracks** and research **Capture Building** in Orders. Select a Ranger or Lancer and right-click a visible facility. Classic controls use left-click. If you select a group, one infantry unit carries out the order. The unit must stay in range for ten uninterrupted seconds. Moving it away or losing it resets progress. After capture, the unit guards the site.

Minimap symbols mark facility locations. Gold indicates neutral or unseen ownership, mint indicates friendly ownership and red indicates hostile ownership. Select a captured site to toggle paid repairs. You cannot sell a captured building. Damaged facilities can be destroyed. Capturing a site transfers its benefits, with a new payout timer for the next owner.

| Symbol | Facility | Benefit |
| --- | --- | --- |
| $ | Oil Derrick | 1,000 credits on the first capture only, then 200 every 12 seconds |
| % | Oil Refinery | 10% discount on new Motor works orders |
| + | Hospital | Infantry regain 2 HP per second |
| R | Repair Bay | Ground vehicles regain 4 HP per second |
| P | Power Station | 30 power |
| V | Radar Station | Vision over a 30-tile radius before faction modifiers |
| S | Supply Depot | 650 credits every 45 seconds |

Income and power stack per facility. Discounts and healing apply once per type. Payouts count toward income objectives. Timers use match time. Older saves keep their original battlefield, so start a fresh match for the new sites.

In the workshop, click **Oil Derrick** to select the facility brush. Click the same button again to cycle through types. Place a mirrored pair on clear ground away from roads, ore and HQs. Placing any pairs replaces automatic placement. With no manual pairs, the game searches for open sites when you launch the map.

## Operations

Choose **Campaign / Skirmish / Editor** on the main menu. The regular Deploy button still starts a duel. Pick your faction, opposition difficulty and biome before opening Operations.

- **Campaign** follows a relief convoy from Alder Valley across Frostline Pass to Breakwater. Deliver 3,000 credits, hold HQ for three minutes, then reopen the port. Completing missions unlocks the next briefing. Progress lives in `user://campaign.cfg`. Tech availability expands by mission. Each mission starts a fresh base.
- **Custom skirmish** supports 2, 4, 6 or 8 commanders including one human. Larger matches use the selected biome with a symmetrical Frontier layout. Choose free-for-all or two alliances with shared vision. Mint marks allies. Keep your own HQ alive. The income option also awards victory when any surviving commander earns 10,000 credits for their team. Starting funds and ability payouts do not count. Rush sends smaller groups sooner, Patient gathers larger groups and Mixed assigns both styles. Larger matches cap each army at 360 divided by the player count.
- **Map workshop** edits mirrored two-player maps. Choose a tool and click the board. Road moves the twin north-south roads. Bridge places a crossing at the clicked latitude. River bend cycles the channel. Erase near midstream removes a bridge. HQ sets both starts. Choose a biome and regional or fixed weather. Test battlefield checks access to HQs and ore. Return to the workshop from the pause menu. Save explicitly to keep edits.
- **Sharing** uses three local slots. Click Open map folder and share the selected `workshop-1.json`, `workshop-2.json` or `workshop-3.json`. To import, copy the file to an unused slot name in that folder, choose the corresponding slot and click Load. Saving replaces the selected slot.

## Faction abilities

Select your HQ, open Orders and click its ability. Each has a 120-second cooldown. Research the first exclusive upgrade in the Field lab and its successor in the Tech nexus.

| Command | HQ ability | Exclusive research |
| --- | --- | --- |
| Aegis | Grid pulse grants 25 power for 30 seconds | Solar cells add 10 power per plant. Relay net extends radar range by 25%. |
| Iron | Maintenance restores 180 HP to completed buildings | Foundry reduces vehicle build times by 15%. Salvage refunds 75% of completed building costs. |
| Dust | Trade convoy grants 400 credits | Recovery adds 35 ore capacity. Prefab cuts new building times by 20%. |

Damaged structures smoke and burn. Debris cools after collapse. Area impacts leave up to 160 persistent craters. Bridges collapse after four area impacts, forcing ground units to reroute. The final crossing stays open. Bridge damage and craters persist in the match save.

Left-click to select and right-click to give orders. Left-click empty ground to deselect. Hold the right button and drag for rapid scrolling. **Settings → Mouse** cycles through **Right-click** (default), **Classic** (left-click orders) and **Alternate** (right-click orders with WASD camera controls).

## Game speed

Choose **Settings → Game speed** from the main menu or pause menu. During play, click **−** or **+** below the clock to change speed from 0.5× to 2× in 0.25× steps. Click the multiplier to return to 1×. The game remembers your choice. The clock tracks match time while camera movement and mouse input keep their usual speed.

## Weather and local time

The top bar shows local time and the forecast. Each match starts at 09:00. A full day takes six minutes of match time, with sunset around 02:15 on the match clock and sunrise around 05:15. Pausing freezes the forecast. Loading a match restores its time of day. Weather changes the visuals while sight range and unit performance stay the same.

For an early rain shower, start Alder Valley and watch the roads after 00:18. Try Frostline Pass for snow or Saffron Divide for blowing sand. At night, vehicle lamps, rotating searchlights and lit windows help distinguish units and buildings. The renderer limits projected light cones to four visible sources at a time.

## Production and research

Construction progresses through foundation, frame and fitting out. Motor works open their shutters before a vehicle rolls out. Watch a hauler load at an ore seam, then follow it to a supply hub to see the delivery move along the belt.

| Facility | Research | Prerequisite | Benefit |
| --- | --- | --- | --- |
| Field lab | Grid tuning | None | Each flux plant supplies 40 power, up from 32 |
| Tech nexus | Freight | Extraction at the field lab | Each hauler carries 50 extra ore per trip |
| Tech nexus | Automation | Grid tuning at the field lab | Unit production takes 20% less time |

Select a completed lab or nexus and open **Orders**. Hover over a locked research card to see what is missing. Each upgrade applies to existing and future units or buildings. Research is permanent for the match and survives saving and loading.

## Launch

From a source checkout, open project.godot in Godot 4.7.2 or run the export script under Development to create standalone builds.

- **Linux x86-64** — run `./build/linux/CommandHorizon.x86_64` from the project directory. Keep the launcher and its sibling `CommandHorizon.bin` together.
- **Windows x86-64** — launch `build/windows/CommandHorizon.exe`. This is an unsigned development build.
- **Source** — import `project.godot` in Godot 4.7.2 and press F5. The regular GDScript editor is sufficient. With a Godot executable on PATH, run `godot --headless --import` once and then `godot --path .`. On Linux with the Godot Flatpak, open the editor with `flatpak run org.godotengine.Godot --editor --path "$PWD"`.

## Landscape and model detail

In **Settings**, click **Detail** to cycle between **Auto** (default), **High** and **Low**. High keeps fine scenery and vehicle fittings visible farther out. Low switches to simpler models sooner. Click **Done** to save. All three keep the selected MSAA level and native resolution.

Look upstream in Frostline Pass, Emberwood or Pelican Reach for waterfalls. Follow the main roads in Breakwater to see embedded rails and tunnel entrances. The portals are scenery. In Alder Valley, look for shops, silos and parked cars. Nearby area impacts can collapse a whole scenic lot. Its footprint remains blocked after the collapse and the rubble survives saving and loading.

The Compatibility renderer uses the full window at native resolution. Press **F11** for fullscreen. The main menu shows the graphics device under the camera controls. Press **F3** during play to check it again. A CPU fallback warning means the game could not get hardware acceleration. Software rendering can be extremely slow at high resolutions.

In **Settings**, click **MSAA** to cycle between 2×, 4× (default) and 8× edge smoothing. VSync starts off, with a 240 FPS ceiling to limit GPU load. Turn it on if you see tearing. With several monitors, synchronization can follow a slower display. Click **Done** to save graphics options.

On Linux, a driver update can temporarily leave the running NVIDIA kernel module and OpenGL libraries at different versions. The launcher checks for this condition on Debian-style x86-64 systems. When a matching Flatpak NVIDIA runtime is already installed, the launcher uses its libraries for this game process only. It makes no system changes. After the system loads the matching updated driver, the launcher automatically returns to the system libraries. To explicitly use the system libraries, set `CH_SYSTEM_GL=1` for the launch.

## Interface size and high-DPI displays

Open **Settings → Interface scale** in the menu or during a paused match. Choose 50%, 60%, 75%, 85%, 100%, 110%, 125%, 135% or 150%. The default is 100%. For a compact 4K layout, try **75%**. The baseline uses the current display's DPI and the available window space, with automatic enlargement capped at 1.5×. The chosen percentage multiplies that baseline. At 4K on a high-DPI display, 75% gives a minimap about 232 pixels wide.

Press **Ctrl + plus** or **Ctrl + minus** to change the interface size from any screen. Press **Ctrl + Home** or click the percentage to reset to 100%. Changes apply immediately and persist across launches. The scale adjusts menus, text, controls, health bars, formation arrows and waypoint labels independently of the 3D view. At smaller sizes the entire command dock shrinks and the space on either side becomes playable. Larger scales reflow the command grid to keep labels readable.


## First skirmish

1. Leave Aegis, Saffron Divide and Easy selected. Click **Deploy**. The bottom-left map marks your HQ in the southwest and your rival in the northeast. Green dots are ore.
2. Place a flux plant and barracks on clear ground near HQ. Press **H**, then **Z** twice to queue two extra haulers. They automatically collect ore. The economy display totals deliveries in the last 60 seconds.
3. Press **B** and build a motor works after the plant comes online. Select the barracks or motor works to queue units. Right-click a staging point with the building selected. The Rally point button also starts destination targeting. Queues hold six items. Click an individual entry for a refund.
4. Place a supply hub near ore. It includes a hauler. Select a hauler and right-click another seam to reassign it. Build a field lab for upgrades and Tremor production. Watch power demand. A shortfall disables watchtowers, reduces radar range and slows production and research to 25%.
5. Cover the approach with a watchtower. Combine Rangers with Bastions, add Lancers against armor and Kites against aircraft. Keep a scout ahead of your Tremors to see distant targets. Press **Tab**, then **F** and left-click the red HQ square on the minimap to advance and engage.

## Formations and queued orders

Select mobile units and choose **Box**, **Line**, **Column** or **Wedge** in the Orders panel. Press **L** to cycle. Press **M** and move the pointer to preview the landing positions, then click to confirm. A right-click on open ground sends the group directly. Formation choices apply to subsequent movement orders.

Hold **Shift** and right-click more destinations to queue turns. **Shift** also appends a Move or Attack-move while targeting with **M** or **F**. A normal order replaces the queue. Press **X** to stop. The selected lead unit shows its current route in mint and future destinations in gold. Numbered segments connect waypoints. The exact path is calculated when a leg begins.

Mixed groups travel at the pace of the slowest unit. Units take individual paths around obstacles and reform at their destinations. They can separate at narrow crossings. New obstructions and unseen buildings can change the final positions.

## Camera

Perspective is on by default. Press **V** to switch to the classic orthographic camera. Press **Space** twice to frame the selection. **C** follows a selected unit or group. Pan, click the minimap or press **C** again to stop following. Zoom stays centered on the selection while following.

Save a view with **Ctrl + F6**, **Ctrl + F7** or **Ctrl + F8**. Press the corresponding function key to recall position, zoom, lens, rotation and tilt. These bookmarks belong to the current match and are included in its save.

Use **Zoom**, **Rotate** and **Tilt** at the top right of the menu to inspect the base. Drag with the middle button to orbit it. The preview stops moving automatically when you take control.

After deploying, those buttons sit above the minimap. The wheel zooms toward the ground under your pointer, from **0.42×** to **6.4×**. The + and − keys zoom around the center. In Classic, drag the wheel to orbit and tilt. Click it to reset the view. In Alternate, middle-drag pans and Shift + middle-drag orbits. Press **R** or click **Reset** to restore the starting zoom, heading and tilt at your current position.

The camera keeps its center inside the battlefield. Zooming out raises the lowest available viewing angle so you can still see the ground. Keyboard panning accelerates and brakes smoothly. Hold Shift for fast travel. Edge scrolling ramps up over the outer 24 logical pixels. Settings lets you adjust pan speed, pan response and zoom sensitivity separately and turn edge scrolling off. Touchpads can send scroll or pinch gestures when supported by the operating system.


## Controls

| Input | Action |
| --- | --- |
| Click, drag, Shift, double-click | Select one, box-select, modify selection, select matching units on screen |
| Right-click | Move, attack a visible opponent, assign ore or set rally |
| Right-click / right drag | Cancel active targeting or drag to scroll rapidly |
| Q, W, E | Select combat units, aircraft or matching types on screen. Tap twice for the whole map |
| L, Shift + right-click | Cycle formations, queue another destination |
| F, M, G, T then left-click | Attack-move, move, guard a position, patrol from current position |
| X, Tab, B, Z | Stop, select army, build, queue first production card |
| Ctrl + 0–9, then 0–9 | Store, recall, repeat to center |
| Alt + WASD, arrows, screen edges | Pan. Hold Shift for faster travel |
| Wheel click / drag | Reset view / rotate and tilt |
| Alt + right click | Append a waypoint |
| Ctrl + left click | Force fire at a location or unit, including friendlies |
| Ctrl + F | Lock or release the current relative positions |
| A, S | Toggle attack-move targeting, stop |
| Wheel, + or − | Zoom at pointer or screen center |
| Alt + Q / E, Shift + wheel | Rotate around the center |
| Page Up / Page Down, Ctrl + wheel | Raise or lower the view |
| V, C, double Space | Switch lens, follow, fit selection |
| Ctrl + F6–F8, F6–F8 | Store or recall a camera view |
| R | Reset zoom, heading and tilt |
| Ctrl + plus / minus, Ctrl + Home | Adjust the interface scale or restore 100% |
| Minimap click or drag | Move camera. Right-click orders the selected units. Classic uses right-click to jump |
| H, Space | Select and center HQ, center current selection |
| Shift + place | Repeat construction while funds allow |
| F1, F3, F11 | Field manual, performance overlay, fullscreen |
| Esc, P | Cancel targeting or pause. Esc also returns from menus |
| F5, F9 | Save or load the single local slot during play |

Saving replaces the previous slot. Returning to the menu or quitting does not autosave. Settings and saves live in Godot's `user://` directory, typically `%APPDATA%/Godot/app_userdata/Command Horizon` on Windows or `~/.local/share/godot/app_userdata/Command Horizon` on Linux. Sandboxed installations may redirect those paths.

## Factions and maps

- **Aegis Directorate** pays a premium for longer sight, efficient power and strong aircraft. The Wisp detects hidden units.
- **Iron Dominion** produces units quickly and has high durability and stronger siege. Its columns move slowly.
- **Dust Syndicate** fields fast, inexpensive forces with fragile hulls. Striders conceal themselves after they stop firing, unless detected at close range or by radar or Wisps. Relocate a completed supply hub for free to a legal visible site. The initial hauler stays on its current route until reassigned.

Click **Battlefield** in the main menu. Pick one of eight skirmish maps to preview its starting base, then click **Deploy**. Use **Esc** to leave the picker without changing your selection. All eight use the same HQ victory condition. Aircraft can cross the river directly. Explored ground persists when your units move away. Enemy units disappear outside sight.

![Battlefield selector](docs/atlas.png)

| Battlefield | Crossings | Landscape and route choices |
| --- | ---: | --- |
| Saffron Divide | 3 | Sandstone mesas, palms and a central truss bridge between ore fields. |
| Red Narrows | 2 | Rust-colored cliffs and two widely separated crossings. |
| Frostline Pass | 3 | Snow-covered firs, mountain cabins and steel arches across an alpine river. |
| Alder Valley | 4 | Cultivated fields, farmyards and parallel routes on both flanks. |
| Emberwood | 2 | Autumn woods, timber yards and a winding river between two timber bridges. |
| Pelican Reach | 5 | Low tropical hills, palm groves and several short routes between banks. |
| Cinder Rift | 2 | Basalt columns and pumping stations flank a wide, unbridged central region. |
| Breakwater | 5 | Container cranes, concrete yards and three closely spaced central crossings. |

## Development

Edit `resources/catalog.json`, `resources/balance.json` and `maps/basins.json` to tune stats and layouts. See [architecture](ARCHITECTURE.md), [audio overrides](audio/README.md), [test report](TEST_REPORT.md), [development log](DEVELOPMENT_LOG.md), [change history](CHANGELOG.md) and [roadmap](ROADMAP.md). The runtime is offline.

With matching Godot templates installed, run these scripts from the project root. Export stages the executables in a temporary build directory and replaces the previous files after both exports succeed. Restart the game after updating to load the new embedded resources.

```sh
tools/export.sh
tools/verify.sh
tools/package.sh
```

Godot license and component notices are in [docs/LICENSE.txt](docs/LICENSE.txt) and [docs/COPYRIGHT.txt](docs/COPYRIGHT.txt). Ubuntu fonts are covered by [their included license](assets/UBUNTU-LICENSE.txt). Models, battlefield layouts, interface, score and synthesized cues were created for this project. The radio lines were rendered with eSpeak NG.
