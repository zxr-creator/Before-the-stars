#!/usr/bin/env bash
# Build an Ubuntu desktop package on a native Debian-compatible host.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
(cd apps/web && npm ci --no-fund --no-audit && npm run build)
cargo build --locked --release -p bts-server
binary="$root/target/release/bts"
version=$("$binary" --version | cut -d' ' -f2)
arch=$(dpkg --print-architecture)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cd "$stage"

install -Dm755 "$binary" pkg/usr/bin/before-the-stars
strip --strip-unneeded pkg/usr/bin/before-the-stars
install -Dm644 "$root/packaging/icon.svg" pkg/usr/share/icons/hicolor/scalable/apps/before-the-stars.svg
install -Dm644 "$root/packaging/before-the-stars.desktop" pkg/usr/share/applications/before-the-stars.desktop
mkdir -p debian pkg/DEBIAN "$root/dist/release"
# dpkg-shlibdeps resolves the actual linked libraries to Ubuntu package names.
touch debian/control
depends=$(dpkg-shlibdeps -O -e"pkg/usr/bin/before-the-stars")
cat > pkg/DEBIAN/control <<CONTROL
Package: before-the-stars
Version: $version
Architecture: $arch
Section: games
Priority: optional
Maintainer: Before the Stars <zxr-creator@users.noreply.github.com>
Homepage: https://github.com/zxr-creator/Before-the-stars
Depends: ${depends#shlibs:Depends=}
Description: Civilization strategy game for humans and AI opponents
 Build a civilization from its first settlement through the space age.
CONTROL
dpkg-deb --build --root-owner-group pkg "$root/dist/release/Before-the-Stars-$version-ubuntu-$arch.deb"
