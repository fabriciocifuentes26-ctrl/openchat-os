#!/usr/bin/bash
set -euxo pipefail

NAME="OpenChat"
SRC=/tmp/files/openchat-icon-256.png

dnf5 -y install ImageMagick
IM="$(command -v magick || command -v convert)"
ID="$(command -v identify || echo "magick identify")"

# ---------- 0. Desktop apps installed on the image ----------
# The installer does not run an app store on first boot, so everything the
# user expects is baked into the image: Kdenlive plus Blender 2.79b / 2.93.18
# and the OpenChat RPM.
dnf5 -y install kdenlive python3-gobject gtk3 curl tar xz bzip2 \
  linux-firmware kernel-modules-extra \
  anaconda anaconda-live

install_blender() {  # install_blender VERSION REMOTE_PATH LABEL
  local ver="$1" remote="$2" label="$3"
  local dir="/usr/lib/blender-${ver}"
  local tmp="/tmp/blender-${ver}.tar"
  local ex="/tmp/blender-ex-${ver}"
  local base ok=0
  # download.blender.org blocks some CI/datacenter IPs, so try mirrors first.
  for base in \
    https://mirrors.dotsrc.org/blender/release \
    https://ftp.nluug.nl/pub/graphics/blender/release \
    https://mirrors.iu13.net/blender/release \
    https://mirrors.ocf.berkeley.edu/blender/release \
    https://mirror.clarkson.edu/blender/release \
    https://download.blender.org/release; do
    if curl -fL --retry 2 --connect-timeout 30 -o "$tmp" "${base}/${remote}"; then
      ok=1
      break
    fi
  done
  [ "$ok" = 1 ] || { echo "could not download Blender ${ver}" >&2; return 1; }
  rm -rf "$ex" "$dir"
  mkdir -p "$ex" "$(dirname "$dir")"
  tar -xf "$tmp" -C "$ex"
  local src
  src="$(find "$ex" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  [ -n "$src" ] || { echo "could not unpack Blender ${ver}" >&2; return 1; }
  mv "$src" "$dir"
  rm -rf "$ex" "$tmp"
  # Icons: the upstream tarball ships blender.svg in its root (and an icons/
  # dir), but nothing installs them into the icon theme, so the start-menu
  # entries rendered blank. Install one per version plus a plain "blender".
  for s in 16 24 32 48 64 96 128 192 256 512; do
    d="/usr/share/icons/hicolor/${s}x${s}/apps"
    mkdir -p "$d"
    if [ -f "$dir/icons/blender_icon_source.svg" ]; then
      $IM "$dir/icons/blender_icon_source.svg" -resize ${s}x${s} "PNG32:$d/blender-$ver.png" 2>/dev/null || true
    fi
    if [ -f "$dir/blender.svg" ]; then
      $IM "$dir/blender.svg" -resize ${s}x${s} "PNG32:$d/blender-$ver.png" 2>/dev/null || true
    fi
    [ -f "$d/blender-$ver.png" ] && cp "$d/blender-$ver.png" "$d/blender.png"
  done
  mkdir -p /usr/share/icons/hicolor/scalable/apps
  [ -f "$dir/blender.svg" ] && cp "$dir/blender.svg" "/usr/share/icons/hicolor/scalable/apps/blender-$ver.svg"
  [ -f "$dir/blender.svg" ] && cp "$dir/blender.svg" /usr/share/icons/hicolor/scalable/apps/blender.svg
  ln -sfn "$dir/blender" "/usr/bin/blender-${ver}"
  cat > "/usr/share/applications/blender-${ver}.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Blender ${label}
Comment=3D creation suite
Exec=${dir}/blender
Icon=blender
Terminal=false
Categories=Graphics;3DGraphics;
EOF
}

install_blender 2.79b \
  Blender2.79/blender-2.79b-linux-glibc219-x86_64.tar.bz2 \
  "2.79b"
install_blender 2.93.18 \
  Blender2.93/blender-2.93.18-linux-x64.tar.xz \
  "2.93"
# "blender" opens the newer 2.93 release by default.
ln -sfn /usr/lib/blender-2.93.18/blender /usr/bin/blender

# OpenChat itself.  The RPM is published by the openchat-linux release
# workflow; the in-image updater below keeps the Flatpak copy current.
OPENCHAT_RPM_URL="${OPENCHAT_RPM_URL:-https://github.com/fabriciocifuentes26-ctrl/openchat-linux/releases/latest/download/OpenChat-x64.rpm}"
curl -fL --retry 3 -o /tmp/OpenChat-x64.rpm "$OPENCHAT_RPM_URL"
dnf5 -y install --nogpgcheck /tmp/OpenChat-x64.rpm
rm -f /tmp/OpenChat-x64.rpm
# Repoint the baked client at the current Cloudflare tunnel API.
OPENCHAT_API_URL="${OPENCHAT_API_URL:-https://sample-belfast-beginners-interventions.trycloudflare.com}"
if [ -f /usr/bin/openchat ]; then
  python3 - "$OPENCHAT_API_URL" <<'PY'
