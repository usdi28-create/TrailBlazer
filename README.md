# TrailBlazer · WoW Forever

[Download TrailBlazer 1.0.0 Alpha 9](https://github.com/usdi28-create/TrailBlazer/raw/main/TrailBlazer-1.0.0-alpha9.zip) · [Routing research](RESEARCH.md)

Extract the release ZIP directly into `_forever_/Interface/AddOns/` with the game closed. The result should be `AddOns/TrailBlazer/TrailBlazer.toc`. Enable TrailBlazer on the character screen. No other addon is required. This alpha targets interface 16001. Only offline tests have run.

## Opening TrailBlazer

Entering a recognized dungeon or raid opens its compact map and starts following the first recorded walk, if available. When multiple wings share an instance ID, TrailBlazer checks zone names and available coordinates. If these do not identify a unique wing, select it in the atlas. Leaving with the map open returns to the atlas.

Left-click the minimap button for the current instance map or the outdoor atlas. Right-click for the full atlas anywhere. Drag the button around the minimap to reposition it. Each character remembers its own angle.

## First field test · Ragefire Chasm

1. In Orgrimmar use `/tb rfc`. The entrance approach is approximate. The outdoor grid cannot model the city's overlapping passages. Enter the portal yourself.
2. Inside, the map opens automatically. The turquoise arrow points in your facing direction or the estimated camera direction. A diamond means heading is unavailable. If position is unavailable, click **Locate**. This runs `/tb locate pin` and can temporarily borrow an existing map pin. It cycles WoW’s shared navigation target through flight nodes and dims the marker. Use **Release** to stop and restore the previous pin when still owned. Another selection takes priority. A quest requires explicit `/tb locate borrow`. Avoid running other dungeon locators simultaneously.
3. Stand still with the camera angled toward the horizon for several seconds. A gold center indicates an estimate and a sand center indicates live coordinates. Two consistent readings with reported uncertainty at most eight yards can advance checkpoints. The marker predicts up to half a second of movement. During a gap, the faded marker marks the last measured position for up to five seconds. Checkpoints pause until fresh, consistent readings return. Red means manual navigation. A gold chevron points along the route at the checkpoint, white the entrance and blue visible group positions.
4. If startup fails or you reach the first turn, use `/tb probe`. Check that the marker matches the room. Use Back or Next or click a checkpoint if needed. Close the atlas or use **Release** to stop sampling. Combat pauses sampling and releases the tracker. With the same atlas open, Locate tries once after combat if the tracker is still idle or the same borrowed pin or quest remains selected. Progress stays at the current checkpoint until fresh readings arrive. Changing targets, closing the atlas or leaving the instance cancels recovery. Use `/tb locate off` even during combat to cancel.
5. Use **Overlay** for the compact view. Drag its top bar to reposition it. The arrow appears after joining the path. **Player** means straight up is character forward. **Camera** means straight up is the estimated camera view. **North up** matches the atlas when neither heading is available. A faded **Last** arrow freezes the previous direction for up to two seconds from the last fix. Wait for fresh guidance before turning. A rotating minimap needs player facing to draw a line.

If the arrow stays blank, use `/tb probe` to check the arrow mode. If separated from the path, the locator searches again automatically. Guidance stays off while too far from the path, at unresolved crossings, in combat and at the end of a segment.

## Controls

Use `/trailblazer` or `/tbnav` if another addon owns `/tb`. The HUD and atlas are draggable. Escape closes the atlas.

| Command | Action |
| --- | --- |
| `/tb` | Toggle the current map inside an instance or the atlas outside. |
| `/tb map` | Open the current map or atlas, like a left click. |
| `/tb atlas` | Open the full atlas anywhere. |
| `/tb go 45 62` | Replace the queue with a destination in the current outdoor zone. |
| `/tb add 48.2 65` | Append a stop. The queue and minimap preference are saved per character. |
| `/tb locate` | Toggle positioning without borrowing a pin. The Locate button uses pin mode. |
| `/tb overlay` | Toggle the compact view. |
| `/tb locate off` | Stop sampling and cancel any post-combat restart. |
| `/tb locate pin` | Temporarily borrow the selected map pin. Use Release or close the atlas to stop. |
| `/tb scale 85` | Set atlas size from 40 to 160 percent, limited by screen size. |
| `/tb opacity 70` | Set atlas opacity from 40 to 100 percent. |
| `/tb line` | Toggle the minimap line. |
| `/tb atlas ragefire` | Preview the first matching entry. Select the correct wing manually in shared instances. |
| `/tb segment` | Cycle the recorded paths for this instance. Select Follow to start. |
| `/tb boss 1` | Inspect a boss location or the closest recorded checkpoint on this segment. This can be on another level. |
| `/tb rejoin` | Find the nearest stretch of the selected walk using your current position. |
| `/tb follow` | Toggle guidance on the selected path while in the matching instance. |
| `/tb next`, `/tb back` | Step through checkpoints. Next skips the current outdoor stop when the atlas is closed. |
| `/tb reverse` | Reverse the selected segment. It may not lead to an exit. |
| `/tb stop` | Clear navigation and the outdoor queue. |

Click near a route vertex to select it. Right-click the diagram to reverse direction. Turquoise marks the active segment and clay marks other segments. The north-up atlas draws available room textures from the client. Ragefire includes labeled bosses and portraits when supported. Its coordinate readout uses diagram yards. Boss numbers identify markers, not a required kill order.

## Joining a run in progress

When following a newly selected walk, TrailBlazer compares your position with the recorded segments. Orange marks the nearest stretch while you are too far away to join. The distance is horizontal. There may be lava, a wall or another floor in between. Approach along visible walkable terrain. Guidance starts when distance plus reported uncertainty is at most 14 yards and the match is unambiguous. Crossings may require clicking a checkpoint. Back, Next and manual selections take priority. Moving over 35 yards from the current leg triggers another search automatically. Use `/tb rejoin` to force a search at any time.

## Coverage and limitations

Outdoor A* covers Kalimdor and the Eastern Kingdoms. A bearing-only arrow is a direction, not a verified walk. Paths marked Estimated can have uncertain endpoint access. The grid penalizes water and rejects long continuous swims. It does not account for hostile creatures, doors, movement abilities, or every obstruction. No automatic travel between continents.

The atlas includes 37 entries. Of those, 31 have walking segments and six have boss markers only. Hyjal Summit and Barrow Deeps are marker-only raid previews. Four maps have route geometry without boss markers. Some paths are approximate. Automatic guidance requires client coordinates or reliable estimates. Camera angle, zoom, terrain and client restrictions can impair estimates. Combat pauses guidance. Floors are not resolved. Outside Locate the addon leaves tracking targets alone. No messages are sent to other players and no movement is automated.

## Build

Run `python3 package.py` with Lua 5.1 and luac5.1 installed. The script runs tests on the extracted ZIP. See [source notices](TrailBlazer/Credits/SOURCES.md) for terrain and instance data attribution.
