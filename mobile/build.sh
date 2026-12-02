#!/bin/bash
set -euo pipefail
mobile_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$mobile_dir"
case "${1:-}" in
  android|ios) platform="$1" ;;
  android-release) platform=android ;;
  ios-sim) platform=ios ;;
  ios-ipa|ios-ipa-basic)
    platform=ios
    if [[ $# != 2 || ! $2 =~ ^[A-Z0-9]{10}$ ]]; then
      echo "Usage: mobile/build.sh $1 TEAM_ID (10 uppercase letters or digits)" >&2
      exit 2
    fi
    ;;
  *) echo "Usage: mobile/build.sh android | android-release | ios | ios-sim | ios-ipa TEAM_ID | ios-ipa-basic TEAM_ID" >&2; exit 2 ;;
esac
if [[ "$platform" == ios ]]; then
  sdk="iphoneos"
  if [[ "$1" == ios-sim ]]; then sdk="iphonesimulator"; fi
  # xcrun distinguishes a missing SDK from a pending Xcode license or setup step.
  xcrun --sdk "$sdk" --show-sdk-path >/dev/null
fi
mkdir -p .build/bin ".build/$platform"
node build-ui.mjs
if [[ "$platform" == android ]]; then bash android/fetch-webkit.sh "$mobile_dir/.build/android"; fi
bash scripts/licenses.sh "$platform"
(
  cd bindings
  go build -o ../.build/bin/gomobile golang.org/x/mobile/cmd/gomobile
  go build -o ../.build/bin/gobind golang.org/x/mobile/cmd/gobind
)
export PATH="$mobile_dir/.build/bin:$PATH"
if [[ -n "${JAVA_HOME:-}" ]]; then export PATH="$JAVA_HOME/bin:$PATH"; fi
if [[ "$platform" == ios ]]; then
  brand=".build/ios/Assets.xcassets/CageMark.imageset"
  mkdir -p "$brand"
  cp ../ui/src/logo.png "$brand/mark.png"
  printf '%s\n' '{"images":[{"filename":"mark.png","idiom":"universal"}],"info":{"author":"xcode","version":1}}' > "$brand/Contents.json"
  devices=".build/ios/Assets.xcassets/PairDevices.imageset"
  mkdir -p "$devices"
  cp assets/pair-devices.png "$devices/devices.png"
  sed 's/mark.png/devices.png/' "$brand/Contents.json" > "$devices/Contents.json"
  icon=".build/ios/Assets.xcassets/AppIcon.appiconset"
  mkdir -p "$icon"
  printf '%s\n' '{"info":{"author":"xcode","version":1}}' > ".build/ios/Assets.xcassets/Contents.json"
  cp ios/AppIcon.json "$icon/Contents.json"
  # App Store Connect rejects iOS app icons with an alpha channel; flatten onto the icon background.
  swift - "$mobile_dir/../ui/src/logo.png" "$icon/Cage.png" <<'SWIFT'
import CoreGraphics
import Foundation
import ImageIO

let args = CommandLine.arguments
let srcURL = URL(fileURLWithPath: args[1])
let dstURL = URL(fileURLWithPath: args[2])
guard let src = CGImageSourceCreateWithURL(srcURL as CFURL, nil),
      let img = CGImageSourceCreateImageAtIndex(src, 0, nil),
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8,
                          bytesPerRow: 0, space: space,
                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
      let dest = CGImageDestinationCreateWithURL(dstURL as CFURL, "public.png" as CFString, 1, nil) else {
  fputs("Failed to generate opaque 1024x1024 iOS AppIcon\n", stderr)
  exit(1)
}
ctx.setFillColor(red: 254.0 / 255.0, green: 252.0 / 255.0, blue: 248.0 / 255.0, alpha: 1.0)
ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
ctx.interpolationQuality = .high
ctx.draw(img, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
guard let out = ctx.makeImage() else { exit(1) }
CGImageDestinationAddImage(dest, out, nil)
if !CGImageDestinationFinalize(dest) { exit(1) }
SWIFT
  version="$(tr -d '\r\n' < "$mobile_dir/../VERSION")"
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || { echo 'Invalid application VERSION.' >&2; exit 2; }
  ios_settings=(MARKETING_VERSION="$version")
  if [[ -n "${CAGE_APP_ID:-}" ]]; then ios_settings+=(CAGE_APP_ID="$CAGE_APP_ID"); fi
  # One arm64 iPhone slice and one simulator slice for this Mac.
  # Each platform framework is then passed to -create-xcframework exactly once.
  (cd bindings && gomobile bind -target="ios/arm64,iossimulator/$(go env GOHOSTARCH)" -iosversion=17.0 -o "$mobile_dir/.build/ios/Cagemobile.xcframework" .)
  if [[ "$1" == ios-ipa* ]]; then
    scheme=CageMobile
    ipa_name="SuperCage-$version-ios.ipa"
    if [[ "$1" == ios-ipa-basic ]]; then
      scheme=CageMobileBasic
      ipa_name="SuperCage-$version-ios-basic.ipa"
    fi
    output=$(mktemp -d "$mobile_dir/.build/ios/device-XXXXXXXX")
    # Automatic signing creates or updates the development profile only when
    # xcodebuild may contact the developer service with the Xcode account.
    xcodebuild -project ios/CageMobile.xcodeproj -scheme "$scheme" -configuration Release \
      -destination 'generic/platform=iOS' -archivePath "$output/CageMobile.xcarchive" \
      -allowProvisioningUpdates \
      DEVELOPMENT_TEAM="$2" "${ios_settings[@]}" archive
    xcodebuild -exportArchive -archivePath "$output/CageMobile.xcarchive" \
      -exportOptionsPlist ios/DebuggingExport.plist -exportPath "$output/export" \
      -allowProvisioningUpdates
    raw_ipa="$output/export/$scheme.ipa"
    # Inspect the exported payload, which Xcode can re-sign after archiving.
    ditto -x -k "$raw_ipa" "$output/check"
    app="$output/check/Payload/$scheme.app"
    test -s "$app/embedded.mobileprovision"
    codesign --verify --deep --strict "$app"
    rm -r "$output/check"
    ipa="$output/$ipa_name"
    cp "$raw_ipa" "$ipa"
    printf 'SuperCage iPhone development IPA: %s\n' "$ipa"
  elif [[ "$1" == ios-sim ]]; then
    xcodebuild -project ios/CageMobile.xcodeproj -target CageMobile -sdk iphonesimulator -configuration Debug \
      CODE_SIGNING_ALLOWED=NO SYMROOT="$mobile_dir/.build/ios/products-sim" OBJROOT="$mobile_dir/.build/ios/obj-sim" \
      "${ios_settings[@]}" build
  else
    xcodebuild -project ios/CageMobile.xcodeproj -target CageMobile -sdk iphoneos -configuration Debug \
      CODE_SIGNING_ALLOWED=NO SYMROOT="$mobile_dir/.build/ios/products" OBJROOT="$mobile_dir/.build/ios/obj" \
      "${ios_settings[@]}" build
  fi
else
  : "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
  (cd bindings && gomobile bind -target=android/arm64 -androidapi=26 \
    -ldflags='-extldflags=-Wl,-z,max-page-size=16384,-z,common-page-size=16384' \
    -o "$mobile_dir/.build/android/Cagemobile.aar" .)
  if [[ "$1" == android-release ]]; then
    bash android/package.sh --release
  else
    bash android/package.sh
  fi
fi
