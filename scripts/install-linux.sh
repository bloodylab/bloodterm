#!/bin/sh
set -eu

usage() {
    echo "usage: $0 [--prefix DIR] [--uninstall]"
}

prefix=${HOME:-}/.local
uninstall=0

while [ $# -gt 0 ]; do
    case "$1" in
        --prefix)
            if [ $# -lt 2 ]; then
                echo "install: --prefix needs a directory" >&2
                usage >&2
                exit 2
            fi
            prefix=$2
            shift 2
            ;;
        --prefix=*)
            prefix=${1#--prefix=}
            shift
            ;;
        --uninstall)
            uninstall=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "install: unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [ -z "$prefix" ]; then
    echo "install: prefix is empty" >&2
    exit 1
fi

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH='' cd -- "$script_dir/.." && pwd)

case "$prefix" in
    /*) ;;
    *) prefix=$(pwd)/$prefix ;;
esac

if [ "$uninstall" -eq 1 ]; then
    if [ -d "$prefix" ]; then
        prefix=$(CDPATH='' cd -- "$prefix" && pwd)
    fi
    rm -f "$prefix/bin/bloodterm"
    rm -f "$prefix/share/applications/bloodterm.desktop"
    rm -f "$prefix/share/icons/hicolor/scalable/apps/bloodterm.svg"
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$prefix/share/applications" >/dev/null 2>&1 || true
    fi
    echo "install: removed bloodterm from $prefix"
    exit 0
fi

program="$root/build/bloodterm"
if [ ! -x "$program" ]; then
    echo "install: $program not found; run scripts/build.sh first" >&2
    exit 1
fi

mkdir -p "$prefix"
prefix=$(CDPATH='' cd -- "$prefix" && pwd)
bin="$prefix/bin/bloodterm"
desktop="$prefix/share/applications/bloodterm.desktop"
icon="$prefix/share/icons/hicolor/scalable/apps/bloodterm.svg"

mkdir -p "$prefix/bin" "$prefix/share/applications" "$prefix/share/icons/hicolor/scalable/apps"
cp "$program" "$bin"
chmod 755 "$bin"

case "$bin" in
    *[[:space:]\"]*)
        escaped=$(printf '%s' "$bin" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\$/\\$/g; s/`/\\`/g')
        exec_line="Exec=\"$escaped\""
        ;;
    *)
        exec_line="Exec=$bin"
        ;;
esac

while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
        Exec=*)
            printf '%s\n' "$exec_line"
            ;;
        *)
            printf '%s\n' "$line"
            ;;
    esac
done < "$root/packaging/linux/bloodterm.desktop" > "$desktop"

cp "$root/packaging/icon.svg" "$icon"

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$prefix/share/applications" >/dev/null 2>&1 || true
fi

echo "install: installed bloodterm to $bin"
