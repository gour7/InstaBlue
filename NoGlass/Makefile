export TARGET := iphone:clang:16.5:14.0
export ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaOledNoGlass

InstaOledNoGlass_FILES = \
	Sources/NoGlass.x \
	../Sources/Core/SafeMode.m

IO_VERSION := $(shell grep '^Version:' control | cut -d' ' -f2)

# Clang modules are off: parallel builds could race on the shared module cache.
InstaOledNoGlass_CFLAGS = -fobjc-arc -fno-modules -fvisibility=hidden -Wno-deprecated-declarations \
	-Wno-unused-function -I../Sources \
	-DIO_VERSION='"$(IO_VERSION)"' -DIO_SAFEMODE_SUITE='"com.instaoled.noglass.safemode"'
InstaOledNoGlass_LDFLAGS = -Wl,-dead_strip
InstaOledNoGlass_FRAMEWORKS = UIKit Foundation

# Objective-C runtime hooks only: no Substrate/ElleKit dependency, injectable into an IPA.
InstaOledNoGlass_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
