#!/usr/bin/env bash
set -euo pipefail
umask 077
usage() { echo 'Usage: shared-migrate.sh pull|push --host SSH_HOST --path SHARED_RELATIVE_PATH --archive LOCAL_ARCHIVE'; }
kind=shared
selection=
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-options.sh"

# Wrapping the path in slashes makes these tests match whole components.
case /$selection/ in
    *//*|*/../*|*/./*|*/.appsupport/*|*/.migration-*|/Android/|/Android/data/*|/Android/media/|/Android/media/com.whatsapp/*)
        fail 'Select an app export or a specific shared-storage folder.' ;;
esac
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-common.sh"
