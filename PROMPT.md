# Build my glass desktop on Linux

You are running in Claude Code, on my laptop, inside a fresh Linux install that dual boots with Windows 11 through Grub2Win.
Turn this install into a desktop that feels like its own OS: a floating glass bar, one pill that grows into panels, a launcher,
quick settings, a lock screen and a matching boot and login look.

This is a **desktop shell on top of a normal Linux distro**. Do not write a kernel, a distro or a compositor.

Reply to me in Tanglish (Tamil + English), short and in bullets. Write code, comments and docs in English.
I am an EEE student who knows some Python and Flutter. Explain Linux terms in one line the first time.

## Working name

`MugilOS` is a placeholder. Ask me once for the real name, then keep it in one config value.

## Hard safety rules

1. Never touch partitions, the EFI partition, the bootloader, Grub2Win files, Secure Boot keys or anything on the Windows drive.
   If a step seems to need that, stop and tell me.
2. Keep the desktop session that came with the distro installed. It is my way back if the shell breaks.
3. Before changing any existing config, copy it to `~/.local/share/mugil/backup/<date>/`.
4. Show me each `sudo` command and its reason, and wait for my yes. Never ask me for my password in chat.
5. Never pipe a download straight into a shell. Prefer the distro's own packages. Show me any AUR build file before using it.
6. No telemetry. Network use only for things I switch on, such as weather.
7. Do not enable the shell at login until it has passed phase 6.

## Phase 0: look before you build

Change nothing. Report in a short table:

- distro and version, kernel, current desktop, display manager
- CPU, RAM, GPU and driver, screen size, scale and refresh rate
- free space on `/` and `/home`
- whether Wi-Fi, Bluetooth, sound, brightness keys, touchpad and suspend work
- installed versions of Hyprland, Quickshell, Qt 6, PipeWire, NetworkManager, BlueZ, UPower

Then say what is missing, what is risky on this hardware (NVIDIA above all), and the plan. Wait for my OK.

## Stack

| Job | Use |
|---|---|
| Compositor, blur, window rules | Hyprland |
| Bar, pill, panels, launcher, notifications | Quickshell (QtQuick / QML) |
| Sound and media | PipeWire, MPRIS |
| Network, Bluetooth, battery | NetworkManager, BlueZ, UPower |
| Brightness | brightnessctl |
| Clipboard history | wl-clipboard and cliphist |
| Lock and idle | hyprlock, hypridle |
| Screenshots | grim, slurp |

Rules for the stack:

- Read the docs for the **installed** version before writing config. Hyprland 0.55 and later use a Lua config
  (`hl.layer_rule`, `hl.window_rule`); the older `hyprland.conf` syntax is deprecated. Most tutorials online are out of date.
- Hyprland does the blur. Give every shell surface a namespace starting with `mugil-`, then add layer rules with
  `blur = true` and an `ignore_alpha` just below the glass tint, so soft shadows are not blurred.
- Do not install someone else's complete dotfiles. You may read them to learn, but respect their licences.
- If Hyprland does not run well on this GPU, stop and give me two alternatives instead of forcing it.

## Design

If a skill called `glass-ui-man` is available, use it. Otherwise follow this section.

The idea is inspired by the open-source Smooth shell for Windows. Make our own design: do not copy its name, icon, artwork,
exact screens or its GPL code.

**Glass** = shadow + blurred backdrop + tint + content + 1px rim that is brighter on top.

| Token | Dark | Light |
|---|---|---|
| tint top | hsl(H 16% 7.5%) at 70% | hsl(H 30% 97%) at 81% |
| tint bottom | hsl(H 20% 5.5%) at 78% | hsl(H 33% 93%) at 87% |
| solid fallback | hsl(H 10% 9%) | hsl(H 16% 95%) |
| text / dim / faint | #f6f6f8 / white 66% / white 42% | #16161a / black 62% / black 44% |
| card / track / raised | white 6.5% / 12% / 17% | white 46% / black 8% / white 88% |
| rim top / bottom | white 16% / 5% | white 70% / 21% |

