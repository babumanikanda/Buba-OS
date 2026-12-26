# Buba OS

A glass desktop shell for Linux: a floating bar, one pill that grows into panels, a launcher, quick settings,
a lock screen and matching login and boot looks. It runs on top of your normal distro with
[Hyprland](https://hypr.land) (the program that draws and arranges windows) and
[Quickshell](https://quickshell.org) (the program that draws the bar and panels, written in QML).

It is not a distro, a kernel or a compositor. Your present desktop stays installed and stays the default.

![Home panel, captured from Hyprland in a test VM](docs/home-panel.png)

## Install

Needs Hyprland 0.55 or later and Quickshell 0.3 or later.

```sh
git clone <this repository> ~/Projects/buba
cd ~/Projects/buba
bin/buba doctor     # report hardware and versions, changes nothing
./install.sh        # shows every sudo command with its reason and asks first
```

Then log out and pick **Buba OS** in the session list of the login screen.

- On Arch-based distros the installer offers the packages. On others it lists what is missing and stops.
- It links files into `~/.config/buba`, `~/.config/systemd/user` and `~/.local/bin`. Anything already there is
  moved to `~/.local/share/buba/backup/<date>/` first. `~/.config/hypr` is never read or changed.
- It never touches partitions, EFI, the bootloader, Secure Boot or Windows.

Optional, after the desktop has worked for a few days:

- `login/install-login.sh`: matching login screen, only for SDDM.
- `login/install-splash.sh`: boot splash. It rebuilds the initramfs, explains the risk first, and refuses if `/boot` is on the EFI partition.

## Keys

| Key | Does |
|---|---|
| Super | Launcher: apps, files, sums |
| Super+V | Clipboard history |
| Super+A | Quick settings |
| Super+H | Home panel: player, timer, to-do, calendar, notifications |
| Super+Esc | Power menu |
| Super+Enter, E, B | Terminal, files, browser |
| Super+Q, F, T | Close, full screen, float |
| Super+arrows, Super+Shift+arrows | Move focus, move window |
| Super+1..9, Super+Shift+1..9 | Go to workspace, send window there |
| Super+L | Lock |
| Print, Shift+Print | Screenshot of an area, of the screen |
| **Super+Shift+E** | **Leave the session** |
| Super+Shift+R | Restart the shell |
| Super+Shift+B | Safe mode on or off |

## When something breaks

1. `Super+Shift+B`: safe mode, no blur and no animations.
2. `Super+Shift+E`: log out and choose your old desktop.
3. `Ctrl+Alt+F3`, log in, then `~/.local/bin/buba restore`: puts the replaced configs back.

The shell restarts by itself after a crash. After three crashes in a minute it stops and shows a message.
`buba log` shows the last errors, `buba perf` measures idle CPU and memory.

## Settings

`~/.config/buba/config.json`: name, terminal, browser, keyboard layout, screen scale, clock format, battery limits.
Name, clock and battery limits apply at once. Terminal, keyboard and scale need `hyprctl reload`.
Your own Hyprland lines go in `~/.config/buba/user.lua`.

## Layout

| Path | What |
|---|---|
| `hypr/` | compositor, idle and lock config |
| `shell/theme`, `shell/kit` | colours, springs, glass shader, buttons, tiles, sliders |
| `shell/bar`, `shell/pill`, `shell/panels`, `shell/services` | what you see, and the data behind it |
| `bin/buba` | start, stop, safe mode, restore, doctor |
| `systemd/`, `session/` | user services and the login screen entry |
| `login/` | SDDM theme and boot splash |
| `tests/run.sh` | checks that need no desktop |
| `tools/` | scripts that made the wallpapers and the icon file |

`qs -p shell/test.qml` opens the kit test page. After editing `shell/kit/glass.frag`, rebuild it with
`qsb --glsl "300 es,120,150" --hlsl 50 --msl 12 -o glass.frag.qsb glass.frag`.

## Credits

Icons: [Lucide](https://lucide.dev), ISC licence, see `shell/assets/icons/LICENSE`. The glass idea was inspired by the
Smooth shell for Windows; no code or artwork of it is used. Wallpapers are drawn by `tools/make_wallpapers.py`.
