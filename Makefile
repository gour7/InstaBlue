export TARGET := iphone:clang:latest:14.0
export ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaBlack
InstaBlack_FILES = Tweak.x Hooks/Messages.x OLEDManager.m Preferences.m SettingsMenu.m
InstaBlack_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-function
InstaBlack_FRAMEWORKS = UIKit Foundation
# Hooks via le runtime ObjC : la dylib ne dépend pas de CydiaSubstrate/ElleKit,
# elle s'injecte donc directement dans l'IPA (Feather, Sideloadly, Esign…).
InstaBlack_LOGOS_DEFAULT_GENERATOR = internal

include $(THEOS_MAKE_PATH)/tweak.mk
