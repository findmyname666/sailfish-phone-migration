# shellcheck shell=bash
# Both CLI entry points validate these settings before sourcing this file.
: "${host:?}" "${action:?}" "${archive:?}" "${selection:?}" "${kind:?}"
command -v python3 >/dev/null || fail "Python 3 is required on this computer."
[[ $archive == /* ]] || archive=$PWD/$archive

# Send shell arguments literally, including paths containing spaces.
quote() { printf "'%s'" "${1//\'/\'\\\'\'}"; }
remote() { ssh -T -o ServerAliveInterval=30 "$host" "$1"; }
remote_root() {
    local command argument
    command="sh -c $(quote "$1") sh"
    shift
    for argument in "$@"; do command+=" $(quote "$argument")"; done
    ssh -t -o ServerAliveInterval=30 "$host" \
        "if [ \"\$(id -u)\" = 0 ]; then exec $command; else exec devel-su $command; fi"
}

local_temp=
remote_temp=
cleanup() {
    if [[ -n $local_temp ]]; then rm -f -- "$local_temp"; fi
    if [[ -n $remote_temp ]]; then
        remote "rm -f -- $(quote "$remote_temp/backup.tar"); rmdir -- $(quote "$remote_temp")" \
            </dev/null >/dev/null || printf 'Could not clean up %s on %s\n' "$remote_temp" "$host" >&2
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

make_remote_temp() {
    local path
    # The login shell on the phone expands HOME.
    # shellcheck disable=SC2016
    path=$(remote 'umask 077; mktemp -d "$HOME/.whatsapp-migration.XXXXXXXX"')
    [[ $path == /*/.whatsapp-migration.* && $path != *$'\n'* ]] ||
        fail "The phone did not return a temporary directory."
    remote_temp=$path
}

script_dir=$(dirname -- "${BASH_SOURCE[0]}")
inspect() { python3 "$script_dir/check-archive.py" "$1" "$kind" "${selection##*/}"; }

resolve=$(cat "$script_dir/resolve-shared.sh")
if [[ $action == pull ]]; then
    [[ ! -e $archive && ! -L $archive ]] || fail "Archive already exists: $archive"
    local_temp=$(mktemp "${archive}.partial.XXXXXXXX")
    reader="$resolve
$(cat "$script_dir/read-shared.sh")"
    if ! remote "exec sh -c $(quote "$reader") sh \"\$HOME\" $(quote "$selection") $kind" > "$local_temp"; then
        echo 'Retrying with devel-su and a temporary archive in the login home.' >&2
        make_remote_temp
        remote "umask 077; : > $(quote "$remote_temp/backup.tar")"
        remote_root "$reader" "${remote_temp%/*}" "$selection" "$kind" "$remote_temp/backup.tar"
        remote "cat $(quote "$remote_temp/backup.tar")" > "$local_temp"
    fi
    inspect "$local_temp" >/dev/null
    # Publish without overwriting an archive created by a concurrent pull.
    python3 -c 'import os, sys; os.link(sys.argv[1], sys.argv[2])' "$local_temp" "$archive"
    printf 'Saved %s\n' "$archive"
    exit
fi

[[ -f $archive ]] || fail "Archive not found: $archive"
digest=$(inspect "$archive")
make_remote_temp
remote "umask 077; cat > $(quote "$remote_temp/backup.tar")" < "$archive"
remote_root "$resolve
$(cat "$script_dir/install-shared.sh")" "${remote_temp%/*}" "$selection" "$kind" "$remote_temp/backup.tar" "$digest"
if [[ $kind == whatsapp ]]; then
    echo 'Start AppSupport, verify the same number in WhatsApp and accept Restore.'
fi
