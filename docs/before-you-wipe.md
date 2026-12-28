# Before you wipe Windows

Installing Ubuntu over the whole disk erases **C: and D:**. They are two partitions on one SSD, so D: is not a safe place for backups. Copy everything to an external drive or the cloud, and open a few of the copies to be sure.

## Back up

- [ ] **Code**: in every repo run `git status` and `git stash list`, then commit and push. Repos without a remote exist only on this laptop.
- [ ] **Files git ignores**: `.env` files, local certificates, uploads.
- [ ] **PostgreSQL**: `pg_dumpall -U postgres -p 5434 -f all-databases.sql`
- [ ] **Docker volumes**: databases inside containers live there. Dump each one you need while Docker still runs.
- [ ] **Personal folders**: Desktop, Documents, Downloads, Pictures, Videos, and anything OneDrive or Google Drive has not finished syncing.
- [ ] **AI tools**: your own skills in `~/.claude/skills`, plus `~/.claude/projects` if you want old Claude Code sessions and memory. Sign in again on Linux instead of copying login files.
- [ ] **API keys** for MCP servers and similar, into a password manager.
- [ ] **Browsers**: check that Chrome and Firefox sync are on and finished.
- [ ] **Two-factor codes**: make sure none are only on this laptop.
- [ ] **OBS**: export scenes and profiles from its menus.

## Release what is tied to Windows

- [ ] Sign out of Microsoft 365 and remove this device from your account.
- [ ] Save the BitLocker recovery key if the disk is encrypted.
- [ ] Install any waiting BIOS update from Lenovo Vantage. Linux can do this later too.

## Install Ubuntu 26.10

1. Download the desktop ISO from <https://ubuntu.com/download/desktop> and check its SHA256.
2. Write it to a USB stick (8 GB or larger) with Rufus or balenaEtcher.
3. Restart, press **F12** at the Lenovo logo and choose the USB stick. Secure Boot can stay on.
4. Try the live session first: Wi-Fi, sound, camera and suspend.
5. Choose the default (minimal) app selection, and tick the option for third-party drivers and media formats.
6. Choose **Erase disk**, and turn on encryption since this is a laptop.
7. After the first login, follow the [README](../README.md).

## Afterwards

- **Google Drive**: Settings > Online Accounts > Google shows Drive in Files. For offline copies use the web app; Google has no Linux sync client.
- **Restore PostgreSQL**: `sudo -u postgres psql -p 5434 -f /path/to/all-databases.sql`
- **Display size**: Settings > Displays > Scale. Windows was on 125%.
