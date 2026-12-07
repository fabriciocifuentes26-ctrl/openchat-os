#!/usr/bin/bash
set -euxo pipefail

NAME="OpenChat"
SRC=/tmp/files/openchat-icon-256.png

dnf5 -y install ImageMagick
IM="$(command -v magick || command -v convert)"
ID="$(command -v identify || echo "magick identify")"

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

# Overwrite every Bazzite icon, plus the start-menu / distributor logo names the themes use
find /usr/share/icons /usr/share/pixmaps /usr/share/plymouth -type f \
  \( -iname '*bazzite*' -o -name 'start-here*' -o -name 'distributor-logo*' -o -name 'fedora-logo*' \) \
  \( -name '*.png' -o -name '*.svg' -o -name '*.svgz' \) -print0 | \
while IFS= read -r -d '' f; do
  case "$f" in
    *.svgz) make_svg | gzip -c > "$f" ;;
    *.svg)  make_svg > "$f" ;;
    *.png)
      dim="$($ID -format '%wx%h' "$f" 2>/dev/null || echo 256x256)"
      $IM "$SRC" -background none -resize "$dim" -gravity center -extent "$dim" "PNG32:$f" ;;
  esac
done

# Boot splash watermark (needs an initramfs rebuild to show up at boot, see README)
for p in /usr/share/plymouth/themes/spinner/watermark.png /usr/share/plymouth/themes/spinner/bgrt-fallback.png; do
  [ -f "$p" ] && $IM "$SRC" -resize 128x128 "PNG32:$p" || true
done

gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true
gtk-update-icon-cache -f -t /usr/share/icons/breeze 2>/dev/null || true

dnf5 -y remove ImageMagick || true
dnf5 clean all || true
