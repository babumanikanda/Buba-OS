# Buba OS

Glass desktop shell on Hyprland and Quickshell. The full brief is `PROMPT.md`; the placeholder `MugilOS` / `mugil` there means Buba OS / `buba`.

## Rules

- Reply in Tanglish, short bullets. Code, comments and docs in English. The user is an EEE student: explain a Linux term in one line the first time.
- Never touch partitions, EFI, the bootloader, Grub2Win, Secure Boot or the Windows drive. Stop and say so.
- Keep the distro's own desktop. Show each `sudo` command with its reason and wait for yes. Never ask for a password in chat.
- No download piped into a shell, no telemetry, no other people's dotfiles.
- Move replaced files into the backup folder. Scripts here delete nothing.
- Never say something works unless it ran. Say where it ran: VM or laptop.

## Versions it was built against

Hyprland 0.57.2 (Lua config), Quickshell 0.3.2, Qt 6.12.

## Decisions

- Session starts with `Hyprland --config hypr/buba.lua`, so `~/.config/hypr` stays the user's.
- Glass is one shader (`shell/kit/glass.frag`): shadow cut out under the body, tint, rim. Hyprland blurs only where alpha is above 0.5.
- The bar window has a fixed 700 px height. Resizing it flashes the bar at the wrong place for one frame.
- No `HyprlandFocusGrab`: with exclusive keyboard focus it closes panels by itself when a window is open.
- Springs are our own solver (`shell/theme/Spring.js`), so an interrupted movement keeps its velocity.
- QML property names must not start with `on` plus a capital: `onAccent` is read as a signal handler. A singleton must not be called `State`.
- State the shell changes: `~/.local/state/buba/state.json`. User config: `~/.config/buba/config.json`. `bin/buba` and `buba.lua` read both with simple patterns, so keep them flat.

## Testing

- `tests/run.sh` needs no desktop.
- In a slow VM set `QT_WAYLAND_FRAME_CALLBACK_TIMEOUT=60000`; otherwise Qt redraws forever, because frames take over 100 ms.
