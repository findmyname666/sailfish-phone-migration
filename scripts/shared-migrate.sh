#!/usr/bin/env bash
set -euo pipefail
umask 077
usage() { echo 'Usage: shared-migrate.sh pull|push SSH_HOST SHARED_RELATIVE_PATH LOCAL_ARCHIVE'; }
if [[ ${1:-} == --help ]]; then usage; exit; fi
if [[ $# != 4 || ( $1 != pull && $1 != push ) ]]; then usage >&2; exit 2; fi
fail() { echo "$*" >&2; exit 1; }
action=$1
host=$2
selection=$3
archive=$4
kind=shared
[[ -n $host && $host != -* && -n $archive ]] || fail 'Specify host and archive.'
# Wrapping the path in slashes makes these tests match whole components.
case /$selection/ in
    *//*|*/../*|*/./*|*/.appsupport/*|*/.migration-*|/Android/|/Android/data/*|/Android/media/|/Android/media/com.whatsapp/*)
        fail 'Select an app export or a specific shared-storage folder.' ;;
esac
source "$(dirname -- "${BASH_SOURCE[0]}")/migration-common.sh"
