#!/usr/bin/env bash
# =============================================================================
# ARPfolio installer
# =============================================================================
# Installs the ARPfolio executable into a directory on the user's PATH.
# By default this is ~/.local/bin, so a normal user installation needs no sudo.
#
# Usage:
#   ./install.sh                 Install to ~/.local/bin
#   ./install.sh --force         Replace an existing installation
#   ./install.sh --bindir DIR    Install to a custom directory
#   ./install.sh --help          Show this help
#
# A system-wide installation is possible by explicitly selecting a system
# directory, for example:
#   sudo ./install.sh --bindir /usr/local/bin
#
# The installer does not install system dependencies or modify shell startup
# files. ARPfolio checks its runtime dependencies when the relevant command is
# used, and this installer explains how to add ~/.local/bin to PATH if needed.
# =============================================================================

set -Eeuo pipefail

readonly INSTALLER_VERSION="1.0.0"
readonly APP_NAME="arpfolio"

BINDIR="${HOME:-}/.local/bin"
BINDIR_EXPLICIT=0
FORCE=0
TEMP_FILE=""

print_error() {
    printf 'Error: %s\n' "$*" >&2
}

print_info() {
    printf '%s\n' "$*"
}

cleanup() {
    if [[ -n "$TEMP_FILE" && -e "$TEMP_FILE" ]]; then
        rm -f -- "$TEMP_FILE"
    fi
}
trap cleanup EXIT

show_help() {
    cat <<HELP_EOF
ARPfolio installer v${INSTALLER_VERSION}

Install the ARPfolio command-line utility.

Usage:
  ./install.sh [OPTIONS]

Options:
  -d, --bindir DIR   Installation directory (default: ~/.local/bin)
  -f, --force        Replace an existing installation without prompting
  -h, --help         Show this help
  -V, --version      Show installer version

Examples:
  ./install.sh
  ./install.sh --force
  ./install.sh --bindir "$HOME/.local/bin"
  sudo ./install.sh --bindir /usr/local/bin

The installer copies the 'arpfolio' executable located beside this script.
It does not install runtime dependencies, change shell configuration files,
or remove the ARPfolio device registry.
HELP_EOF
}

fail() {
    print_error "$*"
    exit 1
}

# Parse arguments before doing any system checks, so --help works everywhere.
while (($# > 0)); do
    case "$1" in
        -d|--bindir)
            (($# >= 2)) || fail "$1 requires a directory path."
            BINDIR="$2"
            BINDIR_EXPLICIT=1
            shift 2
            ;;
        -f|--force)
            FORCE=1
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -V|--version)
            printf 'ARPfolio installer %s\n' "$INSTALLER_VERSION"
            exit 0
            ;;
        --)
            shift
            (($# == 0)) || fail "Unexpected positional arguments: $*"
            ;;
        -* )
            fail "Unknown option: $1 (try --help)."
            ;;
        *)
            fail "Unexpected argument: $1 (try --help)."
            ;;
    esac
done

# Resolve the source relative to this installer's location, not the caller's
# current working directory. This allows invocation from another directory.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" \
    || fail "Could not determine the installer directory."
SOURCE_FILE="$SCRIPT_DIR/$APP_NAME"

[[ "$(uname -s)" == "Linux" ]] || fail "ARPfolio currently targets Linux."

if ((BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 3))); then
    fail "Bash 4.3 or newer is required by the installer."
fi

[[ -n "${HOME:-}" ]] || fail 'HOME is not set; cannot determine the default installation directory.'
[[ -f "$SOURCE_FILE" && -r "$SOURCE_FILE" ]] \
    || fail "Cannot find the ARPfolio executable beside install.sh: $SOURCE_FILE"

# Do not accidentally install into /root/.local/bin when the user invokes the
# installer with sudo. Explicit --bindir is required for intentional system
# installations such as /usr/local/bin.
if ((EUID == 0 && BINDIR_EXPLICIT == 0)); then
    fail "Do not run the user-level installer with sudo. Run './install.sh' as your normal user, or explicitly choose a system directory with '--bindir /usr/local/bin'."
fi

