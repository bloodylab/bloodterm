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

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$script_dir/.." && pwd)

wgpu_native=${WGPU_NATIVE:-}
if [ -n "$wgpu_native" ]; then
    case "$wgpu_native" in
        /*) ;;
        *) wgpu_native=$(pwd)/$wgpu_native ;;
    esac
fi

cd "$root"
mkdir -p build

if command -v blood >/dev/null 2>&1; then
    blood=blood
elif [ -x "$HOME/.blood/bin/blood" ]; then
    blood="$HOME/.blood/bin/blood"
else
    echo "build: blood not found in PATH or at $HOME/.blood/bin/blood" >&2
    echo "build: install it with: curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh" >&2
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

    if [ -n "$wgpu_native" ]; then
        if [ ! -d "$wgpu_native/include" ] || [ ! -d "$wgpu_native/lib" ]; then
            echo "build: WGPU_NATIVE=$wgpu_native needs include/ and lib/ folders" >&2
            exit 1
        fi
        wrapper="$root/build/wgpu-clang"
        {
            echo '#!/bin/sh'
            printf 'exec clang -DUI_LINUX_HAS_WGPU=1 -I"%s/include" -L"%s/lib" -Wl,-rpath,"%s/lib" "$@"\n' \
                "$wgpu_native" "$wgpu_native" "$wgpu_native"
        } > "$wrapper"
        chmod 755 "$wrapper"
        BLOOD_CC="$wrapper"
        export BLOOD_CC
    else
        echo "build: WGPU_NATIVE is not set; bloodterm will build but cannot open a window" >&2
        echo "build: set WGPU_NATIVE to a wgpu-native v29 folder with include/ and lib/" >&2
    fi
fi

if [ "$dev" -eq 1 ]; then
    "$blood" build bloodterm.main -o build/bloodterm --dev
else
    "$blood" build bloodterm.main -o build/bloodterm --release
fi

echo "build: built $root/build/bloodterm"
