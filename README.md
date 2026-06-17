# log-archive

A CLI tool to compress and archive log directories on a schedule.

## Usage

```bash
log-archive <log-directory> [options]
```

## Options

| Flag | Description | Default |
|------|-------------|---------|
| `-o, --output DIR` | Directory to store archives | `~/log_archives` |
| `-k, --keep DAYS` | Delete archives older than N days | disabled |
| `-h, --help` | Show help | |

## Examples

```bash
log-archive /var/log
log-archive /var/log -o /backup/logs -k 30
```

## Install

```bash
sudo mv log-archive.sh /usr/local/bin/log-archive
sudo chmod +x /usr/local/bin/log-archive
```

## Schedule with cron (daily at 2 AM)

```bash
crontab -e
# Add:
0 2 * * * /usr/local/bin/log-archive /var/log -o /var/log_archives -k 90
```
# log-archieve-tool
