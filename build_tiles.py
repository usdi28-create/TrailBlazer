"""Extract only the TerrainWorldMap MIT data from the installed index."""
import re,sys
from pathlib import Path
root=Path(__file__).resolve().parent/'TrailBlazer'
folder=Path(sys.argv[1])
s=(folder/'NativeIndex.lua').read_text()
assert '4961a817def519f2a7f7ebaa6b4982d2a5c776fe' in s
out=['-- TerrainWorldMap metadata (c) 2026 Dramacydal, MIT. See Credits/LICENSE-TerrainWorldMap.txt','local _,a=...','a.zoneRects={']
rects={}
for world,block in re.findall(r'Twm_mapareas\["(\w+)"\] = \{(.*?)\n\}',s,re.S):
    for area,coords in re.findall(r'\[(\d+)\] = \{([0-9., -]+)\}',block):
        rects[world,area]=coords
for m,world,area in re.findall(r'\[(\d+)\] = \{"(\w+)", (\d+)\}',s):
    out.append(f'[{m}]={{"{world}",{rects[world,area]}}},')
print(len(out)-3,'zone rectangles')
out.extend(['}','a.tileFiles={'])
for world,block in re.findall(r'Twm_TileFileID\["(\w+)"\] = \{(.*?)\n\}',s,re.S):
    out.append(f'["{world}"]={{')
    for col,row,file in re.findall(r'\["map(\d+)_(\d+)"\] = (\d+)',block):
        out.append(f'[{int(row)*64+int(col)}]={file},')
    out.append('},')
out.append('}')
(root/'SurfaceIndex.lua').write_text('\n'.join(out)+'\n')
(root/'Credits/LICENSE-TerrainWorldMap.txt').write_bytes((folder/'LICENSE-TerrainWorldMap.txt').read_bytes())
