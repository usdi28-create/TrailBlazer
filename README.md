# TrailBlazer · WoW Forever

[Download TrailBlazer 1.0.0 Alpha 22](https://github.com/usdi28-create/TrailBlazer/raw/main/TrailBlazer-1.0.0-alpha22.zip) · [Previous download · Alpha 21](https://github.com/usdi28-create/TrailBlazer/raw/main/TrailBlazer-1.0.0-alpha21.zip) · [Routing research](RESEARCH.md)

## World Map shortcut

Press your World Map shortcut (normally `M`) to open TrailBlazer and press it again to close the map while keeping guidance active. Both assigned keys follow rebindings. Use `/tb mapkey off` to restore the default behavior or `/tb mapkey on` to re-enable this per character. Binding changes wait until combat ends. Opening in combat or without outdoor artwork uses the normal world map. Existing addon overrides take precedence.

## Outdoor world map

Left-click the launcher or use `/tb map` outside. Right-click the launcher for the dungeon atlas.

- **Theme** in the top bar switches the outdoor map immediately. Modern Tribal is the default with copper trim and turquoise accents. Modern Minimalist keeps the slate interface. Modern Fantasy adds a gold crest and violet panels. The choice is saved per character.
- **World** fits both main continents and Zephras Isle in a single terrain view. Drag beyond zone boundaries, or zoom around the cursor. **Reset** fits the current zone. **My position** centers your character. **Follow** tracks movement until you pan. Paper mode stays within the current zone.
- Terrain uses game textures for 50 maps. At world scale allow several seconds for tiles to fill. Ocean spacing between landmasses is illustrative. Distances and routing still use game coordinates. No new cross-continent transport routes or elevation readings are inferred.
- The **funnel icon** beside World opens Filters and saves 14 marker categories per character. Right-click a pin to hide that spawn. Restore hidden clears individual exclusions. Show all resets both categories and spawns. A marker can have several roles. Search pins take priority. At 150% zoom or below, each NPC shows up to two spaced pins. Zoom in for more spawns. The map displays up to 140 pins.
- **Quests** displays titles, levels and objective lines from the game log. **Open quest log** switches to the native interface for addon-drawn controls and Questie enhancements. TrailBlazer does not move or replace Blizzard frames. The separate marker layer uses 5,655 offline quest links and optional Questie availability data.
- **Local** follows the area at the map center. **Search** shows the current page of NPC or service results. Click a linked row to center it, or Shift-click an NPC row to append a stop. Click an NPC pin to replace the route. **Route** lists stops with Next and Stop controls.
- Drag the title bar to move or the lower right grip to resize. Hover over icons for tooltips. The corner brackets toggle fullscreen. The split rectangle toggles the sidebar, which collapses below 865 UI units. X closes the map and keeps navigation active.

## NPC search and outdoor guidance

- `/tb find banker` searches names and titles, with local matches first. Use `/tb find banker #2` for page two. Each match shows one example spawn.
- `/tb npc Tal` or `/tb npc 2995` replaces the active route with a recorded spawn. Use an exact unique name or numeric ID. Ambiguous names show choices. Use `/trailblazer` if another addon owns `/tb`.
- Selection favors the closest horizontal spawn on your current map, then comparable world coordinates on the same continent. The chosen point can differ from the example. This does not check actual presence, accessibility, faction, phase or vertical level. Moving NPCs may have left the area. Instance navigation stays separate.
- The local QuestieDB Forever 1.1.16 snapshot contains 105,594 spawn positions for 9,284 NPC IDs on 55 maps. Database coverage is partial. See TrailBlazer/Credits/SOURCES.md for provenance and rebuilding.

Extract the release ZIP directly into `_forever_/Interface/AddOns/` with the game closed. The result should be `AddOns/TrailBlazer/TrailBlazer.toc`. Enable TrailBlazer on the character screen. No other addon is required. This alpha targets interface 16001. This build has been tested offline. In-game accuracy is unverified.

## Alpha 14 • Floor maps

The compact overlay and atlas share the same floor, terrain, zoom and markers. Use `/tb atlas blackmaw` outdoors to preview Blackmaw Hold. The **Floor maps** CheckThat section can be run without entering a dungeon.

- Scroll over the map to zoom up to 5×. Drag the terrain to pan, drag the top bar to move the window, or click **Reset** to fit the map.
- Click the upper-left floor selector to browse. Right-click it for **Auto**. Commands include `/tb floor 2` and `/tb floor auto`. A manual floor preview leaves your route intact. Choose **Use route** to switch to the pictured floor's first available walk.
- Automatic floor selection checks client map IDs and unique English room names. Without a match, the active walk or selected boss determines the displayed floor. A confirmed move onto the next main floor can advance the route at its final checkpoint. A conflicting floor pauses the arrow. Backtracking, side paths and ambiguous transitions may need manual selection.
- Hover over a boss for its name, or Shift-click to find a walk on that floor. **In / Out** indicates a known entrance, **Start** is the first recorded point, and **To F** and **From F** label connections between recorded walks. Stair and gate labels are approximate.
- **Paper** appears on supported floors if MapWise is loaded with its illustrated maps. **Talus** opens the extra Shaper's Terrace reference. Return with **Terrain**. Illustrated references hide live markers and route lines because their coordinates differ.
- Old height and correction records use different route indices. Recheck learned landmarks before calibrating a revised walk. Character preferences and learned entrances are retained.

## Automatic location and arrow-only navigation

- Enter a supported instance. TrailBlazer uses native coordinates first. When they are unavailable, it waits briefly for a stable tracker and starts Locate automatically. Choose the wing if a shared instance cannot be identified. This works only on maps with the required data.
- Automatic sampling can temporarily borrow a stable map pin. It waits when navigation is busy and yields to a changed target. Tracked quests require explicit `/tb locate borrow`. **Release** or `/tb locate off` pauses automatic sampling for this visit. Click **Locate** or use `/tb auto on` to resume. `/tb auto off` disables automatic sampling for this character across visits. Native positioning remains available.
- Drag the turquoise lower-right grip on the compact overlay to resize it. Right-click the grip to reset to 100%. The compact size is saved separately from the full atlas per character.
- While following a route, click the compact **X** or use `/tb arrow` to keep just the arrow and distance. The minimap line and extra controls are hidden. Sampling continues, including normal combat recovery. If the arrow has no reliable direction, a status replaces it. Drag to move or right-click to reopen the map. The minimap button also reopens it. Use `/tb stop` to end guidance and release tracking.

## Navigation field guide

- **Choose a destination.** Shift-click a boss or use `/tb route 1`. TrailBlazer highlights a recorded walk ending near that boss. The endpoint can be up to 45 horizontal yards from the marker. Check the terrain before approaching. Use `/tb route next` for the first undefeated boss with a walk or `/tb route reset` for the full selected segment.
- **Track a clear.** Matching kill events mark bosses complete for this visit. After combat, guidance to a defeated objective switches to the next listed boss if a route is available. For missing or localized events use `/tb done 1`. Use `/tb done reset` to clear this visit's marks. Leaving the instance or reloading resets completion.
- **Identify a wing.** TrailBlazer checks room names and can recognize an entrance after two confirmed visits from the same approach. If unsure, select your wing manually. The addon stores the approach and learned checkpoint data per character. Floor labels use map groups where available. A Z value is elevation. After repeated measurements, a floor or elevation mismatch near a checkpoint can pause advancement.
- **Correct a known landmark.** Stand still at a known numbered checkpoint, wait for a fresh estimate with uncertainty at most three yards and use `/tb learn 12` for point 12. Corrections over eight yards are refused. The adjustment fades over 32 yards. Use `/tb learn reset` to erase corrections, entrances and learned heights.
- **Check for conflicts.** Pause other live trackers before Locate. TrailBlazer watches for rapidly changing pins while the map is open, refuses to borrow during detected switching and releases tracking if ownership changes. This cannot detect every conflict.

## Alpha 22 • Optional CheckThat suite

Install Alpha 22 for the new diagnostics. CheckThat 1.7.4 was used for offline verification. Navigation works without CheckThat. Pick one plan, since importing a different plan changes the default for TrailBlazer.

- [Quick outdoor map • eight steps](https://raw.githubusercontent.com/usdi28-create/TrailBlazer/main/tests/TrailBlazer-Quick-CheckThat.txt)
- [Extended suite • 80 steps in 19 sections](https://raw.githubusercontent.com/usdi28-create/TrailBlazer/main/tests/TrailBlazer-Suite-CheckThat.txt)
- [Ragefire core only • eight steps](https://raw.githubusercontent.com/usdi28-create/TrailBlazer/main/tests/TrailBlazer-Ragefire-CheckThat.txt)

1. Finish or export any open run. Copy the complete string from your chosen link into `/ct import`.
2. In the CheckThat start screen choose the sections you want and select **Start run**. For a first pass, use **Quick • outdoor map** outdoors, out of combat, with the map closed. If another addon owns /tb, substitute /trailblazer. The slash command `/ct start TrailBlazer` starts every section of the imported plan.
3. Do the action after its step opens. Wait for checks to update before scoring. Snapshots refresh every half second and metric captures every five seconds. Use Skip for unavailable actions, including Locate checks with native coordinates. Keep the collector enabled. The launcher test checks a real click and the atlas opening.
4. Use `/ct export` to copy the results. Share privately if desired. CheckThat includes character and client metadata in its export.

| Section | What to check |
| --- | --- |
| Quick outdoor map | Shortcut, artwork, zoom, pan, reset, resize, fullscreen, restore and close |
| NPC search and navigation | Search, click a spawn, clear results and keep guidance after closing. This test replaces the active route. |
| Quest NPCs and Questie | Compare direct creature markers, toggle visibility, verify a turn-in and check Questie. Skip unmapped quests. |
| Keybindings and addon compatibility | Opt out and back in, optionally test and restore a secondary key, check EllesmereUI and cross zones |
| Ragefire core | Collector, entry, acquisition, turns, combat pause and resume, pin release and outdoor atlas return |
| Resizable map and arrow only | Resize, close the overlay and restore the map without losing progress |
| Floor maps | Blackmaw layers, panning, zoom, automatic view and Hyjal Summit preview |
| Position and camera | Camera pan, zoom extremes, walking, running, jumping and entrance offset |
| Route recovery and bosses | Leaving and rejoining the route, reversing, selecting and defeating Oggleflint |
| Recovery and addon compatibility | Changing tracked targets, natural death and return, re-entry and reload or reconnect |
| Performance | Baseline and five active minutes of Locate within the same instance |
| Six separate instance sections | Wailing Caverns, The Deadmines, Shadowfang Keep, Scarlet Monastery Library, Blackrock Depths and Onyxia's Lair |

### Reading results

Only an active TrailBlazer test receives measurements. No character names or map coordinates are sent by TrailBlazer. Passing capture steps retain the last matching summary for that attempt. CheckThat keeps a bounded log, so long delays can lose evidence. The player verifies visual correctness, terrain, safe movement, pin restoration and other addon behavior. The suite does not control the character.

- Outdoor captures record viewport dimensions, zoom percentage, fullscreen, tile and visible pin counts, shortcut preference, marker types and whether Questie and EllesmereUI are loaded. Inspect the actual behavior of the other addons yourself. The optional secondary key check requires restoring the original key in WoW settings.
- Timing includes first fix in milliseconds, accepted fixes per second since acquisition, current age, sampled gaps of at least 0.6 seconds and rejected spikes. Restarting Locate resets its fix statistics.
- Quality includes estimated uncertainty, camera zoom and peak displacement from the first stationary sample. Movement or loss of fresh estimates restarts that sample. At a known point use `/tb measure 1` with the correct walk selected. This compares an uncorrected fix with route point 1 without saving a correction. Landmark offset includes any difference between where you stand and the recorded point. Neither drift nor uncertainty proves absolute accuracy.
- Load includes accumulated locator seconds, current and lowest sampled game FPS, cached addon memory in KB and its change from baseline, and tracker conflicts. FPS is game-wide. Memory can be stale. Missing measurements use -1. The addon does not force memory scans.
- Solver records accepted motion fits, camera calibration samples, solves and rejects. Zero motion fits alone does not establish a fault.

The known outdoor atlas issue remains a regression test. Alpha 14 adds floor maps to both views. Live results are still needed. To regenerate all three plans and verify scoring and exports, set `CHECK` to the installed CheckThat directory and run `lua5.1 tests/checkthat.lua` in this repository.

## Precision tracking

Locate prioritizes visible flight nodes while moving or turning. It aligns sequential readings in time and tries a joint camera and motion fit when at least seven suitable readings are available. The moving window shortens when readings are plentiful. A prolonged shortage triggers a wider search for flight nodes. Stationary camera views can refine zoom calibration for the current session. A constant-velocity Kalman filter estimates movement along each map axis and corrects the prediction when a new measurement arrives. The overlay can redraw the marker up to 60 times per second. Camera measurements arrive less often. Use `/tb probe` for the first fix time, accepted fixes per second, current observation age, estimated uncertainty and rejected spikes.

Only fresh, consistent measurements can advance checkpoints. The marker can move independently during brief gaps. Prediction stays within atlas bounds and stops at known room image coverage limits when starting on a tile. Tiles do not establish walkability. The addon cannot distinguish every wall, floor, or lava edge. Near an unambiguous recorded path, the displayed estimate can shift up to 0.75 yards toward the path. This visual adjustment does not advance checkpoints.

### Offline replay on Alpha 11

The test projects simulated flight nodes from a known camera at 50 frames per second. It moves east at seven yards per second, turns south with a camera pan and small screen measurement noise, then stops. The first estimate took 0.84 seconds. These results describe one simulated route. Uncertainty shown in the game is a model estimate and can exceed the measured replay error.

| Test phase | Median horizontal error | Peak horizontal error |
| --- | ---: | ---: |
| Straight after first second | 0.01 yd | 2.41 yd |
| Turning and continuing south | 0.44 yd | 4.06 yd |

A maximum error of 0.5 yards is not guaranteed. Poor geometry, rapid turns, low frame rates or missing readings can produce larger errors and gaps. Combat still pauses tracking.

## Opening TrailBlazer

Entering a recognized dungeon or raid opens its compact map and starts following the first recorded walk, if available. When multiple wings share an instance ID, TrailBlazer checks zone names and available coordinates. If these do not identify a unique wing, select it in the atlas. Leaving with the map open returns to the atlas.

Left-click the minimap button for the current instance map or the current outdoor zone. Right-click for the full atlas anywhere. Drag the button around the minimap to reposition it. Each character remembers its own angle.

## First field test · Ragefire Chasm

1. In Orgrimmar use `/tb rfc`. The entrance approach is approximate. The outdoor grid cannot model the city's overlapping passages. Enter the portal yourself.
2. Inside, the map opens automatically. The turquoise arrow points in your facing direction or the estimated camera direction. A diamond means heading is unavailable. When native coordinates are unavailable, automatic positioning can temporarily borrow an existing map pin. Wait for the first fix before using manual controls. It cycles WoW’s shared navigation target through flight nodes and dims the marker. Use **Release** to stop and restore the previous pin when still owned. Another selection takes priority. A quest requires explicit `/tb locate borrow`. Avoid running other dungeon locators simultaneously.
3. Stand still with the camera angled toward the horizon for several seconds. A gold center indicates an estimate and a sand center indicates live coordinates. Two consistent readings with reported uncertainty at most eight yards can advance checkpoints. The marker predicts motion for up to 1.2 seconds, depending on uncertainty. During longer gaps, the faded marker holds the last estimate and disappears five seconds after the last measurement. Checkpoints pause until fresh, consistent readings return. Red means manual navigation. A gold chevron points along the route at the checkpoint, white the entrance and blue visible group positions.
4. If startup fails or you reach the first turn, use `/tb probe`. Check that the marker matches the room. Use Back or Next or click a checkpoint if needed. Use **Release** to stop sampling. Combat pauses sampling and releases the tracker. With the map open or arrow-only mode active, Locate tries once after combat if the tracker is still idle or the same borrowed pin or quest remains selected. Progress stays at the current checkpoint until fresh readings arrive. Changing targets, closing the full atlas or leaving the instance cancels recovery. Use `/tb locate off` even during combat to cancel.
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
| `/tb overlay` | Open the compact overlay or switch between map views. |
| `/tb locate off` | Stop sampling and cancel any post-combat restart. |
| `/tb locate pin` | Temporarily borrow the selected map pin. Use Release to stop sampling. |
| `/tb scale 85` | Set current map size from 40 to 160 percent, limited by screen size. |
| `/tb opacity 70` | Set atlas opacity from 40 to 100 percent. |
| `/tb line` | Toggle the minimap line. |
| `/tb atlas ragefire` | Preview the first matching entry. Select the correct wing manually in shared instances. |
| `/tb segment` | Cycle the recorded paths or use `/tb segment 2` to select one directly. Select Follow to start. |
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

The atlas covers 31 instance IDs (28 dungeons and three raids), split into 38 entries with 77 floor views. It uses client textures for 76 views and a room diagram for Dalaran’s Underbelly. There are 118 walks across 34 entries. Maraudon, Dire Maul North and both Stratholme entries have boss markers only. Some individual floors have no recorded walk. Marker count includes optional encounters. Rendered textures and live alignment need in-game verification.

Hyjal Summit and Barrow Deeps have maps and routes but no bundled locator references. Live guidance there requires native position data. Combat pauses sampling. Client restrictions, camera angle and missing textures can affect coverage. No movement is automated and no messages are sent to other players.

## Build

Run `python3 package.py` with Lua 5.1 and luac5.1 installed. The script runs tests on the extracted ZIP. See [source notices](TrailBlazer/Credits/SOURCES.md) for terrain and instance data attribution.
