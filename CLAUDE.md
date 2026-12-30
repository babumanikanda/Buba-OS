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

- GRUB counts `[ ]` as true, so NixOS passes an empty `findiso=` when there is no path. `find-iso.sh` must treat that as "started from a
  stick" (v1.0-beta did not, and no stick could start). It runs on every start and recognises our image by `buba-system.txt`, not only by
  its label. `/iso` has the type `auto`, because Rufus copies the files to FAT32. `ventoy.dat` keeps Ventoy from changing the initrd.
- Hyprland cannot minimise and ignores programs that ask for it. A minimised window waits on `special:minimized` (`buba.lua`), and every
  window gets the title bar of the plugin hyprbars. `buba sync` hides the buttons that GTK programs draw. Our own apps have
  `kit/WinButtons.qml` and no title bar. Hyprland also tells every window that it is maximised, so a window cannot know its state.
- Files and Settings are processes of their own (`buba files`, `buba settings`), so a crash there does not take the bar with it. Each is one
  process for all its windows; a second start talks to it with `qs ipc`.
- Several processes write `state.json` and `config.json`. Each loads the file first (`waitForJob`) and never writes before that, or the
  defaults replace everything that was saved.
- In QML a change handler can run before the properties that depend on the same change. Look at the changed property itself there.
- A callback that waits for an answer must not live in a delegate: a refreshed list destroys it.
- Files deletes only through the bin, and `buba-fs empty` is the one command that deletes for good. Tests: `tests/files.sh`.

- The bar must not draw while nothing happens: one changed number draws the bar and the blur behind it again. `Stats.qml` shows only
  clear changes. `saving` in `state.json` is written by the shell (on battery) and read by `buba.lua`. `BUBA_PLAIN` means that there
  is no graphics driver, so no blur and no movement.
- LibreOffice is not in the image (one file below 2 GiB). `buba-office` downloads it into a profile of its own. The installer does that
  last, so a failed download never harms the system.
- The installer copies one package at a time (`max-substitution-jobs 1`). With Nix's 16 at once the small files of the squashfs were
  read 18 times over.
- The installer window (`buba installer`, `shell/installer`) never decides what is safe. `buba-install list|name|online|run` does, with
  the same code as the terminal version, and checks the answers again just before formatting. `tests/installer.sh` covers both.
- A new process (Settings, installer) hears of the Wi-Fi adapter a moment after its start. `Net.qml` therefore follows `lists` and
  `wifi`; one call at the start of a page is lost. Test with `modprobe mac80211_hwsim`.
- A lone tiled window fills the screen, so `buba.maximize()` makes it a smaller free window instead of maximising it.
- Objects from a JS array that a Repeater hands out are copies: compare them by a key, never with `===`.
- The live system has "safe start" (`nomodeset`, with messages) and `live-report.sh`, which writes what is known on the screen when no
  desktop comes up after three minutes.

## Release

- `docs/RELEASE.md` has the steps. `.github/workflows/release.yml` publishes a tested Build ISO run and never builds, so the released
  image is the one that was tested. The tag goes on the newest commit, after a check that the files of the system are the same:
  GitHub refuses a workflow that tags a commit with other workflow files than the default branch.
- A Claude cloud session may not make releases. The user starts the Release workflow on the Actions page.
- GitHub release files must be smaller than 2 GiB. The user wants one ISO file, no parts, so `nixos/small.nix` keeps the image below
  that: it leaves out firmware that no PC uses and checks that every file our kernel's drivers name is still there.
- `main` is the only branch that stays.

## Testing

- `tests/usb.sh ISO WAY` starts an unchanged ISO as a USB stick and waits for the desktop. Build ISO runs it for every image.
- `tests/run.sh` needs no desktop. `tests/windows-check.ps1` needs PowerShell and uses stand-ins for the Windows commands.
- Both GRUB codes in the README ran in the GRUB of Grub2Win 3.0.5.6 in a VM. The Windows program itself was never run.
- The QML apps run in a headless sway too, with a software GL driver, which is much faster than a VM. Hyprland itself needs a VM; with
  `-device virtio-vga-gl -display sdl,gl=on` inside that sway it is quick enough to click through.
- In a slow VM set `QT_WAYLAND_FRAME_CALLBACK_TIMEOUT=60000`; otherwise Qt redraws forever, because frames take over 100 ms.
