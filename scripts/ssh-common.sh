# shellcheck shell=bash
: "${host:?}"
# Send shell arguments literally, including paths containing spaces.
quote() { printf "'%s'" "${1//\'/\'\\\'\'}"; }
remote() { ssh -T -o ServerAliveInterval=30 "$host" "$1"; }
