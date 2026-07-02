VERSION := 1.0
SCHEME  := ChickSimHelper
PROJECT := ChickSimHelper.xcodeproj
APP     := Build/Products/Release/$(SCHEME).app
DMG     := $(SCHEME)-$(VERSION).dmg
TMP     := /tmp/chicksimhelper-dmg

.PHONY: build dev release dmg clean

# Build + launch (dev)
run:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug build
	@pkill -x $(SCHEME) 2>/dev/null; sleep 0.3; open "Build/Products/Debug/$(SCHEME).app"

# Debug build only
dev:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug build

# Release build
build:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Release build

# Release build + package as DMG
release: build dmg

dmg:
	@rm -rf $(TMP) && mkdir -p $(TMP)
	@cp -r "$(APP)" $(TMP)/
	@ln -s /Applications $(TMP)/Applications
	hdiutil create -volname "$(SCHEME)" \
	  -srcfolder $(TMP) \
	  -ov -format UDZO \
	  "$(DMG)"
	@rm -rf $(TMP)
	@echo "\nDone: $(DMG)"

clean:
	@rm -rf Build/
	@rm -f *.dmg
	@echo "Cleaned"
