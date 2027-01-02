#!/bin/bash
# Makes a film of a demo page on the Mac, after run_mac.sh has built the demo: pictures (show_<page>/0000.png...) in the
# runner's save folder, one for every 1/60 s whatever the computer needs for it. Nothing is played.
#     bash tools/mac/show_mac.sh [page] [from second] [seconds] [work folder]
# Pages: world, night, dragon, fire, wall, tape, toys, planes, face
P="${1:-world}"; D="${4:-/tmp/gmx_gmar}/bin/game.ios"; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/show_$P"; rm -rf "$S"; L=/tmp/gmar_show.log; rm -f $L
open -n -a "$RT/mac/YoYo Runner.app" --env GMAR_SHOW=$P --env GMAR_FROM=${2:-0} --env GMAR_LONG=${3:-10} --stdout $L --stderr $L --args -game "$D"
for i in $(seq 60); do pgrep -f "game $D" >/dev/null && break; sleep 1; done; sleep 2; for i in $(seq 2400); do pgrep -f "game $D" >/dev/null || break; sleep 1; done
pkill -f "game $D"; grep -A6 "ERROR" $L | head -20; grep "failed" $L | head; ls "$S" | wc -l; echo "film done"
