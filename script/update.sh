#!/bin/bash

# Exit immediately if a command fails, treat unset vars as errors, and fail on pipe errors
set -euo pipefail

# Colors for output
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
RESET="\033[0m"

log() {
    echo -e "${YELLOW}➤ $1${RESET}"
}

success() {
    echo -e "${GREEN}✔ $1${RESET}"
}

error() {
    echo -e "${RED}✖ $1${RESET}"
}

# Ensure script is run with sudo/root
if [[ $EUID -ne 0 ]]; then
   error "This script must be run as root (use sudo)."
   exit 1
fi

# Run a step without letting its failure abort the rest of the update
FAILED_STEPS=()
step() {
    local description="$1"
    shift
    log "$description..."
    if "$@"; then
        success "$description."
    else
        local rc=$?
        error "$description failed (exit $rc), continuing."
        FAILED_STEPS+=("$description")
    fi
}

step "Updating APT package list" apt update -y
step "Upgrading installed packages" apt full-upgrade -y
step "Fixing broken dependencies" apt --fix-broken install -y
step "Removing unused packages" apt autoremove -y
step "Cleaning package cache" apt clean

# Check if snap is installed before refreshing
if command -v snap >/dev/null 2>&1; then
    step "Updating Snap packages" snap refresh
else
    log "Snap not installed, skipping..."
fi

# Update global NPM packages.
#
# IMPORTANT: npm must run as the human user, never as root. Running it under
# sudo writes root-owned files into ~/.npm (cache) and the nvm prefix, which
# then breaks every later `npm` command for that user with EACCES.
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    NPM_USER="$SUDO_USER"
else
    NPM_USER="$(id -un)"
fi
NPM_HOME="$(getent passwd "$NPM_USER" | cut -d: -f6)"

update_npm_globals() {
    sudo -u "$NPM_USER" -H bash -c '
        export NVM_DIR="$HOME/.nvm"
        if ! [ -s "$NVM_DIR/nvm.sh" ]; then
            echo "nvm not found at $NVM_DIR/nvm.sh for $USER" >&2
            exit 1
        fi
        # Do not redirect here: nvm.sh adds the node bin dir to PATH, and
        # swallowing it is what made this the only thing it ever did.
        . "$NVM_DIR/nvm.sh"
        # A non-login `bash -c` has no .nvmrc and the default alias may point
        # at a version that is not installed, so select the newest installed one.
        nvm use node >/dev/null 2>&1 || true
        if ! command -v npm >/dev/null 2>&1; then
            echo "npm not found for $USER (PATH=$PATH)" >&2
            exit 1
        fi
        # Approve install scripts for this global update only. Keeping an
        # allow-scripts entry in user npmrc leaks into project installs and
        # triggers EALLOWSCRIPTS, so scope the approval to this command.
        npm update -g --dangerously-allow-all-scripts
    '
}

if ! getent passwd "$NPM_USER" >/dev/null 2>&1; then
    log "NPM user '$NPM_USER' not found, skipping NPM update..."
else
    ROOT_OWNED=""
    for dir in "$NPM_HOME/.npm" "$NPM_HOME/.nvm"; do
        if [ -n "$(find "$dir" -user root -print -quit 2>/dev/null)" ]; then
            ROOT_OWNED="$dir"
            break
        fi
    done
    if [ -n "$ROOT_OWNED" ]; then
        error "$ROOT_OWNED has root-owned files; fix with:"
        error "  sudo chown -R $NPM_USER:$(id -gn "$NPM_USER") \"$NPM_HOME/.npm\" \"$NPM_HOME/.nvm\""
        FAILED_STEPS+=("Updating NPM packages")
    else
        step "Updating NPM packages (as $NPM_USER)" update_npm_globals
    fi
fi

if [ ${#FAILED_STEPS[@]} -gt 0 ]; then
    error "Finished with ${#FAILED_STEPS[@]} failed step(s):"
    printf '  - %s\n' "${FAILED_STEPS[@]}"
    exit 1
fi

success "System update and cleanup completed successfully!"

