ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BlockBlastImGui

# File lists
BlockBlastImGui_FILES = Tweak.xm imgui/imgui.cpp imgui/imgui_draw.cpp imgui/imgui_tables.cpp imgui/imgui_widgets.cpp imgui/backends/imgui_impl_metal.mm

# Separate flags for Objective-C++ and pure C++
Tweak.xm_CFLAGS = -fobjc-arc -x objective-c++
imgui_impl_metal.mm_CFLAGS = -fobjc-arc -x objective-c++

# C++ flags for ImGui core
BlockBlastImGui_CCFLAGS = -std=c++17 -fno-exceptions -fno-rtti

BlockBlastImGui_FRAMEWORKS = UIKit Foundation Metal MetalKit QuartzCore
BlockBlastImGui_LIBRARIES = substrate

include $(THEOS)/makefiles/tweak.mk
