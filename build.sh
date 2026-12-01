#!/bin/bash
# Builds InstaBlue.dylib and the rootless .deb with Theos ($THEOS must be set).
set -euo pipefail
[ -n "${THEOS:-}" ] || { echo "THEOS is not set" >&2; exit 1; }
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
cp .theos/obj/InstaBlue.dylib ./InstaBlue.dylib
echo "OK -> InstaBlue.dylib, packages/*.deb"
