#!/bin/bash
# Compile InstaBlack.dylib avec Theos (THEOS doit être défini).
set -e
[ -z "$THEOS" ] && { echo "THEOS non défini"; exit 1; }
make clean && make
find .theos/obj -name 'InstaBlack.dylib' -exec cp {} ./InstaBlack.dylib \;
echo "OK -> InstaBlack.dylib"
