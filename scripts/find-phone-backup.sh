# shellcheck shell=sh
# Sailfish timestamps are UTC and sort chronologically in the C locale.
set -eu
export LC_ALL=C
cd "$1"
latest=
for file in sailfish_backup_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]-[0-9][0-9]-[0-9][0-9]Z.tar; do
    if [ -f "$file" ] && [ -s "$file" ] && [ ! -L "$file" ]; then
        latest=$file
    fi
done
if [ -z "$latest" ]; then
    echo "No nonempty Sailfish backup found in $1." >&2
    exit 1
fi
printf '%s\n' "$latest"
