# CloudByte Solutions: Linux Server Project

A Linux server project for CloudByte Solutions, a fictional startup with 12
people. I built a multi-user server on Amazon Linux 2023, first on a local VM
(VirtualBox + Vagrant) and then again on AWS EC2. It has users and groups,
shared folders with permission control, and bash scripts that automate
onboarding, backups and restores, disk usage tracking, log analysis and
system health reports.

## Skills demonstrated

- User and group management; Linux permissions (setgid, sticky bit) and least-privilege design
- Bash scripting: onboarding (interactive, CSV, dry-run), backups with retention and restore, log generation and analysis, health reports
- Scheduling jobs with cron (root crontab and /etc/cron.d); reading and parsing log files (awk, sort, uniq)
- Building and testing on a local VM with Vagrant, then deploying to AWS EC2 and managing it over SSH
- Writing server documentation: setup log, handbook, permission test report, differences log

## Repository layout

```text
cloudbyte-linux-project/
├── README.md
├── Vagrantfile                      # local VM: Amazon Linux 2023 on VirtualBox
├── data/
│   ├── cloudbyte-users.csv          # list of all 12 staff (used on EC2)
│   └── new-hires.csv                # sample CSV for onboarding tests
├── docs/
│   ├── aliases/
│   │   └── zz-cloudbyte-aliases.sh  # shared shell aliases (ll, la)
│   ├── cron/
│   │   └── cloudbyte-disk-usage     # cron job for the daily disk usage check
│   ├── differences-log.txt          # what changed from local VM to EC2
│   ├── permissions-test-report.md   # results of the Section 2 permission tests
│   ├── server-handbook.md           # server handbook: specs, users, jobs, how-tos
│   └── server-setup-log.txt         # Section 1 setup notes
├── scripts/
│   ├── analyse-logs.sh              # counts by severity, busiest hour, criticals
│   ├── backup-shared.sh             # date-stamped backup of /shared
│   ├── cleanup-backups.sh           # deletes old backups, --preview to test
│   ├── disk-usage-tracker.sh        # saves each team's disk usage to a CSV
│   ├── log-generator.sh             # creates a test application log
│   ├── onboard-user.sh              # adds users one by one or from a CSV
│   ├── restore-backup.sh            # restores a chosen backup
│   └── system-health.sh             # health report with alerts
└── verify-*.sh                      # self-check scripts (Sections 1-4, 6-8)
```

## Self-checks

Each section has a `verify-*.sh` script that prints PASS or FAIL for every
requirement. Sections 1–4 run on the local VM, where the repo is mounted at
`/vagrant`:

    bash /vagrant/verify-foundations.sh

Sections 6–8 run on the EC2 instance.

## Section 1: Server Foundations

Built the base of the server on the local VM: four groups, twelve users and a
folder structure under `/shared` with group-based access.

| Group | Members |
|---|---|
| `engineering` | alice, bob, carol, dave |
| `marketing` | emma, frank, grace |
| `operations` | henry, iris, jack, kate, leo |
| `admins` | kate, leo |

Each team folder under `/shared` has mode `770`, so only that team can use it.
`/shared/company-docs` (company notice board) and `/logs/reports` belong to
`admins` with mode `775`: everyone can read, only admins can write. Tested the
access with different users, both allowed and denied cases. The results are in
`docs/server-setup-log.txt`.

Self-check: `verify-foundations.sh`

## Section 2: File Management and Permissions

Made the team folders safer and added a shared dropbox.

| Path | Owner:Group | Mode | Note |
|---|---|---|---|
| `/shared/engineering` | `root:engineering` | `2770` | setgid |
| `/shared/marketing` | `root:marketing` | `2770` | setgid |
| `/shared/operations` | `root:operations` | `2770` | setgid |
| `/shared/dropbox` | `root:admins` | `1773` | sticky bit |

With setgid, new files in a team folder always get the team group, so it is
clear which files belong to which team. Everyone can put files into the
dropbox, but only admins can list them, and the sticky bit stops users from
deleting other people's files. All tests are in
`docs/permissions-test-report.md`. One limit I found: someone who knows the
exact file name can still read a file in the dropbox.

Self-check: `verify-permissions.sh`

## Section 3: User Onboarding Automation

