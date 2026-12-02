export TARGET := iphone:clang:16.5:14.0
export ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaBlue

InstaBlue_FILES = \
	Sources/Tweak.x \
	Sources/Hooks/ColorCreation.x \
	Sources/Hooks/Palette.x \
	Sources/Hooks/Messages.x \
	Sources/Hooks/Menu.x \
	Sources/Hooks/NoLiquidGlass.x \
	Sources/Hooks/Extras.x \
	Sources/Hooks/KeychainFix.m \
	Sources/Hooks/SideloadFix.x \
	Sources/Hooks/FeedFilter.x \
	Sources/Hooks/AdInsertion.m \
	Sources/Hooks/CopyText.x \
	Sources/Core/OLEDManager.m \
	Sources/Core/SafeMode.m \
	Sources/Core/Mods.m \
	Sources/Core/Prefs.m \
	Sources/Core/IORebind.m \
	Sources/Menu/ModsMenu.m

IO_VERSION := $(shell grep '^Version:' control | cut -d' ' -f2)

InstaBlue_CFLAGS = -fobjc-arc -fno-modules -fvisibility=hidden -Wno-deprecated-declarations -Wno-unused-function \
	-DIO_VERSION='"$(IO_VERSION)"'
InstaBlue_LDFLAGS = -Wl,-dead_strip
InstaBlue_FRAMEWORKS = UIKit Foundation QuartzCore Security

# Clang modules are off: parallel builds could race on the shared module cache ("signature
# mismatch"), and the sources only use #import.

# Hooks go through the Objective-C runtime: the dylib does not depend on CydiaSubstrate or
# ElleKit, so it can be injected straight into a decrypted IPA (Feather, Sideloadly, Esign…).
InstaBlue_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
