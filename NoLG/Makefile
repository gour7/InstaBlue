export TARGET := iphone:clang:16.5:14.0
export ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaNoLG

# Shares the safe-mode code with InstaOled, with its own crash counter.
InstaNoLG_FILES = \
	Sources/Tweak.x \
	../Sources/Core/SafeMode.m

IO_VERSION := $(shell grep '^Version:' control | cut -d' ' -f2)

# Clang modules are off: parallel builds could race on the shared module cache ("signature
# mismatch"), and the sources only use #import.
InstaNoLG_CFLAGS = -fobjc-arc -fno-modules -fvisibility=hidden -Wno-deprecated-declarations \
	-Wno-unused-function -I../Sources \
	-DIO_VERSION='"$(IO_VERSION)"' -DIO_SAFEMODE_SUITE='"com.instanolg.safemode"'
InstaNoLG_LDFLAGS = -Wl,-dead_strip
InstaNoLG_FRAMEWORKS = UIKit Foundation

# Hooks go through the Objective-C runtime: no CydiaSubstrate/ElleKit dependency, so the dylib
# can be injected straight into a decrypted IPA.
InstaNoLG_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
