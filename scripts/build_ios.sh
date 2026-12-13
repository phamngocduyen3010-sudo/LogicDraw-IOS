#!/usr/bin/env bash
set -euo pipefail
xcodegen generate
xcodebuild -project LogicDraw.xcodeproj -scheme LogicDraw -configuration Release -destination 'generic/platform=iOS' clean build
