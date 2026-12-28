# Bloodterm

Bloodterm is a terminal for macOS and Linux written in Blood. It is built on Blood's own terminal, window and pty libraries.

## Status

Early. Blood itself is pre-alpha, and interfaces may change. macOS is the main platform. Linux has been tested on Ubuntu 24.04 (arm64) with X11 only; Wayland is untested.

Known limits, which come from Blood's window library:

- Cmd+Q on macOS and Ctrl+Shift+Q on Linux always quit; `[keys]` cannot change them.
- On X11, Ctrl+Q closes Bloodterm instead of reaching the program in it. If a full-screen program such as an editor is running, it asks first.
- On Linux, links, notifications and "show in folder" do nothing, and there is no screen reader support.
- On macOS, tools that type more than 16 characters in one instant (some text expanders) lose the rest. Pasting is not affected.

## Build

Bloodterm needs the `blood` compiler, version 0.0.25. `scripts/build.sh` looks for `blood` in `PATH`, then at `$HOME/.blood/bin/blood`, and tells you how to install it if neither exists.

On macOS:

```sh
scripts/build.sh --dev    # debug build at build/bloodterm
scripts/build.sh          # release build at build/bloodterm
```

On Linux, install the development packages first:

```sh
# Debian / Ubuntu
sudo apt install pkg-config libwayland-dev libxcb1-dev libxkbcommon-dev \
  libfreetype6-dev libharfbuzz-dev libfontconfig1-dev libvulkan-dev \
  clang-19 lld-19

# Fedora
sudo dnf install pkgconf-pkg-config wayland-devel libxcb-devel libxkbcommon-devel \
  freetype-devel harfbuzz-devel fontconfig-devel vulkan-loader-devel clang lld
```

Clang must be version 19 or newer and run as `clang`. Windows also need a Vulkan driver and [wgpu-native](https://github.com/gfx-rs/wgpu-native/releases) v29 in `/usr/local`. Unpack its release for your machine, then:

```sh
sudo cp -r include/webgpu /usr/local/include/
sudo cp lib/libwgpu_native.so /usr/local/lib/
sudo ldconfig
scripts/build.sh
```

Without wgpu-native the program still builds, but it cannot open a window.

## Install

On macOS, package the app:

```sh
scripts/package-macos.sh
```

This creates `build/Bloodterm.app` and `build/Bloodterm.zip`. Move `Bloodterm.app` to `/Applications`.

On Linux, after building:

```sh
scripts/install-linux.sh                 # installs to ~/.local
scripts/install-linux.sh --prefix DIR    # installs to DIR
scripts/install-linux.sh --uninstall     # removes the installed files
```

This installs the program, a desktop entry with an absolute `Exec` path, and the icon under `share/icons/hicolor/scalable/apps`.

## Keyboard shortcuts

| Action | macOS | Linux |
| --- | --- | --- |
| New tab | Cmd+T | Ctrl+Shift+T |
| Close pane or tab | Cmd+W | Ctrl+Shift+W |
| Split right | Cmd+D | Ctrl+Shift+D |
| Split down | Cmd+Shift+D | Ctrl+Shift+E |
| Move between panes | Cmd+Alt+arrows | Ctrl+Alt+arrows |
| Zoom pane | Cmd+Shift+Enter | Ctrl+Shift+Enter |
| Select tab 1-9 | Cmd+1..9 | Alt+1..9 |
| Font bigger / smaller / reset | Cmd++ / Cmd+- / Cmd+0 | Ctrl++ / Ctrl+- / Ctrl+0 |
| Copy / paste / find | Cmd+C / Cmd+V / Cmd+F | Ctrl+Shift+C / Ctrl+Shift+V / Ctrl+Shift+F |
| Clear scrollback | Cmd+K | Ctrl+Shift+K |
| Command palette | Cmd+Shift+P | Ctrl+Shift+P |
| Next / previous tab | Cmd+Shift+] / Cmd+Shift+[ | Ctrl+Tab / Ctrl+Shift+Tab |
| Reload settings | Cmd+Shift+, | Ctrl+Shift+, |

## Settings

Settings live in `~/.config/bloodterm/config.toml`, or in `$XDG_CONFIG_HOME/bloodterm/config.toml` if that variable is set. A missing or bad value keeps its default.

```toml
font_family = "SF Mono"
font_size = 13.0
theme = "blood-dark"
shell = ""
scrollback = 10000
cursor_blink = true
copy_on_select = false
option_as_alt = false
clipboard_write = true
shell_integration = true
right_to_left = true

[keys]
"cmd+t" = "new_tab"
```

`shell` empty means `$SHELL`, and `font_family` empty means the system monospace font. `option_as_alt` is for macOS. `clipboard_write` controls whether programs in the terminal may set the clipboard. `shell_integration` adds prompt marks and folder tracking to zsh, bash and fish. `right_to_left` shows Persian, Arabic and Hebrew text in reading order.

## Command-line flags

| Flag | Meaning |
| --- | --- |
| `-e COMMAND` | Run a command instead of an interactive shell |
| `-d DIR` | Start in a directory |
| `--config FILE` | Read settings from a file |
| `--theme NAME` | Use a theme |
| `--screenshot FILE` | Draw one frame to a PNG and exit |
| `--print-config` | Print a settings file with every default and exit |
| `--list-themes` | List the built-in themes |
| `-V` | Print the version |
| `-h` | Show help |
