# Sailfish phone migration

Pull from the old phone, disconnect it after the script prints `Saved`, then push from the computer to the new phone. Keep the old phone and local archive until you have checked the result inside the app. Sailfish system backup excludes installed apps and Android application data. [Backup and Restore](https://docs.sailfishos.org/Support/Help_Articles/Backup/Backup_and_Restore/)

Run the commands from the repo root in a terminal with Bash, OpenSSH and Python 3. Unlock each phone, enable Developer mode and set its remote connection password. Use the primary user's SSH login, typically `defaultuser`. Replace `old-phone` and `new-phone` below with SSH config aliases or `user@host`. If both phones use the same USB address, configure distinct SSH HostKeyAlias values and verify each phone's host key. Binary data travels over SSH without a terminal. Elevated commands use a separate SSH terminal where `devel-su` can ask for the developer password. [SSH setup](https://docs.sailfishos.org/Support/Help_Articles/SSH_and_SCP/SSH_and_SCP_Linux/) · [Developer mode](https://docs.sailfishos.org/Support/Help_Articles/Enabling_Developer_Mode/)

Options can follow the subcommand in any order. Both scripts also accept their original positional syntax.

## Native phone backup

On the old phone, create a manual memory-card backup in **Settings → Backup** and wait for completion. Use the generated filename and the actual mounted card directory on each phone. The cards may have different volume IDs. Run these on the computer:

```sh
backup=sailfish_backup_2026-11-29T10-00-00Z.tar
bash scripts/phone-backup.sh pull --host old-phone --path /run/media/defaultuser/OLD_CARD --archive "$backup"
# After Saved, disconnect the old phone and connect the new one with its card mounted.
bash scripts/phone-backup.sh push --host new-phone --path /run/media/defaultuser/NEW_CARD --archive "$backup"
```

On the new phone, open **Settings → Backup**, select the copied backup and choose the items to restore. The script copies the native archive byte for byte and checks SHA-256 before publishing it. Existing backups are preserved. Use a card directory accessible to the SSH login and allow space for one copy. If power loss leaves a hidden `.backup-partial.*` file, remove that specific file after confirming the transfer has stopped. The laptop needs Bash, SSH, Python 3 and sha256sum. The phone needs sha256sum and mv with -nT support.

This covers the items included by Sailfish Settings. Android app data and installed applications need separate migration. [Sailfish backup contents and restore instructions](https://docs.sailfishos.org/Support/Help_Articles/Backup/Backup_and_Restore/) · [Example of the native archive path](https://forum.sailfishos.org/t/backup-feature-didint-work-for-me/36665)

## WhatsApp

1. On the old phone, run **Settings → Chats → Chat backup** in WhatsApp and wait for the local backup to finish. Close WhatsApp and stop Android AppSupport in Sailfish Settings.
2. Run `bash scripts/whatsapp-migrate.sh pull --host old-phone`. The default archive is `./whatsapp-backup.tar`. Use `--archive LOCAL_ARCHIVE` to select another archive on either command. Pull refuses to overwrite an existing archive.
3. Disconnect the old phone. Install WhatsApp on the new Jolla, open it through language selection so it creates its folder, and close it before number verification. Grant its files/media permission and stop AppSupport.
4. Run `bash scripts/whatsapp-migrate.sh push --host new-phone`. The script installs the archive contents under `~/android_storage/Android/media/com.whatsapp/WhatsApp/`. It requires a nonempty `Databases/msgstore*` file directly below that root's `Databases/`.
5. Start AppSupport, open WhatsApp, verify the same phone number and accept **Restore**. Check an old conversation and attachment, then try saving new media. [Jolla's restore procedure](https://docs.sailfishos.org/Support/Help_Articles/Whatsapp_Setup/#moving-your-whatsapp-data-to-a-new-phone) · [Jolla Phone shared-backup report](https://forum.sailfishos.org/t/whatsapp-wont-verify-the-phone-number/32078/45)

## Whisperfish

Whisperfish has a native Sailfish migration guide. Follow **Option B — via an intermediary computer** for the one-phone-at-a-time rsync commands. On the old phone, disable automatic start and background service, quit Whisperfish, then copy both `~/.local/share/be.rubdos/harbour-whisperfish/` (messages, attachments and Signal identity) and `~/.config/be.rubdos/harbour-whisperfish/` (settings) to private storage on the computer. Keep the old client stopped from this point onward. Running both copies can desynchronize Signal sessions.

Disconnect the old phone. With Whisperfish closed on the new one, restore both directories to their matching paths under the login user's home. If the new phone already has Whisperfish data, set it aside before copying to avoid mixing identities. Start Whisperfish and check an old conversation, an attachment and message delivery before retiring the backup. This carries over the existing registration without an in-app import. [Whisperfish device migration guide](https://gitlab.com/whisperfish/whisperfish/-/wikis/Migrating-to-a-new-device)

## SailOTP

On the old phone, open SailOTP’s pulley menu and export the token database. Save the encrypted file in Documents and keep its passphrase separately. Use the actual export filename in the commands below. SailOTP 1.11 changed the export format, so check both app versions if an older backup fails to import. [SailOTP documentation](https://github.com/seiichiro0185/sailotp) · [Maintainer’s compatibility note](https://github.com/seiichiro0185/sailotp/issues/70#issuecomment-1437260791)

Run these commands on the computer using a fresh private staging directory:

```sh
stage=$(mktemp -d "$HOME/sailotp-migration.XXXXXXXX")
scp old-phone:Documents/sailotp-export "$stage/"
# After scp succeeds, disconnect the old phone and connect the new Jolla.
scp "$stage/sailotp-export" new-phone:Documents/sailotp-export
```

Use an unused destination filename. In SailOTP on the new Jolla, select Import from the pulley menu, choose the copied file and enter the export passphrase. Check that the accounts appear and test a login before wiping the old phone. For a counter-based (HOTP) entry, use only the new copy after export so the counters stay aligned.

## Sailcord

Install Sailcord on the new phone and sign in to the same Discord account. Check a familiar server, channel and direct message. Keep the old phone available for locally downloaded attachments you want to retain. I found login instructions in the project README, but no documented export/import procedure for local preferences or cache. [Sailcord project and login instructions](https://github.com/roundedrectangle/SailDiscord)

## Other app exports and shared folders

Make an export using the old app's Backup or Export action. Record the format, password if encrypted, and path relative to Android shared storage (`~/android_storage` on Sailfish). Close the app and stop AppSupport. Select one regular file or one directory, including its hidden files, per archive. [Android AppSupport](https://docs.sailfishos.org/Support/Help_Articles/Android_App_Support/)

```sh
bash scripts/shared-migrate.sh pull --host old-phone --path 'Download/notes-backup.zip' --archive notes.tar
# Disconnect old phone. Prepare destination on new phone.
bash scripts/shared-migrate.sh push --host new-phone --path 'Download/notes-backup.zip' --archive notes.tar
```

Use the same selected path on each phone. First let the new app create its destination, for example by making a disposable export with the same filename or creating an empty album folder. Close the app and stop AppSupport before push. Push replaces the whole selected item and retains the previous one. The destination item supplies its numeric owner, group and access mode. Regular files receive its read/write bits. WhatsApp also uses matching destination top-level directories as references.

Restart AppSupport. In the destination app, use **Import** or **Restore** to open the recovered export (here, `Download/notes-backup.zip`) and supply its password if requested. For a folder such as `Pictures/My Album`, use the same commands with that path and a distinct archive, then open or rescan the folder in the app. Check the records or media before discarding either backup. Login credentials and internal databases require the app's own recovery mechanism unless its export includes them.

## Space, interruption and rollback

Pull needs space on the computer for one plain tar. If reading as the login user fails, pull retries with a private temporary tar in the old phone's home. Push needs space on the new phone for the uploaded tar and an extracted copy alongside the existing destination. Check available space with `df -h`. Local archives contain personal data and are created with private permissions. Use trusted archives from this workflow.

Push verifies SHA-256 before extracting. It stages and renames on the destination filesystem. A failed second rename triggers an attempt to put the original back. A completed push or abrupt power loss can leave the hidden sibling directory `.migration-NAME`. A repeat push stops if that directory exists. After a disconnect, reconnect and inspect it with AppSupport stopped. A stale `~/.whatsapp-migration.*` directory holds only transfer scratch space. Inspect and remove the specific stale directory once the transfer has ended.

To roll back WhatsApp, close it and stop AppSupport, then run `ssh -t new-phone`. In that shell enter `devel-su`, then run the following block. For another selected item, change `dest` to its absolute path printed by push. This also handles interruption between the two renames.

```sh
(
    set -eu
    dest=/home/defaultuser/android_storage/Android/media/com.whatsapp/WhatsApp
    work=${dest%/*}/.migration-${dest##*/}
    test -e "$work/original"
    if test -e "$dest"; then
        test ! -e "$work/replaced"
        mv "$dest" "$work/replaced"
    fi
    mv "$work/original" "$dest"
)
```

Start AppSupport and check the restored folder. Rollback restores shared files only. Account verification and any later in-app imports have their own effects. To permit another push, move the inspected work directory to an unused sibling name while AppSupport is stopped. If interruption left only staging files, first confirm the intended destination still exists and no migration process is running.

## Private app state

The forum workaround concerns both `/home/.appsupport/instance/defaultuser/data/data/com.whatsapp/` and `/home/defaultuser/android_storage/Android/data/com.whatsapp/`. The poster recorded a **different destination UID/GID for each directory** after installation. Treat any such migration as a separate app- and device-specific recovery task. Neither command implements it. [Forum post 18](https://forum.sailfishos.org/t/phone-migration/34120/18)

## Verification

From the repo root on Linux, run both checks:

```sh
shellcheck -x -P scripts scripts/*.sh tests/*.sh
bash tests/transfer.sh
```

The two Bash entry points share the local SSH and archive handling in `migration-common.sh`. The phone runs `resolve-shared.sh` followed by either `read-shared.sh` or `install-shared.sh` in the same POSIX shell. ShellCheck checks these fragments individually. The transfer test runs their combined commands against temporary directories using simulated SSH and elevation.

Real Jolla verification is still needed for the interactive developer password prompt, installed shell utilities, storage availability with AppSupport stopped, resulting Android read/write access, and WhatsApp's Restore offer and media handling.