# Validate the application before replacing anything. This checks Bash syntax
# without executing the application or requiring network-scanning tools.
command -v bash >/dev/null 2>&1 || fail 'bash was not found.'
if ! bash -n "$SOURCE_FILE"; then
    fail "The ARPfolio script has a Bash syntax error; nothing was installed."
fi

# Make the installation directory and resolve it to an absolute physical path.
if ! mkdir -p -- "$BINDIR"; then
    fail "Could not create installation directory: $BINDIR"
fi
BINDIR="$(cd -- "$BINDIR" && pwd -P)" \
    || fail "Could not access installation directory: $BINDIR"

TARGET_FILE="$BINDIR/$APP_NAME"

# Avoid needless replacement when the installed file is already identical.
if [[ -f "$TARGET_FILE" ]] && cmp -s -- "$SOURCE_FILE" "$TARGET_FILE"; then
    chmod 0755 -- "$TARGET_FILE" || fail "Could not set executable permissions on $TARGET_FILE"
    print_info "ARPfolio is already up to date."
else
    if [[ -e "$TARGET_FILE" || -L "$TARGET_FILE" ]]; then
        if ((FORCE == 0)); then
            if [[ -t 0 ]]; then
                printf 'An existing file is present at %s. Replace it? [y/N] ' "$TARGET_FILE"
                read -r answer
                case "$answer" in
                    y|Y|yes|YES) ;;
                    *)
                        print_info 'Installation cancelled. The existing file was not changed.'
                        exit 0
                        ;;
                esac
            else
                fail "$TARGET_FILE already exists. Re-run with --force to replace it."
            fi
        fi
    fi

    # Stage the new executable in the destination directory and rename it into
    # place. The final rename is atomic because both paths are on one filesystem.
    TEMP_FILE="$(mktemp "$BINDIR/.${APP_NAME}.XXXXXX")" \
        || fail "Could not create a temporary file in $BINDIR"
    cp -- "$SOURCE_FILE" "$TEMP_FILE" \
        || fail 'Could not copy the ARPfolio executable.'
    chmod 0755 -- "$TEMP_FILE" \
        || fail 'Could not set executable permissions on the staged file.'
    mv -f -- "$TEMP_FILE" "$TARGET_FILE" \
        || fail "Could not install ARPfolio into $TARGET_FILE"
    TEMP_FILE=""
    print_info 'ARPfolio installed successfully.'
fi

printf '\n  Command : %s\n' "$APP_NAME"
printf '  Path    : %s\n' "$TARGET_FILE"
printf '  Mode    : %s\n' "$(stat -c '%a' "$TARGET_FILE" 2>/dev/null || printf 'executable')"

# Check PATH using colon-delimited matching to avoid false partial matches.
case ":${PATH:-}:" in
    *":$BINDIR:"*)
        printf '\n%s is in your PATH. You can now run:\n\n' "$BINDIR"
        printf '  arpfolio --help\n  arpfolio\n'
        ;;
    *)
        printf '\n%s is not currently in your PATH. Add it to your shell configuration.\n' "$BINDIR"
        case "${SHELL##*/}" in
            bash)
                printf '\nFor Bash, add this line to ~/.bashrc:\n\n  export PATH="%s:$PATH"\n\nThen run:\n  source ~/.bashrc\n' "$BINDIR"
                ;;
            zsh)
                printf '\nFor Zsh, add this line to ~/.zshrc:\n\n  export PATH="%s:$PATH"\n\nThen run:\n  source ~/.zshrc\n' "$BINDIR"
                ;;
            fish)
                printf '\nFor Fish, run:\n  fish_add_path %q\n' "$BINDIR"
                ;;
            *)
                printf '\nFor Bash or Zsh, add this line to your shell startup file:\n  export PATH="%s:$PATH"\n' "$BINDIR"
                ;;
        esac
        printf '\nOr run it directly for now:\n  %s --help\n' "$TARGET_FILE"
        ;;
esac

printf '\nNote: runtime dependencies (arp-scan, nmap, iproute2, flock, and others)\n'
printf 'are checked by ARPfolio when you run commands that need them.\n'
printf 'Your saved device registry is not modified by this installer.\n'
