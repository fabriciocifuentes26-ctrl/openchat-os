#!/usr/bin/env bash
# Build the OpenChatOS *live* ISO (bootable USB included).
#
# The regular ISO (JasonN3/build-container-installer) is an Anaconda
# installer only: its initramfs has no LiveOS squashfs dracut module can
# mount, so it cannot boot a live desktop. This script builds a true live
# image the Fedora way:
#   1. export the OpenChatOS container image rootfs
#   2. in a privileged podman chroot: install dracut-live, create the
#      autologin `liveuser`, enable plasmalogin autologin, and generate a
#      dmsquash-live initramfs
#   3. squashfs the rootfs to LiveOS/squashfs.img
#   4. grub-mkrescue a hybrid BIOS+UEFI ISO (works from USB and VM)
#
# Usage: iso/build-live-iso.sh [IMAGE] [OUT.iso]
#   IMAGE defaults to ghcr.io/fabriciocifuentes26-ctrl/openchat:latest
set -euo pipefail

IMAGE="${1:-ghcr.io/fabriciocifuentes26-ctrl/openchat:latest}"
OUT="${2:-$HOME/openchat-iso/openchat-live-45.2026.1.2.iso}"
WORK="${WORK:-/tmp/openchat-live}"
ROOTFS="$WORK/rootfs"
STAGE="$WORK/iso-stage"
LABEL="openchat-live"

mkdir -p "$ROOTFS" "$(dirname "$OUT")"
if [ "${SKIP_EXPORT:-0}" != "1" ]; then
  echo "==> exporting $IMAGE rootfs"
  podman unshare rm -rf "$ROOTFS" 2>/dev/null || chmod -R u+w "$ROOTFS" 2>/dev/null || true
  rm -rf "$ROOTFS" 2>/dev/null || true
  mkdir -p "$ROOTFS"
  CID="$(podman create "$IMAGE")"
  podman export "$CID" | tar -x -C "$ROOTFS"
  podman rm "$CID" >/dev/null
else
  echo "==> reusing existing rootfs at $ROOTFS (SKIP_EXPORT=1)"
fi
KVER="$(ls "$ROOTFS/usr/lib/modules" | head -n1)"
echo "==> kernel $KVER"

if [ "${SKIP_PREP:-0}" = "1" ]; then
  echo "==> skipping rootfs prep (SKIP_PREP=1)"
else
echo "==> preparing live rootfs (dracut-live, liveuser, autologin, initramfs)"
cp -f /etc/resolv.conf "$ROOTFS/etc/resolv.conf" 2>/dev/null || true
# The container image's /etc/passwd is a stub (ostree normally synthesizes
# the full account databases at deployment time). A live boot needs complete
# passwd/group/shadow/gshadow or PAM cannot authenticate anyone, including
# plasmalogin autologin. Seed them from the Fedora base image.
BASE_ETC="$WORK/fedora-etc"
if [ ! -f "$BASE_ETC/passwd" ]; then
  mkdir -p "$BASE_ETC"
  podman pull registry.fedoraproject.org/fedora:45 >/dev/null
  BCID="$(podman create registry.fedoraproject.org/fedora:45)"
  podman export "$BCID" | tar -x -C "$BASE_ETC" etc/passwd etc/group etc/shadow etc/gshadow \
    etc/passwd- etc/group- etc/shadow- etc/gshadow- etc/nsswitch.conf \
    etc/pam.d etc/authselect 2>/dev/null || true
  podman rm "$BCID" >/dev/null
fi
for f in passwd group shadow gshadow nsswitch.conf; do
  [ -f "$BASE_ETC/$f" ] && install -Dm0644 "$BASE_ETC/$f" "$ROOTFS/etc/$f"
done
# pam.d include targets may be dangling symlinks in the ostree /etc; replace
# any unresolvable symlink with the base image's copy.
if [ -d "$BASE_ETC/pam.d" ]; then
  cp -a "$BASE_ETC/pam.d/." "$ROOTFS/etc/pam.d/" 2>/dev/null || true
fi
if [ -d "$BASE_ETC/authselect" ]; then
  mkdir -p "$ROOTFS/etc/authselect"
  cp -a "$BASE_ETC/authselect/." "$ROOTFS/etc/authselect/" 2>/dev/null || true
