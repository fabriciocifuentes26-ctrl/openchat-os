#!/usr/bin/env python3
# Set the Neon OpenChat studio artwork as the live/installer desktop wallpaper.
#
# Runs inside the lorax template (runcmd) against the installer rootfs:
#   patch-wallpapers.py <installer_root> <wallpaper_png>
# It copies the artwork over every look-and-feel wallpaper image in the
# installer environment (the desktop shown by the `inst.live` session), and
# installs a canonical copy under /usr/share/backgrounds/openchat/.
import shutil
import sys
from pathlib import Path


def main():
    root = Path(sys.argv[1])
    src = Path(sys.argv[2])
    if not src.is_file():
        print(f"wallpaper source missing: {src}", file=sys.stderr)
        return 1
    dest_dir = root / "usr/share/backgrounds/openchat"
    dest_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dest_dir / "neon-openchat-studio.png")

    replaced = 0
    look_and_feel = root / "usr/share/plasma/look-and-feel"
    if look_and_feel.is_dir():
        for d in look_and_feel.glob("*/contents/wallpapers/*"):
            if not d.is_dir():
                continue
            for img in d.iterdir():
                if img.is_file() and img.suffix.lower() in (".png", ".jpg", ".jpeg"):
                    shutil.copyfile(src, img)
                    replaced += 1
    print(f"live wallpaper: replaced {replaced} look-and-feel image(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
