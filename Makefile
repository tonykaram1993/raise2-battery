APP = Raise 2 Battery.app
APPDIR ?= $(HOME)/Applications
BIN = raise2-battery

.PHONY: build icon test install uninstall clean

build:
	swift build -c release
	rm -rf ".build/$(APP)"
	mkdir -p ".build/$(APP)/Contents/MacOS" ".build/$(APP)/Contents/Resources"
	cp Info.plist ".build/$(APP)/Contents/"
	cp AppIcon.icns ".build/$(APP)/Contents/Resources/"
	cp "$$(swift build -c release --show-bin-path)/$(BIN)" ".build/$(APP)/Contents/MacOS/"
	codesign --force --sign - ".build/$(APP)"

icon:
	mkdir -p .build
	swiftc -swift-version 6 -parse-as-library -o .build/app-icon \
		scripts/AppIcon.swift Sources/raise2-battery/KeyboardIcon.swift
	rm -rf .build/AppIcon.iconset
	.build/app-icon .build/AppIcon.iconset
	iconutil -c icns .build/AppIcon.iconset -o AppIcon.icns

test:
	swift test

install: build
	mkdir -p "$(APPDIR)"
	-pkill -x $(BIN)
	rm -rf "$(APPDIR)/$(APP)"
	cp -R ".build/$(APP)" "$(APPDIR)/"
	open "$(APPDIR)/$(APP)"

uninstall:
	-pkill -x $(BIN)
	rm -rf "$(APPDIR)/$(APP)"

clean:
	rm -rf .build
