# Sources

TrailBlazer 1.0.0 Alpha 2 adapts compass drawing and terrain scheduling from the user's Trail Ledger project. The bundled data and solver retain their original notices.

- Terrain/RouteTerrain*.lua are the MIT Lodestar adaptation distributed with MapWise. See LICENSE-Lodestar.txt. The new planner accepts a separate destination map and schedules searches across frames.
- DungeonRoutes.lua contains OneForAll's conversion of Forever Dungeon Routes by Checkov23. Instances.lua contains the reduced coordinate tables from OneForAll's DungeonMaps and DungeonMapsRaids. See Maps.txt for Tarolg and Checkov23 notices. The classic map reference is Forever Simple World Map 0.30.2 by Tarolg. OneForAll credits foreverchanges.pro for its approximate Hall of Thanes, Ruins of Lordaeron, Excavation Site and City of Dalaran pins.
- OneForAll by Smoergi is GPL-3.0-or-later. The raid boss data from Forever Dungeon Routes 1.7.0 is GPLv3. The combined source distribution is provided under GPLv3. See GPL-3.0.txt. Sources are included directly in the addon. No map images, later restricted room layouts, height tables or masks are included.

- Alpha 2 adapts DungeonLocator.lua, DungeonAnchors.lua and DungeonEdge.lua from OneForAll 6.19.1 by Smoergi. TrailBlazer changes target ownership, lifecycle, diagnostics and sampling order. Position.lua handles prediction and confidence gating.
- Rooms.lua uses client texture IDs and placements from the MIT layouts credited above via OneForAll, its raid terrain indices and its DungeonMap.lua rotation logic. Ragefire creature display IDs come from OneForAll’s RagefireChasm.lua. Textures and portraits load from the game client.
