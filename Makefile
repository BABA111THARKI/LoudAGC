ARCHS = arm64
TARGET = iphone:clang:latest:11.0
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = LoudAGC
LoudAGC_FILES = LoudAGC.x
LoudAGC_FRAMEWORKS = AudioToolbox AVFoundation
LoudAGC_CFLAGS = -fobjc-arc
include $(THEOS_MAKE_PATH)/tweak.mk