import sys
url = sys.argv[1].rstrip('/')
data = open('/usr/bin/openchat','rb').read()
old1 = b'https://openchat.loca.lt'
old2 = b'API_BASE = "https://openchat.loca.lt"'
new = url.encode()
if old1 in data:
    data = data.replace(old1, new)
    open('/usr/bin/openchat','wb').write(data)
    print("patched /usr/bin/openchat ->", url)
else:
    print("note: no loca.lt string in /usr/bin/openchat (already repointed?)")
PY
fi

# 0.1 s auto-updater: watches version.json and reinstalls/reopens OpenChat.
install -Dm0755 /tmp/build_files/openchat-updater /usr/bin/openchat-updater
install -Dm0644 /tmp/build_files/openchat-updater.service /usr/lib/systemd/user/openchat-updater.service
install -Dm0644 /tmp/build_files/openchat-updater.desktop /etc/xdg/autostart/openchat-updater.desktop
mkdir -p /etc/systemd/user/default.target.wants
ln -sf /usr/lib/systemd/user/openchat-updater.service \
  /etc/systemd/user/default.target.wants/openchat-updater.service

# ---------- 1. Names: os-release, issue, desktop entries, MOTD ----------
# ID / VARIANT_ID stay untouched on purpose so Bazzite's update tooling keeps working.
set_kv() {  # set_kv KEY VALUE FILE
  if grep -q "^$1=" "$3"; then sed -i "s|^$1=.*|$1=\"$2\"|" "$3"; else echo "$1=\"$2\"" >> "$3"; fi
}
OSREL=/usr/lib/os-release
set_kv NAME "$NAME" $OSREL
set_kv PRETTY_NAME "$NAME" $OSREL
set_kv VARIANT "$NAME" $OSREL
set_kv DEFAULT_HOSTNAME "openchat" $OSREL
set_kv LOGO "openchat" $OSREL
[ -f /usr/lib/system-release ] && echo "$NAME" > /usr/lib/system-release || true

grep -rIl "Bazzite" /etc/issue* /usr/share/ublue-os 2>/dev/null | xargs -r sed -i "s/Bazzite/${NAME}/g" || true
find /usr/share/applications /etc/xdg -name '*.desktop' -print0 2>/dev/null | \
  xargs -0 -r sed -i -E "/^(Name|GenericName|Comment)(\[[^]]*\])?=/ s/Bazzite/${NAME}/g"

# ---------- 2. Icons ----------
# Canonical icon under its own name, all standard sizes
for s in 16 22 24 32 48 64 96 128 192 256 512; do
  d=/usr/share/icons/hicolor/${s}x${s}/apps
  mkdir -p "$d"
  $IM "$SRC" -resize ${s}x${s} "PNG32:$d/openchat.png"
done
mkdir -p /usr/share/pixmaps
$IM "$SRC" -resize 256x256 PNG32:/usr/share/pixmaps/openchat.png

# SVG wrapper (PNG embedded) for every .svg that has to be replaced
B64="$($IM "$SRC" -resize 512x512 PNG32:- | base64 -w0)"
make_svg() {
cat <<SVG
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="256" height="256" viewBox="0 0 256 256"><image width="256" height="256" xlink:href="data:image/png;base64,${B64}"/></svg>
SVG
}

# Replace the icon as-is, keeping the destination's dimensions/aspect.
replace_png() {  # replace_png FILE
  local f="$1" dim
  dim="$($ID -format '%wx%h' "$f" 2>/dev/null || echo 256x256)"
  $IM "$SRC" -background none -resize "$dim" -gravity center -extent "$dim" "PNG32:$f"
}