fi
chmod 000 "$ROOTFS/etc/shadow" "$ROOTFS/etc/gshadow" 2>/dev/null || true
HASH_TMP="$(mktemp)"
printf '%s' '$6$openchatlive$OC/gsdSZVu6EVpVBmInUybxpjs/hnNZ8R/iBCTEPaQn5UPrAUHk5FImg.wnmZnjEI.wwXZEBZMtROnAbodOFt.' > "$HASH_TMP"
install -Dm0644 "$HASH_TMP" "$ROOTFS/tmp/livehash.txt"
rm -f "$HASH_TMP"
podman run --rm --privileged --network host \
  -v "$ROOTFS:/target" \
  --entrypoint /bin/bash "$IMAGE" -euo pipefail -c "
    for d in proc dev; do mount --bind /\$d /target/\$d 2>/dev/null || true; done
    mount -t tmpfs tmpfs /target/sys 2>/dev/null || mount --rbind /sys /target/sys 2>/dev/null || true
    trap 'umount /target/proc /target/sys /target/dev 2>/dev/null || true' EXIT
    chroot /target bash -euo pipefail -c '
      dnf5 -y install dracut-live || dnf -y install dracut-live
      id liveuser >/dev/null 2>&1 || useradd -m -G wheel -s /bin/bash liveuser
      usermod -p \"\$(cat /tmp/livehash.txt)\" liveuser
      mkdir -p /etc/sudoers.d
      echo \"liveuser ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/liveuser
      # The live /etc is a tmpfs overlay: ostree's account databases seeded
      # only in the squashfs vanish at runtime. tmpfiles C-lines copy them
      # back into /etc on every boot.
      cp /etc/shadow /etc/shadow.live
      cp /etc/passwd /etc/passwd.live
      cp /etc/group /etc/group.live
      cp /etc/gshadow /etc/gshadow.live
      cat > /etc/tmpfiles.d/openchat-live-accounts.conf <<'EOF2'
C /etc/shadow 0600 root root - /etc/shadow.live
C /etc/passwd 0644 root root - /etc/passwd.live
C /etc/group 0644 root root - /etc/group.live
C /etc/gshadow 0600 root root - /etc/gshadow.live
z /var/home/liveuser 0755 liveuser liveuser -
Z /var/home/liveuser - liveuser liveuser -
EOF2
      # The squashfs is built unprivileged, so liveuser's home lands owned by
      # the builder uid (100999 in the podman userns). Fix ownership at boot
      # from a oneshot service before plasmalogin starts the session.
      cat > /etc/systemd/system/openchat-live-home.service <<'EOF3'
[Unit]
Description=Fix liveuser home ownership on live boot
Before=plasmalogin.service display-manager.service
After=local-fs.target
DefaultDependencies=no

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c \"mkdir -p /var/home/liveuser; chown -R liveuser:liveuser /var/home/liveuser; chmod 755 /var/home/liveuser\"

[Install]
WantedBy=multi-user.target
EOF3
      systemctl enable openchat-live-home.service >/dev/null 2>&1 || ln -s /etc/systemd/system/openchat-live-home.service /etc/systemd/system/multi-user.target.wants/openchat-live-home.service
      # Preload Anaconda + liveinst in the background so clicking
      # "Install OpenChatOS" opens instantly (no cold-start Python import).
      cat > /etc/systemd/system/openchat-live-preload.service <<'EOF5'
[Unit]
Description=Preload Anaconda for instant installer launch
After=graphical.target
Wants=graphical.target

[Service]
Type=simple
ExecStart=/bin/bash -c 'python3 -c "import anaconda" 2>/dev/null; /usr/bin/liveinst --help >/dev/null 2>&1; tail -f /dev/null'

[Install]
WantedBy=graphical.target
EOF5
      systemctl enable openchat-live-preload.service >/dev/null 2>&1 || ln -s /etc/systemd/system/openchat-live-preload.service /etc/systemd/system/graphical.target.wants/openchat-live-preload.service 2>/dev/null || true
      mkdir -p /etc/systemd/system/graphical.target.wants
      ln -sfn /etc/systemd/system/openchat-live-preload.service /etc/systemd/system/graphical.target.wants/openchat-live-preload.service
      # Password reset service: writes the known liveuser hash into
      # /etc/shadow at boot (squashfs squashing mangles the seeded shadow).
      cat > /etc/systemd/system/openchat-live-passwd.service <<'EOF4'
[Unit]
Description=Set liveuser password on live boot
Before=plasmalogin.service display-manager.service
After=local-fs.target systemd-tmpfiles-setup.service
DefaultDependencies=no

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/bash -c 'H=$(cat /tmp/livehash.txt); sed -i "/^liveuser:/d" /etc/shadow; echo "liveuser:$H:20797::99999:7:::" >> /etc/shadow; chmod 000 /etc/shadow'

