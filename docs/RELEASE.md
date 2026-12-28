# How to make a release

1. Push the change. **Build ISO** on the Actions page makes the image and starts it as a USB stick in virtual machines.
2. Download it, start it, and test an installation. Only a tested image gets released.
3. Bring `docs/release-notes.md` up to date: what was tested, on which laptops, known limits. The words between `@` signs are
   filled in by the release itself.
4. On the Actions page open **Release**, choose Run workflow, and type the version (`1.0-beta`, `1.0`) and the number of the
   Build ISO run, which is the last part of its address.

This publishes the tested image as it is and builds nothing new. It stops if a file of the system has changed since that image was
built; then a new image has to be built and tested first. It makes

- a GitHub release with the ISO as one file, `SHA256SUMS` and the Windows check
- a GitHub package, `ghcr.io/<owner>/buba-os`, with the same ISO

A file on GitHub must be smaller than 2 GiB (2,147,483,648 bytes). Build ISO stops when the image is larger. `nixos/small.nix` has
what was left out for that, and the command that shows what takes the space.

A version with a dash, such as `1.0-beta`, is marked as a pre-release. Running it again for the same version replaces the files.

If it fails and the script was changed after that, start a new run with **Run workflow**. **Re-run jobs** on the page of the failed
run repeats the old copy of the script, so it fails in the same way again.

While the repository is private, only people with access to it see the release and the package. A package has its own switch:
on its page choose Package settings, Change visibility.

## SourceForge

Summary:

> A bootable Linux system with a floating glass desktop, based on NixOS and Hyprland.

Use the text of the GitHub release.
