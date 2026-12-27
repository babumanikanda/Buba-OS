# Helping with Buba OS

Thank you for looking. Buba OS is a beta that has only been tested in virtual machines, so a report from a real laptop helps the most.

## Without writing code

- **Try the live system** and [report what happened](https://github.com/babumanikanda/Buba-OS/issues/new?template=bug_report.yml), also when everything worked. It runs
  from a USB stick or an ISO file; the [README](README.md#bootable-system) has the steps.
- Most useful are results for graphics (NVIDIA above all), Wi-Fi, sound, touchpad, brightness keys and sleep.
- **Have an idea?** Open an issue before you build something big, so that no work is wasted.

Save your files on another disk before you install any system. Buba OS is still a beta.

## Change the code

1. Fork the repository and make a branch.
2. Change one thing. The table under [For developers](README.md#for-developers) in the README shows where things are.
3. Run the checks:

   ```sh
   tests/run.sh                                   # needs Node.js; also uses shellcheck and luac if you have them
   pwsh -NoProfile -File tests/windows-check.ps1  # only for tools/windows or the GRUB code in the README; needs PowerShell
   ```

   Run them as a normal user: the restore test is skipped for root.
4. Look at your change in a running desktop. Bar, panels and buttons can be tried with "Desktop only" from the README.
   For `nixos/`, build the image with `nix build .#iso` (needs Nix with flakes and about 25 GB) and start it in a virtual machine.
5. Open a pull request. Say what you changed and **where you ran it**: which laptop or virtual machine. If you could not test
   something, write that too. Add a screenshot if it changes how something looks.

The checks do not run by themselves on a pull request, so please run them before you send it.

## Rules that protect people's computers

A change that breaks one of these cannot be accepted:

- `buba-install` formats the one empty partition the user chose, and nothing else.
- Nothing writes to the EFI partition, the boot loader, Grub2Win, Secure Boot keys or a Windows drive.
- Scripts delete no user files. They move a replaced file to the backup folder.
- Each `sudo` command is shown with its reason, and the script asks first.
- No telemetry. No download is piped into a shell.

## Style

- Code, comments and docs are in simple English. Comments say why, not what.
- Use the parts in `shell/kit` and the colours and springs in `shell/theme` before you add new ones.
- `CLAUDE.md` lists design decisions and traps that were already found. Read it before you change the bar, the glass or the start of the system.
- Only add code, icons and pictures that you made or whose licence allows it, and name the source.

Your contribution is published under the project's [MIT License](LICENSE).
