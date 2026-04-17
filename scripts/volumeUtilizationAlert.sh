#!/usr/bin/env bash

set -eu

TARGET_PATH="${TARGET_PATH:-/mnt/graylogdata}"
THRESHOLD_PERCENT="${THRESHOLD_PERCENT:-10}"
STATE_FILE="${STATE_FILE:-/opt/alerts/alert_sent.txt}"
SLACK_WEBHOOK_URL="${SLACK_WEBHOOK_URL:-}"

if [ ! -d "$TARGET_PATH" ]; then
  echo "Target path does not exist: $TARGET_PATH" >&2
  exit 1
fi

AVAILABLE_PERCENT="$(df -P "$TARGET_PATH" | awk 'NR==2 {print 100 - $5}' | tr -d '%')"

if [ "$AVAILABLE_PERCENT" -gt "$THRESHOLD_PERCENT" ]; then
  exit 0
fi

if [ -f "$STATE_FILE" ]; then
  exit 0
fi

mkdir -p "$(dirname "$STATE_FILE")"
date -Is > "$STATE_FILE"

MESSAGE="Graylog volume alert: only ${AVAILABLE_PERCENT}% free space left on ${TARGET_PATH}."

if [ -n "$SLACK_WEBHOOK_URL" ]; then
  curl -fsSL -X POST \
    -H "Content-Type: application/json" \
    --data "{\"text\":\"${MESSAGE}\"}" \
    "$SLACK_WEBHOOK_URL"
else
  echo "$MESSAGE"
fi
