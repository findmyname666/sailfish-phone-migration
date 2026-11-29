"""Validate a plain tar before publishing it or uploading it for extraction."""
import hashlib
from pathlib import PurePosixPath
import sys
import tarfile

archive, kind, name = sys.argv[1:]
try:
    seen = set()
    database = False
    with open(archive, 'rb') as stream, tarfile.open(fileobj=stream, mode='r:') as tar:
        for entry in tar:
            path = PurePosixPath(entry.name)
            if (path.is_absolute() or '..' in path.parts or path in seen
                    or entry.type not in (tarfile.REGTYPE, tarfile.AREGTYPE, tarfile.DIRTYPE)
                    or entry.size < 0 or (entry.isfile() and entry.mode & 0o7000)
                    or (kind == 'shared' and path.parts[:1] != (name,))):
                raise ValueError(f'unsupported archive member {entry.name!r}')
            seen.add(path)
            if (entry.isfile() and entry.size and len(path.parts) == 2
                    and path.parts[0] == 'Databases' and path.name.startswith('msgstore')):
                database = True
        stream.seek(tar.offset)
        if stream.read(1024) != bytes(1024):
            raise ValueError('missing tar end markers')
        if not seen or (kind == 'whatsapp' and not database):
            raise ValueError('empty archive or missing nonempty Databases/msgstore backup')
        stream.seek(0)
        digest = hashlib.sha256()
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(block)
        print(digest.hexdigest())
except (ValueError, OSError, tarfile.TarError) as error:
    sys.exit(f'Archive check failed: {error}')
