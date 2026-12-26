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

- The user later asked for a full bootable OS, which replaces the "do not write a distro" line of the brief. It is NixOS with our desktop, built by `flake.nix`.
- `buba-install` formats one empty partition and nothing else. The system writes `/boot/grub/grub.cfg` on its own partition and installs no bootloader; Grub2Win opens that file. Keep `boot.loader.grub.device = "nodev"`.
- Without a USB stick GRUB passes `findiso=`, and `nixos/find-iso.sh` attaches the ISO file in the initrd (NixOS itself dropped this). It opens the Windows drive only through a read-only loop device, and the loop driver rejects every write itself, whatever the filesystem driver does.
- Windows drives open read-only in the file manager (`udisks2` settings in `nixos/common.nix`).
- `find-iso.sh` must not end before udev's queue is empty. Older loop device events otherwise make `BUBA_OS` disappear for a
  moment, and systemd goes on without the image (seen in 1 of 2 starts in a slow VM).
- The installer copies the source with its executable bits. Without them the first rebuild gives a desktop that cannot start.
- Never save a path into the package: it changes with every update. Built-in wallpapers are saved by name (`Config.picture`).

## Release

- `docs/RELEASE.md` has the steps. `.github/workflows/release.yml` publishes a tested Build ISO run and never builds, so the released
  image is the one that was tested. The tag goes on the newest commit, after a check that the files of the system are the same:
  GitHub refuses a workflow that tags a commit with other workflow files than the default branch.
- A Claude cloud session may not make releases. The user starts the Release workflow on the Actions page.
- GitHub release files must be smaller than 2 GB, so the ISO is split there. The package on ghcr.io holds it whole.

## Testing

- `tests/run.sh` needs no desktop. `tests/windows-check.ps1` needs PowerShell and uses stand-ins for the Windows commands.
- Both GRUB codes in the README ran in the GRUB of Grub2Win 3.0.5.6 in a VM. The Windows program itself was never run.
- In a slow VM set `QT_WAYLAND_FRAME_CALLBACK_TIMEOUT=60000`; otherwise Qt redraws forever, because frames take over 100 ms.
