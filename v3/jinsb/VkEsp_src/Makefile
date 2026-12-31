# VkEsp - Van ESP (read + W2S + draw box in SpringBoard). Built for jinsb with tools/add_tweak.sh.
TARGET := iphone:clang:latest:15.0
ARCHS = arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = VkEsp
VkEsp_FILES = Tweak.x
VkEsp_CFLAGS = -fobjc-arc
VkEsp_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
