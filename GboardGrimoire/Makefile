ARCHS = arm64
TARGET = iphone:clang:latest:12.0

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = GboardGrimoire
GboardGrimoire_FILES = Injected.m
GboardGrimoire_FRAMEWORKS = UIKit QuartzCore CoreText
GboardGrimoire_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wall
GboardGrimoire_LDFLAGS = -Wl,-install_name,@executable_path/Frameworks/GboardGrimoire.dylib

include $(THEOS_MAKE_PATH)/library.mk

.PHONY: print-grimoire-product
print-grimoire-product:
	@printf '%s\n' "$(abspath $(THEOS_OBJ_DIR)/$(LIBRARY_NAME).dylib)"
