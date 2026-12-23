#!/bin/sh
set -eu
cd "$(dirname "$0")"
rsvg-convert icons.svg | magick png:- -alpha on -type TrueColorAlpha -depth 8 -flip -orient BottomLeft -compress None TrailBlazer/Media/Interface.tga
rsvg-convert ornaments.svg | magick png:- -alpha on -type TrueColorAlpha -depth 8 -flip -orient BottomLeft -compress None TrailBlazer/Media/Ornaments.tga
