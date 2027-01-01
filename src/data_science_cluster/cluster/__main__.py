"""Run a cluster command from a checkout or an installed package."""

import subprocess
import sys

from . import modules, status, tekton


def main():
    commands = {"modules": modules.main, "status": status.main, "tekton": tekton.main}
    if len(sys.argv) < 2 or sys.argv[1] not in commands:
        print(
            "Usage: python -m data_science_cluster.cluster {modules,status,tekton} ...",
            file=sys.stderr,
        )
        return 2
    command = commands[sys.argv[1]]
    try:
        return command(sys.argv[2:])
    except subprocess.CalledProcessError:
        return 1


if __name__ == "__main__":
    sys.exit(main())
