# shellcheck shell=sh
# Remote POSIX shell fragment. Runs after resolve-shared.sh sets the destination.
# $3 selects the archive layout. $4 and $5 identify the upload and its digest.
: "${destination:?}"
parent=${destination%/*}
name=${destination##*/}
kind=$3
upload=$4
expected_digest=$5
umask 077
actual=$(sha256sum "$upload")
[ "${actual%% *}" = "$expected_digest" ] || { echo 'Upload checksum mismatch' >&2; exit 1; }
[ -d "$destination" ] || [ -f "$destination" ] || {
    echo 'Create the destination folder or an export-file placeholder first.' >&2
    exit 1
}
work=$parent/.migration-$name
mkdir "$work" || { echo "Inspect existing migration at $work before retrying." >&2; exit 1; }
# If the second rename fails, the destination is vacant and original is intact.
recover() {
    if [ -e "$work/original" ] && [ ! -e "$destination" ]; then
        mv "$work/original" "$destination" || return
    fi
    if [ ! -e "$work/original" ]; then rm -rf "$work"; fi
}
trap recover EXIT
trap 'exit 1' INT TERM HUP
mkdir "$work/tree"
tar --no-same-permissions -oxf "$upload" -C "$work/tree"
item=$work/tree
if [ "$kind" = shared ]; then item=$item/$name; fi
[ -d "$item" ] && [ -d "$destination" ] || {
    [ -f "$item" ] && [ -f "$destination" ] || { echo 'Destination type mismatch' >&2; exit 1; }
}

# Match the destination directory policy. Regular files inherit its read/write bits.
apply_policy() {
    ids=$(stat -c '%u:%g' "$2")
    mode=$(stat -c '%a' "$2")
    dirs=$(printf '%o' "$((0$mode & 02777))")
    files=$(printf '%o' "$((0$mode & 0666))")
    chown -R "$ids" "$1"
    find "$1" -type d -exec chmod "$dirs" {} +
    find "$1" -type f -exec chmod "$files" {} +
}
apply_policy "$item" "$destination"
if [ "$kind" = whatsapp ]; then
    for child in "$item"/*; do
        ref=$destination/${child##*/}
        if [ -d "$child" ] && [ -d "$ref" ] && [ ! -L "$ref" ]; then
            apply_policy "$child" "$ref"
        fi
    done
fi
mv "$destination" "$work/original"
mv "$item" "$destination"
printf 'Installed %s\nRollback copy: %s/original\n' "$destination" "$work"
