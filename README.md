# TrailBlazer · WoW Forever

[Download TrailBlazer 1.0.0 Alpha 1](https://github.com/usdi28-create/TrailBlazer/raw/main/TrailBlazer-1.0.0-alpha1.zip) · [Routing research](RESEARCH.md)

Extract the release ZIP directly into `_forever_/Interface/AddOns/` with the game closed. The result should be `AddOns/TrailBlazer/TrailBlazer.toc`. Enable TrailBlazer on the character screen. No other addon is required. This alpha targets interface 16001. Only offline tests have run.

## First field test · Ragefire Chasm

1. In Orgrimmar use `/tb rfc`. The entrance approach is approximate. The outdoor grid cannot model the city's overlapping passages. Enter the portal yourself.
2. Inside, stand still outside combat. The atlas should open if you used the entrance shortcut. Otherwise use `/tb rfc`. Type `/tb probe` and note the source and coordinate lines.
3. Walk to the first turn and repeat the probe. Check whether the green player dot moves in the correct direction. If the source says **none**, use the atlas manually. Gold marks the selected checkpoint, not the player. White marks a known entrance. Blue dots appear only for visible group positions.
4. Report the two probe outputs, the nearest landmark, and any wrong turns or UI conflicts. Crop unrelated chat and character names from screenshots. Probe output stays in your own chat window.

## Controls

Use `/trailblazer` or `/tbnav` if another addon owns `/tb`. The HUD and atlas are draggable. Escape closes the atlas.

| Command | Action |
| --- | --- |
| `/tb` | Toggle the atlas. Scroll the directory or use Previous and More. |
| `/tb go 45 62` | Replace the queue with a destination in the current outdoor zone. |
| `/tb add 48.2 65` | Append a stop. The queue and minimap preference are saved per character. |
| `/tb line` | Toggle the minimap line. |
| `/tb atlas ragefire` | Preview the first matching entry. Select the correct wing manually in shared instances. |
| `/tb segment` | Cycle the recorded paths for this instance. Select Follow to start. |
| `/tb boss 1` | Inspect a boss location or the closest recorded checkpoint on this segment. This can be on another level. |
| `/tb follow` | Toggle guidance on the selected path while in the matching instance. |
| `/tb next`, `/tb back` | Step through checkpoints. Next skips the current outdoor stop when the atlas is closed. |
| `/tb reverse` | Reverse the selected segment. It may not lead to an exit. |
| `/tb stop` | Clear navigation and the outdoor queue. |

Click near a route vertex to select it. Right-click the diagram to reverse direction. Turquoise marks the active segment and clay marks other segments. The atlas is a north-up diagram, not a room map. Its coordinate readout uses diagram yards. Boss numbers identify markers, not a required kill order.

## Coverage and limitations

Outdoor A* covers Kalimdor and the Eastern Kingdoms. A bearing-only arrow is a direction, not a verified walk. Paths marked Estimated can have uncertain endpoint access. The grid penalizes water and rejects long continuous swims. It does not account for hostile creatures, doors, movement abilities, or every obstruction. No automatic travel between continents.

The atlas includes 37 entries. Of those, 31 have walking segments and six have boss markers only. Hyjal Summit and Barrow Deeps are marker-only raid previews. Four maps have route geometry without boss markers. Some paths are approximate. Instance location requires usable client coordinates in the matching instance. Combat pauses guidance. Floors are not resolved. No tracking targets are changed, no messages are sent to other players and no movement is automated.

## Build

Run `python3 package.py` with Lua 5.1 and luac5.1 installed. The script runs tests on the extracted ZIP. See [source notices](TrailBlazer/Credits/SOURCES.md) for terrain and instance data attribution.
