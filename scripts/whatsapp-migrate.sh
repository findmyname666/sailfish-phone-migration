#!/usr/bin/env bash
set -euo pipefail
umask 077

usage() {
    cat <<'USAGE'
Usage:
  bash whatsapp-migrate.sh pull --host OLD_SSH_HOST [--archive LOCAL_ARCHIVE]
  bash whatsapp-migrate.sh push --host NEW_SSH_HOST [--archive LOCAL_ARCHIVE]

LOCAL_ARCHIVE defaults to ./whatsapp-backup.tar. Use user@host or an SSH config
alias. On the old phone, make a fresh WhatsApp local backup and close WhatsApp.
On the new phone, install WhatsApp, open it only far enough to create its folder,
then close it before verifying your number. Stop Android AppSupport on each
phone before running its command. Requires Python 3 on the computer and
standard Sailfish shell tools on the phones. devel-su may prompt for a password.
USAGE
}

kind=whatsapp
selection=Android/media/com.whatsapp/WhatsApp
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-options.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-common.sh"
