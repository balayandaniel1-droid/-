#!/usr/bin/env bash
# Сборка 10-секундного тизера DOOMSDAY. 24 fps, 240 кадров, 1920x1080 с вшитым 2.39:1.
#
#   ./build.sh                       — с плейсхолдерами (слейтами) на месте всех исходников
#   ARCHIVE=src/doorstep.webm A02_IN=12.5 A04_IN=48.2 ./build.sh
#                                    — планы 02 и 04 берутся из архивного файла с этих секунд
#   CHAR=src/my_shot.mov CHAR_IN=3.0 ./build.sh
#                                    — план 05 (персонаж) из вашей съёмки/исходника
#
# Звук: sound/mix.wav (собирается sound/sound_design.py).
set -euo pipefail
cd "$(dirname "$0")"

FPS=24
PW=1920; PH=804              # активная картинка 2.39:1
B=build; mkdir -p "$B" out
FF="ffmpeg -hide_banner -loglevel error -y"
ENC="-c:v ffv1 -pix_fmt yuv444p -r $FPS"

[ -f sound/mix.wav ] || python3 sound/sound_design.py
[ -f gfx/title.png ] || python3 gfx/make_cards.py

black() {      # кадров, выход
  $FF -f lavfi -i "color=c=black:s=${PW}x${PH}:r=$FPS" -frames:v "$1" $ENC "$2"
}
still() {      # png, кадров, выход
  $FF -loop 1 -framerate $FPS -i "$1" -frames:v "$2" -vf "format=yuv444p" $ENC "$3"
}
white() {      # кадров, выход — вспышка: пересвеченный кадр, не чисто белый
  $FF -f lavfi -i "color=c=0xF4F1EA:s=${PW}x${PH}:r=$FPS" -frames:v "$1" $ENC "$2"
}
archive() {    # файл, вход (сек), кадров, выход
  # Архив НЕ кропаем до 2.39: 4:3 оставляем с полями по бокам (pillarbox).
  # Так не теряем 44% кадра и не раздуваем зерно 1953 года в 4 раза.
  # Ч/б, контраст, лёгкое мерцание экспозиции покадрово (как у старой копии).
  $FF -ss "$2" -i "$1" -frames:v "$3" -an -vf "\
fps=$FPS,format=gray,\
scale=-2:${PH}:flags=lanczos,\
eq=contrast=1.12:gamma=0.94,\
eq=brightness='0.022*(random(0)-0.5)':eval=frame,\
pad=${PW}:${PH}:(ow-iw)/2:0:black,format=yuv444p" $ENC "$4"
}
live() {       # ваш исходник (цвет): файл, вход, кадров, выход — кроп до 2.39 и лёгкий грейд
  $FF -ss "$2" -i "$1" -frames:v "$3" -an -vf "\
fps=$FPS,scale=${PW}:${PH}:force_original_aspect_ratio=increase:flags=lanczos,crop=${PW}:${PH},\
eq=contrast=1.08:saturation=0.75:gamma=0.97,\
colorbalance=rs=-0.04:bs=0.05:rh=0.04:bh=-0.03,format=yuv444p" $ENC "$4"
}

# ---------------- монтаж (кадры) ----------------
#  01 00:00:00:00–00:00:01:12  36  чёрный: гул нарастает
#  02 00:00:01:12–00:00:04:00  60  АРХИВ: дом до удара
#  03 00:00:04:00–00:00:04:02   2  вспышка
#  04 00:00:04:02–00:00:05:12  34  АРХИВ: волна сносит дом (почти без звука)
#  05 00:00:05:12–00:00:07:00  36  ИСХОДНИК: персонаж выходит из пыли (звук волны приходит здесь)
#  06 00:00:07:00–00:00:07:12  12  чёрный: абсолютная тишина
#  07 00:00:07:12–00:00:09:12  48  ТИТР (первый кадр — вспышка)
#  08 00:00:09:12–00:00:10:00  12  чёрный: хвост металла
black 36 $B/s01.mkv
if [ -n "${ARCHIVE:-}" ]; then
  archive "$ARCHIVE" "${A02_IN:?}" 60 $B/s02.mkv
  archive "$ARCHIVE" "${A04_IN:?}" 34 $B/s04.mkv
else
  still gfx/slate_02_archive.png 60 $B/s02.mkv
  still gfx/slate_04_archive.png 34 $B/s04.mkv
fi
white 2 $B/s03.mkv
if [ -n "${CHAR:-}" ]; then
  live "$CHAR" "${CHAR_IN:-0}" 36 $B/s05.mkv
else
  still gfx/slate_05_character.png 36 $B/s05.mkv
fi
black 12 $B/s06.mkv
still gfx/title_flash.png 1 $B/s07a.mkv
still gfx/title.png 47 $B/s07b.mkv
black 12 $B/s08.mkv

printf "file '%s'\n" s01.mkv s02.mkv s03.mkv s04.mkv s05.mkv s06.mkv s07a.mkv s07b.mkv s08.mkv > $B/list.txt

# ---------------- плёночный проход + леттербокс + звук ----------------
#  weave    — покадровое смещение кадра на 1–3 px (фильмовый канал)
#  halation — красно-оранжевый ореол вокруг ярких участков (свет рассеивается в подложке плёнки)
#  grain    — зерно в средних тонах через overlay: чистый чёрный и чистый белый не шумят
#  vignette — лёгкое падение света к краям, как у реальной оптики
FILM="\
[0:v]scale=$((PW+12)):$((PH+6)),\
crop=${PW}:${PH}:x='6+2*sin(n*0.71)+1.6*(random(1)-0.5)':y='3+1.4*sin(n*0.43+1)+1.2*(random(2)-0.5)',\
format=gbrp,split[base][hl];\
[hl]curves=all='0/0 0.62/0 1/1',gblur=sigma=14,\
colorchannelmixer=rr=1:gg=0.38:bb=0.16[glow];\
[base][glow]blend=all_mode=screen:all_opacity=0.55,format=yuv444p[pic];\
color=c=0x808080:s=${PW}x${PH}:r=$FPS,format=yuv444p,\
noise=c0s=38:c0f=t+u,gblur=sigma=0.7:planes=1[grain];\
[pic][grain]blend=c0_mode=overlay:c0_opacity=0.55:shortest=1,\
vignette=angle=PI/7:mode=forward,\
pad=1920:1080:0:(1080-${PH})/2:black,format=yuv420p,setsar=1[v]"

$FF -f concat -safe 0 -i $B/list.txt -i sound/mix.wav \
  -filter_complex "$FILM" -map "[v]" -map 1:a \
  -c:v libx264 -preset slow -crf 15 -tune grain -profile:v high -pix_fmt yuv420p \
  -c:a aac -b:a 320k -ar 48000 -frames:v 240 -t 10 -movflags +faststart \
  out/doomsday_teaser_10s.mp4

ffprobe -v error -show_entries format=duration:stream=codec_name,width,height,r_frame_rate,nb_frames \
  -of compact out/doomsday_teaser_10s.mp4
