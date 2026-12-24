#!/usr/bin/env bash
set -euo pipefail

pkill -x noctalia || true

sleep 0.5

nohup noctalia >/dev/null 2>&1 &
disown