# Plymouth's spinner watermark is a wordmark, so draw the icon next to the
# "OpenChatOS" name instead of squeezing the square icon into a wide slot.
replace_watermark() {  # replace_watermark FILE
  local f="$1" dim h font tmp text icon combined
  dim="$($ID -format '%wx%h' "$f" 2>/dev/null || echo 149x43)"
  h="${dim#*x}"; h="${h%%[!0-9]*}"
  [ -n "$h" ] && [ "$h" -ge 32 ] 2>/dev/null || h=43
  font="$(find /usr/share/fonts -iname 'LiberationSans-Bold.ttf' -print -quit 2>/dev/null || true)"
  if [ -z "$font" ]; then
    replace_png "$f"
    return
  fi
  tmp="$(mktemp -d)"
  text="$tmp/text.png"; icon="$tmp/icon.png"; combined="$tmp/combined.png"
  $IM -background none -fill white -font "$font" -pointsize "$((h * 58 / 100))" label:'OpenChatOS' "PNG32:$text"
  $IM "$SRC" -resize "${h}x${h}" "PNG32:$icon"
  $IM "$icon" "$text" -gravity center -background none +append "PNG32:$combined"
  $IM "PNG32:$combined" -background none -resize "x${h}" -gravity center "PNG32:$f"
  rm -rf "$tmp"
}

# Overwrite every Bazzite icon, plus the start-menu / distributor logo names the themes use
find /usr/share/icons /usr/share/pixmaps /usr/share/plymouth /usr/share/plasma -type f \
  \( -iname '*bazzite*' -o -name 'start-here*' -o -name 'distributor-logo*' -o -name 'fedora-logo*' \) \
  \( -name '*.png' -o -name '*.svg' -o -name '*.svgz' \) -print0 2>/dev/null | \
while IFS= read -r -d '' f; do
  case "$f" in
    *.svgz) make_svg | gzip -c > "$f" ;;
    *.svg)  make_svg > "$f" ;;
    *.png)  replace_png "$f" ;;
  esac
done

# ---------- 2b. Default wallpaper (installed desktop) ----------
# The Neon OpenChat isometric studio artwork is the default desktop wallpaper:
# installed verbatim under /usr/share/backgrounds and swapped into every
# look-and-feel package's wallpaper set (keeping each file's dimensions), so
# fresh Plasma sessions start with it.
WALL_SRC="/tmp/files/Neon OpenChat Isometric Studio.png"
if [ -f "$WALL_SRC" ]; then
  mkdir -p /usr/share/backgrounds/openchat
  install -Dm0644 "$WALL_SRC" /usr/share/backgrounds/openchat/neon-openchat-studio.png
  replace_wallpaper() {  # replace_wallpaper FILE
    local f="$1" dim
    dim="$($ID -format '%wx%h' "$f" 2>/dev/null || echo 1920x1080)"
    $IM "$WALL_SRC" -resize "$dim^" -gravity center -extent "$dim" "PNG32:$f"
  }
  while IFS= read -r -d '' f; do
    case "$f" in
      *.jpg|*.jpeg) $IM "$WALL_SRC" -resize "$($ID -format '%wx%h' "$f" 2>/dev/null || echo 1920x1080)^" -gravity center -extent "$($ID -format '%wx%h' "$f" 2>/dev/null || echo 1920x1080)" "JPG:$f" ;;
      *.png) replace_wallpaper "$f" ;;
    esac
  done < <(find /usr/share/plasma/look-and-feel -type d -path '*/contents/wallpapers/*' -type f \
             \( -name '*.png' -o -name '*.jpg' -o -name '*.jpeg' \) -print0 2>/dev/null)
  # On Fedora 45 the look-and-feel default wallpaper is selected by
  # contents/defaults ([Wallpaper] Image=<name>), naming a wallpaper
  # KPackage under contents/wallpapers/<name>/. Just dropping an image dir
  # next to the default creates a duplicate Settings entry that is never
  # used. Instead: create one openchat wallpaper package per look-and-feel
  # and point its defaults Image at it.
  for pkg in /usr/share/plasma/look-and-feel/*/; do
    [ -d "$pkg" ] || continue
    mkdir -p "$pkg/contents/wallpapers/openchat"
    # Mirror /usr/share/wallpapers/Next exactly: metadata.json with
    # KPlugin{Id,Name} and the image at the package root. Use a unique
    # filename — calling it convergence.png collides with Bazzite's own
    # /usr/share/wallpapers/convergence.png entry in the chooser.
    install -Dm0644 "$WALL_SRC" "$pkg/contents/wallpapers/openchat/neon-openchat-studio.png"
    cat > "$pkg/contents/wallpapers/openchat/metadata.json" <<'WPEOF'
{
    "KPlugin": {
        "Id": "openchat",
        "License": "proprietary",
        "Name": "OpenChat",
        "Description": "OpenChatOS default wallpaper"
    }
}
WPEOF
    # The default desktop/lockscreen image is ALSO hardcoded in the
    # plasmoid setup scripts (writeConfig "Image", ...) and
    # /etc/xdg/kscreenlockerrc — repoint those at the Neon artwork.
    find "$pkg/contents/plasmoidsetupscripts" -name '*.js' -print0 2>/dev/null | \
      xargs -0 -r sed -i -E 's#"/usr/share/wallpapers/[^"]+"#"/usr/share/backgrounds/openchat/neon-openchat-studio.png"#g' || true
    find "$pkg/contents/plasmoidsetupscripts" -name '*.js' -exec sed -i -E 's#Image=[^[:space:]]*#Image=/usr/share/backgrounds/openchat/neon-openchat-studio.png#g' {} + 2>/dev/null || true
    defaults="$pkg/contents/defaults"
    if [ -f "$defaults" ]; then
      if grep -q "^\[Wallpaper\]" "$defaults"; then
        sed -i "/^\[Wallpaper\]/,/^\[/ { /^Image=/c\\Image=openchat
      }" "$defaults"
      else
        printf '\n[Wallpaper]\nImage=openchat\n' >> "$defaults"
      fi
    else
      printf '[Wallpaper]\nImage=openchat\n' > "$defaults"
    fi
  done
  # System-wide lockscreen default.
  if [ -f /etc/xdg/kscreenlockerrc ]; then
    sed -i -E 's#^Image=.*#Image=/usr/share/backgrounds/openchat/neon-openchat-studio.png#; s#^PreviewImage=.*#PreviewImage=/usr/share/backgrounds/openchat/neon-openchat-studio.png#' /etc/xdg/kscreenlockerrc
  fi
fi

# ---------- 3. Boot branding ----------
# Plymouth (the boot splash).  Bazzite's Fedora "spinner" theme draws
# watermark.png above the spinner; other themes use the same file name or a
# BGRT fallback.  Replace every one that exists so the change survives theme
# switches.
while IFS= read -r -d '' f; do
  case "$f" in
    */watermark.png) replace_watermark "$f" ;;
    *)               replace_png "$f" ;;
  esac
