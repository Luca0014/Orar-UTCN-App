#!/bin/bash
# Construieste Orar.ipa NESEMNAT (pentru sideload cu AltStore / Sideloadly / SideStore,
# care il semneaza cu Apple ID-ul tau gratuit).
# Necesita Xcode si XcodeGen (brew install xcodegen).
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate
rm -rf build
xcodebuild \
  -project Orar.xcodeproj \
  -scheme Orar \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/dd \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build

mkdir -p build/Payload
cp -R build/dd/Build/Products/Release-iphoneos/Orar.app build/Payload/
(cd build && zip -qry Orar.ipa Payload)
echo "Gata: $(pwd)/build/Orar.ipa"
