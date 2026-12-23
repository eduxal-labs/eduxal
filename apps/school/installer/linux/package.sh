#!/usr/bin/env bash
# Packages the Linux release bundle as installers, so nobody has to unpack a tar.gz:
#   eduxal-linux-x64.deb       double-click to install on Ubuntu/Debian (Software Install), adds a menu entry
#   eduxal-linux-x64.AppImage  one file that runs on any distro (mark it executable, then open it)
# Usage (from apps/school, after `flutter build linux --release`): installer/linux/package.sh <version>
set -euo pipefail
VERSION="${1:-0.0.0}"
HERE="$(cd "$(dirname "$0")" && pwd)"
BUNDLE=build/linux/x64/release/bundle
ICON=../../packages/eduxal_core/assets/logo.png
rm -rf pkg && mkdir -p pkg

# --- .deb ---
D=pkg/deb
mkdir -p "$D/DEBIAN" "$D/opt/eduxal" "$D/usr/bin" "$D/usr/share/applications" "$D/usr/share/icons/hicolor/512x512/apps"
cp -r "$BUNDLE"/. "$D/opt/eduxal/"
ln -s /opt/eduxal/eduxal "$D/usr/bin/eduxal"
cp "$HERE/eduxal.desktop" "$D/usr/share/applications/"
cp "$ICON" "$D/usr/share/icons/hicolor/512x512/apps/eduxal.png"
cat > "$D/DEBIAN/control" <<CTL
Package: eduxal
Version: ${VERSION}
Section: education
Priority: optional
Architecture: amd64
Depends: libgtk-3-0, libpulse0, libgstreamer1.0-0, libgstreamer-plugins-base1.0-0, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good
Maintainer: Eduxal <support@eduxal.com>
Homepage: https://eduxal.com
Description: Eduxal
 Eduxal for school owners, staff and guardians: works offline, syncs with the school.
CTL
dpkg-deb --root-owner-group --build "$D" eduxal-linux-x64.deb

# --- AppImage ---
A=pkg/AppDir
mkdir -p "$A/usr/bin"
cp -r "$BUNDLE"/. "$A/usr/bin/"
cp "$HERE/eduxal.desktop" "$A/"
cp "$ICON" "$A/eduxal.png"
cat > "$A/AppRun" <<'RUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/eduxal" "$@"
RUN
chmod +x "$A/AppRun"
TOOL=pkg/appimagetool
curl -fsSL -o "$TOOL" https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
chmod +x "$TOOL"
ARCH=x86_64 "$TOOL" --appimage-extract-and-run "$A" eduxal-linux-x64.AppImage
ls -la eduxal-linux-x64.deb eduxal-linux-x64.AppImage
