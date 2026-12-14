#!/bin/bash
# macOS (or Linux): builds and runs the hand-off test, with the address and undefined-behaviour sanitizers.
set -e
cd "$(dirname "$0")"
SRC=../../source/GMAR_gml/extensions/GMAR/source/src
OUT="${TMPDIR:-/tmp}/gmar_handoff_test"
c++ -std=c++17 -g -Wall -fsanitize=address,undefined -I$SRC -I$SRC/native -I$SRC/include test.cpp $SRC/native/ar_handoff.cpp $SRC/sim/ar_sim.cpp -o "$OUT"
"$OUT"
