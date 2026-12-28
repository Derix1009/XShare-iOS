PROFILE ?= modern

ifeq ($(PROFILE),legacy)
ARCHS = armv7
TARGET = iphone:clang:9.3:5.0
APP_CFLAGS_EXTRA = -DXSHARE_LEGACY=1 -mno-thumb
else
ARCHS = arm64
TARGET = iphone:clang:16.5:11.0
APP_CFLAGS_EXTRA = -DXSHARE_MODERN=1
endif

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = XShare
XShare_USE_MODULES = 0
XShare_FILES = $(wildcard *.m) $(wildcard *.c)
XShare_FRAMEWORKS = UIKit Foundation CoreGraphics CoreImage AVFoundation Security QuartzCore CFNetwork
XShare_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unguarded-availability -Wno-unguarded-availability-new $(APP_CFLAGS_EXTRA)

include $(THEOS_MAKE_PATH)/application.mk