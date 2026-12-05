TARGET := iphone:clang:latest:9.0
ARCHS := armv7

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = HomeGlass9Prefs

HomeGlass9Prefs_FILES = M26RootListController.m
HomeGlass9Prefs_FRAMEWORKS = UIKit Foundation
HomeGlass9Prefs_PRIVATE_FRAMEWORKS = Preferences
HomeGlass9Prefs_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter
HomeGlass9Prefs_USE_MODULES = 0
HomeGlass9Prefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
