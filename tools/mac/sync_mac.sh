#!/bin/bash
# Copies the repository to the Mac mini (~/Github/GMAR), without build output and Google's libraries.
set -e
cd "$(dirname "$0")/../../.."
tar --exclude=.git --exclude=out --exclude=arcore -cf - GMAR | ssh macmini "cd ~/Github && rm -rf GMAR/source/GMAR_gml/objects GMAR/source/GMAR_gml/rooms && tar xf -" 2>&1 | grep -v "post-quantum\|store now\|server may need" || true
