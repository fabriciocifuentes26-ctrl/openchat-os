# OpenChat OS (Bazzite, AMD/Intel, KDE)

1. Create a GitHub repo and push this folder to `main`. Actions builds `ghcr.io/<you>/openchat`.
2. In the repo: Settings > Packages > make the `openchat` package public.
3. On an existing Bazzite install, switch to it:

       rpm-ostree rebase ostree-unverified-registry:ghcr.io/<you>/openchat:latest
       systemctl reboot

   Roll back anytime with `rpm-ostree rollback` or by rebasing to `ghcr.io/ublue-os/bazzite:stable`.

## Check the result
- Start button: right-click it > Configure > Icon. If it still shows the old logo, note the icon name it uses and add that name to the `find` list in `build_files/build.sh`.
- Boot splash: `build_files/build.sh` replaces the Plymouth watermark with an OpenChatOS icon + wordmark and rebuilds the initramfs so it is actually shown at boot.
- KDE Plasma splash: the centered logo in every installed `look-and-feel` theme (Breeze, Fedora, Vapor/SteamOS) is replaced with the OpenChat icon.
- Installer ISO: the Anaconda runtime is rebranded through `iso/installer-branding.tmpl`; the installer window title is `OpenChatOS 45.2026.1.2 Installation`.
- A 256px source is upscaled for 512px sizes. Replace `files/openchat-icon-256.png` with a 512 or 1024px PNG (same name) for crisp icons.
- `ID=bazzite` in os-release is intentionally unchanged so Bazzite's own tools keep working.
