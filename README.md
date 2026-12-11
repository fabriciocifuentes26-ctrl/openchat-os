# OpenChatOS
A friendly, gaming-ready Linux based on Bazzite (Fedora Atomic / bootc) with KDE Plasma, rebranded as OpenChatOS and preloaded with OpenChat, Kdenlive, Blender 2.79b + 2.93.18, Steam/Lutris and the full Bazzite gaming stack.

> 📥 **Downloads:** see [Releases](https://github.com/fabriciocifuentes26-ctrl/openchat-os/releases) — the live ISO is published as 1.5 GB parts (GitHub asset limit). Reassemble, verify the SHA-256, then flash to USB. Full instructions below.

This README is written for **people installing and using OpenChatOS** — not for the maintainer. Everything you need is here: how to test it live, install it (including dual-booting with Windows), set it up, update it, roll it back, fix common problems, and — for advanced users — how the image is built and how to rebase an existing Bazzite install.

---

## Table of contents
- What is OpenChatOS?
- System requirements
- Choose your install method
- Downloading the ISO (parts + verification)
- Flashing the USB stick
- Booting the live desktop
- Installing OpenChatOS (full disk)
- Installing alongside Windows 11 (dual-boot)
- First boot & accounts (liveuser / openchat)
- Updating OpenChatOS
- The OpenChat auto-updater (0.1 s poll)
- Apps included
- Changing the wallpaper, icons and branding (make it yours)
- Wi-Fi, Bluetooth and drivers
- Troubleshooting
- Uninstalling / removing OpenChatOS (Windows still boots)
- Advanced topics
- Warnings & rules
- Credits
- License & trademarks
- Support & community

---

## What is OpenChatOS?
OpenChatOS is a Bazzite-based, immutable (bootc/ostree) KDE Plasma desktop with:

- KDE Plasma desktop with the OpenChat Neon isometric-studio wallpaper by default.
- OpenChat client preinstalled, with a 0.1-second background updater that can reinstall/reopen it when a new build is published.
- Kdenlive (video editing) and both Blender 2.79b and Blender 2.93.18 installed, with working start-menu icons.
- Steam, Lutris, Heroic-ready gaming stack (the Bazzite base), NVIDIA/AMD/Intel driver support via the Bazzite image variants.
- A **live desktop ISO** (try before you install, USB-bootable, with an Install OpenChatOS desktop button) and a standard **Anaconda installer ISO**.
- Rebranded boot splash (Plymouth), KDE splash screen, installer title (`OpenChatOS 45.2026.1.2 Installation`), icons and hostname.

Because the root filesystem is immutable, system updates are atomic: either an update applies cleanly, or the previous deployment is kept. You can always roll back (see *Updating* and *Advanced*).

## System requirements
- **CPU:** x86_64, 4 cores recommended (2 minimum).
- **RAM:** 8 GB recommended (4 GB minimum for the live desktop).
- **Storage:** 32 GB minimum free for installation (40 GB+ recommended); the ISOs themselves are ~4.3 GB (live) / ~6.3 GB (installer).
- **USB stick:** 8 GB minimum, 16 GB recommended, USB 3.0 strongly preferred (first boot from slow USB is painful).
- **GPU:** Intel/AMD work out of the box; NVIDIA users should prefer the `bazzite-nvidia` variant (see Advanced).
- **Firmware:** UEFI recommended. Secure Boot must be **disabled** for the live/installer media as built today (see Warnings).

## Choose your install method
- **Live ISO** (`openchat-live-45.2026.1.2.iso`) — boot the full desktop from USB, test hardware, then click **Install OpenChatOS** on the desktop. Includes the experimental-drivers entry.
- **Installer ISO** (`openchat-45.2026.1.2.iso`) — classic Anaconda installer (Web UI), title `OpenChatOS 45.2026.1.2 Installation`.
- **Rebase an existing Bazzite install** — Advanced section; no USB needed.
- **Container image** — `ghcr.io/fabriciocifuentes26-ctrl/openchat:latest` for VM/containers.

## Downloading the ISO (parts + verification)
GitHub Release assets are limited to 2 GiB per file, so the live ISO (4.3 GB) is published as three 1.5 GB parts:

- `openchat-live-45.2026.1.2.iso.part00`
- `openchat-live-45.2026.1.2.iso.part01`
- `openchat-live-45.2026.1.2.iso.part02`
- `PARTS-SHA256SUMS.txt` — per-part checksums
- `openchat-live-45.2026.1.2.iso.sha256` — checksum of the reassembled ISO

**Verify + reassemble (Linux/macOS):**

```bash
# in the folder with the parts:
sha256sum -c PARTS-SHA256SUMS.txt
cat openchat-live-45.2026.1.2.iso.part00 openchat-live-45.2026.1.2.iso.part01 openchat-live-45.2026.1.2.iso.part02 > openchat-live-45.2026.1.2.iso
sha256sum -c openchat-live-45.2026.1.2.iso.sha256
```

**Windows (PowerShell):**

```powershell
Get-Content PARTS-SHA256SUMS.txt | ForEach-Object { $p = ($_ -split '  ')[1]; (Get-FileHash $p -Algorithm SHA256).Hash }
cmd /c "copy /b openchat-live-45.2026.1.2.iso.part00+openchat-live-45.2026.1.2.iso.part01+openchat-live-45.2026.1.2.iso.part02 openchat-live-45.2026.1.2.iso"
(Get-FileHash openchat-live-45.2026.1.2.iso -Algorithm SHA256).Hash
```

> ⚠️ The reassembled ISO’s SHA-256 must match `openchat-live-45.2026.1.2.iso.sha256` exactly. If it doesn’t, re-download — don’t flash a corrupt image.

> The **installer ISO** (Anaconda) is also >2 GiB; if published it follows the same parts procedure. The live ISO is complete on its own (includes the installer button).

## Flashing the USB stick
### Option A — Ventoy (test multiple ISOs from one stick)
Download Ventoy: https://www.ventoy.net/en/download.html → extract `ventoy-*-linux.tar.gz` (or run `Ventoy2Disk.exe` on Windows).
Plug in the USB stick and identify it: `lsblk` (Linux) / Disk Management (Windows).
Install Ventoy — ⚠️ **this wipes the stick**: `sudo ./Ventoy2Disk.sh -i /dev/sdX` (replace `sdX`!). On Windows: select the device → Install.
Copy the reassembled ISO onto the Ventoy partition: `cp openchat-live-45.2026.1.2.iso /media/$USER/Ventoy/`
Boot the target machine from USB (F12/Esc/F9/F8 by brand) → pick **OpenChatOS Live Desktop** in Ventoy’s menu.

### Option B — Fedora Media Writer / balenaEtcher (dedicated stick)
- Fedora Media Writer: https://fedoraproject.org/mediawriter → **Custom image** → select the ISO → choose the USB device → **Write**.
- balenaEtcher: https://etcher.balena.io → Flash from file → select USB → Flash.

> ⚠️ Both methods **erase the USB stick**. Use a spare stick. Ventoy-formatted sticks should be exFAT if you copy >4 GB files.

## Booting the live desktop
- Insert the USB, power on, open the boot menu, choose the USB/UEFI entry.
- If you see a shim/Secure Boot error (`bad shim signature`, `you need to load the kernel first`): enter BIOS/UEFI setup and **disable Secure Boot**, save, retry. (See Warnings.)
- GRUB entries: **OpenChatOS Live Desktop** (default), **(Experimental Drivers)**, **(Debug Shell)**.
- Wait for the Plasma desktop (autologin as `liveuser`, password `live` if ever prompted). The Neon OpenChat wallpaper is the default.
- Test: Wi-Fi/Bluetooth scan, display resolution/scaling, audio, sleep/wake, Blender (2.79b + 2.93), Kdenlive, Steam.

> The live session runs entirely from RAM (overlay): **nothing you change persists** after reboot. That’s normal — install to disk when ready.

## Installing OpenChatOS (full disk)
- From the live desktop, double-click **Install OpenChatOS** (top-left), or boot the installer ISO.
- Anaconda Web UI: Welcome → Next.
- Installation method: **Use entire disk** → select the target disk (⚠️ this erases it).
- Storage configuration → Review and install → **Erase data and install**.
- Wait for “Successfully installed”, then reboot and remove the USB.
- First boot: log in as the user you create in the installer (or `openchat` on prebuilt VM images).

## Installing alongside Windows 11 (dual-boot)
⚠️ **Back up your Windows data first.** Dual-booting is supported but partitioning mistakes are destructive.

- In **Windows**: Disk Management → right-click C: → **Shrink Volume** → free 40–60 GB → leave it **Unallocated** (do not format, do not create a new Windows partition in it).
- Disable **Fast Startup** in Windows (Control Panel → Power Options) or hibernation may lock the NTFS volume.
- Boot the live USB → desktop → **Install OpenChatOS**.
- In Anaconda choose **Custom** storage: create `/boot/efi` is *already* on the Windows ESP — mount it there **without formatting**; create `/` in the unallocated space.
- Finish the install, reboot, choose OpenChatOS/Windows in GRUB. Set the preferred OS in BIOS boot order if needed.
- To remove OpenChatOS cleanly: delete its partitions in Windows Disk Management, then use a Windows repair USB (`bcdboot` / Startup Repair) if the bootloader entry lingers — see *Uninstalling*.

## First boot & accounts
### Live session
- User: `liveuser` — **password: `live`** (typed only if the greeter asks; autologin is on).
- Home: `/var/home/liveuser`. Changes are not saved to disk.
- `sudo` in the live image is non-functional (setuid squashed by the unprivileged squash build); use the **Debug Shell** GRUB entry for a root shell if needed.

### Installed system
- Create your normal user in the installer. `root` is locked by default; use `sudo` with your user password.
- Wheel/sudo: your installer user is in `wheel`. To grant passwordless sudo (your own machine, your risk): `echo "$USER ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/$USER`.
- Flatpak apps install per-user by default; system Flatpaks live in `/var/lib/flatpak`.

## Updating OpenChatOS
- **System updates:** Bazzite’s normal tooling (`ujust update`, `rpm-ostree upgrade`, or the Discover/“System Update” affordances the base image provides). Updates are atomic and roll-backable.
- **Rollback:** `rpm-ostree rollback` (or pick the previous entry in the boot menu) returns to the prior deployment.
- **Rebase to a newer OpenChatOS image:** Advanced section.
- **OpenChat app updates:** handled separately by the 0.1 s updater (next section) and by normal Flatpak updates for other apps.

## The OpenChat auto-updater (0.1 s poll)
Installed systems run `/usr/bin/openchat-updater` (systemd user service + autostart). Every 0.1 s it checks `version.json` in the `openchat-linux` repo:

- New version detected → **10-second prompt** with a countdown bar: **Sure** (update now), **No** (skip this version), **Cancel (even on launch)…** (never prompt again; run `install-updater.sh` manually if needed). A “Dont ask me again” checkbox (off by default) makes No/Cancel permanent.
- Payloads, in priority order per architecture: **Flatpak → tar.gz → AppImage → RPM → DEB** (first present in `version.json`). SHA-256 is verified before install; the app is relaunched afterwards.
- State lives in `~/.local/state/openchat/updater.json` (version, etag, declined/don’t-ask flags). `--yes`/`--force` skip the prompt; headless sessions update without prompting.
- Manual reinstall, any time: `bash install-updater.sh` (from the `openchat-linux` repo) or delete `dontAskAgain` from the state file.

## Apps included
- **OpenChat** — the chat client (default API is the maintainer’s Cloudflare tunnel; see *Changing the API URL*).
- **Kdenlive** — video editor (`kdenlive`).
- **Blender 2.79b** and **Blender 2.93.18** — both in the start menu with icons; `blender` on PATH opens 2.93.
- **Steam / Lutris / Heroic-ready stack**, MangoHud/gamescope tooling from the Bazzite base.
- Standard KDE apps: Dolphin, Konsole, Discover, Firefox (installer/live images may trim it), etc.

## Changing the wallpaper, icons and branding (make it yours)
Everything visual is yours to change — no maintainer steps required:

- **Wallpaper:** right-click desktop → **Configure Display** (or System Settings → Appearance → Wallpaper). Your Neon image is the default; pick any image you like. The default is applied via look-and-feel `contents/defaults` and the plasmoid setup scripts — your choice, your desktop.
- **Start-button logo:** right-click the launcher → **Configure…** → **Icon** → choose any icon (e.g. your own PNG/SVG). Icon themes live in `/usr/share/icons/hicolor/*/apps/`.
- **App icons:** Blender/Kdenlive/OpenChat icons ship in the hicolor theme; override per-user in `~/.local/share/icons/` if you prefer.
- **Boot splash / login theme:** Plasma’s Look & Feel and login-manager settings control these; Plymouth branding is baked at build time (maintainer-side only).
- **Hostname:** `hostnamectl set-hostname <name>` (default `openchat`).

## Changing the OpenChat API URL
The baked client defaults to the maintainer’s Cloudflare tunnel. To point it at your own server/API:

- Desktop client config: `~/.config/openchat/desktop.json` (`baseUrl`), or set the environment variable `OPENCHAT_URL=https://your-api.example.com` before launching.
- Sources: `desktop/src/Config.cs` / `Api.cs` (`baseUrl`/`BaseUrl`) and `fix_linux_executable_build.sh` (`OPENCHAT_URL`) for rebuilds.
- Verify: `curl https://your-host/api/health` must return `{"ok":true}`.

## Wi-Fi, Bluetooth and drivers
- `linux-firmware` plus the kernel’s wireless/BT modules (`iwlwifi`, `ath9k/10k/11k/12k`, `brcmfmac`, `mt7921x`, `btintel`, `btusb`, `rtw89`, …) are included in the image, and the live initramfs force-includes the common Wi-Fi/BT drivers so networking works in the live session too.
- Check hardware: `rfkill list`, `lspci -nnk | grep -A2 -iE "network|bluetooth"`, `dmesg | grep -i firmware`.
- Intel AX-class cards: firmware files `iwlwifi-*.ucode` are in `/usr/lib/firmware/`.
- NVIDIA: use the NVIDIA Bazzite variant (Advanced) — the generic image targets AMD/Intel. Proprietary NVIDIA + Secure Boot needs MOK enrollment (see Warnings).
- External/Broadcom-only cards may need `akmod` DKMS packages from the Bazzite base (see Bazzite docs).

## Troubleshooting
### Live USB won’t boot / Secure Boot error
Disable Secure Boot in BIOS/UEFI and retry. The live/installer shim is not signed for Secure Boot yet — this is expected, not a corrupt download (verify the SHA-256 first anyway).

### Black screen after GRUB (VM or bare metal)
Try the **Experimental Drivers** GRUB entry (`rd.driver.pre=amdgpu`, Plymouth off). In VMs prefer a QXL/virtio-gpu display; see Warnings about the ldconfig boot hang (masked by default in current builds — if you see `ldconfig.service` running for minutes, boot with `systemd.mask=ldconfig.service` appended at GRUB edit).

### Installer doesn’t open instantly from the desktop button
A background preload service warms Anaconda at login (`openchat-live-preload`). If it was just enabled, the first click after boot may still take a few seconds while the cache warms.

### Blender shows no icon / won’t start
Icons are installed into the hicolor theme by the image build; if a stale icon cache shows blank, run `gtk-update-icon-cache -f -t /usr/share/icons/hicolor`. 2.93’s “Color management: Error could not find role data role” line is harmless.

### Wi-Fi missing in live session but works after install (or vice versa)
The live initramfs includes wireless drivers by name; exotic chipsets may still need `linux-firmware` updates from the installed system (`rpm-ostree upgrade`). Check `dmesg | grep firmware`.

### OpenChat says “API unreachable”
Check the tunnel/API is up: `curl https://<your-api-host>/api/health`. Quick-tunnel hostnames rotate on restart — repoint the client (previous section) or use a named tunnel/stable domain.

### Password rejected at the live greeter
`liveuser` / `live`. If the session was interrupted mid-boot, reboot fully; the boot-time password service (`openchat-live-passwd`) rewrites the hash before the greeter starts.

### System won’t boot after update
Pick the previous deployment in the boot menu, or boot the live USB and use **Install** troubleshooting/`rpm-ostree rollback` from a terminal.

## Uninstalling / removing OpenChatOS
- From Windows: Disk Management → delete the OpenChatOS partitions → extend C: back over the space if desired.
- If Windows no longer appears in the boot menu, boot Windows media → Repair → Startup Repair (or `bcdboot C:\Windows`).
- On a full-disk Linux-only machine: boot any OS USB, wipe/repartition as you like — nothing OpenChatOS-specific persists on the disk afterwards.

## Advanced topics
### Rebase an existing Bazzite install
```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/fabriciocifuentes26-ctrl/openchat:latest
systemctl reboot
```

Roll back with `rpm-ostree rollback`, or rebase back to `ghcr.io/ublue-os/bazzite:stable`. Make the GHCR package public first (repo Settings → Packages) if you fork/rebuild it yourself.

### Build it yourself
- Fork/clone this repo; GitHub Actions (`.github/workflows/build.yml`) builds the container image → GHCR, then the Anaconda installer ISO (and uploads it as an artifact).
- Live ISO: `iso/build-live-iso.sh [IMAGE] [OUT.iso]` on a Linux host with podman, xorriso, mksquashfs, grub-mkrescue (exports the image rootfs, installs dracut-live + anaconda-live, seeds account DBs, squashes it, builds a hybrid BIOS+UEFI ISO).
- Key build files: `Containerfile`, `build_files/build.sh` (apps, branding, wallpaper, updater), `iso/installer-branding.tmpl` (Anaconda rebrand + ldconfig mask), `iso/patch-wallpapers.py` (live wallpaper), `iso/build-live-iso.sh` (live image).
- `ID=bazzite` in os-release is intentionally unchanged so Bazzite tooling keeps working.

### NVIDIA variant
For NVIDIA GPUs, base your build on `ghcr.io/ublue-os/bazzite-nvidia` instead of `ghcr.io/ublue-os/bazzite` (see the comment at the top of `Containerfile`). Secure Boot + proprietary NVIDIA requires MOK enrollment from the signed kernel — follow the upstream Bazzite NVIDIA docs.

### VM notes
Tested in libvirt/QEMU (QXL or virtio-gpu, ≥4 GB RAM). The test VMs used temporary workarounds (unsigned shim replacement, BLS `console=ttyS0`/`selinux=0` edits) because Secure Boot rejects the image kernel — production installs on bare metal with Secure Boot off are unaffected.

## Warnings & rules (please read)
- ⚠️ **Back up first.** Installing to a disk erases it (unless you partition carefully for dual-boot). You are responsible for your data.
- ⚠️ **Secure Boot:** current live/installer media are **not Secure-Boot signed**. Disable Secure Boot in firmware to boot them. Do not disable Secure Boot permanently on a machine you don’t control.
- ⚠️ **No warranty.** OpenChatOS is provided “as is”, without any warranty. The underlying Bazzite/Fedora/KDE components have their own licenses and upstream support channels.
- ⚠️ **Updates can break things.** The rootfs is immutable and updates are atomic/rollbackable, but third-party apps, Flatpaks and your own changes in `/etc` overlays can still break. Keep a rollback entry in mind before major updates.
- ⚠️ **API/tunnel availability:** the default OpenChat API URL is a maintainer-run Cloudflare quick tunnel. It can go down or rotate hostnames. Host your own API for anything important (see *Changing the API URL*).
- ⚠️ **USB formatting:** Ventoy/Media Writer **wipe the target USB stick**. Double-check the device letter (`lsblk`) — imaging the wrong disk destroys data (this applies to the ISO-write step, not OpenChatOS itself).
- ⚠️ **Live session ≠ installed system.** The live environment’s `sudo` is non-functional and changes don’t persist. Don’t troubleshoot installed-system issues only in the live session.
- ⚠️ **Drivers:** exotic Wi-Fi/BT/NVIDIA hardware may need extra firmware/DKMS from upstream Bazzite/Fedora — check `dmesg` before blaming OpenChatOS.
- ⚠️ **Don’t share credentials.** Never paste passwords or tokens (HF, GitHub, Cloudflare) into issues, screenshots or chats. Tokens used in builds belong in repo **Secrets**, never in committed files.
- **Rules for contributors/reporters:** one issue per problem; include the ISO version + SHA-256 you tested, hardware, and whether it reproduces in the live session; don’t bundle “also X is broken” into unrelated reports; be kind — maintainers are volunteers.

## Credits
- **Bazzite / Universal Blue** — the immutable base image, gaming stack and update tooling this is built on.
- **Fedora / Anaconda / Lorax lineage** — installer runtime and live-media conventions.
- **KDE Plasma / plasmalogin** — desktop, login manager, look-and-feel and wallpaper system.
- **Blender Foundation** — Blender 2.79b and 2.93.18 (upstream tarballs, installed per-version under `/usr/lib/blender-<ver>`).
- **Kdenlive / KDE** — video editor.
- **Cloudflare** — `cloudflared` tunnel tooling used for the hosted demo API.
- **GitHub Actions / GHCR / JasonN3/build-container-installer** — image and installer-ISO builds.
- **The OpenChat community** — bug reports, testing on real hardware, and everyone who installs and shares feedback.

OpenChatOS could not exist without the upstream projects above. Thank you.

## License & trademarks
- The OpenChatOS build scripts/configuration in this repository are provided under the terms in the repository (see the license file if present; otherwise all rights reserved by the respective authors for their contributions).
- Upstream components (Bazzite, Fedora, KDE, Blender, Kdenlive, Anaconda, …) remain under their own licenses.
- “Bazzite”, “Fedora”, “KDE”, “Blender” and other names are trademarks of their respective owners; their use here is descriptive. OpenChatOS is an independent rebranding built on Bazzite.

## Support & community
- **Bug reports:** open a GitHub issue with ISO version + SHA-256, hardware, and whether it reproduces live.
- **Questions:** GitHub Discussions/issues on this repo; upstream Bazzite/Fedora/KDE docs for base-system questions.
- **Security:** do not post exploits or credentials publicly — contact the maintainer privately first.
- **Contributing:** PRs welcome — keep changes focused, test on the live desktop, and update this README when you change install/update behaviour.

Happy installing — and welcome to OpenChatOS! 🚀

*Last updated for the 45.2026.1.2 live/installer ISOs.*


---

## Appendix A — Step-by-step live test checklist

Run through this on real hardware before installing. Tick each item off:

- [ ] USB boots (Secure Boot off if required) and reaches the Plasma desktop
- [ ] Neon OpenChat wallpaper is the desktop background
- [ ] **Install OpenChatOS** icon is on the desktop (top-left) and opens instantly
- [ ] Start button search: “blender” shows **Blender 2.93** and **Blender 2.79b** with icons; both launch
- [ ] Kdenlive launches and can create a project
- [ ] OpenChat launches; sign-in screen shows the API host you expect
- [ ] Wi-Fi networks are listed and connect; Bluetooth scans and pairs
- [ ] Audio plays (test video/sound), microphone works if applicable
- [ ] Display resolution/scaling/HiDPI looks right; external monitor works
- [ ] Sleep/wake (lid close/open) returns to the desktop cleanly
- [ ] Steam launches (first-run update may take a while on slow USB)
- [ ] `df -h` / system monitor show sensible disk/RAM from the live session

If something fails live, note whether it also fails in the installer ISO — that distinction helps maintainers enormously.

## Appendix B — Installer ISO notes

- Title: `OpenChatOS 45.2026.1.2 Installation` (Anaconda Web UI).
- The `ldconfig.service` boot hang seen on some VMs is masked in the installer runtime; if a very old build hangs at “Job ldconfig.service/start running”, boot once with `systemd.mask=ldconfig.service` appended at the GRUB edit screen (`e`).
- Arm64/powerpc: prebuilt client artifacts for other architectures live in the `openchat-linux` releases; the OS image itself is x86_64.

## Appendix C — What’s in the image (detail)

- Base: `ghcr.io/ublue-os/bazzite:stable` (AMD/Intel, KDE) — see the base project for kernel/driver details.
- Added on top (image build): Kdenlive, Blender 2.79b + 2.93.18 (upstream tarballs under `/usr/lib/blender-<ver>`, `blender` → 2.93), the OpenChat RPM, `linux-firmware`, `anaconda` + `anaconda-live`, the 0.1 s OpenChat updater (systemd user unit + autostart), Neon wallpaper as the look-and-feel default (via `contents/defaults` + plasmoid setup scripts + lockscreen config), rebranded Plymouth/KDE splash, os-release NAME/PRETTY_NAME, hostname `openchat`.
- Live ISO adds: dracut-live initramfs, `liveuser` autologin, complete account databases (the container image ships stubs — ostree normally synthesizes them at install), boot-time password/home fixes, and an extended driver set in the initramfs.

## Appendix D — File map (for contributors)

- `Containerfile` — image entry point (`FROM ghcr.io/ublue-os/bazzite:stable`).
- `build_files/build.sh` — everything baked into the image.
- `build_files/openchat-updater[.service|.desktop]` — the 0.1 s updater.
- `files/` — icon source + Neon artwork.
- `iso/installer-branding.tmpl`, `iso/patch-installer-webui.py`, `iso/patch-wallpapers.py` — installer-ISO rebrand.
- `iso/build-live-iso.sh` — live ISO builder (export rootfs → dracut-live → squashfs → grub-mkrescue hybrid USB ISO).
- `.github/workflows/build.yml` — GHCR image + installer ISO on GitHub Actions.

## Appendix E — Frequently asked questions

**Q: Is this a real distribution or “just Bazzite with a theme”?**
A: It is a Bazzite-derived bootc image with OpenChatOS branding, preinstalled apps and its own updater/live media. Underneath, updates and rollback use the standard Bazzite/ostree machinery — intentionally, so the base stays well-tested.

**Q: Can I switch back to stock Bazzite?**
A: Yes — `rpm-ostree rebase ostree-unverified-registry:ghcr.io/ublue-os/bazzite:stable` and reboot, or `rpm-ostree rollback`. Your home directory survives a rebase.

**Q: Why is Secure Boot complaining at the USB?**
A: The live/installer shim isn’t signed yet. Disable Secure Boot to boot the media (see Warnings). Installed systems boot normally once installed with Secure Boot off; signed-kernel support is tracked upstream.

**Q: The OpenChat app says “API unreachable”.**
A: The default demo API is a Cloudflare quick tunnel whose hostname rotates on restart. Check `curl https://<host>/api/health`; if it fails, repoint the client (see *Changing the OpenChat API URL*) or host your own API.

**Q: Do I need to create an account to use the live desktop?**
A: No. The live session autologins as `liveuser` (password `live`).

**Q: Will dual-booting break Windows?**
A: Not if you follow the shrink-first procedure and let the installer use the existing ESP unformatted. Always back up first regardless.

**Q: How do I report a bug well?**
A: Include: ISO filename + SHA-256, hardware model, live-vs-installed, exact steps, and screenshots/logs. One issue per problem.

## Appendix F — Glossary

- **bootc / ostree:** atomic, image-based OS updates with rollback.
- **Live image:** boots a full desktop from USB without installing; changes don’t persist.
- **Squashfs:** compressed read-only filesystem carrying the live rootfs.
- **dracut:** initramfs generator; `dmsquash-live` mounts the squashfs as `/`.
- **GRUB:** bootloader menu (Live / Experimental Drivers / Debug Shell entries).
- **KPackage:** KDE’s packaged theme/wallpaper format (`metadata.json` + contents).
- **Flatpak:** sandboxed per-user/system app format used for OpenChat updates.
- **Ventoy:** tool that boots ISOs directly from a USB stick without flashing.

## Appendix G — Release checklist (maintainers)

1. Bump versions in `version.json` (openchat-linux) and image tags together.
2. Build image + installer ISO on GitHub Actions; confirm GHCR digest matches the ISO-embedded digest.
3. Build the live ISO (`iso/build-live-iso.sh`), test-boot in a VM **and** (ideally) on hardware.
4. Verify: wallpaper default, Blender icons + launch, updater prompt (10 s Sure/No/Cancel), password login, installer button instant-open.
5. Publish ISO parts + checksums + notes to GitHub Releases; update the download links at the top of this README.
6. Announce with the SHA-256 of the reassembled ISO so users can verify.

## Appendix H — Acknowledgement of upstream artwork & themes

Wallpaper images and themes shipped by Bazzite/Fedora/KDE (Next/Hanabi, convergence, Vapor, etc.) remain © their authors under CC-BY-SA/GPL terms as bundled upstream. The OpenChat Neon artwork in `files/` is used as the OpenChatOS desktop default; see its source repository for its terms. If you fork this project, replace the artwork and branding assets with your own.

---

*End of README — thanks for reading all the way down. If you made it here, you’re officially an advanced user. 🚀*

---

## Appendix I — Hardware notes by component

### Displays & GPUs
- Intel/AMD: works out of the box in live and installed systems via the Bazzite base + mesa.
- NVIDIA: prefer the `bazzite-nvidia` base variant for your own builds (see Advanced). The generic image targets AMD/Intel.
- Multi-monitor/HiDPI: set scaling in System Settings → Display; the live session defaults to sane values on most panels.
- If the screen is black after GRUB, try the **Experimental Drivers** entry first, then check `journalctl -b -u plasmalogin`.

### Networking (Wi-Fi / Ethernet / Bluetooth)
- Ethernet should work immediately (kernel drivers in base).
- Wi-Fi: firmware (`linux-firmware`) + kernel modules are included; the live initramfs force-includes common chipsets.
- Bluetooth: `bluetoothd` from the base; pair in System Settings → Bluetooth.
- If a card is missing entirely, capture `lspci -nnk` and `dmesg | grep -i firmware` for a bug report.

### Audio
- PipeWire/WirePlumber from the Bazzite base handle most USB/HDMI audio.
- Test microphone privacy indicators in the panel; check `pactl list sources`.

### Storage & filesystems
- Installed system uses the Bazzite partitioning (ESP + btrfs root with subvolumes). Don’t hand-edit `/etc/fstab` lightly; use `rpm-ostree` tooling and the installer’s defaults.
- External drives: NTFS reads work via the base stack; write support follows upstream ntfs3.

### Power & laptops
- Lid-close/sleep follows Plasma’s power settings (System Settings → Power Management).
- Hybrid-GPU laptops may need the NVIDIA variant + `switcheroo` controls — see upstream Bazzite docs.

## Appendix J — Virtual machine testing guide

For contributors testing ISOs without spare hardware:

1. Create a libvirt/QEMU VM via **Virtual Machine Manager** (`virt-manager`) or `virt-install`, 6 GB RAM / 4 vCPU recommended, QXL or virtio-gpu display, SPICE graphics.
2. Attach the ISO as CD-ROM and boot from it. Live: choose **OpenChatOS Live Desktop**; installer: the Anaconda entry.
3. **Secure Boot:** test VMs in this project historically needed it off (fresh OVMF vars / unsigned shim) because the image kernel isn’t signed yet. On real hardware with Secure Boot off it boots directly.
4. Attach a serial console (`--serial pty`) for headless debugging: the live image logs to `ttyS0`; login `liveuser` / `live` works there.
5. Verify the checklist in Appendix A before calling a build good.

## Appendix K — Updating the installer ISO yourself

The installer ISO is built on GitHub Actions (`.github/workflows/build.yml`, JasonN3/build-container-installer) from the GHCR image. To rebuild locally you need that action’s container tooling — prefer Actions and download the artifact/Release asset instead of hand-rolling lorax. Branding lives in `iso/installer-branding.tmpl`; the window title must read exactly `OpenChatOS <version> Installation`.

## Appendix L — Accessibility & input

- Plasma’s accessibility settings (on-screen keyboard, sticky keys, zoom) are in System Settings → Accessibility; the greeter also offers an on-screen keyboard.
- Installer (Anaconda Web UI): keyboard navigation works throughout; the text-mode fallback is available from the Troubleshooting submenu.
- Live greeter: Tab moves between user/password/buttons; Enter submits.

## Appendix M — Backing up your installed system

- Your data lives in `/var/home/<user>` — back that up however you like (rsync, Timeshift for home, Syncthing, external drive).
- System configuration beyond defaults lives in `/etc` overlays; the immutable root means a rebase/rollback won’t touch home.
- Export Flatpak app data per-app (`~/.var/app/<id>/`) if you customise apps heavily before a rebase.

## Appendix N — Frequently reported issues & answers (FAQ-2)

**“The installer button takes a few seconds to open.”**
The preload service warms Anaconda in the background at login; the very first click right after boot can still take a moment while caches warm. Subsequent launches are instant.

**“Blender 2.93 warns about color management.”**
Harmless on the live image (trimmed datafiles). The application itself launches and renders.

**“Settings shows two similar wallpapers.”**
With the current builds there is a single default **OpenChat** entry (Neon artwork) plus the upstream Bazzite/Fedora/KDE wallpapers. If you see duplicates, you are on an older ISO — update to the current Release and re-verify the SHA-256.

**“My wallpaper changed back after an update.”**
Your per-user Plasma config (`~/.config/plasma-org.kde.plasma.desktop-appletsrc`) wins over system defaults. Re-pick it in Wallpaper settings, or reset that file’s wallpaper section.

**“Can I run the live desktop from a Ventoy stick?”**
Yes — that’s the recommended test method (see *Flashing the USB stick*). Ventoy needs the file copied onto its exFAT partition; the ISO is >4 GB so exFAT is required.

**“Does the live image include Steam?”**
Yes, first-run Steam setup downloads its runtime on first launch (needs network; slow on USB 2.0).

## Appendix O — Community expectations

- Be kind and constructive; assume good faith.
- Search existing issues before opening a new one.
- Don’t post personal data, tokens, or proprietary logs (redact machine IDs if needed — though they’re not secrets, emails/passwords are).
- Credit upstream authors when you redistribute modified images/wallpapers.

## Appendix P — Version history (summary)

- **45.2026.1.2** — Bazzite-based OpenChatOS with: live desktop ISO (autologin, Install button, Neon wallpaper default), Anaconda installer ISO, Kdenlive + Blender 2.79b/2.93.18 baked in, OpenChat RPM + 0.1 s updater (Flatpak/tar/AppImage/RPM/DEB payloads, 10 s prompt), full Wi-Fi/BT firmware + driver inclusion, ldconfig boot-hang mask.

*This appendix-heavy README is intentional: installers shouldn’t need to ask the maintainer chat-logs to use the OS.*

## Appendix Q — Keyboard shortcuts (Plasma defaults worth knowing)

- **Meta** (Super): Kickoff application launcher. Type to search — try “blender”, “kdenlive”, “install openchat”.
- **Alt+Tab:** switch windows. **Ctrl+Alt+T:** some installs map Konsole here; otherwise launch Konsole from Kickoff.
- **Ctrl+Alt+Backspace:** restart Plasma session (greeter) — useful if the shell wedges.
- **PrintScreen:** screenshot tool (Spectacle) on most Plasma setups.
- **Ctrl+Shift+Esc:** System Monitor.
- In the live VM: host key combinations for virt-manager/SPICE are captured by the guest when the console has focus — click the VM window first.

## Appendix R — Verifying a downloaded ISO (all platforms)

Linux/macOS:
```bash
sha256sum -c openchat-live-45.2026.1.2.iso.sha256
# expect: openchat-live-45.2026.1.2.iso: OK
```
Windows (PowerShell):
```powershell
(Get-FileHash .\openchat-live-45.2026.1.2.iso -Algorithm SHA256).Hash
# compare with the .sha256 file contents (lowercase)
```
If verification fails, the download is corrupt or incomplete — re-download all parts and reassemble in order (part00, part01, part02 — lexicographic order matters).

## Appendix S — Making your own wallpaper the default (advanced)

1. Copy your image to `/usr/share/backgrounds/openchat/your-wallpaper.png`.
2. Create/adjust a wallpaper package (`metadata.json` with `KPlugin{Id,Name}` + image at package root) under a look-and-feel’s `contents/wallpapers/<name>/`, or simply select the image in Wallpaper settings (per-user; easiest).
3. For a *system-wide* default for new users, also update the plasmoid setup scripts’ `writeConfig("Image", …)` and `/etc/xdg/kscreenlockerrc` — that’s what the image build does for the Neon artwork.
4. Reboot/relogin and confirm Settings → Wallpaper highlights your entry with a correct preview.

## Appendix T — Removing the maintainer’s API (privacy)

The baked client’s default API host is a maintainer-run tunnel. For anything beyond casual use, point the client at a server you control (see *Changing the OpenChat API URL*) and keep the maintainer host out of your config entirely (`baseUrl` in desktop.json). Audit with:
```bash
grep -R "trycloudflare\|loca.lt" ~/.config/openchat/ /usr/bin/openchat 2>/dev/null
```

## Appendix U — Release assets naming

- `openchat-live-45.2026.1.2.iso.part00/01/02` — live ISO parts (reassemble in order).
- `openchat-live-45.2026.1.2.iso.sha256` — reassembled ISO checksum (authoritative).
- `PARTS-SHA256SUMS.txt` — per-part checksums for transfer verification.
- Installer ISO assets follow the same convention when published.

---

*README continues to be maintained alongside the ISOs. If a section here contradicts what your ISO actually does, the ISO + its SHA-256 in the Release win — please file an issue with that checksum.*
