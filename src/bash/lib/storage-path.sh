#!/usr/bin/env bash
#
# storage-path.sh: Checks a host path before a script deletes its files. Other scripts source it.
#

is_storage_path() {
    local path="$1" other
    shift

    # Rejects top-level paths, symlinks and parent references
    [[ $path == /*/*/* && $path != *[[:cntrl:]]* ]] || return 1
    [[ $path == "$(sudo realpath -m -- "$path")" ]] || return 1

    for other in "$@"; do
        [[ $path == "$other" || $path == "$other/"* || $other == "$path/"* ]] && return 1
    done
    return 0
}
