# Verification report · 0.7.0 · 12 December 2026

Godot 4.7.2 on Ubuntu Linux x86-64. The graphical checks used the Linux export with NVIDIA OpenGL on an RTX 5090 Laptop GPU and dummy audio. No Windows runtime was available.

| Exercise | Result |
| --- | --- |
| Rules and persistence | 34 checks passed. Includes footprints, bridge traversal, Lancer training, power slowdown, repair, refunds, research, fog memory, air targeting and Dust relocation. |
| Save continuity | Saved at tick 451. The restored and original simulations matched after 320 additional ticks on entities, teams, shots and RNG state. |
| Camera | 21 checks passed. The largest measured ground anchor error during scripted zoom was 0.0020 logical pixels. Panning distance agreed within 0.1 pixel at simulated update rates of 15, 30, 60 and 144 Hz. The tests also check edge ramp, corner speed, bounds, reset, drag behavior, tilt limits and a full 360° turn. |
| Movement | 18 checks passed. All four formations stayed on navigable cells, crossed a bridge and reformed after two queued turns. Checks cover a 125-unit layout at the corner, obstacle reservations, pace, acceleration, order replacement and saved waypoints. |
| Main scene | 117 assertions passed headlessly and in the exported Linux build at 1920 × 1080, including right-click movement, queued destinations, Classic and Alternate mouse behavior, all seven game speeds, pause, detail presets, animated damage, settlement resets, weather and industrial animation. The driver injects input into the game, inspects state, advances some ticks directly and stages combat and both end screens. |
| Unmodified match rules | A scripted Aegis opening beat Easy Iron at 138.8 simulated seconds. Hard Iron defeated an idle Aegis player in 91.5 seconds. Both used normal costs and HQ destruction. |
| AI versus AI | All 24 seeded Normal matches finished inside 900 simulated seconds. Each side placed at least one supply hub. Every side completed research. |
| Desktop exports | Linux ELF and Windows PE32+ x86-64 with embedded PCKs. Linux launched and rendered. Windows was exported and inspected by file type only. |

## Landscapes and controls

40 map checks covered HQ routes, deployment, bridge access, ore access and save round trips. Another 27 checks exercised the battlefield selector, extreme interface sizes and starting each level. The 24 seeded matches used seeds 1729–1752. All eight maps received at least two matches. Aegis won seven, Iron eight and Dust nine.

The Linux smoke driver injects mouse and keyboard events. It checks matching types, offscreen exclusion, double taps, selection toggles, reverse drag, rapid scrolling, context orders and alternate right-click orders. The separate display test exercises the window input transform. Physical input feel and native Windows launch remain unverified.

## Performance

The 240-tick simulation benchmark averaged 3.20 ms per step with 4.51 ms at p95. Two Linux export runs started with 212 units at 3706 × 2160, Auto detail and 4× MSAA on an RTX 5090 Laptop GPU. Over 5.5 seconds the offscreen window averaged 217.3 FPS on clear Saffron Divide at zoom span 47 and 193.7 FPS in night rain on Alder Valley at span 32. Map and camera differences prevent attributing the difference to weather alone. The desktop constrained the requested 4K size. These short runs do not establish sustained frame rates.

Godot reported sandbox socket-listener errors during export. Both exports completed and the exported Linux game launched successfully.

## Reproduce

Run these commands after importing the project in Godot 4.7.2. The graphical tests write captures to CH_SCREENSHOTS if set to an existing directory. Test logs and generated screenshots are local artifacts.

```sh
tools/verify.sh
godot --resolution 1920x1080 -- --smoke
godot -- --atlas-test
godot --borderless -- --display-test
godot --resolution 3840x2160 -- --benchmark --map=4
godot --resolution 3840x2160 -- --benchmark --night-rain
```
