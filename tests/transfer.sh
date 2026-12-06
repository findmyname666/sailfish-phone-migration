#!/usr/bin/env bash
set -eu
scripts=$(cd "$(dirname "$0")/../scripts" && pwd)
lab=$(mktemp -d)
trap 'rm -rf "$lab"' EXIT
export lab PATH="$lab/bin:$PATH"
mkdir -p "$lab/bin"
cat > "$lab/bin/ssh" <<'MOCK'
#!/bin/bash
set -eu
cmd=${!#}
host=${@: -2:1}
export HOME=$lab/$host
if [[ ${fault:-} == fallback && $cmd == 'exec sh -c '* ]]; then exit 1; fi
if [[ ${fault:-} == disconnect && $cmd == 'umask 077; cat > '* ]]; then
    head -c 100 | sh -c "$cmd"
    exit 255
fi
if [[ ${fault:-} == corrupt && $cmd == 'umask 077; cat > '* ]]; then
    { cat; echo corruption; } | sh -c "$cmd"
else
    exec sh -c "$cmd"
fi
MOCK
cat > "$lab/bin/devel-su" <<'MOCK'
#!/bin/sh
exec "$@"
MOCK
cat > "$lab/bin/mv" <<'MOCK'
#!/bin/sh
if [ "${fault:-}" = rename ] && [ "${1##*/}" = tree ]; then exit 1; fi
if [ "${fault:-}" = interrupt ] && [ "${1##*/}" = tree ]; then
    kill -HUP "$PPID"
    exit 1
fi
exec /bin/mv "$@"
MOCK
chmod +x "$lab/bin/"*
cd "$lab"
rel=Android/media/com.whatsapp/WhatsApp
old=$lab/old/android_storage/$rel
new=$lab/new/android_storage/$rel
mkdir -p "$old/Databases" "$new/Databases"
echo chat > "$old/Databases/msgstore.test"
echo previous > "$new/marker"
chmod 750 "$new/Databases"
wa() { bash "$scripts/whatsapp-migrate.sh" "$@"; }
shared() { bash "$scripts/shared-migrate.sh" "$@"; }
fails() { if "$@"; then echo "Unexpected success: $*" >&2; exit 1; fi; }
fails wa pull --archive ignored.tar
fails wa pull --host
fails wa pull --host old --path Documents
fails shared pull --host old --archive ignored.tar
fault=fallback wa pull --host old
fails wa pull old
for fault in disconnect corrupt rename interrupt; do
    export fault
    fails wa push new
    test -z "$(find "$lab/new" -name '.whatsapp-migration.*' -print)"
    test -f "$new/marker"
    test ! -e "${new%/*}/.migration-WhatsApp"
done
unset fault
wa push new
cmp "$old/Databases/msgstore.test" "$new/Databases/msgstore.test"
test "$(stat -c %a "$new/Databases/msgstore.test")" = 640
test -f "${new%/*}/.migration-WhatsApp/original/marker"
fails wa push new
head -c 512 whatsapp-backup.tar > short.tar
fails wa push new short.tar
for path in "Download/My export" "Documents/Album"; do
    src=$lab/old/android_storage/$path
    dst=$lab/new/android_storage/$path
    mkdir -p "${src%/*}" "${dst%/*}"
    if [[ $path == Documents/* ]]; then
        mkdir "$src" "$dst"
        echo image > "$src/.hidden"
    else
        echo backup > "$src"
        touch "$dst"
    fi
    shared pull old "$path" "$path.tar.tmp" 2>/dev/null && exit 1 # missing local parent
    shared pull old "$path" "$lab/export.tar"
    shared push --archive "$lab/export.tar" --path "$path" --host new
    diff -r "$src" "$dst"
    rm "$lab/export.tar"
done
ln -s "$old" "$lab/old/android_storage/link"
fails shared pull old link/Databases linked.tar
test ! -e linked.tar
fails shared pull old ../.appsupport private.tar
phone() { bash "$scripts/phone-backup.sh" "$@"; }
name=sailfish_backup_2026-11-29T10-00-00Z.tar
mkdir "old card" "new card" staged
fails phone pull --host old --path "$lab/old card" --local-dir staged
fails phone push --host new --path "$lab/new card" --local-dir staged
tar -cf "old card/$name" -C "$old" .
older=sailfish_backup_2026-11-28T10-00-00Z.tar
echo older > "old card/$older"
touch "old card/sailfish_backup_2026-12-01T10-00-00Z.tar"
phone pull --host old --path "$lab/old card" --local-dir staged
cmp "old card/$name" "staged/$name"
phone pull --host old --path "$lab/old card" --archive "staged/$older"
fails phone pull --host old --path "$lab/old card" --local-dir staged
# An exported CDPATH must not redirect discovery to a different directory.
mkdir -p elsewhere/staged
cp "staged/$older" elsewhere/staged/
CDPATH=$lab/elsewhere phone push --host new --path "$lab/new card" --local-dir staged
cmp "old card/$name" "new card/$name"
fails phone push --host new --path "$lab/new card" --local-dir staged
mkdir -- -staged "other card"
cp "staged/$name" "./-staged/"
phone push --host new --path "$lab/other card" --local-dir -staged
cmp "old card/$name" "other card/$name"
fails sh "$scripts/write-phone-backup.sh" "$lab/new card/bad.tar" wrong < "staged/$name"
test ! -e "new card/bad.tar"
test -z "$(find 'new card' -name '.backup-partial.*')"
echo 'Transfer checks passed'
