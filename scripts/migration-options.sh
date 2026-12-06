# shellcheck shell=bash
# The entry point supplies kind and usage. Parse either named or positional arguments.
fail() { printf '%s\n' "$*" >&2; exit 1; }
usage_error() { printf '%s\n' "$*" >&2; usage >&2; exit 2; }

# migration-common.sh consumes action after this parser returns.
# shellcheck disable=SC2034
case ${1:-} in
    -h|--help) usage; exit 0 ;;
    pull|push) action=$1; shift ;;
    *) usage_error 'Expected pull or push.' ;;
esac

host=
archive=
if [[ ${1:-} == -* ]]; then
    while (( $# )); do
        case $1 in
            -h|--help) usage; exit 0 ;;
            --host|--archive|--path|--local-dir)
                [[ $# -ge 2 && -n $2 && $2 != --* ]] || usage_error "Missing value for $1."
                case $1 in
                    --host) host=$2 ;;
                    --archive) archive=$2 ;;
                    --local-dir)
                        [[ ${kind:?} == phone ]] || usage_error '--local-dir is for native phone backups.'
                        # phone-backup.sh consumes this option after parsing.
                        # shellcheck disable=SC2034
                        local_dir=$2 ;;
                    --path)
                        [[ ${kind:?} != whatsapp ]] || usage_error 'WhatsApp uses a fixed path.'
                        selection=$2 ;;
                esac
                shift 2 ;;
            *) usage_error "Unknown argument: $1" ;;
        esac
    done
elif [[ ${kind:?} != whatsapp ]]; then
    [[ $# == 3 ]] || usage_error 'Expected host, phone path and archive.'
    host=$1 selection=$2 archive=$3
else
    [[ $# == 1 || $# == 2 ]] || usage_error 'Expected host and optional archive.'
    host=$1 archive=${2:-}
fi
[[ -n $host && $host != -* ]] || usage_error 'Specify a valid SSH host.'
if [[ $kind != whatsapp ]]; then
    [[ -n ${selection:-} ]] || usage_error 'Specify a phone path.'
    [[ $kind == phone || -n $archive ]] || usage_error 'Specify a local archive.'
else
    archive=${archive:-whatsapp-backup.tar}
fi
