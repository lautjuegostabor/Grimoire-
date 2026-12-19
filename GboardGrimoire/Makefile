ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = GboardGrimoire
GboardGrimoire_FILES = Injected.m
GboardGrimoire_FRAMEWORKS = UIKit QuartzCore CoreText
GboardGrimoire_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
GboardGrimoire_LDFLAGS = -Wl,-install_name,@loader_path/Frameworks/GboardGrimoire.dylib

include $(THEOS_MAKE_PATH)/library.mk
