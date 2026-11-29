#!/usr/bin/env bash
set -euo pipefail
umask 077
usage() {
    echo 'Usage: phone-backup.sh pull|push --host SSH_HOST --path PHONE_CARD_DIRECTORY --archive LOCAL_BACKUP'
    echo 'Use the original sailfish_backup_*.tar filename for the local backup.'
}
kind=phone
selection=
script_dir=$(dirname -- "${BASH_SOURCE[0]}")
source "$script_dir/migration-options.sh"
source "$script_dir/ssh-common.sh"

name=${archive##*/}
[[ $name == sailfish_backup_*.tar ]] || fail 'Use the backup filename created by Sailfish Settings.'
[[ $selection == /* ]] || fail 'Specify the absolute directory of the mounted backup card.'
path=$selection/$name
[[ $archive == /* ]] || archive=$PWD/$archive

if [[ $action == pull ]]; then
    [[ ! -e $archive && ! -L $archive ]] || fail "Archive already exists: $archive"
    partial=$(mktemp "${archive}.partial.XXXXXXXX")
    trap 'rm -f -- "$partial"' EXIT
    trap 'exit 1' HUP INT TERM
    # Hash on each side so an incomplete download never becomes the local backup.
    digest=$(remote "test -s $(quote "$path") && sha256sum < $(quote "$path")")
    remote "cat $(quote "$path")" > "$partial"
    actual=$(sha256sum < "$partial")
    [[ $digest == "$actual" ]] || fail 'Download checksum mismatch.'
    python3 -c 'import os, sys; os.link(sys.argv[1], sys.argv[2])' "$partial" "$archive"
    printf 'Saved %s\n' "$archive"
else
    [[ -f $archive && -s $archive ]] || fail "Missing or empty archive: $archive"
    digest=$(sha256sum < "$archive")
    # Stage on the card itself. A rename works even on cards without hard links.
    writer=$(cat "$script_dir/write-phone-backup.sh")
    remote "exec sh -c $(quote "$writer") sh $(quote "$path") $(quote "${digest%% *}")" < "$archive"
fi
