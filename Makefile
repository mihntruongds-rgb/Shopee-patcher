ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BlockBlastImGui

# Include ImGui source files
BlockBlastImGui_FILES = Tweak.xm ImGui/imgui.cpp ImGui/imgui_draw.cpp ImGui/imgui_tables.cpp ImGui/imgui_widgets.cpp ImGui/backends/imgui_impl_metal.mm
BlockBlastImGui_CFLAGS = -fobjc-arc -x objective-c++
BlockBlastImGui_CCFLAGS = -std=c++17 -fno-exceptions -fno-rtti
BlockBlastImGui_FRAMEWORKS = UIKit Foundation Metal MetalKit QuartzCore
BlockBlastImGui_LIBRARIES = substrate

include $(THEOS)/makefiles/tweak.mk
