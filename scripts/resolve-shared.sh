# shellcheck shell=sh
# Prefix for both phone commands. $1 is the login home and $2 the selected path.
set -eu
root=$1/android_storage
relative=$2
destination=$root
rest=$relative
while :; do
    destination=$destination/${rest%%/*}
    [ ! -L "$destination" ] || { echo "Symlink in selected path" >&2; exit 1; }
    case $rest in */*) rest=${rest#*/} ;; *) break ;; esac
done
