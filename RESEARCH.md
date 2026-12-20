# Routing design notes · Alpha 1

The first test is whether the player actually reaches the expected turn, especially on a route that doubles back. A short line on the map is not sufficient evidence.

| Reference inspected | Observation | TrailBlazer decision |
| --- | --- | --- |
| MapWise, RoutePlanner.lua and RouteRoads.lua | Separates travel alternatives, reviewed road edges, and verification of walking legs. | Keep terrain searches cancellable. Do not fill gaps between separated paths by joining their nearest points. |
| MapWise, InstancePositions.lua | Distinguishes engine coordinates, UI maps and floor identity. | Check instance ID and map bounds before drawing a position. Never scale a floor texture over an unrelated schematic. |
| TomTom, core/distance.lua and modules/poi.lua | Tracks arrivals independently of pin rendering and supports several ways to pick a target. | Advance waypoints even when the overlay is off. Preserve the user's queue order. |
| Questie and CoffeyGuide | Objective selection and travel advice are separate from waypoint rendering. | Keep guide integrations out of the required runtime. |
| DungeonMaster | Uses outdoor door proximity to help distinguish shared wings. | Require manual wing selection until entrance evidence is reliable. |
| OneForAll and [Forever Dungeon Routes](https://github.com/Checkov23/ForeverDungeonRoutes) | Experimental positioning can temporarily switch the tracked navigation target. | Read only client-provided coordinates. Keep manual checkpoints available without taking over tracking. |
| [Lodestar](https://github.com/danielcosta42/lodestar) via MapWise | Compressed connectivity grids and time-sliced terrain search. | Use the attributed solver, label estimates, and cancel stale work. |
| [Routes](https://www.curseforge.com/wow/addons/routes) | Groups nearby gathering nodes and supports excluded areas. | Reserve reordering for an explicit future circuit mode. Preserve fixed dungeon order. |
| [PathLab](https://www.curseforge.com/wow/addons/pathlab-precision-pathfinding) | Describes a triangle mesh and travel costs based on the character's available abilities. | Test mesh coverage and one-way transitions against observed runs before claiming travel-time optimality. |
| [Leatrix Maps](https://www.curseforge.com/wow/addons/leatrix-maps) and EllesmereUI Minimap | Map appearance and management of minimap children can vary. | Use a separate atlas and reusable line regions without replacing map scripts or adding a launcher button. |

These are design comparisons, not measured rankings. Local Lua modules were inspected for installed addons. External comparisons use the linked project descriptions. No TomTom or MapWise UI code is bundled.

## Next field checks

- Ragefire Chasm (389). Compare the portal and first bend. Check for jumps where the path turns back. Repeat with EllesmereUI enabled and check that its commands, flyout and icons remain usable.
- Multi-level test after Ragefire. Use Blackrock Depths and record whether the client reports distinct map IDs or heights on overlapping floors. Do not infer stairs from horizontal proximity.
- Outdoor test. Compare elapsed travel, detours, blocked turns, swimming and reroutes on identical endpoints. Test rotating and fixed minimaps.
- Travel network. Compare walking plus waits and transfers against walking alone. Add only confirmed links with travel requirements. Keep unavailable taxi and transport legs out of routes.
