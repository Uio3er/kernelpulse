#!/bin/bash
set -e
xcodegen generate
xcodebuild archive \
  -project KernelPulse.xcodeproj \
  -scheme KernelPulse \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/KernelPulse.xcarchive \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO
mkdir -p Payload
cp -r build/KernelPulse.xcarchive/Products/Applications/KernelPulse.app Payload/
zip -r KernelPulse.ipa Payload
