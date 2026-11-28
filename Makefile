APP = build/TouchKeys.app
CC = clang
FLAGS = -Wall -Wextra -Wno-unused-parameter -Werror
all: $(APP)/Contents/MacOS/TouchKeys

$(APP)/Contents/MacOS/TouchKeys: Sources/main.m Sources/Trackpad.m Sources/Trackpad.h Sources/Layout.c Sources/Layout.h Info.plist Makefile
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/
	$(CC) $(FLAGS) -fobjc-arc Sources/main.m Sources/Trackpad.m Sources/Layout.c -framework Cocoa -framework ApplicationServices -o $@
	codesign --force --sign - $(APP)

test: all
	$(CC) $(FLAGS) Tests/layout.c Sources/Layout.c -o build/layout-test
	build/layout-test
	$(CC) $(FLAGS) -fobjc-arc Tests/gestures.m Sources/Trackpad.m Sources/Layout.c -framework Cocoa -framework ApplicationServices -o build/gesture-test
	build/gesture-test
	codesign --verify $(APP)

run: all
	open $(APP)
