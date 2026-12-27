#!/bin/bash
# Builds niri-glass from source into ~/niri, for when the ready-made program
# no longer runs. Needs the packages rust and clang; takes some minutes.
set -euo pipefail
here=$(dirname -- "$(realpath -- "$0")")
[ ! -e ~/niri ] || { echo "~/niri 已经存在，直接在里面运行 ./build-glass.sh" >&2; exit 1; }
lib=libdisplay-info-0.3.0-1-x86_64.pkg.tar.zst
[ -e "/var/cache/pacman/pkg/$lib" ] || sudo cp "$here/$lib" /var/cache/pacman/pkg/
git clone https://github.com/YaLTeR/niri ~/niri
cd ~/niri
git checkout -b glass "$(cat "$here/BASE")"
git -c user.name=me -c user.email=me@localhost am "$here/niri-glass.patch"
./build-glass.sh
echo "编译完成，运行: sudo ~/.config/quickshell/desktop/tools/install-niri"
