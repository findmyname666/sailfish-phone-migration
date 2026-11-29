#!/usr/bin/env bash
set -euo pipefail
umask 077

usage() {
    cat <<'USAGE'
Usage:
  bash whatsapp-migrate.sh pull OLD_SSH_HOST [LOCAL_ARCHIVE]
  bash whatsapp-migrate.sh push NEW_SSH_HOST [LOCAL_ARCHIVE]

LOCAL_ARCHIVE defaults to ./whatsapp-backup.tar. Use user@host or an SSH config
alias. On the old phone, make a fresh WhatsApp local backup and close WhatsApp.
On the new phone, install WhatsApp, open it only far enough to create its folder,
then close it before verifying your number. Stop Android AppSupport on each
phone before running its command. Requires Python 3 on the computer and
standard Sailfish shell tools on the phones. devel-su may prompt for a password.
USAGE
}

fail() { printf '%s\n' "$*" >&2; exit 1; }

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if [[ $# -lt 2 || $# -gt 3 || ( $1 != pull && $1 != push ) ]]; then
    usage >&2
    exit 2
fi

action=$1
host=$2
archive=${3:-whatsapp-backup.tar}
[[ -n $host && $host != -* ]] || fail "Use an SSH host or user@host."
kind=whatsapp
selection=Android/media/com.whatsapp/WhatsApp
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-common.sh"
