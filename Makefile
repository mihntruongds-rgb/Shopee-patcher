ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ShopeePatcher
ShopeePatcher_FILES = Tweak.x
ShopeePatcher_CFLAGS = -fobjc-arc
ShopeePatcher_LIBRARIES = substrate

include $(THEOS)/makefiles/tweak.mk
