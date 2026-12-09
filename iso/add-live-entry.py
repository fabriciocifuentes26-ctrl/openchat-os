#!/usr/bin/env python3
# Add an "OpenChatOS Live Desktop (Experimental Drivers)" GRUB entry.
#
# Clones the first boot menuentry found in grub.cfg, retitles it, and appends
# the live-session kernel arguments to its linux/linuxefi line:
#   inst.live   boot the Bazzite-style live desktop instead of the installer
#   selinux=0   experimental-driver sessions run unconfined (driver testing)
# Usage: add-live-entry.py <grub.cfg>   (rewrites the file in place)
import re
import sys
from pathlib import Path

TITLE = "OpenChatOS Live Desktop (Experimental Drivers)"
EXTRA = " inst.live selinux=0"


def clone_first_entry(text):
    m = re.search(r"(?m)^menuentry\s+['\"][^'\"]*['\"][^\n{]*\{", text)
    if not m:
        raise SystemExit("no menuentry found in grub.cfg")
    depth = 0
    end = None
    for i in range(m.end() - 1, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                end = i + 1
                break
    if end is None:
        raise SystemExit("unterminated menuentry in grub.cfg")
    block = text[m.start():end]
    block = re.sub(r'^menuentry\s+[\'"][^\'"]*[\'"]',
                   f"menuentry '{TITLE}'", block, count=1)
    # Append the live arguments to the (first) kernel command line.
    def add_args(match):
        line = match.group(0)
        return line if "inst.live" in line else line.rstrip() + EXTRA
    block, n = re.subn(r"(?m)^\s*(linuxefi|linux)\s+.*$", add_args, block, count=1)
    if n == 0:
        raise SystemExit("no linux/linuxefi line in first menuentry")
    return block


def main():
    path = Path(sys.argv[1])
    text = path.read_text()
    if TITLE in text:
        print("live entry already present")
        return 0
    entry = clone_first_entry(text)
    path.write_text(text.rstrip() + "\n\n" + entry + "\n")
    print(f"added GRUB entry: {TITLE}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
