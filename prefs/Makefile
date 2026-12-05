TARGET := iphone:clang:latest:9.0
ARCHS := armv7

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = Mini26HomePrefs

Mini26HomePrefs_FILES = M26RootListController.m
Mini26HomePrefs_FRAMEWORKS = UIKit Foundation
Mini26HomePrefs_PRIVATE_FRAMEWORKS = Preferences
Mini26HomePrefs_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter
Mini26HomePrefs_USE_MODULES = 0
Mini26HomePrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
