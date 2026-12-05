# Mini26Home - iOS 9.x Rootful Jailbreak Tweak
# Primary target: 32-bit legacy iPads (armv7), plus arm64 if supported by toolchain.
TARGET := iphone:clang:latest:9.0
ARCHS := armv7 arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Mini26Home

Mini26Home_FILES = Tweak.xm \
	tweak/M26Logger.m \
	tweak/M26Preferences.m \
	tweak/M26BlurHelper.m \
	tweak/M26IconManager.m

Mini26Home_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter -I$(CURDIR)/tweak
Mini26Home_FRAMEWORKS = UIKit Foundation CoreGraphics ImageIO QuartzCore

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk

after-install::
	install.exec "killall -9 SpringBoard"
