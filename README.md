# Graylog Stable Server

Production-oriented Graylog deployment for a small Linux server with Docker Compose, persistent storage, log rotation, and low-disk alerting.

## Why This Repository Exists

This repository documents a practical Graylog setup that was used as a stable self-hosted log management server instead of being only a quick-start lab.

The focus is on:

- predictable deployment on a small VPS
- persistent storage for Graylog, MongoDB, and Elasticsearch
- operational hygiene: log rotation, disk usage alerting, restart behavior
- clean public documentation that can be reused and adapted

## Architecture

The stack uses three containers:

- `graylog` for the UI, API, inputs, and journal
- `mongodb` for Graylog metadata
- `elasticsearch` for search and index storage

Recommended storage layout:

- OS disk for Ubuntu and Docker runtime
- separate mounted volume for persistent data under `/mnt/graylogdata`

Recommended deployment path:

- `/opt/graylog`

## Minimal Recommended Server

This setup was designed around a small but practical server:

- Ubuntu 24.04 LTS
- 4 GB RAM
- 2 vCPU recommended
- separate 25 GB data volume
- IPv6 optional but useful

It may run on smaller hardware, but stability and indexing performance will degrade quickly under sustained log volume.

## Repository Structure

```text
.
├── .env.example
├── .github
│   └── workflows
│       └── ci.yaml
├── .gitignore
├── CONTRIBUTING.md
├── LICENSE
├── Makefile
├── README.md
├── config
│   ├── elasticsearch.yml
│   ├── graylog.conf
│   └── mongod.conf
├── docker-compose.yml
├── docs
│   └── operations.md
├── ops
│   └── logrotate
│       ├── docker-logs
│       └── journal
└── scripts
    └── volumeUtilizationAlert.sh
```

## What This Repository Includes

- Docker Compose deployment for Graylog, MongoDB, and Elasticsearch
- example environment file for secrets and host-specific values
- Graylog and Elasticsearch baseline configuration
- MongoDB config example
- reusable logrotate examples under `ops/logrotate/`
- disk usage alert script intended for cron
- operational notes for log rotation, permissions, and first boot

## Quick Start

1. Install Docker Engine and Docker Compose plugin on Ubuntu.
2. Mount a dedicated data volume at `/mnt/graylogdata`.
3. Copy the repository to `/opt/graylog`.
4. Copy `.env.example` to `.env` and fill in real values.
5. Create the required directories on the mounted volume.
6. Start the stack with `docker compose up -d`.

## Required Directories

Create the following directories on the mounted data volume:

```bash
sudo mkdir -p /mnt/graylogdata/mongo_data
sudo mkdir -p /mnt/graylogdata/es_data
sudo mkdir -p /mnt/graylogdata/graylog_data
sudo mkdir -p /mnt/graylogdata/graylog_journal
sudo mkdir -p /mnt/graylogdata/docker_logs
sudo chown -R 1000:1000 /mnt/graylogdata
```

If Elasticsearch fails with a permissions error on first boot, this is the usual fix:

```bash
sudo chown -R 1000:root /mnt/graylogdata/es_data
```

## Environment Variables

The stack expects a local `.env` file based on `.env.example`.

Main values:

- `GRAYLOG_PASSWORD_SECRET`
- `GRAYLOG_ROOT_PASSWORD_SHA2`
- `GRAYLOG_HTTP_EXTERNAL_URI`
- `GRAYLOG_HOSTNAME`
- `MONGO_HOST`
- `ELASTICSEARCH_HOST`
- `GRAYLOG_TIMEZONE`

Generate the root password hash like this:

```bash
echo -n "your-admin-password" | sha256sum
```

## Exposed Ports

- `80/tcp` Graylog web UI and API
- `8514/tcp` Syslog TCP
- `8514/udp` Syslog UDP
- `12201/tcp` GELF TCP
- `12201/udp` GELF UDP

## First Boot Notes

After the stack is running:

1. Open the Graylog web UI.
2. Log in with the `admin` user and the password used to generate `GRAYLOG_ROOT_PASSWORD_SHA2`.
3. Review index settings under `System / Indices`.
4. Create a `GELF UDP` input under `System / Inputs`.
5. Send a test message to confirm ingestion.

Example GELF UDP test:

```bash
echo '{"version":"1.1","host":"example.org","short_message":"Graylog test message","level":1}' | gzip | nc -u -w 10 YOUR_SERVER_IP 12201
```

## Why This Setup Is Stable

This repository is intentionally opinionated. The goal is not to expose every Graylog feature, but to keep a small single-node deployment predictable under normal operational load.

The setup favors stability through a combination of practical guardrails:

- persistent storage is separated from the OS disk, so Graylog data, journals, and search indices are not competing with the base system for space
- Graylog keeps a persistent journal, which helps absorb bursts and reduces the chance of immediate message loss when Elasticsearch is under pressure
- every service has an explicit memory budget, which matters on small VPS instances where unchecked containers can destabilize the host
- Docker logs are rotated instead of growing without limit, which protects disk space during long-running operation
- a low-disk alert script is included because disk exhaustion is one of the easiest ways to break a log server silently
- the repository documents the common Elasticsearch permissions issue up front, which removes a very common first-boot failure mode
- the stack is single-purpose and avoids unnecessary moving parts, making restart behavior and troubleshooting more predictable
- external access is configured explicitly with `GRAYLOG_HTTP_EXTERNAL_URI`, which reduces confusion when Graylog sits behind DNS, NAT, or a reverse proxy

In short: this is stable not because it is complex, but because the basics that usually break small self-hosted logging servers are handled deliberately.

## Validation

The repository includes a small developer workflow:

- `make validate` checks the shell script syntax
- `make validate` renders the Compose file with `.env.example`
- GitHub Actions performs the same baseline checks on push and pull request

## Limitations

- this is a single-node setup
- it is not meant for high-ingestion enterprise workloads
- Elasticsearch 7.10.2 is used for Graylog 4.x compatibility, not because it is the newest option
- TLS termination is expected to be handled outside Graylog if needed

## Security Notes

Before publishing a real deployment:

- never commit `.env`
- rotate any passwords or secrets that were previously stored in notes
- restrict exposed ports with a firewall where possible
- prefer HTTPS in front of Graylog for public access
- review whether MongoDB and Elasticsearch need to be bound to the host at all

## Operations

Operational notes are documented in [docs/operations.md](docs/operations.md).

## Future Improvements

- add a hardened deployment variant behind Caddy or Nginx
- add systemd units or Ansible provisioning
- add backup and restore procedure
- add health checks and container-level monitoring
- add restore drills and disaster recovery notes

## License

MIT
