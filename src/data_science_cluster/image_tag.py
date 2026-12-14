"""Print an image's tag, a hash of its folder and the files its inputs list."""

import hashlib
import sys
from pathlib import Path


def image_files(image_dir):
    files = sorted(path for path in image_dir.iterdir() if path.is_file())
    inputs = image_dir / "inputs"
    if inputs.exists():
        files += [Path(line) for line in inputs.read_text().split()]
    return files


def main():
    contents = b"".join(path.read_bytes() for path in image_files(Path(sys.argv[1])))
    print(hashlib.sha256(contents).hexdigest()[:12])


if __name__ == "__main__":
    main()
