# CloudByte Server Handbook

## Server overview

`cloudbyte` is CloudByte's local server: a VirtualBox VM managed by Vagrant, running Amazon Linux 2023. It hosts the accounts, team folders and automation for all twelve staff. It was built in four stages: users and groups, the `/shared/` permissions tree, the onboarding script, and the backup and cleanup jobs under cron.

| Item | Value |
|---|---|
| Hostname | cloudbyte |
| OS | Amazon Linux 2023.9.20251020 |
| Kernel | 6.1.155-176.282.amzn2023.x86_64 |
| Platform | VirtualBox VM (Vagrant), x86-64 |
| Repo mount | `/vagrant` |

Group membership also includes accounts that are not on the staff roster: morgan, testuser1–6, testuser_keep and testuser_after.

The repo is the source of truth for scripts and docs; the VM is the live system.

## Users and groups

CloudByte runs with twelve staff across three teams: Engineering, Marketing, and Operations. Each team has its own group, and two Operations staff also sit in the `admins` group for sysadmin work. Every user has a standard home directory and a shell login.

| Username | Full name | Group(s) | Department |
|---|---|---|---|
| alice | Alice Tan | engineering | Engineering |
| bob | Bob Patel | engineering | Engineering |
| carol | Carol O'Sullivan | engineering | Engineering |
| dave | Dave Yamamoto | engineering | Engineering |
| emma | Emma Kowalski | marketing | Marketing |
| frank | Frank Nguyen | marketing | Marketing |
| grace | Grace Okafor | marketing | Marketing |
| henry | Henry Mendez | operations | Operations |
| iris | Iris Brennan | operations | Operations |
| jack | Jack Hossain | operations | Operations |
| kate | Kate Reilly | operations, admins | Operations |
| leo | Leo Costa | operations, admins | Operations |

| Group | Members | Access |
|---|---|---|
| engineering | alice, bob, carol, dave | Read/write to `/shared/engineering` |
| marketing | emma, frank, grace | Read/write to `/shared/marketing` |
| operations | henry, iris, jack, kate, leo | Read/write to `/shared/operations` |
| admins | kate, leo | Write to `/shared/company-docs` and `/logs/reports`; read dropbox submissions |

Admins post to the company notice board and reports directories and triage the dropbox; team members write only to their own folder. Least-privilege as usual.

## Server layout

All shared data lives under `/shared/`: one folder per team, a company notice board, a dropbox, and the backup archive. Reports live under `/logs/reports`.

| Path | Mode | Owner:Group | Purpose |
|---|---|---|---|
| `/shared` | 755 | root:root | Root of the shared tree |
| `/shared/engineering` | 2770 | root:engineering | Engineering team folder |
| `/shared/marketing` | 2770 | root:marketing | Marketing team folder |
| `/shared/operations` | 2770 | root:operations | Operations team folder |
| `/shared/company-docs` | 775 | root:admins | Company notice board |
| `/shared/dropbox` | 1773 | root:admins | Dropbox submissions |
| `/shared/backups` | 2770 | root:admins | Backup archives |
| `/logs` | 755 | root:root | Root of the logs tree |
| `/logs/reports` | 775 | root:admins | Reports |

Team folders and backups are setgid, so new files inherit the folder's group; the dropbox is sticky and write-only for others, so anyone can submit but only admins can list the submissions.

## Scripts inventory

All scripts live in `scripts/` in the repo (`/vagrant/scripts/` on the server).

| Script | Purpose | Trigger |
|---|---|---|
| `backup-shared.sh` | Archive `/shared` (excluding `/shared/backups`) into a date-stamped `.tar.gz` under `/shared/backups/` | cron, daily 02:00 |
| `cleanup-backups.sh` | Delete backup archives in `/shared/backups` older than 7 days; `--preview` lists only | cron, Sundays 03:00 |
| `onboard-user.sh` | Create a new user, set a temporary password, add them to a team group, force a password change on first login; interactive or `--csv` | Manual, `sudo` |
| `restore-backup.sh` | List backup tarballs in `/shared/backups`, extract the chosen one to a chosen directory; refuses to extract over `/shared` | Manual, `sudo` |

Every script carries an Author / Created / Purpose / Usage header and runs as root, either through `sudo` or from cron.

## Scheduled jobs

Both jobs run from root's crontab.

| Schedule | Command | Log |
|---|---|---|
| `0 2 * * *` (daily 02:00) | `/vagrant/scripts/backup-shared.sh` | `/var/log/cloudbyte-backup.log` |
| `0 3 * * 0` (Sundays 03:00) | `/vagrant/scripts/cleanup-backups.sh` | `/var/log/cloudbyte-cleanup.log` |

Both jobs use absolute paths and redirect all output to their own log, so a silent failure leaves a trace.

## Common operations

Day-to-day tasks and the one-liner for each. Run them on the server from any directory.

| Task | Command |
|---|---|
| Onboard one new hire | `sudo bash /vagrant/scripts/onboard-user.sh` |
| Onboard from a CSV | `sudo bash /vagrant/scripts/onboard-user.sh --csv path/to/new-hires.csv` |
| Run a backup now | `sudo bash /vagrant/scripts/backup-shared.sh` |
| Preview backup cleanup | `sudo bash /vagrant/scripts/cleanup-backups.sh --preview` |
| Restore a backup | `sudo bash /vagrant/scripts/restore-backup.sh` |
| Check what cron fired | `sudo journalctl -t CROND --since today` |
| Read the backup log | `sudo tail /var/log/cloudbyte-backup.log` |
| List a team's members | `getent group engineering` |

Routine work goes through the scripts, so every change follows the same steps.

## Self-checks

Four verifiers live in the repo root. Run them chained from `/vagrant`:

    cd /vagrant
    bash verify-foundations.sh && \
      bash verify-permissions.sh && \
      bash verify-onboarding.sh && \
      bash verify-backup.sh

| Verifier | Confirms |
|---|---|
| `verify-foundations.sh` | Section 1: users and groups |
| `verify-permissions.sh` | Section 2: the `/shared/` tree and its modes |
| `verify-onboarding.sh` | Section 3: the onboarding script |
| `verify-backup.sh` | Section 4: backup and cleanup under cron |

The chain stops at the first failure, and the failing verifier's banner names the section to revisit.