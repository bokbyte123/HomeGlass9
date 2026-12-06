TARGET := iphone:clang:latest:9.0
ARCHS := armv7

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = HomeGlass9Prefs

HG9_BUILD_NUM := $(or $(strip $(HG9_BUILD)),$(strip $(GITHUB_RUN_NUMBER)),local)
HomeGlass9Prefs_FILES = M26RootListController.m M26PreviewCell.m M26TintColorCell.m M26SliderCell.m M26IconStyleLink.m
HomeGlass9Prefs_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore
HomeGlass9Prefs_PRIVATE_FRAMEWORKS = Preferences
HomeGlass9Prefs_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter -DHG9_BUILD=$(HG9_BUILD_NUM)
HomeGlass9Prefs_USE_MODULES = 0
HomeGlass9Prefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk

internal-stage::
	$(ECHO_NOTHING)mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/HomeGlass9Prefs.plist$(ECHO_END)
