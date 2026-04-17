# Operations Notes

## Deployment Host

Example baseline used for this setup:

- Ubuntu 24.04 LTS
- DigitalOcean droplet
- 4 GB RAM
- dedicated mounted volume for data

## Suggested Data Layout

Mount a dedicated volume at:

```text
/mnt/graylogdata
```

Suggested directories:

```text
/mnt/graylogdata/mongo_data
/mnt/graylogdata/es_data
/mnt/graylogdata/graylog_data
/mnt/graylogdata/graylog_journal
/mnt/graylogdata/docker_logs
```

## Log Rotation

Reusable logrotate examples are included in this repository:

- `ops/logrotate/docker-logs`
- `ops/logrotate/journal`

Docker logrotate example:

```conf
/var/lib/docker/containers/*/*.log* {
  rotate 7
  daily
  compress
  size 50M
  missingok
  delaycompress
  copytruncate
  dateext
  dateformat -%Y%m%d
}
```

Systemd journal rotation example:

```conf
/var/log/journal/*/*.journal {
  rotate 7
  maxage 3
  compress
  delaycompress
  sharedscripts
  postrotate
    /usr/bin/systemctl kill --signal=USR1 systemd-journald.service
  endscript
}
```

## Cron Jobs

Example operational cron entries:

```cron
0 2 * * * /usr/sbin/logrotate /etc/logrotate.d/docker-logs
*/5 * * * * /opt/alerts/volumeUtilizationAlert.sh
0 9 * * * rm -f /opt/alerts/alert_sent.txt
0 23 * * * rm -rf /var/log/journal/*
```

Review these before production use. The journal cleanup job is aggressive and may not fit every environment.

Example install commands:

```bash
sudo cp ops/logrotate/docker-logs /etc/logrotate.d/docker-logs
sudo cp ops/logrotate/journal /etc/logrotate.d/journal
sudo logrotate -fv /etc/logrotate.d/docker-logs
sudo logrotate -fv /etc/logrotate.d/journal
```

## Disk Usage Alerting

The included script checks the mounted data volume and sends a Slack alert when free space drops below the configured threshold.

Expected helper file:

```text
/opt/alerts/alert_sent.txt
```

This file prevents duplicate alerts until it is cleared by a scheduled job.

## DNS and Public Access

If Graylog is exposed by DNS:

- create a dedicated subdomain such as `monitoring.example.com`
- place TLS termination in front of Graylog if possible
- avoid exposing MongoDB and Elasticsearch publicly

## First Run Checklist

- confirm mounted volume is available with `df -h`
- confirm permissions on `/mnt/graylogdata`
- generate a strong `GRAYLOG_PASSWORD_SECRET`
- generate `GRAYLOG_ROOT_PASSWORD_SHA2`
- start the stack with `docker compose up -d`
- confirm all containers are healthy with `docker compose ps`
- create a `GELF UDP` input in Graylog
- send a test message
