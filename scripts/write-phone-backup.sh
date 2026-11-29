# shellcheck shell=sh
# Runs as the login user. Standard input carries the unmodified native backup.
set -eu
umask 077
destination=$1
expected=$2
if [ -e "$destination" ] || [ -L "$destination" ]; then
    echo "Backup already exists: $destination" >&2
    exit 1
fi
partial=$(mktemp "${destination%/*}/.backup-partial.XXXXXXXX")
trap 'rm -f "$partial"' EXIT
trap 'exit 1' HUP INT TERM
cat > "$partial"
digest=$(sha256sum < "$partial")
[ "${digest%% *}" = "$expected" ] || { echo 'Upload checksum mismatch.' >&2; exit 1; }
mv -nT "$partial" "$destination"
# Some mv implementations report success even when -n skipped the rename.
[ ! -e "$partial" ] || { echo 'Destination appeared during upload.' >&2; exit 1; }
printf 'Copied %s. Open Settings > Backup to restore.\n' "$destination"
