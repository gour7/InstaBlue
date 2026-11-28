export TARGET := iphone:clang:latest:16.3
export ARCHS = arm64
INSTALL_TARGET_PROCESSES = Instagram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = InstaBlack
InstaBlack_FILES = Tweak.x Hooks/Messages.x OLEDManager.m Preferences.m
InstaBlack_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
InstaBlack_FRAMEWORKS = UIKit Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
