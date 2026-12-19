#!/usr/bin/env bash
# Скачивает архивную плёнку (public domain, работа правительства США) с Wikimedia Commons.
# Запускать у себя: облачный IP, с которого собирался тизер, Wikimedia ограничивает (HTTP 429).
#
# Фильм: U.S. DOE / NNSA — «Operation Doorstep and Operation Cue» (FCDA, 1953/1955).
# Страница файла (лицензия и описание):
#   https://commons.wikimedia.org/wiki/File:United_States._Department_of_Energy._National_Nuclear_Security_Administration_-_Operation_Doorstep_and_Operation_Cue.webm
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p src
curl -L --fail -A "DoomsdayTeaserDemo/1.0 (personal editing project)" -o src/doorstep_cue.webm \
  "https://upload.wikimedia.org/wikipedia/commons/8/8e/United_States._Department_of_Energy._National_Nuclear_Security_Administration_-_Operation_Doorstep_and_Operation_Cue.webm"
ffprobe -v error -show_entries format=duration:stream=width,height,r_frame_rate -of compact src/doorstep_cue.webm
echo
echo "Дальше: найдите в плеере два момента (секунды от начала файла):"
echo "  A02_IN — дом стоит, общий план, до вспышки (нужно 2.5 с чистого кадра)"
echo "  A04_IN — волна бьёт в дом, скоростная съёмка (нужно 1.4 с)"
echo "и соберите:  ARCHIVE=src/doorstep_cue.webm A02_IN=<сек> A04_IN=<сек> ./build.sh"
