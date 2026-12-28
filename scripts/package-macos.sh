#!/bin/sh
set -eu

if [ "$(uname -s)" != "Darwin" ]; then
    echo "package: Bloodterm.app can only be built on macOS" >&2
    exit 1
fi

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH='' cd -- "$script_dir/.." && pwd)
cd "$root"

sh "$script_dir/build.sh"

app="$root/build/Bloodterm.app"
contents="$app/Contents"
iconset="$root/build/bloodterm.iconset"
icon="$contents/Resources/bloodterm.icns"

rm -rf "$app" "$iconset"
mkdir -p "$contents/MacOS" "$contents/Resources"

cp "$root/build/bloodterm" "$contents/MacOS/bloodterm"
chmod 755 "$contents/MacOS/bloodterm"
cp "$root/packaging/macos/Info.plist" "$contents/Info.plist"

make_icon() {
    svg="$root/packaging/icon.svg"
    work="$root/build/icon-work"
    rm -rf "$work" "$iconset"
    mkdir -p "$work" "$iconset"
    rendered="$work/icon.png"

    if command -v qlmanage >/dev/null 2>&1; then
        if qlmanage -t -s 1024 -o "$work" "$svg" >/dev/null 2>&1 && [ -f "$work/icon.svg.png" ]; then
            mv "$work/icon.svg.png" "$rendered"
        fi
    fi
    if [ ! -f "$rendered" ] && command -v sips >/dev/null 2>&1; then
        sips -s format png "$svg" --out "$rendered" >/dev/null 2>&1 || true
    fi
    if [ ! -f "$rendered" ] || ! command -v sips >/dev/null 2>&1 || ! command -v iconutil >/dev/null 2>&1; then
        rm -rf "$work" "$iconset"
        return 1
    fi

    for spec in \
        "16:icon_16x16.png" \
        "32:icon_16x16@2x.png" \
        "32:icon_32x32.png" \
        "64:icon_32x32@2x.png" \
        "128:icon_128x128.png" \
        "256:icon_128x128@2x.png" \
        "256:icon_256x256.png" \
        "512:icon_256x256@2x.png" \
        "512:icon_512x512.png" \
        "1024:icon_512x512@2x.png"
    do
        size=${spec%%:*}
        name=${spec#*:}
        sips -z "$size" "$size" "$rendered" --out "$iconset/$name" >/dev/null 2>&1 || true
    done

    if ! iconutil -c icns "$iconset" -o "$icon" >/dev/null 2>&1 || [ ! -f "$icon" ]; then
        rm -rf "$work" "$iconset"
        return 1
    fi
    rm -rf "$work" "$iconset"
    return 0
}

if make_icon; then
    echo "package: made Contents/Resources/bloodterm.icns"
else
    rm -f "$icon"
    echo "package: could not make the icon; continuing without it" >&2
fi

codesign --force --sign - "$app"

zip="$root/build/Bloodterm.zip"
rm -f "$zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

echo "package: built $app"
echo "package: built $zip"
