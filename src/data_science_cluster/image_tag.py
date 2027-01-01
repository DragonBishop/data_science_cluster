"""Print an image's tag, a hash of its folder and the files it copies."""

import argparse
import hashlib
from pathlib import Path


def list_copied_files(containerfile):
    """Return the repository files the Containerfile's COPY lines name."""
    files = []
    for line in containerfile.read_text().splitlines():
        if line.startswith("COPY ") and "--from=" not in line:
            _, *arguments, _destination = line.split()
            files += [Path(word) for word in arguments if not word.startswith("--")]
    return files


def list_image_files(image_dir):
    """Return the files in the image's folder and the files it copies."""
    files = sorted(path for path in image_dir.iterdir() if path.is_file())
    for containerfile in image_dir.glob("*file"):
        files += list_copied_files(containerfile)
    return files


def main(argv=None):
    """Print the tag of the image in the folder given as an argument."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args(argv)
    contents = b"".join(path.read_bytes() for path in list_image_files(args.directory))
    print(hashlib.sha256(contents).hexdigest()[:12])


if __name__ == "__main__":
    main()
