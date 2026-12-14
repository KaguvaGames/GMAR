#!/bin/bash
# From the laptop: copies the repository to the Windows PC (C:\gmx\gmar\GMAR), builds GMAR.dll, builds the demo, runs the
# autotest in the logged-in desktop session, and brings GMAR.dll and the results (<out folder>) back.
#     bash tools/windows/all.sh <out folder> [-SkipNative]
set -e
OUT="${1:?out folder}"; mkdir -p "$OUT"
cd "$(dirname "$0")/../../.."
q() { grep -v "post-quantum\|store now\|server may need" || true; }
ssh windowspc 'cmd /c "if not exist C:\gmx\gmar mkdir C:\gmx\gmar"' 2>&1 | q
ssh windowspc 'cmd /c "rmdir /s /q C:\gmx\gmar\GMAR\source\GMAR_gml\objects C:\gmx\gmar\GMAR\source\GMAR_gml\rooms"' > /dev/null 2>&1 || true
tar cf - --exclude=.git --exclude=out --exclude=arcore --exclude='*.dylib' --exclude='*.so' GMAR | ssh windowspc 'cd C:\gmx\gmar && tar xf -' 2>&1 | q
PS='powershell -NoProfile -ExecutionPolicy Bypass -File C:\gmx\gmar\GMAR\tools\windows'
if [ "$2" != "-SkipNative" ]; then
    ssh windowspc "$PS\\build.ps1" 2>&1 | q
    scp -q windowspc:C:/gmx/gmar/GMAR/source/GMAR_gml/extensions/GMAR/GMAR.dll GMAR/source/GMAR_gml/extensions/GMAR/ 2>&1 | q
fi
ssh windowspc "$PS\\task.ps1" 2>&1 | q
scp -q "windowspc:C:/gmx/gmar/work/out/*" "$OUT/" 2>&1 | q
