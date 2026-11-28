# quickshell-macos

A macOS port of [Quickshell](https://quickshell.outfoxxed.me) — a Cocoa
platform backend for the C++ engine, QML shims for the Linux-only modules, and
the launcher scripts that tie it into a real desktop.

This is a fork of
[quickshell-mirror/quickshell](https://github.com/quickshell-mirror/quickshell).
Upstream's history is intact; the macOS work sits on top of it. Same licence as
upstream (**GPL-3.0**) — see [LICENSE](LICENSE) and [LICENSE-GPL](LICENSE-GPL).

## Install

Needs macOS 13 or later, the Xcode command line tools (`xcode-select --install`)
and [Homebrew](https://brew.sh). Nothing is installed system-wide: the app, the
tools and the build all stay inside the checkout.

### 1. Build dependencies

```sh
brew install qt cmake ninja pkgconf cli11
```

Qt is the big one (a few GB with its modules).

### 2. Clone and build

```sh
git clone git@github.com:adityavm/quickshell-macos.git ~/dev/quickshell-macos
cd ~/dev/quickshell-macos
bin/qs qs-build
```

This builds into `build/`, assembles `Quickshell.app` in the repo root with the
tools inside it, and signs it ad-hoc. Check it with `bin/qs --version`.
Rebuild later with `bin/qs-build` (`--clean` to start from scratch).

### 3. Put `qs` on your PATH

A wrapper rather than a symlink: `qs` has to run from its real path so the
process belongs to the bundle (see PLATFORM.md).

```sh
mkdir -p ~/.local/bin
printf '#!/bin/bash\nexec "%s/bin/qs" "$@"\n' "$PWD" > ~/.local/bin/qs
chmod +x ~/.local/bin/qs
qs --version
```

`~/.local/bin` must be on your PATH.

### 4. Add a config and run it

A config is a directory with a `shell.qml`, run by name:

```sh
mkdir -p ~/.config/quickshell/mine   # put shell.qml in here
qs -c mine
```

`qs -p <dir or file>` runs one from anywhere. Edits to the QML hot-reload while it
runs. See [darwin-dotfiles](https://github.com/minimal-05/darwin-dotfiles) for
complete examples.

### 5. Start it at login (optional)

A LaunchAgent starts the shell at login and restarts it if it crashes, but not
after you stop it. Set `QS_CONFIG` to your config's name and run this from the
checkout:

```sh
QS_CONFIG=mine
PLIST=~/Library/LaunchAgents/org.quickshell.$QS_CONFIG.plist
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>org.quickshell.$QS_CONFIG</string>
	<key>ProgramArguments</key>
	<array>
		<string>$PWD/bin/qs</string>
		<string>--config</string>
		<string>$QS_CONFIG</string>
		<string>--no-duplicate</string>
	</array>
	<key>EnvironmentVariables</key>
	<dict>
		<key>PATH</key>
		<string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
	</dict>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<dict>
		<key>SuccessfulExit</key>
		<false/>
	</dict>
	<key>ThrottleInterval</key>
	<integer>10</integer>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>LimitLoadToSessionType</key>
	<string>Aqua</string>
	<key>StandardOutPath</key>
	<string>$HOME/Library/Logs/quickshell-$QS_CONFIG.log</string>
	<key>StandardErrorPath</key>
	<string>$HOME/Library/Logs/quickshell-$QS_CONFIG.log</string>
</dict>
</plist>
EOF
plutil -lint "$PLIST" && launchctl bootstrap gui/$(id -u) "$PLIST"
```

- The PATH is set because a login agent's PATH leaves out Homebrew, which configs
  that run commands usually need.
- Logs go to `~/Library/Logs/quickshell-<config>.log`.
- Restart: `launchctl kickstart -k gui/$(id -u)/org.quickshell.$QS_CONFIG`
- Stop until next login: `launchctl bootout gui/$(id -u)/org.quickshell.$QS_CONFIG`

For end-4's desktop, launch `src/tools/qs-start` instead of `bin/qs`. It also
sets up yabai's bar space and starts the notification bridge, which needs Full
Disk Access.

### 6. Keep permissions across rebuilds (optional)

An ad-hoc signature changes with every build, and macOS then forgets every
permission granted to the app (Accessibility, Screen Recording, Full Disk
Access, Location). Nothing needs one by default; for a config that does,
create a signing certificate once and build with
`QS_CODESIGN_IDENTITY="Quickshell Dev"`. Steps: PLATFORM.md, "TCC identity".

### Options

| Environment variable | Effect |
|---|---|
| `QS_CLIPBOARD_WATCH=1` | Turns on the clipboard watch: `Quickshell.clipboardTextChanged` fires for copies made in other apps, and every copy is saved for `bin/cliphist`. Off by default, because it polls the clipboard four times a second and writes what you copy to disk. |
| `QS_CODESIGN_IDENTITY` | Certificate `qs-build` signs with; ad-hoc if unset. |

Set them in the LaunchAgent's `EnvironmentVariables`, or in the shell you build
or run from.

### Updating

- **After `brew upgrade qt`:** rebuild (`bin/qs-build`) and restart the shell.
  It uses Qt's private APIs, so it must be built against the installed Qt
  exactly. `brew pin qt` avoids surprise upgrades.
- **This repo:** `git pull && bin/qs-build`, then restart.

### All in one: `install.sh`

`./install.sh` does steps 1–3 and also installs `jq`, `media-control` and
`nightlight`, which the `bin/qs-*` launcher scripts for end-4's desktop use. Skip
it if you only need the engine.

## What's here

| | |
|---|---|
| `src/cocoa/` | the macOS platform backend — panels, layer-shell equivalent, focus grabs, app icons |
| `shims/` | QML stand-ins for `Quickshell.Hyprland`, `Quickshell.Bluetooth` and friends |
| `bin/qs` | **the command.** Execs the bundle binary, which sets the environment, resolves the config and dispatches tools |
| `bin/<tool>` | symlinks onto `qs`, one per tool, generated by `qs-bundle`: the Linux stand-ins (`hyprctl`, `notify-send`, …) and the `qs-*` helpers |
| `src/tools/` | those tools' sources — scripts plus `*.c` helpers (`menus`) — installed into `Quickshell.app/Contents/Resources/tools` |
| `src/launch/tools.cpp` | the dispatcher: `hyprctl …`, `qs hyprctl …` and `qs --tools` all end in the same file inside the bundle |
| `PLATFORM.md` | **read this to extend the port** — where the platform seam is, what must be C++ |

Everything else is upstream.

## Running a shell

A config is a directory under `~/.config/quickshell`, run by name:

```sh
qs -c end4      # end-4's illogical-impulse, adapted — the full desktop
qs -c mine      # a small single-file bar
qs-start        # what launchd runs at login: bridge + yabai, then qs
```

Both live in my [darwin-dotfiles](https://github.com/minimal-05/darwin-dotfiles).
The binary and the config are deliberately separate: `qs` is one installed
application and a config is just a directory you point it at.

## Development

```sh
bin/qs-dev              # rebuild if sources changed, reinstall, restart
bin/qs-dev --no-build   # QML and tool-script edits need nothing built
qs --tools              # what is inside the bundle; `qs <tool> …` runs one
```

One binary: `Quickshell.app/Contents/MacOS/quickshell` is the shell, and
started under another name (`bin/hyprctl -> qs`, or `qs hyprctl`) it execs
that tool from `Contents/Resources/tools`, with `PATH`, `XDG_RUNTIME_DIR` and
`QML2_IMPORT_PATH` already set. Tools are edited in `src/tools/` and are live
after `qs-dev --no-build` or `qs-bundle`, not before.

## Notes

How the port works, what is native and what is shimmed, TCC and signing:
[PLATFORM.md](PLATFORM.md).
