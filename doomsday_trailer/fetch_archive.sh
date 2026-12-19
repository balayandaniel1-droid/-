#!/usr/bin/env bash
# Скачивает исходную плёнку архивного трейлера (всё — общественное достояние / CC0).
#   Operation Doorstep (FCDA, 1953)        archive.org/details/el-mp16-317_2Mbps
#   Operation Cue (FCDA, 1955)             archive.org/details/Operatio1955
#   The House in the Middle (FCDA, 1954)   archive.org/details/the-house-in-the-middle-1954
#   Trinity Shot (US DOE, 1945), CC0       archive.org/details/gov.doe.0800001
#   NASA SDO — вспышки на Солнце           images.nasa.gov
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p src/archive && cd src/archive
get() { [ -s "$2" ] || curl -L --fail -A "trailer-editing/1.0" -o "$2" "$1"; }
get https://archive.org/download/el-mp16-317_2Mbps/el-mp16-317_2Mbps.mp4 doorstep_hd.mp4
get https://archive.org/download/Operatio1955/Operatio1955.mp4 cue_1955.mp4
get https://archive.org/download/the-house-in-the-middle-1954/the-house-in-the-middle-1954-6mbps.mp4 house_middle.mp4
get https://archive.org/download/gov.doe.0800001/gov.doe.0800001.mpeg doe_trinity.mpeg
get https://images-assets.nasa.gov/video/GSFC_20160426_SDO_m12224_SolarFlare/GSFC_20160426_SDO_m12224_SolarFlare~large.mp4 nasa_20160426_SDO_m12224_SolarFlare.mp4
get https://images-assets.nasa.gov/video/GSFC_20140709_SDO_m11605_Firework_Flare/GSFC_20140709_SDO_m11605_Firework_Flare~large.mp4 nasa_20140709_SDO_m11605_Firework_Flare.mp4
ls -la
