export TARGET := iphone:clang:16.5:14.0
export ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaOled
InstaOled_FILES = Tweak.x Hooks/Messages.x Hooks/Palette.x Hooks/ColorCreation.x Hooks/Glass.x OLEDManager.m SafeMode.m
IO_VERSION := $(shell grep '^Version:' control | cut -d' ' -f2)
InstaOled_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-function -DIO_VERSION='"$(IO_VERSION)"'
InstaOled_FRAMEWORKS = UIKit Foundation QuartzCore
# Hooks via le runtime ObjC : la dylib ne dépend pas de CydiaSubstrate/ElleKit,
# elle s'injecte donc directement dans l'IPA (Feather, Sideloadly, Esign…).
InstaOled_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
