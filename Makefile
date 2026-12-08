ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = MinhOS
MinhOS_FILES = Tweak.x
MinhOS_CFLAGS = -fobjc-arc
MinhOS_LIBRARIES = substrate
MinhOS_FRAMEWORKS = UIKit Foundation QuartzCore

include $(THEOS)/makefiles/tweak.mk