done < <(find /usr/share/plymouth/themes -type f \
           \( -name 'watermark.png' -o -name 'bgrt-fallback.png' \) -print0 2>/dev/null)

# KDE Plasma splash screen (the screen shown between the login manager and the
# desktop).  Bazzite's Vapor/SteamOS themes use bazzite_logo.svgz, while Breeze
# and Fedora use plasma.svgz / kde.svgz.  Replace the centered logo in every
# installed look-and-feel package.
while IFS= read -r -d '' d; do
  for name in plasma.svgz plasma.svg kde.svgz kde.svg kde.png bazzite_logo.svgz bazzite_logo.svg logo.svgz logo.svg logo.png; do
    f="$d/$name"
    [ -f "$f" ] || continue
    case "$f" in
      *.svgz) make_svg | gzip -c > "$f" ;;
      *.svg)  make_svg > "$f" ;;
      *.png)  replace_png "$f" ;;
    esac
  done
done < <(find /usr/share/plasma/look-and-feel -type d -path '*/contents/splash/images' -print0 2>/dev/null)

# Plymouth reads its theme from the initramfs, so the splash is only branded
# once the initramfs is regenerated.  Bazzite normally builds it in a later
# Containerfile stage; this image is derived from an already-built Bazzite
# image, so rebuild it here as well.
KERNEL_VERSION="$(dnf5 repoquery --installed --queryformat='%{evr}.%{arch}' kernel 2>/dev/null | head -n1 || true)"
if [ -n "${KERNEL_VERSION}" ] && [ -d "/usr/lib/modules/${KERNEL_VERSION}" ] && command -v dracut >/dev/null; then
  sed -i 's/^DeviceTimeout=.*/DeviceTimeout=15/' /usr/share/plymouth/plymouthd.defaults 2>/dev/null || true
  # /root is a symlink to /var/roothome, which tmpfiles creates at runtime and
  # is therefore missing in the image.  dracut tries to copy /root and fails
  # when the symlink is dangling, so create the target for the build.
  created_roothome=0
  if [ ! -d /var/roothome ]; then mkdir -p /var/roothome; created_roothome=1; fi
  DRACUT_NO_XATTR=1 dracut --no-hostonly --kver "${KERNEL_VERSION}" --reproducible --add fido2 \
    -f "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"
  chmod 0600 "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"
  if [ "${created_roothome}" = 1 ]; then rmdir /var/roothome 2>/dev/null || true; fi
else
  echo "warning: could not rebuild initramfs; boot splash will keep the old logo" >&2
fi

gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true
gtk-update-icon-cache -f -t /usr/share/icons/breeze 2>/dev/null || true

dnf5 -y remove ImageMagick || true
dnf5 clean all || true
