# Shared settings and helpers for the build scripts (sourced, not run).
# Expects PROJECT to be set to the project root.

CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build}
SOURCES=$PROJECT/packaging/sources
STAMP=$PROJECT/overlay/opt/kinea/stamp

# Lines of a "<name> <version>" list file, without comments and blank lines.
list_entries() { # file
    grep -vE '^\s*(#|$)' "$1"
}

# Version of a source package in packaging/sources.
source_version() { # source package
    v=$(list_entries "$SOURCES" | awk -v p="$1" '$1 == p { print $2 }')
    [ -n "$v" ] || { echo "$1 is not in packaging/sources" >&2; return 1; }
    echo "$v"
}

# Folder of a source package under build/src (what apt-get source creates):
# <package>-<upstream version>, the version without epoch and revision.
source_dir() { # source package
    v=$(source_version "$1") || return 1
    v=${v#*:}
    echo "$1-${v%-*}"
}

# Version of a stock binary package in the stamp.
stamp_version() { # binary package
    v=$(list_entries "$STAMP" | awk -v p="$1" '$1 == p { print $2 }')
    [ -n "$v" ] || { echo "$1 is not in the stamp" >&2; return 1; }
    echo "$v"
}

start_container() {
    podman start "$CONTAINER" >/dev/null 2>&1 || {
        echo "Cannot start the build container $CONTAINER; create it with scripts/setup-build.sh." >&2
        exit 1
    }
}
