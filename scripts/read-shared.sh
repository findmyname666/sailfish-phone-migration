# shellcheck shell=sh
# Runs after resolve-shared.sh. Keep binary bytes off the devel-su terminal.
: "${destination:?}"
parent=${destination%/*}
name=${destination##*/}
if [ "$#" -eq 4 ]; then
    exec > "$4"
fi
if [ "$3" = whatsapp ]; then
    exec tar -cf - -C "$destination" .
fi
exec tar -cf - -C "$parent" "./$name"
