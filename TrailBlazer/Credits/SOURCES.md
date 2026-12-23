# Sources

TrailBlazer 1.0.0 Alpha 2 adapts compass drawing and terrain scheduling from the user's Trail Ledger project. The bundled data and solver retain their original notices.

- Terrain/RouteTerrain*.lua are the MIT Lodestar adaptation distributed with MapWise. See LICENSE-Lodestar.txt. The new planner accepts a separate destination map and schedules searches across frames.
- DungeonRoutes.lua contains OneForAll's conversion of Forever Dungeon Routes by Checkov23. Instances.lua contains the reduced coordinate tables from OneForAll's DungeonMaps and DungeonMapsRaids. See Maps.txt for Tarolg and Checkov23 notices. The classic map reference is Forever Simple World Map 0.30.2 by Tarolg. OneForAll credits foreverchanges.pro for its approximate Hall of Thanes, Ruins of Lordaeron, Excavation Site and City of Dalaran pins.
- OneForAll by Smoergi is GPL-3.0-or-later. The raid boss data from Forever Dungeon Routes 1.7.0 is GPLv3. The combined source distribution is provided under GPLv3. See GPL-3.0.txt. Sources are included directly in the addon. No map images, later restricted room layouts, height tables or masks are included.

- Alpha 2 adapts DungeonLocator.lua, DungeonAnchors.lua and DungeonEdge.lua from OneForAll 6.19.1 by Smoergi. TrailBlazer changes target ownership, lifecycle, diagnostics and sampling order. Position.lua handles prediction and confidence gating.
- Rooms.lua uses client texture IDs and placements from the MIT layouts credited above via OneForAll, its raid terrain indices and its DungeonMap.lua rotation logic. Ragefire creature display IDs come from OneForAll’s RagefireChasm.lua. Textures and portraits load from the game client.

## Alpha 14 floor maps

Floors.lua contains modified data from [Forever Dungeon Routes 1.7.3](https://github.com/Checkov23/ForeverDungeonRoutes/tree/9e8f3b382160c4a702b3152ed41575167cf05c3f/ForeverDungeonRoutes/Data), copyright (c) 2026 Checkov23, GPL-3.0-or-later. See GPL-3.0.txt. The source tables are Dungeons, Floors, Pictures, Rooms, MinimapArt (Minimaps.lua), BossPictures and DefaultRoutes. Classic routes were originally traced from aetherflask.com walkthroughs, Forever routes use community guides, and Barrow Deeps and Hyjal Summit routes include public raid log positions. Boss display IDs come from client records and OneForAll. These are reference positions. This distribution includes the modified Lua source directly.

TrailBlazer converts the north-up rectangles to east/south yards relative to 51200/3, inverts floor transformations for route points, separates Stratholme gates, keeps the existing Ragefire walk, and labels selected transitions. Terrain uses file IDs resolved at runtime. Eight classic floors use client map tile grids. The Dalaran Underbelly diagram uses projected room bounds.

Three Hyjal Summit floors adapt the client texture placements and world rectangles in [Dungeon Planner](https://github.com/xdk78/DungeonPlanner/tree/65a2d19db84a53fe73d5a48ef1fb1ff4e07a570d), Data/MinimapArtData.lua and data-src/minimaps.json, copyright (c) 2026 xdk78. See DungeonPlanner-MIT.txt.

Optional paper references are by [Santiago Reyes](https://sreyesmaps.com/), Atlas de Azeroth: Forever. They are read only from an existing MapWise installation. No illustrated maps, walkability masks or Blizzard images are shipped with TrailBlazer. These images retain their respective owners' terms.

## Alpha 15 NPC index • 2026-12-23

NpcData.lua is a locally generated adaptation of [QuestieDB](https://github.com/Questie/QuestieDB) Forever 1.1.16, build 5a68449a377a079b5266ded5ce8bcc132586de17, by Logonz, Muehe, TheCrux (BreakBB), Drejjmit, Dyaxler, Cheeq, TechnoHunter, Yttrium and other Questie and QuestieDB contributors. See QuestieDB-LICENSE.md for the upstream licensing caveats and GPL-3.0.txt. No association or endorsement is implied.

Run python build_npcs.py /path/to/QuestieDB from the project with Python 3 and cbor2 installed. Input is the Forever TOC metadata and support/Forever/Zones/areaIdToUiMapId.lua. Static base data only. The converter maps areas to UI maps, drops invalid placeholder pairs and removes duplicate coordinates per NPC/map/phase. Rows store English name, subtitle, presence of waypoint data and semicolon-separated map,x%,y%,phase tuples. Phase zero means unspecified. No live character corrections, terrain height or patrol timing are inferred.

## Alpha 16 quest markers

QuestNPC.lua uses the same QuestieDB Forever snapshot and notices above. build_npcs.py selects the creature group of objective field 10 and NPC group of finisher field 3, retaining IDs available in NpcData.lua. Map artwork is loaded from the running client.

## Alpha 19 outdoor maps

SurfaceIndex.lua contains transformed TerrainWorldMap metadata by Dramacydal, MIT, commit 4961a817def519f2a7f7ebaa6b4982d2a5c776fe (https://github.com/Dramacydal/TerrainWorldMap). See LICENSE-TerrainWorldMap.txt. Run build_tiles.py with the path to the MapWise installation containing this metadata in NativeIndex.lua. Only the zone rectangles, map relationships and tile identifiers are used. Surface.lua renders client textures. No game artwork is distributed.

Services.lua derives service categories from QuestieDB Forever NPC flag field 15. QuestNPC.lua also links objective item IDs to possible NPC drops using item field 2. Same source, license notes and build command as Alpha 15.

### Outdoor map interface

The original TrailBlazer controls and marker icons are in icons.svg and ornaments.svg. Rebuild both TGA files with sh build_icons.sh using librsvg and ImageMagick. Carlito Regular and Bold are distributed under the SIL Open Font License 1.1. See Carlito-OFL.txt and https://github.com/googlefonts/carlito.
