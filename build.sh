#!/bin/bash
# Builds InstaOled.dylib and the rootless .deb with Theos ($THEOS must be set).
set -euo pipefail
[ -n "${THEOS:-}" ] || { echo "THEOS is not set" >&2; exit 1; }
make clean package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless
cp .theos/obj/InstaOled.dylib ./InstaOled.dylib
echo "OK -> InstaOled.dylib, packages/*.deb"
