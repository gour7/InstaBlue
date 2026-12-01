#!/bin/bash
# Compile InstaOled.dylib avec Theos (THEOS doit être défini).
set -e
[ -z "$THEOS" ] && { echo "THEOS non défini"; exit 1; }
make clean && make
find .theos/obj -name 'InstaOled.dylib' -exec cp {} ./InstaOled.dylib \;
echo "OK -> InstaOled.dylib"
