#!/bin/sh
# Renders the app icon and docs/icon.png from the same drawing code the app uses for caps.
set -e
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
swiftc -O -o "$out/icon" scripts/icon/main.swift iBottleCapSoccer/Design/CapArt.swift \
  iBottleCapSoccer/Engine/Catalog.swift iBottleCapSoccer/Engine/Surface.swift iBottleCapSoccer/Engine/SeededRandom.swift
"$out/icon" iBottleCapSoccer/Assets.xcassets/AppIcon.appiconset/icon-1024.png docs/icon.png
rm -rf "$out"