Wrote `scripts/onboard-user.sh` to replace the manual user creation from
Section 1. It adds one user interactively or many users from a CSV file. For
each user it creates the account and home directory, sets a temporary
password, adds the user to the team group and forces a password change at
first login. Existing users are skipped and a missing group is reported as an
error, so the script is safe to run again (idempotent). It uses strict mode
(`set -eo pipefail`) and a `create_user` function.

| Flag | Purpose |
|---|---|
| `--csv PATH` | Read users from a CSV (`username,group,fullname`) |
| `--dry-run` | Show what would happen without creating anything |
| `-h`, `--help` | Show the Usage lines from the script header |

`data/new-hires.csv` contains test users for repeated test runs.

Self-check: `verify-onboarding.sh`

## Section 4: Backup Automation

Two backup scripts run by root cron, plus a restore tool:

- `scripts/backup-shared.sh` saves the whole `/shared` folder (except the
  backup folder itself) as a date-stamped `.tar.gz` in `/shared/backups`.
  A `trap` deletes the unfinished archive if the script fails or is stopped.
- `scripts/cleanup-backups.sh` deletes backups older than 7 days. With
  `--preview` it only lists them and deletes nothing.
- `scripts/restore-backup.sh` (bonus) lists the backups, lets you choose one
  and extracts it to a folder (default: under `/tmp`). It asks for
  confirmation and refuses to extract into `/shared`, so live data stays safe.

| Script | Schedule | Log file |
|---|---|---|
| `backup-shared.sh` | `0 2 * * *` (daily 02:00) | `/var/log/cloudbyte-backup.log` |
| `cleanup-backups.sh` | `0 3 * * 0` (Sunday 03:00) | `/var/log/cloudbyte-cleanup.log` |

Self-check: `verify-backup.sh`

## Section 5: Handbook and Extras

- `docs/server-handbook.md`: handbook for the local server: specs, users and
  groups, folder layout, scripts, cron jobs, common commands and self-checks.
- `scripts/disk-usage-tracker.sh`: runs every day at 02:30 from `/etc/cron.d`
  (`docs/cron/cloudbyte-disk-usage`) and adds one row with each team's disk
  usage in bytes to `/shared/company-docs/disk-usage.csv`.
- `docs/aliases/zz-cloudbyte-aliases.sh`: two shell aliases, `ll` and `la`.

## Section 6: EC2 Deployment

Moved the server to a t3.micro Amazon Linux 2023 instance on AWS EC2. Rebuilt
the groups, the `/shared` tree and the twelve users (with `onboard-user.sh`
and `data/cloudbyte-users.csv`) from scratch. Copied the setup log, the
permission test report and the onboarding and backup scripts with `scp`, and
set up the backup and cleanup cron jobs again with paths under
`/home/ec2-user`.

`docs/differences-log.txt` records what changed from the local VM. For
example: there is no shared `/vagrant` folder, so every change has to be
copied with `scp`; the server clock is UTC, so `0 2 * * *` is not 02:00 in
Munich; and `cronie` had to be installed before any cron job could run.

Self-check: `verify-ec2.sh`

## Section 7: Log Analysis Tools

Built two scripts on the EC2 server:

- `scripts/log-generator.sh` writes test lines (200 by default) to
  `/logs/cloudbyte-app.log`. Each line has a timestamp from the last 24 hours
  and a level: INFO, WARN, ERROR or CRITICAL (INFO is common, CRITICAL is rare).
- `scripts/analyse-logs.sh` reads the log and saves a report to
  `/logs/reports/`: total entries, entries per level, the busiest hour and all
  CRITICAL lines. It uses `awk` and a `sort | uniq -c | sort -rn` pipeline.

The analysis runs every hour from root cron.

Self-check: `verify-logs.sh`

## Section 8: System Health Dashboard

`scripts/system-health.sh` saves a timestamped report to
`/logs/health-reports/` and prints it. The report shows uptime and load,
memory, disk, the top 5 processes by CPU, whether `crond` and `sshd` are
running, and logged-in users. It adds an alert when the root disk is over 80%
full, when there are zombie processes, or when one of the two services is
down. Reports older than 7 days are moved to an archive folder. It runs every
2 hours from root cron on EC2.
<img width="810" height="721" alt="system-health" src="https://github.com/user-attachments/assets/5071e4dc-ee0b-4a14-b678-8f45ce40ad65" />

Self-check: `verify-health.sh`
