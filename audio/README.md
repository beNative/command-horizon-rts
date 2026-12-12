# Sound bank

Sound.gd mixes four groups. Copy WAV files under the same relative paths inside `user://audio/` to replace individual cues. Restart after replacing files. Use mono or stereo PCM 16-bit WAV. The mixer loops the whole music, wind and engine tracks.

| Directory | WAV names |
| --- | --- |
| music | horizon, iron, dust |
| effects | wind, engine, fire, boom, build |
| ui | click, error, ready, income |
| voices | select, move, attack, online, warning, low, win, loss. Iron and Dust variants use the prefixes `iron_` and `dust_`. |

For example, replace `user://audio/voices/select.wav` for the selection acknowledgement or `user://audio/music/horizon.wav` for the soundtrack. Missing overrides fall back to the packaged bank.

The checked-in bank is ready to use. Optional regeneration runs with `python3 tools/soundbank.py` on Linux with libespeak-ng.so.1 and the English voice data installed. This overwrites the source WAVs. Reimport in Godot afterward. The synthesizer library is not linked into the game.
