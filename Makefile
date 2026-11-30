APP_NAME = TouchKeys
APP = build/$(APP_NAME).app
CC = clang
PDF = Templates/TouchKeys-Magic-Trackpad.pdf
PDF2 = Templates/TouchKeys-Magic-Trackpad-Layout-2.pdf
PROFILES = $(wildcard Languages/*.json)
LANG_NAMES = $(basename $(notdir $(PROFILES)))
LANG_PDFS = $(foreach lang,$(LANG_NAMES),Templates/$(lang)-Layout-1.pdf Templates/$(lang)-Layout-2.pdf)
FLAGS = -Wall -Wextra -Wno-unused-parameter -Werror
all: $(APP)/Contents/MacOS/$(APP_NAME)

$(APP)/Contents/MacOS/$(APP_NAME): Sources/main.m Sources/Trackpad.m Sources/Trackpad.h Sources/Layout.c Sources/Layout.h Sources/Calibration.c Sources/Calibration.h $(PDF) $(PDF2) $(LANG_PDFS) $(PROFILES) Info.plist Makefile
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp $(PDF) $(PDF2) $(LANG_PDFS) $(PROFILES) $(APP)/Contents/Resources/
	cp Info.plist $(APP)/Contents/
	plutil -replace CFBundleName -string $(APP_NAME) $(APP)/Contents/Info.plist
	plutil -replace CFBundleExecutable -string $(APP_NAME) $(APP)/Contents/Info.plist
	$(CC) $(FLAGS) $(TARGET_FLAGS) -fobjc-arc Sources/main.m Sources/Trackpad.m Sources/Layout.c Sources/Calibration.c -framework Cocoa -framework Carbon -framework ApplicationServices -o $@
	codesign --force --sign - $(APP)

.PHONY: all apple-silicon test run
apple-silicon:
	$(MAKE) all APP_NAME=TouchKeys-Apple-silicon TARGET_FLAGS="-target arm64-apple-macos13.0"

test: all
	$(CC) $(FLAGS) Tests/layout.c Sources/Layout.c -o build/layout-test
	build/layout-test
	$(CC) $(FLAGS) -fobjc-arc Tests/gestures.m Sources/Trackpad.m Sources/Layout.c Sources/Calibration.c -framework Cocoa -framework Carbon -framework ApplicationServices -o build/gesture-test
	build/gesture-test
	codesign --verify $(APP)

run: all
	open $(APP)

build/draw-layout: Tools/DrawLayout.m Sources/Layout.c Sources/Layout.h
	mkdir -p build Templates
	$(CC) $(FLAGS) -fobjc-arc Tools/DrawLayout.m Sources/Layout.c -framework Foundation -framework CoreText -framework CoreGraphics -o build/draw-layout

$(PDF): build/draw-layout
	build/draw-layout $@ 1

$(PDF2): build/draw-layout
	build/draw-layout $@ 2

Templates/%-Layout-1.pdf: Languages/%.json build/draw-layout
	build/draw-layout $@ 1 $<

Templates/%-Layout-2.pdf: Languages/%.json build/draw-layout
	build/draw-layout $@ 2 $<
