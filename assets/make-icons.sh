#!/bin/zsh
# Regenerates the app icon (AppIcon.icns) and the extension icons from assets/logo.svg.
# Needs a renderer: swiftc compiles assets/render.swift on the fly.
set -e
cd "$(dirname "$0")"
R=$(mktemp -d)
swiftc -O render.swift -o $R/render
mkdir -p $R/AppIcon.iconset ../extension/icons
for s in 16 32 128 256 512; do
  $R/render logo.svg $R/AppIcon.iconset/icon_${s}x${s}.png $s
  $R/render logo.svg $R/AppIcon.iconset/icon_${s}x${s}@2x.png $((s*2))
done
iconutil -c icns $R/AppIcon.iconset -o ../Resources/AppIcon.icns
for s in 16 32 48 128; do $R/render logo.svg ../extension/icons/icon-$s.png $s; done
$R/render logo.svg logo.png 1024
rm -rf $R
echo "Icons generated"
