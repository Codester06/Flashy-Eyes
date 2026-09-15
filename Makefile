.PHONY: all build app run clean

all: app

SDK_ARG := $(shell if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]; then echo "--sdk /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"; fi)

build:
	swift build $(SDK_ARG)

app:
	bash scripts/build_app.sh

run: app
	open "dist/Flashy Eyes.app"

clean:
	rm -rf .build dist
