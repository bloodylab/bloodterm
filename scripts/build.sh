#!/bin/sh
set -eu

usage() {
    echo "usage: $0 [--dev]"
}

dev=0
for arg in "$@"; do
    case "$arg" in
        --dev)
            dev=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "build: unknown option: $arg" >&2
            usage >&2
            exit 2
            ;;
    esac
done

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH='' cd -- "$script_dir/.." && pwd)

cd "$root"
mkdir -p build

if command -v blood >/dev/null 2>&1; then
    blood=blood
elif [ -x "${HOME:-}/.blood/bin/blood" ]; then
    blood="$HOME/.blood/bin/blood"
else
    echo "build: blood not found in PATH or at ~/.blood/bin/blood" >&2
    echo "build: install it with: curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version 0.0.25" >&2
    exit 1
fi

if [ "$(uname -s)" = "Linux" ]; then
    if ! command -v pkg-config >/dev/null 2>&1; then
        echo "build: pkg-config not found; install pkg-config with apt or dnf first" >&2
        exit 1
    fi

    missing=""
    for spec in \
        "wayland-client:libwayland-dev:wayland-devel" \
        "xcb:libxcb1-dev:libxcb-devel" \
        "xkbcommon:libxkbcommon-dev:libxkbcommon-devel" \
        "freetype2:libfreetype6-dev:freetype-devel" \
        "harfbuzz:libharfbuzz-dev:harfbuzz-devel" \
        "fontconfig:libfontconfig1-dev:fontconfig-devel" \
        "vulkan:libvulkan-dev:vulkan-loader-devel"
    do
        name=${spec%%:*}
        rest=${spec#*:}
        apt=${rest%%:*}
        dnf=${rest#*:}
        if ! pkg-config --exists "$name"; then
            missing="$missing
  $name: apt install $apt / dnf install $dnf"
        fi
    done

    if [ -n "$missing" ]; then
        echo "build: missing libraries:$missing" >&2
        echo "build: install the missing packages with apt or dnf and try again" >&2
        exit 1
    fi

    # Blood compiles packages against system folders only, so wgpu-native has to be in /usr/local.
    if [ ! -f /usr/local/include/webgpu/webgpu.h ] || [ ! -f /usr/local/lib/libwgpu_native.so ]; then
        echo "build: wgpu-native is not in /usr/local; bloodterm will build but cannot open a window" >&2
        echo "build: see \"Build\" in README.md for how to install it" >&2
    fi
fi

"$blood" pkg fetch >/dev/null

if [ "$dev" -eq 1 ]; then
    "$blood" build bloodterm.main -o build/bloodterm --dev
else
    "$blood" build bloodterm.main -o build/bloodterm --release
fi

echo "build: built $root/build/bloodterm"
