#!/usr/bin/python3
"""Apply OpenChatOS branding to the Anaconda Web UI bundle.

The Fedora installer Web UI is shipped as a pre-compressed JavaScript bundle.
Its English source strings are used as gettext msgids, so replacing them here
also changes the fallback text when no translation is available.
"""

import gzip
import os
import sys
import tempfile

REPLACEMENTS = {
    "$0 installation": "$0 Installation",
    "Welcome to Fedora Linux": "Welcome to OpenChatOS",
    "Reinstall Fedora": "Reinstall OpenChatOS",
    "Fedora linux requires at least $0 of disk space.": (
        "OpenChatOS requires at least $0 of disk space."
    ),
    "No existing Fedora Linux system found.": (
        "No existing OpenChatOS system found."
    ),
    "Reusable Fedora with a Windows system along found.": (
        "Reusable OpenChatOS with a Windows system along found."
    ),
}


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: patch-installer-webui.py <index.js.gz>", file=sys.stderr)
        return 2

    path = sys.argv[1]
    if not os.path.exists(path):
        print(f"not found, skipping: {path}", file=sys.stderr)
        return 0

    with gzip.open(path, "rt", encoding="utf-8") as handle:
        contents = handle.read()

    updated = contents
    for old, new in REPLACEMENTS.items():
        updated = updated.replace(old, new)

    if updated == contents:
        print(f"no Web UI strings changed in: {path}", file=sys.stderr)
        return 0

    directory = os.path.dirname(path)
    fd, temp_path = tempfile.mkstemp(prefix=".index.js.", dir=directory)
    os.close(fd)
    try:
        with gzip.open(temp_path, "wt", encoding="utf-8", compresslevel=9) as handle:
            handle.write(updated)
        os.chmod(temp_path, 0o644)
        os.replace(temp_path, path)
    finally:
        if os.path.exists(temp_path):
            os.unlink(temp_path)

    print(f"patched Anaconda Web UI branding: {path}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
