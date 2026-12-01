export TARGET := iphone:clang:16.5:14.0
export ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaOledDump
InstaOledDump_FILES = Dump.m
InstaOledDump_CFLAGS = -fobjc-arc -fno-modules -Wno-deprecated-declarations
InstaOledDump_FRAMEWORKS = UIKit Foundation
InstaOledDump_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