- `H` is one hue taken from the wallpaper, ignoring greys. The accent uses the same hue and is adjusted until text on it reaches 4.5:1.
- Sizes: island 40 high, pill 46 high, gaps 8, panel padding 18. Radii: island full, small panel 24, main panel 28, menu 18, card 14, button 12.
- No glass inside glass. Cards and buttons inside a panel are flat translucent fills.
- Font: Inter or the system font. Body 13, secondary 12, title 19, clock 28. Weights 400 and 600.
- Text must stay readable in Tamil too. Install and test a Tamil font such as Noto Sans Tamil.

**Motion** uses springs with mass 1:

| Name | Stiffness | Damping | Use |
|---|---|---|---|
| panel | 225 | 23.4 | pill grows into a panel |
| retreat | 361 | 38 | closing, never bounces |
| follow | 484 | 36.1 | selection, reordering |
| feedback | 1024 | 64 | hover and press |

QML's `SpringAnimation` uses its own units, so do not paste these numbers into it. Match the feel, or drive the value with a small spring
of our own. A movement that is interrupted continues from where it is. Provide a calm mode and a reduced-motion mode.

## Phases

Finish one phase, run it, show me a screenshot, list what works and what does not, commit, and wait for my OK.

1. **Base session.** Hyprland starts from the login screen as an extra choice. Terminal, browser, file manager, keyboard, touchpad and
   screen scale work. Exit and emergency keys work.
2. **Glass kit.** Theme file, wallpaper hue, `Glass`, `Island`, `Button`, `Tile`, `Slider`, `Segmented`. One test page in dark and light.
3. **Bar.** Workspaces, running apps, clock, battery, network, CPU and memory. One bar per screen.
4. **Pill and home panel.** The pill shows the most relevant thing: music, timer, volume, battery low, notification. It grows into a panel
   with player, calendar, to-do list and notifications.
5. **Quick settings and launcher.** Wi-Fi, Bluetooth, sound, brightness, power mode, night light, dark/light. Launcher on the Super key
   with apps, files and simple sums. Clipboard history on Super+V that skips password manager entries.
6. **Safety and polish.** Lock screen, idle, suspend and resume, second monitor, low battery, shell crash and restart.
7. **OS feel.** Login theme, GTK and Qt theme, icons, cursor, wallpapers, and a boot splash. Explain the boot splash risk first,
   because it rebuilds the initramfs. The Grub2Win menu itself is themed from Windows, by me.
8. **Installer.** `install.sh`, `uninstall.sh` and a README, so I can repeat this on another laptop. Uninstall restores the backups.

## Always have a way back

Build these in phase 1 and test them in front of me:

- `Super+Shift+E` leaves the session.
- `mugil restore` puts my backed-up configs back and works from a text console (`Ctrl+Alt+F3`).
- The shell runs as a systemd user service and restarts after a crash. After three crashes in a minute it stops and shows a plain message.
- `mugil --safe` starts with blur and animations off.

## Performance targets

- Idle CPU below 2% of one core. No polling for anything that can send events; poll CPU and memory only while they are shown.
- Shell memory below 300 MB.
- Panels open smoothly at the screen's refresh rate. If they do not, reduce blur passes before removing features.
- On battery, offer a mode with less blur.

Measure these and report real numbers. Never claim something works unless you ran it here.

## Project layout

```
~/Projects/mugil/
  CLAUDE.md        rules above, versions found, decisions made
  hypr/            compositor config
  shell/           Quickshell QML: theme, kit, bar, pill, panels, services
  bin/mugil        start, restore, safe mode
  install.sh  uninstall.sh  README.md
```

Use git from the first file. Small commits, one topic each. Link configs into `~/.config` instead of copying them.

## Start now

Do phase 0 only. Give me the report and the plan, then wait.
