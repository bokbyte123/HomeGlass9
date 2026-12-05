# HomeGlass9 - iOS 9.x Rootful Jailbreak Tweak
# Target: armv7 ONLY (32-bit legacy iPads on iOS 9: iPad 2, iPad 3, iPad 4, iPad mini 1).
TARGET := iphone:clang:latest:9.0
ARCHS := armv7

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HomeGlass9

HomeGlass9_FILES = Tweak.xm \
	tweak/M26Logger.m \
	tweak/M26Preferences.m \
	tweak/M26BlurHelper.m \
	tweak/M26IconManager.m \
	tweak/M26IconStyle.m

HomeGlass9_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter -I$(CURDIR)/tweak
HomeGlass9_FRAMEWORKS = UIKit Foundation CoreGraphics ImageIO QuartzCore

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk

after-install::
	install.exec "killall -9 SpringBoard"
