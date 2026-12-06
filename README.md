# Sailfish phone migration

Use the computer to stage your backups so you can connect one phone at a time. Complete the old-phone steps for the workflows you need, disconnect it, then complete the new-phone steps. Keep the archives and the old phone until you’ve verified the migration.

## 1. Prepare the computer and phones

1. Open a terminal in the repo root on a computer with Bash, OpenSSH and Python 3.
2. Unlock each phone, enable **Developer mode**, and set its remote connection password. Use the primary account for SSH, usually `defaultuser`. Commands that need elevated access open a separate SSH terminal, where `devel-su` can prompt for the password. [SSH setup](https://docs.sailfishos.org/Support/Help_Articles/SSH_and_SCP/SSH_and_SCP_Linux/) · [Developer mode](https://docs.sailfishos.org/Support/Help_Articles/Enabling_Developer_Mode/)
3. Replace `old-phone` and `new-phone` in the examples with your SSH aliases or `user@host` values. If the phones share a USB address, configure distinct `HostKeyAlias` values and verify each phone’s host key.
4. Save an app list and check that you have account passwords and recovery codes. Copy any native Documents, Downloads, music files or MMS attachments you need separately. Sailfish Backup covers items such as local contacts, calendars, messages and call history. Account passwords, installed apps and Android app data require separate steps. [Sailfish Backup and Restore](https://docs.sailfishos.org/Support/Help_Articles/Backup/Backup_and_Restore/)

## 2. Transfer the native Sailfish backup

1. **Old phone.** Open **Settings → Backup**, choose the memory card for a manual backup, and wait for it to finish. Record the mounted card directory. [Sailfish backup instructions](https://docs.sailfishos.org/Support/Help_Articles/Backup/Backup_and_Restore/) · [Example card path](https://forum.sailfishos.org/t/backup-feature-didint-work-for-me/36665)
2. **Computer, with the old phone connected.** Replace the example card directory. Pull selects the latest backup by the timestamp in its Sailfish filename. Wait for `Saved`.

   ```sh
   bash scripts/phone-backup.sh pull --host old-phone --path /run/media/defaultuser/OLD_CARD --local-dir ./phone-backups
   ```

3. **Computer, with the new phone connected.** Mount its card and use that card’s directory. Push selects the latest backup in the same local directory. If that directory already holds a newer backup, use `--archive` with the path printed by pull to select the one you just transferred.

   ```sh
   bash scripts/phone-backup.sh push --host new-phone --path /run/media/defaultuser/NEW_CARD --local-dir ./phone-backups
   ```

4. **New phone.** Open **Settings → Backup**, choose the copied memory-card backup, and start **Restore**. Wait for completion, restart the phone, and sign in to your accounts. Check that the contacts, messages and other items you expected are present. If restore fails, long-press the backup entry to inspect the log. Jolla documents a restore issue for some backups made as `nemo` and restored as `defaultuser`. [Restore instructions and known issues](https://docs.sailfishos.org/Support/Help_Articles/Backup/Backup_and_Restore/)

For a specific backup, use `--archive ./phone-backups/sailfish_backup_<timestamp>.tar` in place of `--local-dir`, with the original filename. Without either option, the local directory is the current directory.

The card directory must be accessible to the SSH login and have room for one copy. The script verifies SHA-256 and preserves existing backups. It uses `sha256sum` on both systems and requires `mv -nT` on the phone. If power loss leaves a hidden `.backup-partial.*` file, remove that specific file after confirming the transfer has stopped.

## 3. Migrate WhatsApp

1. **Old phone.** In WhatsApp, open **Settings → Chats → Chat backup** and wait for a fresh local backup. Close WhatsApp and stop Android AppSupport in Sailfish Settings.
2. **Computer, with the old phone connected.** Run the pull and wait for `Saved`. The archive must contain a nonempty `Databases/msgstore*` file and defaults to `./whatsapp-backup.tar`. To use another filename, pass the same `--archive LOCAL_ARCHIVE` on both commands.

   ```sh
   bash scripts/whatsapp-migrate.sh pull --host old-phone
   ```

3. **New phone.** Install WhatsApp and open it through language selection so it creates its folder. Close it before verifying your number, grant its files/media permission, and stop AppSupport.
4. **Computer, with the new phone connected.** Run the push. It places `Databases/` directly under `~/android_storage/Android/media/com.whatsapp/WhatsApp/` and prints the path to the previous folder.

   ```sh
   bash scripts/whatsapp-migrate.sh push --host new-phone
   ```

5. **New phone.** Start AppSupport, open WhatsApp, verify the same number, and accept **Restore**. Open an old conversation and attachment, then try saving new media. [Jolla’s WhatsApp restore procedure](https://docs.sailfishos.org/Support/Help_Articles/Whatsapp_Setup/#moving-your-whatsapp-data-to-a-new-phone) · [Jolla Phone shared-backup report](https://forum.sailfishos.org/t/whatsapp-wont-verify-the-phone-number/32078/45)

## 4. Migrate other apps and files

### Whisperfish

1. **Old phone.** Disable automatic start and background service in Whisperfish. Quit it and check that the process has stopped with `pgrep harbour-whisperfish`.
2. **Computer, with the old phone connected.** Follow the pull commands in **Option B** of the upstream guide. Copy `~/.local/share/be.rubdos/harbour-whisperfish/` (messages, attachments and Signal identity) and `~/.config/be.rubdos/harbour-whisperfish/` (settings) to private storage. Keep the old client stopped from this point onward. Running both copies can desynchronize Signal sessions. [Whisperfish device migration guide](https://gitlab.com/whisperfish/whisperfish/-/wikis/Migrating-to-a-new-device)
3. **Computer, with the new phone connected.** Keep Whisperfish closed. If the new phone already has Whisperfish data, set it aside before copying. Use Option B’s push commands to restore both directories under the new login user’s home.
4. **New phone.** Start Whisperfish with the transferred registration. Open an old conversation and attachment, then check message delivery before retiring the backup.

### SailOTP

1. **Old phone.** Open SailOTP’s pulley menu and export the token database. Enter `/home/defaultuser/Documents/sailotp-export.aes` in the filename field. If your phone uses the `nemo` account, enter `/home/nemo/Documents/sailotp-export.aes`. Use a capital `D` in `Documents`. Keep the export passphrase separately. If you use counter-based (HOTP) entries, stop generating codes on the old phone after export.

   **If SailOTP reports success but the file is missing,** re-export to the full `Documents` path above. SailJail can make a file exported directly into your home directory invisible to File Manager and SSH. [Sailfish OS Forum discussion and workaround](https://forum.sailfishos.org/t/sailotp-export-file-is-not-written/11389)

2. **Computer, with the old phone connected.** Copy the export to a private staging directory. The SSH check requires a regular, nonempty file. If it fails, check the export path on the phone and retry. Replace `sailotp-export.aes` throughout if you chose a different filename.

   ```sh
   stage=$(mktemp -d "$HOME/sailotp-migration.XXXXXXXX")
   ssh old-phone 'test -f "$HOME/Documents/sailotp-export.aes" && test -s "$HOME/Documents/sailotp-export.aes"' &&
       scp old-phone:Documents/sailotp-export.aes "$stage/"
   ```

3. **Computer, with the new phone connected.** After the copy succeeds, disconnect the old phone and connect the new one. Use the same staging directory and an unused destination filename in `Documents`.

   ```sh
   scp "$stage/sailotp-export.aes" new-phone:Documents/sailotp-export.aes
   ```

4. **New phone.** Choose **Import** in SailOTP’s pulley menu, select the copied file, and enter the export passphrase. Check that your accounts appear and complete a login with a code from the new phone. If an older export fails to import, check the app versions. SailOTP 1.11 changed the export encryption format. [SailOTP documentation](https://github.com/seiichiro0185/sailotp) · [Maintainer’s compatibility note](https://github.com/seiichiro0185/sailotp/issues/70#issuecomment-1437260791)

5. **Computer, optional.** After verifying a login with SailOTP on the new phone, remove the downloaded export if you no longer need it. Use the same staging directory and filename as in step 2.

   ```sh
   rm -- "${stage:?Set stage to the SailOTP staging directory}/sailotp-export.aes"
   ```

### Sailcord

1. **Old phone.** Save any locally downloaded attachments you want to keep.
2. **New phone.** Install Sailcord and sign in to the same Discord account. Open a familiar server, channel and direct message to verify access. [Sailcord project and login instructions](https://github.com/roundedrectangle/SailDiscord)

### Other Android exports and shared folders

1. **Old phone.** Use the app’s **Backup** or **Export** action, or pick an existing shared folder. Record the path relative to `~/android_storage` and the export password if applicable. Close the app and stop AppSupport. Select one regular file or one directory per archive. Directory transfers include hidden files. [Android AppSupport](https://docs.sailfishos.org/Support/Help_Articles/Android_App_Support/)
2. **Computer, with the old phone connected.** Substitute your path and archive name, then wait for `Saved`.

   ```sh
   bash scripts/shared-migrate.sh pull --host old-phone --path 'Download/notes-backup.zip' --archive notes.tar
   ```

3. **New phone.** Create the destination at the same path and with the same type. For example, make a disposable export with the same filename or create an empty album folder. Close the app and stop AppSupport.
4. **Computer, with the new phone connected.** Push using the same path and archive. Push replaces the whole selected item and retains the previous one. The existing item supplies ownership and access modes. The WhatsApp script also uses matching top-level directories as references.

   ```sh
   bash scripts/shared-migrate.sh push --host new-phone --path 'Download/notes-backup.zip' --archive notes.tar
   ```

5. **New phone.** Restart AppSupport. Use the app’s **Import** or **Restore** action for an export and enter its password if asked. For a folder, open it or rescan it in the app. Check the records or media before discarding the backup. Recover credentials and internal databases through the app’s recovery mechanism if its export leaves them out.

Private app state needs an app-specific procedure. The forum’s WhatsApp workaround covers both `/home/.appsupport/instance/defaultuser/data/data/com.whatsapp/` and `/home/defaultuser/android_storage/Android/data/com.whatsapp/`, each with a different destination UID/GID. [Forum post 18](https://forum.sailfishos.org/t/phone-migration/34120/18)

## Recover an interrupted transfer or roll back

1. **Check space before retrying.** Run `df -h` where you need to make room. WhatsApp and shared-folder pulls need room for one tar on the computer. If pull needs elevation, it also stages a tar in the old phone’s home. On push, allow space on the new phone for the upload and extracted copy alongside the existing destination. Use trusted archives and keep them private.
2. **Inspect an interrupted push.** Reconnect the phone and keep AppSupport stopped. WhatsApp and shared-folder pushes verify SHA-256, stage on the destination filesystem, and try to put the original back if the second rename fails. Look for the hidden sibling directory `.migration-NAME` beside the destination. After confirming the transfer has stopped, you can remove its separate scratch directory under `~/.whatsapp-migration.*` if one was left behind.
3. **Restore the previous folder or file.** With the app closed and AppSupport stopped, run `ssh -t new-phone` on the computer, then enter `devel-su` in the phone shell. Change `dest` if the installation used a different absolute path. This also handles an interruption after the original moved but before the replacement was installed.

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

4. **Verify or retry.** Start AppSupport and check the restored item. Rollback restores shared files only. If you need another push, stop AppSupport and move the inspected `.migration-NAME` directory to an unused sibling name. If the directory contains only staging files, confirm the destination still exists and no migration process is running before moving it.

## Verify the scripts locally

1. Run ShellCheck from the repo root on Linux.

   ```sh
   shellcheck -x -P scripts scripts/*.sh tests/*.sh
   ```

2. Run the transfer tests. They use temporary directories and simulate SSH and elevation.

   ```sh
   bash tests/transfer.sh
   ```

Real-phone verification still needs to cover the interactive developer password prompt, phone utilities, storage with AppSupport stopped, Android file access, and restore behavior in WhatsApp and Sailfish Settings.
