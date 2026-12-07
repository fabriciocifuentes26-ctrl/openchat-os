# OpenChat OS (Bazzite, AMD/Intel, KDE)

1. Create a GitHub repo and push this folder to `main`. Actions builds `ghcr.io/<you>/openchat`.
2. In the repo: Settings > Packages > make the `openchat` package public.
3. On an existing Bazzite install, switch to it:

       rpm-ostree rebase ostree-unverified-registry:ghcr.io/<you>/openchat:latest
       systemctl reboot

   Roll back anytime with `rpm-ostree rollback` or by rebasing to `ghcr.io/ublue-os/bazzite:stable`.

## Check the result
- Start button: right-click it > Configure > Icon. If it still shows the old logo, note the icon name it uses and add that name to the `find` list in `build_files/build.sh`.
- Boot splash: changing Plymouth files only takes effect once the initramfs is regenerated (dracut), which this repo doesn't do yet.
- A 256px source is upscaled for 512px sizes. Replace `files/openchat-icon-256.png` with a 512 or 1024px PNG (same name) for crisp icons.
- `ID=bazzite` in os-release is intentionally unchanged so Bazzite's own tools keep working.
