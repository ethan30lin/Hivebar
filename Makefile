.PHONY: build debug test install release icon
build:
	./build.sh

debug:
	CONFIGURATION=debug ./build.sh

test:
	swift test

install: build
	./install.sh

release: test
	./package.sh

icon:
	mkdir -p build
	swift Support/GenerateIcon.swift build/AppIcon.iconset
	iconutil -c icns build/AppIcon.iconset -o Support/AppIcon.icns