[Install]
WantedBy=multi-user.target
EOF4
      systemctl enable openchat-live-passwd.service >/dev/null 2>&1 || ln -s /etc/systemd/system/openchat-live-passwd.service /etc/systemd/system/multi-user.target.wants/openchat-live-passwd.service
      chmod 0440 /etc/sudoers.d/liveuser
      sed -i \"s/^#User=.*/User=liveuser/; s/^#Session=.*/Session=plasma.desktop/\" /etc/plasmalogin.conf
      grep -q \"^User=liveuser\" /etc/plasmalogin.conf || sed -i \"/^\\[Autologin\\]/a User=liveuser\\nSession=plasma.desktop\" /etc/plasmalogin.conf
      mkdir -p /var/home/liveuser
      chown liveuser:liveuser /var/home/liveuser
      chmod 0755 /var/home/liveuser
      mkdir -p /var/roothome
      mkdir -p /etc/systemd/system
      ln -sfn /dev/null /etc/systemd/system/ldconfig.service
      dracut --force --no-hostonly --add dmsquash-live --include-drivers "cfg80211 mac80211 iwlwifi ath9k ath10k ath11k ath12k brcmfmac mt7921e mt7921s btintel btbcm btusb btmtk rtw89" --kver \"\$0\" /boot/initramfs-live.img
    ' "$KVER"
  "
fi

echo "==> squashfs LiveOS"
rm -rf "$STAGE"
mkdir -p "$STAGE/LiveOS" "$STAGE/images/pxeboot" "$STAGE/boot/grub"
# Trimmed to stay under the 4 GiB single-file ISO9660 limit: the live
# desktop does not need both Blenders or the doc/src payloads.
mksquashfs "$ROOTFS" "$STAGE/LiveOS/squashfs.img" -noappend -comp zstd -Xcompression-level 15 \
  -e proc -e sys -e dev -e run -e tmp -e var/tmp -e var/cache -e var/log \
     -e var/lib/containers -e var/lib/flatpak -e boot \
     -e usr/share/doc -e usr/src -e usr/share/homebrew.tar.zst \
     -e usr/lib/firefox -e usr/lib64/firefox \
     -e usr/share/locale \
     -e usr/lib/blender-2.79b/2.79/python -e usr/lib/blender-2.79b/2.79/datafiles \
     -e usr/lib/blender-2.93.18/2.93/python -e usr/lib/blender-2.93.18/2.93/datafiles \
     -e usr/share/steam/compatibilitytools.d \
     -e usr/share/fonts/google-noto-sans-cjk-fonts -e usr/share/fonts/google-noto-serif-cjk-vf-fonts \
     -e usr/share/fonts/google-noto-sans-cjk-vf-fonts -e usr/share/fonts/google-noto-sans-mono-cjk-vf-fonts \
     -e usr/share/fonts/google-noto -e usr/share/fonts/google-noto-vf \
     -e usr/lib/blender-2.93.18/2.93/scripts/addons/cycles \
     -e usr/lib/blender-2.79b/2.79/scripts/addons/cycles
install -Dm0755 "$ROOTFS/usr/lib/modules/$KVER/vmlinuz" "$STAGE/images/pxeboot/vmlinuz"
install -Dm0644 "$ROOTFS/boot/initramfs-live.img" "$STAGE/images/pxeboot/initrd.img"

cat > "$STAGE/boot/grub/grub.cfg" <<EOF
set default=0
set timeout=10
insmod all_video
gfxmode=auto
menuentry 'OpenChatOS Live Desktop' {
  linux /images/pxeboot/vmlinuz root=live:/dev/disk/by-label/$LABEL rd.livedir=/LiveOS rd.live.image rd.live.image selinux=0 systemd.mask=ldconfig.service plymouth.enable=0 console=ttyS0,115200 quiet
  initrd /images/pxeboot/initrd.img
}
menuentry 'OpenChatOS Live Desktop (Debug Shell)' {
  linux /images/pxeboot/vmlinuz root=live:/dev/disk/by-label/$LABEL rd.livedir=/LiveOS rd.live.image rd.live.image selinux=0 systemd.mask=ldconfig.service plymouth.enable=0 console=ttyS0,115200 quiet rd.break=pre-pivot
  initrd /images/pxeboot/initrd.img
}
menuentry 'OpenChatOS Live Desktop (Experimental Drivers)' {
  linux /images/pxeboot/vmlinuz root=live:/dev/disk/by-label/$LABEL rd.livedir=/LiveOS rd.live.image rd.live.image rd.driver.pre=amdgpu selinux=0 systemd.mask=ldconfig.service plymouth.enable=0 console=ttyS0,115200 quiet
  initrd /images/pxeboot/initrd.img
}
EOF

echo "==> grub-mkrescue -> $OUT"
grub-mkrescue -o "$OUT" "$STAGE" -- -volid "$LABEL"
sha256sum "$OUT" | tee "$OUT.sha256"
echo "done: $OUT"
